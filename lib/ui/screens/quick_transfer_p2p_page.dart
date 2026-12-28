import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../services/quick_transfer_lan.dart';
import '../../services/quick_transfer_pair.dart';
import '../../services/quick_transfer_service.dart';
import '../../services/preferences_service.dart';
import '../../providers/file_manager_provider.dart';
import 'quick_transfer_mode.dart';
import '../screens/internal_file_picker_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../widgets/circled_back_button.dart';
import '../widgets/progress_ring_shell.dart';

/// 快传「WiFi 直连」页：基于 WiFi Direct (P2P) 的点对点直传，参考 ES 快传 / QQ 面对面快传。
///
/// 对称连接模型：
/// - 任意一方点击对方设备名即可发起 P2P 连接；P2P 连接建立后，Group Owner (GO)
///   始终托管 TCP ServerSocket，另一方作为 client 连接；
/// - 连接成功后**不再区分发送方 / 接收方**：双方都可在同一连接上随时主动发送
///   文件，也随时接收对方发来的文件（由 [TransferSession] 统一调度，单一
///   SocketReader 被持久接收循环独占，发送响应经内部 [_pending] 转交）；
/// - 因此页面不再有「发送/接收」切换，统一展示：设备名 → 附近设备 → 发送区 → 接收区。
class QuickTransferP2pPage extends StatefulWidget {
  const QuickTransferP2pPage({
    super.key,
    this.pairPayload,
    this.initialSendPaths,
    this.autoShowPairQr = false,
    required this.socketChannel,
    required this.mode,
    required this.onModeChanged,
  });

  /// 外壳常驻 8989 监听的入站 socket 通道（避免页面重复 bind 端口冲突）。
  final QuickSocketChannel socketChannel;

  /// 当前显示模式（仅用于 AppBar 模式切换控件的选中态）。
  final QuickTransferMode mode;

  /// 模式切换回调（由外壳切换显示页面）。
  final ValueChanged<QuickTransferMode> onModeChanged;

  /// 扫一扫识别到的快传配对码。非空时进页即自动完成 P2P 配对连接。
  final String? pairPayload;

  /// 从「分享 → 快传二维码」进入时预置的发送文件（原始路径，不脱敏）。
  /// 连接就绪后自动发送一次，接收端仍走确认弹窗。
  final List<String>? initialSendPaths;

  /// 进入后自动生成并展示配对二维码（配合 [initialSendPaths] 使用）。
  final bool autoShowPairQr;

  @override
  State<QuickTransferP2pPage> createState() => _QuickTransferP2pPageState();
}

class _QuickTransferP2pPageState extends State<QuickTransferP2pPage>
    with TickerProviderStateMixin {
  final _svc = QuickTransferService();

  bool _busy = false; // 连接进行中（防重入）
  bool _scanning = false; // 仅表示「正在扫描附近设备」，与 _busy 解耦，扫描期间仍可点连接
  String? _deviceName;
  String? _goIp;
  List<PeerDevice> _peers = [];
  PeerDevice? _connectingPeer;
  P2pConnectionState _conn = P2pConnectionState.disconnected;

  // 双方都点连接的握手守卫
  // - _iClickedConnect：本机 UI 上是否点过「连接」按钮
  // - _waitingPeerClick：我点了连接，TCP socket 已建，在等对端也点
  //   （等待页显示「等待对方点击连接…」，可取消）
  bool _iClickedConnect = false;
  bool _waitingPeerClick = false;

  // 握手成功后建立的对称传输会话：拥有 Socket + SocketReader，
  // 由持久接收循环统一调度收发（详见 quick_transfer_service.dart）。
  TransferSession? _session;

  // 发送方
  List<String> _selectedPaths = [];

  // 对端先点连接、本机还没点时暂存的入站 socket（双方都点连接才建立）。
  Socket? _pendingSocket;

  /// 「自动接收」开关（全局，持久化）：开启后收到文件清单直接自动接受。
  bool _autoSave = false;

  // 接收方路径（可自定义，持久化）
  String _receiveDir = '/storage/emulated/0/ZenFile/Receive';

  // 进度
  bool _transferring = false;
  bool _transferStarted = false;
  bool _isSender = false;
  bool _socketReady = false;
  bool _waitingManifest = false;
  int _sent = 0;
  int _total = 0;
  String _currentFile = '';
  // 当前文件独立进度（内圈）：已传字节 / 当前文件总字节；_total 为整体（外圈）
  int _currentFileBytes = 0;
  int _currentFileTotal = 0;
  bool _done = false;
  String? _error;
  bool _permissionGranted = false;

  /// 当前待处理的配对码：可能来自扫码页回传，也可能由深链参数进入。
  String? _pairPayload;

  /// 二维码配对弹窗是否正在显示。对方扫码连入后据此自动关闭弹窗，
  /// 直接进入等待页，无需用户点「确定」。
  bool _pairQrDialogVisible = false;

  /// 扫码配对诊断信息。云电脑环境无法 adb logcat，配对失败时把
  /// 「目标是否发现 / 原始异常(含 reason=N)」显示在错误面板，便于截图反馈。
  String? _pairDiag;

  /// 6 位数字配对码（5 分钟有效、超时自动刷新）与二维码 URI（与局域网页一致）。
  String _p2pPairCode = '';
  String _p2pPairUri = '';
  int _p2pPairExpiresAt = 0;
  Timer? _p2pPairCodeTimer;
  String? _activePairPin;

  /// 输码配对输入框与匹配中状态。
  final TextEditingController _pairCodeInputController = TextEditingController();
  bool _pairCodeMatching = false;

  /// 连接就绪后自动发送是否已触发（一次连接只自动发一轮）。
  bool _autoSendTriggered = false;

  StreamSubscription<List<PeerDevice>>? _peersSub;
  StreamSubscription<P2pConnectionState>? _connSub;

  // 雷达动画
  AnimationController? _radarController;
  AnimationController? _sweepController;

  @override
  void initState() {
    super.initState();
    // 外壳常驻监听的入站 socket 路由到本页（P2P 组连接期间）。
    widget.socketChannel.handler = _onIncomingSocket;
    _autoSave = PreferencesService.getQuickTransferAutoSave();
    _init();
  }

  @override
  void didUpdateWidget(covariant QuickTransferP2pPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.socketChannel != widget.socketChannel) {
      widget.socketChannel.handler = _onIncomingSocket;
    }
    // 「自动接收」是全局开关：另一页切换后回到本页时同步显示。
    _autoSave = PreferencesService.getQuickTransferAutoSave();
  }

  /// 入站 socket（仅 P2P 组连接期间由外壳路由进来）：
  /// - 本机已点连接 → 直接进入握手（对端必然也在等待）；
  /// - 本机还没点 → 暂存 socket，等本机点「连接」后复用（双方确认语义）。
  void _onIncomingSocket(Socket socket) {
    if (!mounted || _socketReady) {
      socket.destroy();
      return;
    }
    if (_iClickedConnect) {
      _setupSession(socket);
    } else {
      _pendingSocket?.destroy();
      _pendingSocket = socket;
    }
  }

  Future<void> _init() async {
    final supported = await _svc.isSupported();
    if (!supported) {
      if (mounted) setState(() => _error = L10n.of(context).quick_transfer_not_supported);
      return;
    }
    _deviceName = await _svc.getDeviceName();
    _receiveDir = PreferencesService.getQuickTransferReceivePath();
    // 权限不再进入页面就申请：只有用户点「附近设备」或扫码配对时才请求。
    // 订阅必须先于配对 connect：原生 connected 广播若在订阅前发出就丢了。
    _peersSub = _svc.peersStream.listen((p) {
      if (!mounted) return;
      setState(() {
        _peers = p;
        // 二维码生成端从未点过设备名 / 扫码，_connectingPeer 一直是 null，
        // 导致附近列表按钮与发送区目标都退化成「已连接」而无对端名。
        // 连接建立后从发现列表补齐对端（优先 status=CONNECTED 的条目）。
        if (_conn.connected && _connectingPeer == null && p.isNotEmpty) {
          _connectingPeer = p.firstWhere(
            (e) => e.status == 2,
            orElse: () => p.first,
          );
        }
      });
    });
    _connSub = _svc.connectionStream.listen((c) async {
      if (!mounted) return;
      setState(() {
        _conn = c;
        if (c.groupOwnerAddress != null) _goIp = c.groupOwnerAddress;
        // 同上：connected 广播可能早于 peers 更新，这里也尝试补齐一次。
        if (c.connected && _connectingPeer == null && _peers.isNotEmpty) {
          _connectingPeer = _peers.firstWhere(
            (e) => e.status == 2,
            orElse: () => _peers.first,
          );
        }
      });
      // 注意：connected 但 GO IP 尚未填充是常见时序，不能再按 groupOwnerAddress
      // 是否为空来判断断连，否则会把刚建立的连接误拆掉。
      if (c.connected) {
        // 对方扫码连入后，自动生成端关闭二维码弹窗，无需再点「确定」。
        if (_pairQrDialogVisible && context.mounted) {
          _pairQrDialogVisible = false;
          Navigator.of(context, rootNavigator: true).pop();
        }
        // WiFi Direct 的一方 connect 会把另一方也拉入 P2P 组（系统机制），
        // 所以双方都会收到 connected 广播。为了实现「双方都必须在 UI 上
        // 点连接」的体验，只有本机也点过连接（_iClickedConnect）时，才建
        // TCP socket 并尝试双向握手；否则保持主界面不做任何处理，等用户
        // 自己点连接按钮时才进入后续流程。
        if (_iClickedConnect && !_transferStarted && !_transferring) {
          _transferStarted = true;
          await _onP2pConnected();
        }
      } else {
        _teardownConnection();
        _waitingPeerClick = false;
      }
    });
    _pairPayload = widget.pairPayload;
    // 分享入口预置的发送文件：仅记录，等 P2P 握手成功、socket 就绪后自动发送。
    final initial = widget.initialSendPaths;
    if (initial != null && initial.isNotEmpty) {
      if (mounted) setState(() => _selectedPaths = List<String>.from(initial));
    }
    if (_pairPayload != null) {
      await _handlePairPayload();
    }
    // 生成端：进页即自动展示配对二维码（分享场景无需用户再点按钮）。
    if (widget.autoShowPairQr && _pairPayload == null && mounted) {
      await _showPairQr();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _peersSub?.cancel();
    _connSub?.cancel();
    _p2pPairCodeTimer?.cancel();
    _pairCodeInputController.dispose();
    final pin = _activePairPin;
    if (pin != null) QuickLanService.instance.removePairCode(pin);
    _pendingSocket?.destroy();
    _session?.dispose();
    _svc.disconnect();
    _radarController?.dispose();
    _sweepController?.dispose();
    super.dispose();
  }

  void _ensureRadarControllers() {
    if (_radarController == null) {
      _radarController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2400),
      );
      _sweepController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      );
    }
  }

  void _setScanningAnimation(bool scanning) {
    _ensureRadarControllers();
    if (scanning) {
      _radarController?.repeat();
      _sweepController?.repeat();
    } else {
      _radarController?.stop();
      _sweepController?.stop();
    }
  }

  /// 扫码配对：把 zenfile:// 深链接管为现有 P2P connect 链路。
  /// 对端已建组并在等握手，因此这里只需发原生 connect，后续由
  /// connectionStream 驱动 socket 建立与双向 peer_ready 握手。
  Future<void> _handlePairPayload() async {
    final payload = _pairPayload;
    if (payload == null) return;
    final pair = QuickTransferPair.tryParse(payload);
    if (pair == null || pair.isExpired) {
      if (mounted) {
        setState(() => _error = L10n.of(context).quick_transfer_pair_invalid);
      }
      return;
    }
    // 扫码是用户主动动作，此刻申请附近设备权限符合预期。
    if (!await _svc.ensurePermission()) {
      if (mounted) {
        setState(() => _error = L10n.of(context).quick_transfer_permission_required);
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _permissionGranted = true;
      _iClickedConnect = true;
      _connectingPeer = PeerDevice(
        address: pair.deviceAddress,
        name: pair.name,
        status: 0,
      );
      _error = null;
      _pairDiag = null;
      _busy = true;
    });
    var targetFound = false;
    var peersBrief = 'none';
    try {
      await _svc.disconnect();
      await Future.delayed(const Duration(milliseconds: 300));

      // 和「附近设备」链路一致：先发现（让本机可被对端看到），再 connect。
      // 生成端已改为不预建组、同样处于 discovery，双方能互相发现；connect
      // 由系统协商 GO，双方收到 connected 广播后各自建 socket 握手。
      await _svc.startDiscovery();

      // 关键：原生 connect 要求目标已在本机 peers 列表里。真机诊断
      // `targetFound=false / reason=0` 说明二维码里的 P2P 地址与系统实际
      // 发现的地址对不上（Android 的 P2P MAC 可能随机化 / 与 WiFi MAC 不同）。
      // 改为三级匹配：地址 → 设备名 → 附近仅一台时直连，全部用真实 peer 地址。
      final target = pair.deviceAddress.toLowerCase();
      final wantedName = pair.name.toLowerCase();
      PeerDevice? matchedPeer;
      for (var i = 0; i < 50; i++) {
        if (!mounted) return;
        // Android 的 discoverPeers 扫描一段时间会自动停；每 10 轮重新触发
        // 一次，确保对端始终可被发现（最多约 20 秒）。
        if (i > 0 && i % 10 == 0) {
          await _svc.startDiscovery();
        }
        final peers = await _svc.getPeers();
        // ① 地址精确匹配
        try {
          matchedPeer = peers.firstWhere(
            (p) => p.address.toLowerCase() == target,
          );
          break;
        } catch (_) {}
        // ② 设备名匹配（二维码里的名字与 peers 里的名字一致）
        try {
          matchedPeer = peers.firstWhere(
            (p) => p.name.toLowerCase() == wantedName ||
                p.name.toLowerCase().contains(wantedName) ||
                wantedName.contains(p.name.toLowerCase()),
          );
          break;
        } catch (_) {}
        // ③ 附近恰好只有一台设备：配对场景下基本就是对方
        if (peers.length == 1) {
          matchedPeer = peers.first;
          break;
        }
        await Future.delayed(const Duration(milliseconds: 400));
      }
      targetFound = matchedPeer != null;
      peersBrief = (await _svc.getPeers())
          .map((p) => '${p.name}|${p.address}')
          .join(', ');
      debugPrint('[ZenFile][QuickPair] targetFound=$targetFound qr=${pair.deviceAddress}/${pair.name} peers=$peersBrief');
      if (matchedPeer != null && mounted) {
        // 诊断：把二维码地址与真实匹配地址都显示出来，便于核对。
        _pairDiag = 'qr=${pair.deviceAddress}/${pair.name}\n'
            'matched=${matchedPeer.address}/${matchedPeer.name}\n'
            'peers=$peersBrief';
        setState(() => _connectingPeer = matchedPeer);
      }
      await _svc.connect(matchedPeer?.address ?? pair.deviceAddress);
    } catch (e) {
      // 打出原始异常（含原生 CONNECT_FAILED 的 reason=N），否则会被
      // _formatConnectError 转成友好文案而丢失，无法定位连接失败原因。
      debugPrint('[ZenFile][QuickPair] connect exception=$e');
      if (mounted) {
        setState(() {
          _error = _formatConnectError(e, context);
          // 云电脑无法 adb，把诊断写进 UI 错误面板供截图反馈。
          _pairDiag = 'targetFound=$targetFound\n'
              'qr=${pair.deviceAddress}/${pair.name}\n'
              'peers=$peersBrief\n'
              'original=$e';
          _busy = false;
          _iClickedConnect = false;
          _connectingPeer = null;
        });
      }
    }
  }

  /// 生成配对码：本机建组成为 GO，二维码携带 P2P 地址与 GO IP。
  /// 对端扫码后会自动连入，本机视为已点连接，直接进入等待握手。
  Future<void> _showPairQr() async {
    if (_busy || _conn.connected) return;
    if (!await _svc.isWifiEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).quick_transfer_wifi_required)),
        );
      }
      return;
    }
    if (!await _svc.ensurePermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).quick_transfer_permission_required),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await _svc.disconnect();
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        setState(() {
          _permissionGranted = true;
          _iClickedConnect = true;
        });
      }
      // 关键：生成端不预先 createGroup。已成组的 GO 通常不会再出现在
      // 对端的 peers 扫描结果里，扫码端就发现不了目标、connect 必然失败。
      // 改为像「附近设备」那样持续 discoverPeers 让本机可被发现，由系统
      // 在 connect 时协商 GO——这条链路已在「附近设备」里真机验证可用。
      final ok = await _svc.startDiscovery();
      if (!ok) throw Exception('startDiscovery failed');
      // 二维码只需要本机的 P2P 设备地址（MAC），GO IP 由连接建立后系统
      // 广播的 groupOwnerAddress 提供，无需在这里建组获取。
      final address = await _svc.awaitP2pDeviceAddress();
      if (address == null || address.isEmpty) {
        throw Exception('p2p device address unavailable');
      }
      final name = _deviceName ?? await _svc.getDeviceName() ?? 'ZenFile';
      // 6 位 PIN 与二维码同步生成：输码端经 UDP 按码发现拿到本机 P2P 地址，
      // 再走原生 P2P connect（与扫码同一条链路）。
      await QuickLanService.instance.startDiscovery();
      _generateP2pPairCode(address, name);
      if (!mounted) return;
      // 本机视为已点连接：对方扫码 connect 进来后，双方收到 connected
      // 广播即各自建 socket + 双向握手（谁做 GO 由系统协商，两侧都支持）。
      setState(() {
        _permissionGranted = true;
        _iClickedConnect = true;
        _busy = false;
        _error = null;
      });
      _p2pPairCodeTimer?.cancel();
      _p2pPairCodeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (DateTime.now().millisecondsSinceEpoch >= _p2pPairExpiresAt) {
          _generateP2pPairCode(address, name); // 5 分钟超时自动刷新 PIN
        } else {
          setState(() {}); // 刷新倒计时显示
        }
      });
      if (!mounted) return;
      _pairQrDialogVisible = true;
      showDialog(
        context: context,
        builder: (ctx) => QuickPairQrDialog(
          code: () => _p2pPairCode,
          uri: () => _p2pPairUri,
          expiresAt: () => _p2pPairExpiresAt,
        ),
      ).whenComplete(() {
        // 无论用户手动关闭还是连接成功后自动关闭，都要清掉标记与 PIN 注册。
        _pairQrDialogVisible = false;
        _p2pPairCodeTimer?.cancel();
        _p2pPairCodeTimer = null;
        final pin = _activePairPin;
        if (pin != null) QuickLanService.instance.removePairCode(pin);
        _activePairPin = null;
        _p2pPairCode = '';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _iClickedConnect = false;
          _error = e.toString();
        });
      }
    }
  }

  /// 生成 6 位 P2P 配对码（5 分钟有效）：注册到 UDP 发现服务并构造含 PIN 的
  /// zenfile://quick-transfer 二维码，扫码与输码备份使用同一个 PIN。
  void _generateP2pPairCode(String address, String name) {
    final old = _activePairPin;
    if (old != null) QuickLanService.instance.removePairCode(old);
    _p2pPairCode = (100000 + Random().nextInt(900000)).toString();
    _p2pPairExpiresAt = DateTime.now()
        .add(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    _activePairPin = _p2pPairCode;
    QuickLanService.instance.addPairCode(_p2pPairCode);
    QuickLanService.p2pAddress = address;
    _p2pPairUri = QuickTransferPair(
      name: name,
      deviceAddress: address,
      groupOwnerAddress: '',
      createdAt: DateTime.now().millisecondsSinceEpoch,
      nonce: DateTime.now().microsecondsSinceEpoch.toString(),
      code: _p2pPairCode,
    ).toUriString();
  }

  /// 输入对方 6 位配对码：经 UDP 按码发现拿到其 P2P 设备地址，再复用扫码
  /// 配对链路（_handlePairPayload）触发原生 P2P connect。
  Future<void> _submitPairCode() async {
    final code = _pairCodeInputController.text.trim();
    if (code.length != 6 || _busy || _conn.connected || _pairCodeMatching) return;
    setState(() => _pairCodeMatching = true);
    final peer = await QuickLanService.instance.discoverByCode(
      code,
      timeout: const Duration(seconds: 10),
    );
    if (!mounted) return;
    setState(() => _pairCodeMatching = false);
    if (peer == null ||
        peer.p2pAddress == null ||
        peer.p2pAddress!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).qt_pair_code_not_found)),
      );
      return;
    }
    final pair = QuickTransferPair(
      name: peer.name,
      deviceAddress: peer.p2pAddress!,
      groupOwnerAddress: '',
      createdAt: DateTime.now().millisecondsSinceEpoch,
      nonce: code,
      code: code,
    );
    setState(() => _pairPayload = pair.toUriString());
    await _handlePairPayload();
  }

  Future<void> _scanPairQr() async {
    if (_busy || _conn.connected) return;
    // 扫一扫把配对码回传给当前快传实例，避免栈里叠加多个快传页面。
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(returnPairPayload: true),
      ),
    );
    if (code == null || !mounted) return;
    setState(() => _pairPayload = code);
    await _handlePairPayload();
  }

  Future<void> _checkPermission() async {
    final ok = await _svc.ensurePermission();
    if (mounted) setState(() => _permissionGranted = ok);
  }

  Future<void> _openSettings() async {
    await _svc.openSettings();
    // 从设置返回后再检查一次
    await _checkPermission();
  }

  Future<void> _startDiscovery() async {
    if (!_permissionGranted) {
      await _checkPermission();
      if (!_permissionGranted) return;
    }
    setState(() => _scanning = true);
    _setScanningAnimation(true);
    final ok = await _svc.startDiscovery();
    if (!ok && mounted) {
      setState(() => _scanning = false);
      _setScanningAnimation(false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).quick_transfer_permission_required)),
      );
      return;
    }
    // discoverPeers 成功后系统会持续扫描一段时间，保持雷达动画约 12 秒，
    // 期间发现的设备会实时显示在列表中。
    await Future.delayed(const Duration(seconds: 12));
    if (mounted) {
      setState(() => _scanning = false);
      _setScanningAnimation(false);
    }
  }

  Future<void> _pickFiles() async {
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: '/storage/emulated/0',
      pickDirectory: false,
    );
    if (picked != null && picked.isNotEmpty) {
      setState(() => _selectedPaths = picked);
      // 已配对成功后再选文件：自动开始发送，无需再点发送按钮。
      if (_conn.connected && _socketReady && !_transferring && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_startSend());
        });
      }
    }
  }

  Future<void> _pickReceiveDir() async {
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: '/storage/emulated/0',
      pickDirectory: true,
    );
    if (picked != null && picked.isNotEmpty) {
      final dir = picked.first;
      setState(() => _receiveDir = dir);
      await PreferencesService.saveQuickTransferReceivePath(dir);
    }
  }

  /// 用户点击「连接」按钮：标记本机已点连接并根据 P2P 是否已连分两路径。
  ///  - P2P 未连（本机是先点的一方）：执行原生 connect 拉入组，后续由
  ///    connectionStream 监听到 connected 后建 socket + 握手；
  ///  - P2P 已连（说明对方早已在原生层拉入我组，只是我 UI 上刚点）：
  ///    跳过原生 connect，直接建 socket + 双向握手进入下一步。
  Future<void> _connectPeer(PeerDevice peer) async {
    // 防止重复点击
    if (_busy || _transferStarted || _transferring) return;
    setState(() {
      _iClickedConnect = true;
      _busy = true;
      _connectingPeer = peer;
      _error = null;
      _transferStarted = false;
    });

    // 情况 A：P2P 组已经建好（对方先点了连接，我在原生层已被拉入组），
    // 这里直接走 socket 建立 + 双向握手流程，不用再调原生 connect。
    if (_conn.connected && _goIp != null && !_transferStarted) {
      _transferStarted = true;
      // 对端先点了连接、socket 已暂存：直接握手，无需再走 GO/GO IP。
      final pending = _pendingSocket;
      if (pending != null) {
        _pendingSocket = null;
        await _setupSession(pending);
      } else {
        await _onP2pConnected();
      }
      return;
    }

    // 情况 B：P2P 未连，我作为先点的一方发起原生 connect。
    // 设备只来自当前「附近设备」扫描结果；旧版保存设备名后再按名字重连
    // 仍需重新扫描、偶尔还会连不上，现在统一走当前扫描到的设备。
    _setScanningAnimation(true);
    try {
      // 先清理可能存在的旧组，确保全新建组，避免"已连接"导致 connect 失败
      try {
        await _svc.disconnect();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));
      await _svc.connect(peer.address);
      // 连接成功由 connectionStream 驱动，这里无需再等待
    } catch (e) {
      _setScanningAnimation(false);
      if (mounted) {
        final message = _formatConnectError(e, context);
        setState(() {
          _error = message;
          _busy = false;
          _connectingPeer = null;
          _iClickedConnect = false;
        });
      }
    }
  }

  /// 把原生 P2P 连接异常转换为用户友好的本地化提示，避免直接展示
  /// PlatformException(CONNECT_FAILED, reason=0, null, null) 等底层信息。
  String _formatConnectError(Object e, BuildContext context) {
    if (e is PlatformException) {
      final code = e.code;
      if (code == 'CONNECT_FAILED' || code == 'P2P_CONNECT_FAILED' || code == 'connect_failed') {
        return L10n.of(context).quick_transfer_peer_unreachable;
      }
    }
    return e.toString();
  }

  /// 连接建立后（双方都会触发）：建 TCP socket + 执行双向 peer_ready 握手。
  /// 握手过程中显示「等待对方点击连接…」等待页（可取消）。
  /// 握手成功（双方都点过连接），再按模式分配：
  /// - 接收模式：进入接收等待（等 manifest 弹窗）
  /// - 发送模式：停留在主界面，等用户点「发送」
  Future<void> _onP2pConnected() async {
    final goIp = _goIp;
    if (goIp == null) {
      if (mounted) setState(() => _error = L10n.of(context).quick_transfer_create_group_failed);
      return;
    }
    final isGO = _conn.isGroupOwner;
    if (isGO) {
      // GO 端不再自建 ServerSocket：外壳的常驻 8989 监听会接受 client
      // 连入并经 socketChannel 路由到 _onIncomingSocket → _setupSession
      //（本机已点连接时直接握手）。这里保持等待页直到握手完成。
      if (mounted) {
        setState(() {
          _waitingPeerClick = true;
          _busy = false;
        });
      }
      return;
    }
    try {
      // 显示等待页：等待对方点击连接
      if (mounted) {
        setState(() {
          _waitingPeerClick = true;
          _busy = false;
        });
      }
      final socket = await _connectWithRetry(goIp);
      await _setupSession(socket);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _waitingPeerClick = false;
          _busy = false;
        });
      }
    }
  }

  /// socket 就绪后的公共流程：双向 peer_ready 握手 → 对称传输会话 →
  /// 持久接收循环 →（分享场景）自动发送。P2P 入站/出站共用。
  Future<void> _setupSession(Socket socket) async {
    try {
      // 发送权协商：协议同一时刻只允许单向传输，双方都预选文件时不能双向
      // 同时自动发，否则 manifest / 文件流交叉导致双方卡死。两端各带一个
      // 决胜值随 peer_ready 交换：只有一端有文件则该端发；两端都有文件时
      // 仅决胜值较大的一端自动发，另一端等待接收（完成后可手动再发）。
      final autoSendTie =
          '${_deviceName ?? ''}#${DateTime.now().microsecondsSinceEpoch}';
      bool peerHasFiles = false;
      String peerTie = '';
      // 双向 peer_ready 握手：确认双方在线 + 协商发送权
      final reader = await _svc.doPeerReadyHandshake(
        socket: socket,
        shouldCancel: () async => !mounted,
        readyInfo: {'hasFiles': _selectedPaths.isNotEmpty, 'tie': autoSendTie},
        onPeerReady: (info) {
          peerHasFiles = info['hasFiles'] == true;
          peerTie = info['tie']?.toString() ?? '';
        },
      );
      if (!mounted) {
        reader.close();
        socket.destroy();
        return;
      }

      // 建立对称传输会话：双方都能随时发送、随时接收
      _session = TransferSession(
        socket: socket,
        reader: reader,
        service: _svc,
        saveDir: _receiveDir,
        shouldCancel: () async => !mounted,
        onIncomingManifest: (manifest) async {
          if (mounted) {
            setState(() {
              // 对称会话支持一次连接内多次互发：每轮新传输开始都必须清掉
              // 上一轮的完成态与进度，否则会「一边显示传输完成一边跳进度」
              // ——接收端上一轮 done 后 _done=true，新一轮 manifest 到来若不
              // 重置，标题一直是完成态，而 onReceiveProgress 又刷新进度环。
              _isSender = false;
              _transferring = true;
              _waitingManifest = false;
              _error = null;
              _done = false;
              _sent = 0;
              _total = 0;
              _currentFile = '';
              _currentFileBytes = 0;
              _currentFileTotal = 0;
            });
          }
          // 「自动接收」为全局开关：读持久化值而非页面缓存，任一页切换
          // 立即对两页生效。
          if (PreferencesService.getQuickTransferAutoSave()) return true;
          return _askAccept(manifest);
        },
        onReceiveProgress: (r, t, cur, curBytes, curTotal) {
          if (mounted) {
            setState(() {
              _isSender = false;
              _sent = r;
              _total = t;
              _currentFile = cur;
              _currentFileBytes = curBytes;
              _currentFileTotal = curTotal;
            });
          }
        },
        onFileSaved: (_) {},
        onReceiveFinished: (success) async {
          if (!mounted) return;
          setState(() {
            _transferring = false;
            _done = success;
            _sent = 0;
            _total = 0;
            _currentFile = '';
            _currentFileBytes = 0;
            _currentFileTotal = 0;
          });
          if (success) {
            final open = await _askOpenLocation();
            if (open == true && mounted) {
              // 复用 HomeScreen 的 pendingBrowseNavigation 机制，跳转浏览页打开接收目录。
              // 用 popUntil(isFirst) 一次性弹回首页（HomeScreen），确保无论快传从抽屉
              // 还是从「分类页→工具箱」进入，弹回后首页即为可见顶层并消费 pending 导航；
              // 若仅 pop() 一层，从工具箱进入时会残留 ToolboxScreen 遮挡已加载的目录。
              final fileManager = context.read<FileManagerProvider>();
              fileManager.setPendingBrowseNavigation(_receiveDir, []);
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          }
        },
        onError: (e) {
          if (mounted) setState(() => _error = e.toString());
        },
        // 对端断开（关掉快传/点断开/退页面/断网）时，接收循环读到 EOF
        // 结束并回调这里，及时复位「已连接」状态，避免本端一直显示已连接。
        onDisconnected: _onPeerDisconnected,
      );

      setState(() {
        _socketReady = true;
        _waitingPeerClick = false;
        _busy = false;
      });
      // 连接成功后兜底关闭「生成配对码」弹窗（若 connected 广播时未关闭）。
      if (_pairQrDialogVisible && mounted) {
        _pairQrDialogVisible = false;
        Navigator.of(context, rootNavigator: true).pop();
      }

      // 启动持久接收循环（不阻塞 UI）；连接断开由循环自然结束，会话保持
      // 直到本端断开/重置，从而支持一次连接内多次互发。
      unawaited(_session!.run());

      // 已选文件后再配对成功（含「分享 → 快传二维码」预置文件）：连接就绪后
      // 自动发送一次；两端都选了文件时仅决胜值较大的一端发送，避免双向冲突。
      // 接收端仍会弹确认框（由 onIncomingManifest 驱动）。
      final iWinSendRight = !peerHasFiles || autoSendTie.compareTo(peerTie) > 0;
      if (_selectedPaths.isNotEmpty &&
          iWinSendRight &&
          !_autoSendTriggered &&
          !_transferring &&
          mounted) {
        _autoSendTriggered = true;
        // 等本帧 build 完成再发，确保等待页已切走、会话状态已稳定。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_startSend());
        });
      }
    } on SocketException catch (e) {
      if (mounted) {
        setState(() {
          _error = '${L10n.of(context).quick_transfer_create_group_failed} ($e)';
          _waitingPeerClick = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _waitingPeerClick = false;
        });
      }
    }
  }

  /// 发送方手动触发：通过对称会话在同一连接上推送清单 + 文件流。
  /// 连接保持不断开，支持一次连接内多次互发。
  Future<void> _startSend() async {
    final session = _session;
    if (session == null || _selectedPaths.isEmpty || _transferring) return;
    if (mounted) {
      setState(() {
        _isSender = true;
        _transferring = true;
        _busy = false;
        _error = null;
        _done = false;
        // 与接收侧对称：新一轮发送前清零进度，避免沿用上一轮的残留值
        _sent = 0;
        _total = 0;
        _currentFile = '';
        _currentFileBytes = 0;
        _currentFileTotal = 0;
      });
    }
    try {
      final files = await _svc.collectFiles(_selectedPaths);
      if (files.isEmpty) {
        if (mounted) setState(() => _transferring = false);
        return;
      }
      if (mounted) {
        setState(() {
          _total = files.fold(0, (s, f) => s + f.size);
          _sent = 0;
        });
      }
      await session.sendFiles(
        files: files,
        onProgress: (s, t, cur, curBytes, curTotal) {
          if (mounted) {
            setState(() {
              _sent = s;
              _total = t;
              _currentFile = cur;
              _currentFileBytes = curBytes;
              _currentFileTotal = curTotal;
              _isSender = true;
            });
          }
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).quick_transfer_complete)),
        );
        setState(() {
          _transferring = false;
          _done = true;
        });
      }
    } on SocketException catch (e) {
      if (mounted) {
        setState(() => _error = '${L10n.of(context).quick_transfer_create_group_failed} ($e)');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _transferring = false);
    }
  }

  /// 非 GO 端作为 client 连接 GO，带重试以应对 GO 尚未完成 bind 的时序窗口。
  Future<Socket> _connectWithRetry(String goIp) async {
    Socket? socket;
    for (int i = 0; i < 25; i++) {
      try {
        socket = await Socket.connect(
          goIp,
          QuickTransferService.transferPort,
          timeout: const Duration(seconds: 2),
        );
        break;
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 200));
        if (!mounted) rethrow;
      }
    }
    if (socket == null) throw Exception(L10n.of(context).quick_transfer_create_group_failed);
    return socket;
  }

  /// 清理 TCP 连接与会话资源（不动 P2P 组，由调用方决定是否 disconnect）
  void _teardownConnection() {
    _session?.dispose();
    _session = null;
    _pendingSocket?.destroy();
    _pendingSocket = null;
    _socketReady = false;
    _transferStarted = false;
    _waitingPeerClick = false;
    _autoSendTriggered = false;
  }

  /// 对端主动断开时复位连接态并提示，避免 UI 停留在「已连接」。
  void _onPeerDisconnected() {
    if (!mounted) return;
    final msg = L10n.of(context).msg8439c155;
    _reset();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  void _reset() {
    try {
      _svc.disconnect();
    } catch (_) {}
    _teardownConnection();
    setState(() {
      _conn = P2pConnectionState.disconnected;
      _transferring = false;
      _done = false;
      _error = null;
      _isSender = false;
      _waitingManifest = false;
      _waitingPeerClick = false;
      _iClickedConnect = false;
      _sent = 0;
      _total = 0;
      _currentFile = '';
      _currentFileBytes = 0;
      _currentFileTotal = 0;
      _selectedPaths = [];
      _connectingPeer = null;
      _goIp = null;
    });
  }

  Future<bool> _askAccept(Manifest manifest) async {
    final sizeStr = _formatSize(manifest.totalBytes);
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        title: Text(L10n.of(ctx).quick_transfer_incoming(_connectingPeer?.name ?? '')),
        content: Text(L10n.of(ctx).quick_transfer_incoming_files(
            manifest.totalCount.toString(), sizeStr)),
        actions: [
          // 拒绝靠左、接收靠右，两端分布拉开间距，降低误触概率。
          SizedBox(
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(L10n.of(ctx).quick_transfer_reject),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(L10n.of(ctx).quick_transfer_accept),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<bool> _askOpenLocation() async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
        title: Text(L10n.of(ctx).quick_transfer_receive_complete),
        content: Text(L10n.of(ctx).quick_transfer_files_saved_to(_receiveDir)),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(L10n.of(ctx).quick_transfer_back),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(L10n.of(ctx).quick_transfer_open_location),
              ),
            ],
          ),
        ],
      ),
    );
    return res == true;
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const CircledBackButton(),
        bottom: QuickTransferModeToggle(
          mode: widget.mode,
          onChanged: widget.onModeChanged,
        ),
        title: Text(L10n.of(context).quick_transfer),
        actions: [
          // 传输进行中不可断开；等待对方点击 / 接收等待（未收到清单）阶段允许断开
          if (_conn.connected &&
              (!_transferring || _waitingManifest || _waitingPeerClick))
            TextButton.icon(
              onPressed: () async {
                await _svc.disconnect();
                if (mounted) _reset();
              },
              icon: const Icon(Broken.close_circle),
              label: Text(L10n.of(context).quick_transfer_disconnect),
            ),
        ],
      ),
      body: _error != null
          ? _buildErrorPanel(context)
          : _waitingPeerClick
              ? _buildWaitingPeerClick(context)
              : _transferring
                  ? _buildProgress(context)
                  : _buildMain(context),
    );
  }

  Widget _buildPermissionPanel(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Broken.shield_tick, size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(L10n.of(context).quick_transfer_permission_required, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              L10n.of(context).quick_transfer_permission_why,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _checkPermission,
              icon: const Icon(Broken.tick_circle),
              label: Text(L10n.of(context).quick_transfer_permission_grant),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _openSettings,
              icon: const Icon(Broken.setting),
              label: Text(L10n.of(context).quick_transfer_open_settings),
            ),
          ],
        ),
      ),
    );
  }

  /// 等待对方也点击「连接」的 UI 页面（双方握手前的中间态）
  Widget _buildWaitingPeerClick(BuildContext context) {
    final theme = Theme.of(context);
    final peerName = _connectingPeer?.name ?? '';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.primaryContainer.withAlpha(100),
              ),
              child: const Center(
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              peerName.isEmpty
                  ? L10n.of(context).quick_transfer_waiting_peer
                  : L10n.of(context).quick_transfer_waiting_for_x(peerName),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              L10n.of(context).quick_transfer_ask_peer_connect,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _reset,
              icon: const Icon(Broken.close_circle),
              label: Text(L10n.of(context).quick_transfer_cancel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorPanel(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Broken.info_circle, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text(_error ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            // 云电脑无法 adb：配对失败时把诊断直接显示在界面上，用户截图即可反馈。
            if (_pairDiag != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  _pairDiag!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                if (_error == L10n.of(context).quick_transfer_permission_required ||
                    _error == L10n.of(context).quick_transfer_create_group_failed) {
                  _checkPermission();
                } else {
                  setState(() {
                    _error = null;
                    _pairDiag = null;
                  });
                }
              },
              icon: const Icon(Broken.refresh),
              label: Text(_error == L10n.of(context).quick_transfer_peer_unreachable
                  ? L10n.of(context).ui_close
                  : L10n.of(context).quick_transfer_retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMain(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      children: [
        // 1. 本机设备卡片
        _sectionCard(
          colorScheme,
          Row(
            children: [
              _iconBadge(context, Broken.profile_2user),
              const SizedBox(width: 12),
              Expanded(
                child: _deviceNameColumn(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // 2. 附近设备发现区卡片（位于发送区上方，方便先发现对端再发送）
        _sectionCard(
          colorScheme,
          _buildDiscoveryArea(context),
        ),
        const SizedBox(height: 8),
        // 3. 发送区卡片（不再显示「发送」标题与图标）
        _sectionCard(colorScheme, _buildSendBox(context)),
        const SizedBox(height: 8),
        // 4. 接收区卡片（不再显示「接收」标题与图标）
        _sectionCard(colorScheme, _buildReceiveBox(context)),
      ],
    );
  }

  /// 分区卡片容器：统一圆角与浅色底，是快传主页面的基本视觉单元。
  Widget _sectionCard(ColorScheme colorScheme, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  /// 圆形图标徽章：浅主色底 + 主色图标，用于设备/分区行首。
  Widget _iconBadge(BuildContext context, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.primaryContainer.withAlpha(140),
      ),
      child: Icon(icon, size: 20, color: colorScheme.primary),
    );
  }

  /// 本机设备名（卡片内两行：标签 + 设备名）。
  Widget _deviceNameColumn(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          L10n.of(context).quick_transfer_device_name,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _deviceName ?? '-',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  /// 发送栏：点按选文件/夹；已连接且已选文件时，右侧文件夹图标变为发送按钮，
  /// 不再在下方额外弹出连接状态卡或全宽「发送」按钮。
  Widget _buildSendBox(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasSelection = _selectedPaths.isNotEmpty;
    final canSend = _conn.connected && _socketReady && !_transferring && hasSelection;
    // 圆角矩形框：标题/已选项占满左侧，文件夹图标（或发送按钮）靠右。
    // 不设固定高度，路径文字自动换行，避免低 DPI 设备上路径被省略号截断。
    return InkWell(
      onTap: _busy ? null : _pickFiles,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: colorScheme.surfaceContainerHighest.withAlpha(110),
          border: Border.all(
            color: colorScheme.outlineVariant.withAlpha(80),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: hasSelection
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          L10n.of(context).quick_transfer_selected_count(_selectedPaths.length),
                          style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _selectedPaths.join(' · '),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    )
                  : Text(
                      L10n.of(context).quick_transfer_select_files,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                    ),
            ),
            const SizedBox(width: 8),
            // 子 IconButton 命中时优先消费点击，不会触发外层选文件。
            if (canSend)
              IconButton.filled(
                onPressed: _startSend,
                tooltip: L10n.of(context).quick_transfer_send_button,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                icon: const Icon(Broken.export, size: 20),
              )
            else
              Icon(Broken.folder, size: 20, color: colorScheme.primary),
          ],
        ),
      ),
    );
  }

  /// 接收区：默认接收路径浏览框（点按可改路径，持久化）。
  /// 圆角矩形、不设固定高度，长路径自动换行显示，避免低 DPI 设备上被截断。
  Widget _buildReceiveBox(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _busy ? null : _pickReceiveDir,
          borderRadius: BorderRadius.circular(12),
          child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: colorScheme.surfaceContainerHighest.withAlpha(110),
          border: Border.all(
            color: colorScheme.outlineVariant.withAlpha(80),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    L10n.of(context).quick_transfer_receive_path,
                    style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _receiveDir,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Broken.folder, size: 20, color: colorScheme.primary),
          ],
        ),
      ),
    ),
    // 「自动接收」开关（全局，持久化）：开启后收到文件清单直接自动
    // 接受落盘，无需手动点「接收」。
    const SizedBox(height: 4),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      activeThumbColor: colorScheme.primary,
      value: _autoSave,
      onChanged: (v) async {
        setState(() => _autoSave = v);
        await PreferencesService.saveQuickTransferAutoSave(v);
      },
      title: Text(
        L10n.of(context).qt_auto_save,
        style: theme.textTheme.bodyMedium
            ?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        L10n.of(context).qt_auto_save_desc,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    ),
    ],
  );
}

  Widget _buildDiscoveryArea(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 生成配对码 / 扫描配对码在上，「附近设备」按钮在下。
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_busy || _conn.connected) ? null : _showPairQr,
                icon: const Icon(Icons.qr_code, size: 18),
                label: Text(L10n.of(context).quick_transfer_pair_show),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_busy || _conn.connected) ? null : _scanPairQr,
                icon: const Icon(Broken.scan, size: 18),
                label: Text(L10n.of(context).quick_transfer_pair_scan),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // 输入对方 6 位配对码 → UDP 按码发现 P2P 地址 → 原生 P2P 直连
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: _pairCodeInputController,
                maxLength: 6,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  isDense: true,
                  // 与右侧胶囊按钮等高，中心对齐后文字与下划线水平齐平
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 10,
                  ),
                  hintText: L10n.of(context).qt_pair_code_input_hint,
                  counterText: '',
                ),
                onSubmitted: (_) => _submitPairCode(),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: (_busy || _conn.connected || _pairCodeMatching)
                  ? null
                  : _submitPairCode,
              icon: _pairCodeMatching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Broken.link, size: 18),
              label: Text(L10n.of(context).qt_pair_code_connect),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildDiscoveryRow(context),
        const SizedBox(height: 8),
        if (_scanning) ...[
          _RadarScanner(
            radarController: _radarController,
            sweepController: _sweepController,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              L10n.of(context).quick_transfer_scanning,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (!_scanning)
          Text(
            L10n.of(context).quick_transfer_tap_to_connect,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (!_scanning) const SizedBox(height: 8),
        _buildPeerList(context),
      ],
    );
  }

  Widget _buildDiscoveryRow(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.tonalIcon(
        onPressed: _scanning ? null : _startDiscovery,
        icon: _scanning
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Broken.discover),
        label: Text(L10n.of(context).quick_transfer_nearby_devices),
      ),
    );
  }

  Widget _buildPeerList(BuildContext context) {
    // 只展示当前「附近设备」扫描到的设备；旧版持久化的已记住设备已移除。
    final livePeers = _peers;
    if (livePeers.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < livePeers.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _deviceRowCard(
            context,
            peer: livePeers[i],
            onTap: (_scanning || _conn.connected)
                ? null
                : () => _connectPeer(livePeers[i]),
          ),
        ],
      ],
    );
  }

  /// 设备行卡片：圆角浅底行，左端图标徽章 + 名称/地址，右端连接按钮
  /// 固定贴右边缘。左侧整片可点发起连接。
  Widget _deviceRowCard(
    BuildContext context, {
    required PeerDevice peer,
    required VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 左侧：图标徽章 + 名称 + 地址，整片可点发起连接
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                child: Row(
                  children: [
                    _iconBadge(context, Broken.profile_circle),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            peer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            peer.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 右侧：连接按钮，固定贴右边缘
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _buildConnectButton(context, peer),
          ),
        ],
      ),
    );
  }

  /// 设备行右侧的连接按钮：未连接显示"连接"，连接中显示进度圈，
  /// 连接成功后显示"已连接"。发送/接收两种模式均显示此按钮。
  Widget _buildConnectButton(BuildContext context, PeerDevice p) {
    final isThisConnecting = _connectingPeer?.address == p.address && _busy;
    final isConnected = _conn.connected && _connectingPeer?.address == p.address;
    if (isThisConnecting) {
      return const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (isConnected) {
      return FilledButton.tonal(
        onPressed: null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Broken.tick_circle, size: 16),
            const SizedBox(width: 4),
            Text(L10n.of(context).quick_transfer_connected_btn),
          ],
        ),
      );
    }
    return FilledButton.tonal(
      onPressed: _busy ? null : () => _connectPeer(p),
      child: Text(L10n.of(context).quick_transfer_connect_btn),
    );
  }

  Widget _buildProgress(BuildContext context) {
    final ratio = _total > 0 ? _sent / _total : 0.0;
    // 内圈=当前文件进度，外圈=整体进度（与复制/剪切一致）：
    // 当前文件进度不再复用整体 ratio，而是用传输会话回调带出的
    // 「当前文件已传字节 / 当前文件总字节」独立计算，切到下一个文件时
    // 自然归零重新推进。
    final fileRatio = _currentFileTotal > 0
        ? (_currentFileBytes / _currentFileTotal).clamp(0.0, 1.0)
        : 0.0;
    // 接收方已连接但尚未收到发送方的文件清单：显示「已连接」+ 等待发送
    // 提示（不定进度环）。文案必须与「等待对方点击连接」的等待页明确
    // 区分开，否则用户会误以为握手还没完成。
    final waiting = !_isSender && _waitingManifest && !_done;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 与复制/剪切等进度弹窗统一：复用 ProgressRingShell 双环进度样式。
    // 外圈=整体字节进度（ratio），内圈=当前文件进度（fileRatio），语义与
    // 复制/剪切的「整体 / 当前文件」双环完全一致；等待清单阶段用不定进度环。
    // 快传是独立页面无「后台/取消」按钮，仅保留方向图标、标题、统计与返回。
    return Center(
      child: ProgressRingShell(
        overall: ratio,
        inner: waiting ? null : fileRatio,
        indeterminate: waiting,
        children: [
          // 顶部方向图标：等待清单时绿勾（连接已建立，等的是文件），
          // 传输中按发送/接收方向显示箭头；完成后统一绿勾。
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colorScheme.primaryContainer.withValues(alpha: 0.5),
            ),
            child: Icon(
              waiting || _done
                  ? Broken.tick_circle
                  : (_isSender ? Broken.export : Broken.import),
              size: 30,
              color: (waiting || _done) ? Colors.green : colorScheme.primary,
            ),
          ),
          const SizedBox(height: 10),

          // 标题（与复制/剪切弹窗同字号字重）
          Text(
            _done
                ? L10n.of(context).quick_transfer_complete
                : waiting
                    ? L10n.of(context).quick_transfer_connected_waiting_files
                    : (_isSender
                        ? L10n.of(context).quick_transfer_sending
                        : L10n.of(context).quick_transfer_receiving),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // 统计：百分比 + 已传/总量（传输中才显示）
          if (!waiting && !_done) ...[
            Text(
              '${(ratio * 100).toStringAsFixed(0)}%  ·  ${_formatSize(_sent)} / ${_formatSize(_total)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                _currentFile,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],

          // 完成态：返回按钮
          if (_done) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 100,
              height: 36,
              child: FilledButton(
                onPressed: _reset,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  L10n.of(context).quick_transfer_back,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 雷达扫描动画：同心圆扩散 + 旋转扫描扇面 + 中心设备图标。
class _RadarScanner extends StatelessWidget {
  final AnimationController? radarController;
  final AnimationController? sweepController;

  const _RadarScanner({this.radarController, this.sweepController});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 180,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 同心圆扩散
          if (radarController != null)
            ...List.generate(3, (i) {
              return AnimatedBuilder(
                animation: radarController!,
                builder: (context, child) {
                  final t = ((radarController!.value + i / 3) % 1.0);
                  final size = 50.0 + t * 130.0;
                  return Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withAlpha((255 * (1 - t) * 0.55).round()),
                        width: 1.2,
                      ),
                    ),
                  );
                },
              );
            }),
          // 扫描扇面
          if (sweepController != null)
            AnimatedBuilder(
              animation: sweepController!,
              builder: (context, child) {
                return Transform.rotate(
                  angle: sweepController!.value * 2 * pi,
                  child: CustomPaint(
                    size: const Size(160, 160),
                    painter: _RadarSweepPainter(color: color),
                  ),
                );
              },
            ),
          // 中心设备图标
          Container(
            width: 56,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: Icon(
              Broken.mobile,
              size: 28,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarSweepPainter extends CustomPainter {
  final Color color;

  _RadarSweepPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [
          color.withAlpha(0),
          color.withAlpha(0),
          color.withAlpha((255 * 0.45).round()),
          color.withAlpha(0),
        ],
        stops: const [0.0, 0.55, 0.85, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
