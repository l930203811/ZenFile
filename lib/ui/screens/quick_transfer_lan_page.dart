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
import '../screens/internal_file_picker_screen.dart';
import 'quick_transfer_mode.dart';
import '../screens/qr_scanner_screen.dart';
import '../widgets/circled_back_button.dart';
import '../widgets/progress_ring_shell.dart';

/// 快传「局域网」页：局域网（LAN）直传 + 跨网段扫码 / 输码 / 手动 IP，纯 LAN 发现。
///
/// 发现与连接模型：
/// - 进页即常驻：TCP 8989 监听 + UDP 8988 广播发现 + 二维码 + 6 位 PIN；
/// - 同网段设备自动出现在列表，点按即 IP 直连（连接即意图明确，无需
///   「等双方点连接」的握手等待页）；跨网段走扫码（zenfile://quick-lan）
///   或手动 IP:端口；
/// - 连接成功后**不再区分发送方 / 接收方**：双方都可在同一连接上随时主动发送
///   文件，也随时接收对方发来的文件（由 [TransferSession] 统一调度，单一
///   SocketReader 被持久接收循环独占，发送响应经内部 [_pending] 转交）；
/// - WiFi Direct (P2P) 发现与连接已整体移除（原双通道双列表竞态是多个
///   连接状态不一致问题的根源）；无路由场景引导一方开热点，连入方与
///   热点方同网段后本页功能自动可用。
class QuickTransferLanPage extends StatefulWidget {
  const QuickTransferLanPage({
    super.key,
    this.initialSendPaths,
    this.initialLanPair,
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

  /// 扫一扫识别到的「局域网直连码」：进页即按 IP 直连（或退化按码发现）。
  final QuickLanPair? initialLanPair;

  /// 从「分享 → 快传」进入时预置的发送文件（原始路径，不脱敏）。
  /// 连接就绪后自动发送一次，接收端仍走确认弹窗。
  final List<String>? initialSendPaths;

  @override
  State<QuickTransferLanPage> createState() => _QuickTransferLanPageState();
}

class _QuickTransferLanPageState extends State<QuickTransferLanPage> {
  final _svc = QuickTransferService();

  bool _busy = false; // 连接进行中（防重入）
  String? _deviceName;
  PeerDevice? _connectingPeer;

  // 握手成功后建立的对称传输会话：拥有 Socket + SocketReader，
  // 由持久接收循环统一调度收发（详见 quick_transfer_service.dart）。
  TransferSession? _session;

  // 发送方
  List<String> _selectedPaths = [];

  // 接收方路径（可自定义，持久化）
  String _receiveDir = '/storage/emulated/0/ZenFile/Receive';

  // 进度
  bool _transferring = false;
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

  /// 连接就绪后自动发送是否已触发（一次连接只自动发一轮）。
  bool _autoSendTriggered = false;

  // ── 统一发现（UDP 广播 + 二维码/PIN + 手动 IP，纯 LAN） ──
  List<LanPeerDevice> _lanPeers = [];
  List<LanFavorite> _lanFavorites = [];
  StreamSubscription<List<LanPeerDevice>>? _lanPeersSub;
  bool _lanScanning = false;
  String? _lanConnectingHost;

  // 双方都点连接的握手守卫（与 WiFi 直连页语义一致）：
  // - _iClickedConnect：本机 UI 上是否点过「连接」；
  // - _waitingPeerClick：本机已点、握手进行中（等对端也点，显示等待页）；
  // - _pendingSocket：对端先点了连接、socket 已由外壳路由进来暂存，
  //   等本机点「连接」后复用（不再新建出站连接）。
  bool _iClickedConnect = false;
  bool _waitingPeerClick = false;
  Socket? _pendingSocket;
  // 双方同时点「连接」会交叉建立两条 socket（各自出站 + 各自收到对方入站），
  // 若两边都在两条上并发握手，一条先成功后另一条触发「替换会话」会把对端
  // 还活着的连接拆掉 → 握手读 EOF 报「连接已断开」。收敛规则（两端独立
  // 决策结果一致）：保留「IP 较大一方的出站连接」——
  // - _outboundSocket：本机出站握手使用的 socket（被对端接管时需销毁）；
  // - _takeoverSocket：本机 IP 较小且出站还在建连时收到的入站（转交给出站
  //   路径使用，避免双握手）；
  // - _abandonedSockets：被接管的出站 socket（按身份判别）。它上面的握手
  //   失败必须静默（不弹错误面板），等待页由接管路径的握手管理。
  Socket? _outboundSocket;
  Socket? _takeoverSocket;
  // 入站 socket 上已创建的唯一 reader（复用给握手，避免二次 listen）。
  SocketReader? _takeoverReader;
  SocketReader? _pendingReader;
  final Set<Socket> _abandonedSockets = {};

  /// 本机 IPv4（配对二维码用）；null 时二维码退化为仅配对码发现。
  String? _lanSelfIp;

  /// 「自动保存」开关（持久化）：开启后收到文件清单直接自动接受，无需手动点接收。
  bool _autoSave = false;

  /// 6 位数字配对码：显示端 5 分钟有效、超时自动刷新；
  /// 同时作为 UDP 发现的匹配码——输码端广播 discover(code)，显示端匹配
  /// 后单播应答，无需知道 IP 即可按码直连（参考 LocalSend PIN 配对）。
  String _lanPairCode = '';
  String? _activeLanPairPin;
  int _pairCodeExpiresAt = 0;
  Timer? _pairCodeTimer;

  /// 配对二维码内容（zenfile://quick-lan，含本机 IP + 端口 + 配对码）。
  String _lanPairUri = '';

  /// 「生成配对码」弹窗是否打开：连接成功后立即关闭，避免遮挡主界面。
  bool _pairQrDialogVisible = false;

  /// 配对码输入框（统一发现区内联）。
  final TextEditingController _pairCodeInputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // 外壳常驻监听的入站 socket 路由到本页（P2P 未连接期间）。
    widget.socketChannel.handler = _onIncomingSocket;
    _init();
  }

  @override
  void didUpdateWidget(covariant QuickTransferLanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.socketChannel != widget.socketChannel) {
      widget.socketChannel.handler = _onIncomingSocket;
    }
    // 「自动接收」是全局开关：另一页切换后回到本页时同步显示。
    _autoSave = PreferencesService.getQuickTransferAutoSave();
  }

  /// IPv4 点分段数值比较（>0 表示本机较大）；解析失败退字典序。
  /// 两端对同一对 IP 的比较结果一致，用于双 socket 竞态收敛。
  int _compareIps(String local, String remote) {
    final a = local.split('.'), b = remote.split('.');
    if (a.length == 4 && b.length == 4) {
      for (int i = 0; i < 4; i++) {
        final ia = int.tryParse(a[i]) ?? -1;
        final ib = int.tryParse(b[i]) ?? -1;
        if (ia != ib) return ia.compareTo(ib);
      }
      return 0;
    }
    return local.compareTo(remote);
  }

  /// 本机是否应保留自己出站的连接（IP 较大一方保留出站，对端转用入站）。
  bool _keepOutbound(String remoteHost) {
    final local = _lanSelfIp;
    if (local == null || local.isEmpty) return true;
    return _compareIps(local, remoteHost) >= 0;
  }

  /// 入站 socket（外壳常驻监听路由进来，仅纯 LAN 场景）：
  /// - 本机已点连接 → 直接进入握手（对端必然也在等待）；
  /// - 本机还没点 → 暂存 socket，等本机点「连接」后复用（双方确认语义）。
  void _onIncomingSocket(Socket socket) {
    // 意图帧读取是异步的（对端 connectTo 后先发 lan_hello）：不阻塞外壳路由。
    unawaited(_handleIncoming(socket));
  }

  /// 入站 socket 处理：创建**唯一** SocketReader（单订阅流只能 listen 一次），
  /// 先用它读 lan_hello 意图帧，再把同一个 reader 透传给握手：
  /// - `scan`（扫码 / 输码）：对端已表达连接意图，直接握手；
  /// - `tap`（列表连接）：与 WiFi 直连一致，双方都点「连接」才建立。
  Future<void> _handleIncoming(Socket socket) async {
    if (!mounted) {
      socket.destroy();
      return;
    }
    final reader = SocketReader(socket);
    Map<String, dynamic>? hello;
    try {
      hello = await reader.readJson().timeout(
        const Duration(seconds: 5),
        onTimeout: () => null,
      );
    } catch (_) {
      hello = null;
    }
    if (hello == null) {
      // 读不到意图帧（对端异常 / 旧版本）：销毁连接，避免悬挂的 readJson
      // 污染后续握手（单订阅流 reader 已建立，不能再建第二个）。
      socket.destroy();
      reader.close();
      return;
    }
    if (!mounted) {
      socket.destroy();
      reader.close();
      return;
    }
    final intent = hello['intent']?.toString() ?? 'tap';
    final host = socket.remoteAddress.address;
    if (_socketReady) {
      // 已有可用会话：重复入站一律拒绝，替换会话反而会拆活连接。
      socket.destroy();
      reader.close();
      return;
    }
    if (_waitingPeerClick && _iClickedConnect) {
      // 本机出站握手进行中、对端连入（对端也点了连接）→ 双 socket 竞态。
      if (_keepOutbound(host)) {
        socket.destroy();
        reader.close();
      } else {
        // 对端 IP 较大：放弃出站握手（静默），改用入站握手。
        final outbound = _outboundSocket;
        if (outbound != null) {
          _abandonedSockets.add(outbound);
          outbound.destroy();
          _outboundSocket = null;
        }
        unawaited(_startHandshake(socket, reader: reader));
      }
      return;
    }
    if (_iClickedConnect) {
      // 本机已点连接、出站还在建连（未进入握手等待）：按收敛规则，
      // IP 较小时用对端入站替代即将完成的出站，避免双握手。
      if (_keepOutbound(host)) {
        socket.destroy();
        reader.close();
      } else {
        _takeoverSocket?.destroy();
        _takeoverSocket = socket;
        _takeoverReader = reader;
      }
      return;
    }
    if (intent == 'scan') {
      // 扫码 / 输码直连：直接握手。
      if (mounted) {
        setState(() {
          _iClickedConnect = true;
          _connectingPeer = PeerDevice(address: host, name: host, status: 2);
        });
      }
      unawaited(_startHandshake(socket, reader: reader));
      return;
    }
    // tap 意图：暂存 socket 与 reader，等本机点「连接」后复用（双方确认语义）。
    _pendingSocket?.destroy();
    _pendingSocket = socket;
    _pendingReader = reader;
    if (_connectingPeer == null) {
      if (mounted) {
        setState(() {
          _connectingPeer = PeerDevice(address: host, name: host, status: 2);
        });
      }
    }
  }

  /// 入站/出站 socket 就绪后进入握手（显示「等待对方点击连接」等待页）。
  /// 返回握手 Future：出站路径 await 它以保留 altHosts 依次重试语义。
  /// [initialChunks]：意图帧读取后同块捎带的后续协议字节（防合帧丢失）。
  Future<void> _startHandshake(Socket socket, {SocketReader? reader}) {
    if (mounted) {
      setState(() => _waitingPeerClick = true);
    }
    return _setupSession(socket, reader: reader);
  }

  Future<void> _init() async {
    _deviceName = await _svc.getDeviceName();
    // UDP 广播发现的设备名不能再用 localHostname（Android 恒为 localhost），
    // 注入系统设备名（Build.MODEL），两端列表显示一致。
    QuickLanService.displayName = _deviceName;
    _receiveDir = PreferencesService.getQuickTransferReceivePath();
    _autoSave = PreferencesService.getQuickTransferAutoSave();
    _lanFavorites = QuickLanService.getFavorites();
    _lanPeersSub = QuickLanService.instance.peersStream.listen((p) {
      if (!mounted) return;
      setState(() => _lanPeers = p);
    });
    // 分享入口预置的发送文件：仅记录，等会话就绪后自动发送。
    final initial = widget.initialSendPaths;
    if (initial != null && initial.isNotEmpty) {
      if (mounted) setState(() => _selectedPaths = List<String>.from(initial));
    }
    // 统一发现：进页即常驻启动（TCP 8989 监听 + UDP 广播发现 + 配对码）。
    unawaited(_startLan());
    // 通用扫一扫入口识别到的局域网直连码：进页即自动直连。
    final lanPair = widget.initialLanPair;
    if (lanPair != null) {
      if (lanPair.lanHost.isNotEmpty &&
          !lanPair.isExpired &&
          !lanPair.lanHost.startsWith('127.')) {
        unawaited(_connectLanHost(lanPair.lanHost,
            port: lanPair.port,
            intent: 'scan',
            name: lanPair.name.isEmpty ? lanPair.lanHost : lanPair.name));
      } else if (lanPair.code.isNotEmpty) {
        unawaited(_connectByCode(lanPair.code));
      }
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _lanPeersSub?.cancel();
    _pairCodeTimer?.cancel();
    _pairCodeInputController.dispose();
    final pin = _activeLanPairPin;
    if (pin != null) QuickLanService.instance.removePairCode(pin);
    unawaited(QuickLanService.instance.stopDiscovery());
    _pendingSocket?.destroy();
    _session?.dispose();
    super.dispose();
  }

  /// 扫码配对：识别「局域网直连码」并回连（跨网段的主要入口）。
  Future<void> _scanPairQr() async {
    if (_busy || _socketReady) return;
    // 扫一扫把配对码回传给当前快传实例，避免栈里叠加多个快传页面。
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(returnPairPayload: true),
      ),
    );
    if (code == null || !mounted) return;
    // 局域网直连码（zenfile://quick-lan）：拿到 IP 直接 socket 直连；
    // 无 IP（生成端未连 WiFi）时退化按配对码 UDP 广播发现。
    final lan = QuickLanPair.tryParse(code);
    if (lan == null) {
      // 旧版 WiFi 直连配对码（zenfile://quick-transfer）：切到 WiFi 直连页，
      // 由用户在该页重新扫码完成 P2P 配对。
      if (QuickTransferPair.tryParse(code) != null) {
        widget.onModeChanged(QuickTransferMode.p2p);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(L10n.of(context).qt_scan_p2p_hint)),
          );
        }
      }
      return;
    }
    if (lan.lanHost.isNotEmpty &&
        !lan.isExpired &&
        !lan.lanHost.startsWith('127.')) {
      // 扫码端已表达连接意图：必须带 intent='scan'，否则对端按 tap 处理
      // 只暂存 socket 并等待本机点「连接」，双方互等 → 一直停在等待页。
      await _connectLanHost(lan.lanHost,
          port: lan.port,
          name: lan.name.isEmpty ? lan.lanHost : lan.name,
          intent: 'scan');
      return;
    }
    if (lan.code.isNotEmpty) {
      await _connectByCode(lan.code);
    }
  }

  /// 输码 / 扫码共用的「按 6 位配对码连接」：UDP 广播 discover(code) →
  /// 对端匹配应答 → 直连建会话（仅同一网段有效）。
  Future<void> _connectByCode(String code) async {
    if (_busy || _socketReady) return;
    setState(() => _lanScanning = true);
    if (!QuickLanService.instance.isDiscovering) {
      await QuickLanService.instance.startDiscovery();
    }
    final peer = await QuickLanService.instance
        .discoverByCode(code, timeout: const Duration(seconds: 10));
    if (!mounted) return;
    setState(() => _lanScanning = false);
    if (peer == null) {
      setState(() => _error = L10n.of(context).qt_pair_code_not_found);
      return;
    }
    // 同设备可能上报多个接口地址（多网卡场景）：主地址
    // 连不上时依次尝试备用地址，全部失败才报错。
    final name = peer.name.isEmpty ? peer.host : peer.name;
    for (final host in [peer.host, ...peer.altHosts]) {
      if (!mounted) return;
      setState(() {
        _busy = true;
        _error = null;
        _iClickedConnect = true;
        _connectingPeer = PeerDevice(address: host, name: name, status: 2);
        _lanConnectingHost = host;
      });
      try {
        Socket socket;
        SocketReader? reader;
        final pending = _pendingSocket;
        if (pending != null && pending.remoteAddress.address == host) {
          _pendingSocket = null;
          socket = pending;
          reader = _pendingReader;
          _pendingReader = null;
        } else {
          socket = await QuickLanService.instance
              .connectTo(host, port: peer.port, intent: 'scan');
        }
        if (_takeoverSocket != null) {
          socket.destroy();
          socket = _takeoverSocket!;
          _takeoverSocket = null;
          reader = _takeoverReader;
          _takeoverReader = null;
        } else {
          _outboundSocket = socket;
        }
        await _startHandshake(socket, reader: reader);
        return;
      } catch (_) {
        _outboundSocket = null;
        if (mounted) {
          setState(() {
            _busy = false;
            _connectingPeer = null;
            _lanConnectingHost = null;
            _iClickedConnect = false;
          });
        }
      }
    }
    if (mounted) {
      setState(() => _error = L10n.of(context).qt_lan_connect_failed);
    }
  }

  // ── 统一发现：UDP 广播 + 配对码（纯 LAN；8989 监听由外壳常驻） ──

  Future<void> _pickFiles() async {
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: '/storage/emulated/0',
      pickDirectory: false,
    );
    if (picked != null && picked.isNotEmpty) {
      setState(() => _selectedPaths = picked);
      // 已配对成功后再选文件：自动开始发送，无需再点发送按钮。
      if (_socketReady && !_transferring && mounted) {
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

  /// 启动统一发现：6 位配对码（5 分钟自动刷新）+ UDP 广播发现。
  /// 8989 TCP 监听由外壳常驻持有，本页不再自行 bind。
  Future<void> _startLan() async {

    // 6 位配对码：生成 + 5 分钟到期自动刷新；每秒刷新倒计时显示。
    _lanSelfIp = await QuickLanService.localAddress();
    _generateLanPairCode();
    _pairCodeTimer?.cancel();
    _pairCodeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (DateTime.now().millisecondsSinceEpoch >= _pairCodeExpiresAt) {
        // 超时自动刷新配对码（旧码立即失效）
        setState(_generateLanPairCode);
      } else {
        setState(() {}); // 刷新倒计时显示
      }
    });

    // UDP 广播发现（常驻，同网段设备自动出现在列表）。
    // 注意：常驻发现不代表「输码匹配中」，_lanScanning 仅在输码/扫码
    // 匹配期间置位，否则配对按钮会一直转圈且禁用。
    _lanPeersSub?.cancel();
    _lanPeersSub = QuickLanService.instance.peersStream.listen((p) {
      if (!mounted) return;
      setState(() => _lanPeers = p);
    });
    if (!QuickLanService.instance.isDiscovering) {
      unawaited(QuickLanService.instance.startDiscovery());
    }
  }

  void _generateLanPairCode() {
    final old = _activeLanPairPin;
    if (old != null) QuickLanService.instance.removePairCode(old);
    final rnd = Random();
    _lanPairCode = (100000 + rnd.nextInt(900000)).toString();
    _activeLanPairPin = _lanPairCode;
    _pairCodeExpiresAt = DateTime.now()
        .add(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    // 二维码携带本机 IP + 端口 + 配对码（扫码端直接 IP 直连，跨网段也可用）；
    // 本机无 IPv4 时 `h` 为空，扫码端退化为按配对码 UDP 广播发现。
    _lanPairUri = QuickLanPair(
      name: _deviceName ?? 'ZenFile',
      lanHost: _lanSelfIp ?? '',
      port: QuickTransferService.transferPort,
      code: _lanPairCode,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ).toUriString();
    // 用 add/remove 注册，避免冲掉 WiFi 直连页同时持有的 6 位 PIN。
    QuickLanService.instance.addPairCode(_lanPairCode);
  }

  /// 连接局域网对端（发现的设备 / 收藏设备 / 手动 IP / 扫码直连共用入口）。
  /// - [intent] = `tap`：与 WiFi 直连一致，双方都点「连接」才建立会话——
  ///   本机点后进入握手等待页；对端先点过的，其 socket 已由外壳路由进来
  ///   暂存，这里复用暂存 socket 直接握手。
  /// - [intent] = `scan`：扫码 / 输码配对，对端（展示配对码 = 已表达连接
  ///   意图）收到 scan 意图直接握手，无需再点连接。
  Future<void> _connectLanHost(String host,
      {int? port, String? name, String intent = 'tap'}) async {
    if (_busy || _socketReady || _waitingPeerClick) return;
    setState(() {
      _busy = true;
      _error = null;
      _iClickedConnect = true;
      _connectingPeer = PeerDevice(address: host, name: name ?? host, status: 2);
      _lanConnectingHost = host;
    });
    try {
      Socket socket;
      final pending = _pendingSocket;
      SocketReader? reader;
      if (pending != null && pending.remoteAddress.address == host) {
        // 对端先点过连接：复用其入站 socket 与已建 reader，直接握手。
        _pendingSocket = null;
        socket = pending;
        reader = _pendingReader;
        _pendingReader = null;
      } else {
        socket = await QuickLanService.instance
            .connectTo(host, port: port, intent: intent);
      }
      if (_takeoverSocket != null) {
        // 建连期间对端连入且按收敛规则应由本机转用入站：销毁出站，转交。
        socket.destroy();
        socket = _takeoverSocket!;
        _takeoverSocket = null;
        reader = _takeoverReader;
        _takeoverReader = null;
      } else {
        _outboundSocket = socket;
      }
      await _startHandshake(socket, reader: reader);
    } catch (e) {
      _outboundSocket = null;
      if (mounted) {
        setState(() {
          _error = L10n.of(context).qt_lan_connect_failed;
          _busy = false;
          _connectingPeer = null;
          _lanConnectingHost = null;
          _iClickedConnect = false;
        });
      }
    }
  }

  /// socket 建立后的公共流程：双向 peer_ready 握手 → 对称传输会话 → 持久接收
  /// 循环 →（分享场景）自动发送。LAN 连接即意图明确，无需等待页。
  Future<void> _setupSession(Socket socket, {SocketReader? reader}) async {
    // LAN 直连的来源地址（手动 IP / 发现设备 / 扫码 / 输码共用）；
    // 在下方 setState 置空前先捕获，握手成功后用于自动收藏。
    final lanHost = _lanConnectingHost;
    try {
      // 发送权协商：协议同一时刻只允许单向传输，双方都预选文件时不能双向
      // 同时自动发，否则 manifest / 文件流交叉导致双方卡死。两端各带一个
      // 决胜值随 peer_ready 交换：只有一端有文件则该端发；两端都有文件时
      // 仅决胜值较大的一端自动发，另一端等待接收（完成后可手动再发）。
      final autoSendTie =
          '${_deviceName ?? ''}#${_lanSelfIp ?? ''}#${DateTime.now().microsecondsSinceEpoch}';
      bool peerHasFiles = false;
      String peerTie = '';
      // 双向 peer_ready 握手：确认双方在线 + 协商发送权
      final sockReader = await _svc.doPeerReadyHandshake(
        socket: socket,
        shouldCancel: () async => !mounted,
        existingReader: reader,
        readyInfo: {'hasFiles': _selectedPaths.isNotEmpty, 'tie': autoSendTie},
        onPeerReady: (info) {
          peerHasFiles = info['hasFiles'] == true;
          peerTie = info['tie']?.toString() ?? '';
        },
      );
      if (!mounted) {
        sockReader.close();
        socket.destroy();
        return;
      }

      // 建立对称传输会话：双方都能随时发送、随时接收
      _session = TransferSession(
        socket: socket,
        reader: sockReader,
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
        _busy = false;
        _waitingPeerClick = false;
        _lanConnectingHost = null;
      });
      // 连接成功：生成配对码端立即关闭二维码弹窗，露出已连接主界面。
      _closePairQrDialog();

      // 启动持久接收循环（不阻塞 UI）；连接断开由循环自然结束，会话保持
      // 直到本端断开/重置，从而支持一次连接内多次互发。
      unawaited(_session!.run());

      // 已选文件后再配对成功（含「分享 → 快传」预置文件）：连接就绪后自动
      // 发送一次；两端都选了文件时仅决胜值较大的一端发送，避免双向冲突。
      // 接收端仍会弹确认框（由 onIncomingManifest 驱动）。
      final iWinSendRight = !peerHasFiles || autoSendTie.compareTo(peerTie) > 0;
      if (_selectedPaths.isNotEmpty &&
          iWinSendRight &&
          !_autoSendTriggered &&
          !_transferring &&
          mounted) {
        _autoSendTriggered = true;
        // 等本帧 build 完成再发，确保会话状态已稳定。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_startSend());
        });
      }

      // 统一发现：LAN 直连成功自动收藏（参考 LocalSend 的 Favorite
      // devices——收藏后跨网段一键重连）。
      if (lanHost != null && _connectingPeer != null) {
        final host = lanHost;
        final name = _connectingPeer!.name;
        final known = _lanFavorites.any((f) => f.host == host);
        if (!known) {
          _lanFavorites = await QuickLanService.addFavorite(
            LanFavorite(name: name, host: host, port: QuickTransferService.transferPort),
          );
          if (mounted) setState(() {});
        }
      }
    } on SocketException catch (e) {
      if (_abandonedSockets.remove(socket)) {
        // 该出站握手已被对端入站接管（双 socket 竞态收敛）：静默退出，
        // 等待页与会话状态由接管路径的握手管理。
        return;
      }
      if (mounted) {
        setState(() {
          _error = '${L10n.of(context).quick_transfer_create_group_failed} ($e)';
          _busy = false;
          _waitingPeerClick = false;
        });
      }
    } catch (e) {
      if (_abandonedSockets.remove(socket)) {
        return;
      }
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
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

  /// 清理 TCP 连接与会话资源（8989 常驻监听由外壳持有，不受影响）。
  void _teardownConnection() {
    _session?.dispose();
    _session = null;
    _pendingSocket?.destroy();
    _pendingSocket = null;
    _outboundSocket?.destroy();
    _outboundSocket = null;
    _takeoverSocket?.destroy();
    _takeoverSocket = null;
    _takeoverReader?.close();
    _takeoverReader = null;
    _pendingReader?.close();
    _pendingReader = null;
    _abandonedSockets.clear();
    _socketReady = false;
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
    _teardownConnection();
    setState(() {
      _transferring = false;
      _done = false;
      _error = null;
      _isSender = false;
      _waitingManifest = false;
      _iClickedConnect = false;
      _waitingPeerClick = false;
      _sent = 0;
      _total = 0;
      _currentFile = '';
      _currentFileBytes = 0;
      _currentFileTotal = 0;
      _selectedPaths = [];
      _connectingPeer = null;
      _lanConnectingHost = null;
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
          // 传输进行中不可断开；接收等待（未收到清单）阶段允许断开。
          // 判据用 _socketReady（会话已建立）。
          if (_socketReady && (!_transferring || _waitingManifest))
            TextButton.icon(
              onPressed: () {
                // 纯 LAN 会话：整体复位并恢复常驻监听即可。
                _reset();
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

  /// 等待对方也点击「连接」的 UI 页面（双方握手前的中间态，可取消）。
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
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                setState(() {
                  _error = null;
                });
              },
              icon: const Icon(Broken.refresh),
              label: Text(L10n.of(context).quick_transfer_retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMain(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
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
        // 2. 统一发现区卡片：纯 LAN（UDP 广播 + 二维码 + 6 位 PIN + 手动 IP）。
        _sectionCard(
          colorScheme,
          _buildUnifiedDiscoveryArea(context),
        ),
        const SizedBox(height: 8),
        // 3. 发送区卡片（不再显示「发送」标题与图标）
        _sectionCard(colorScheme, _buildSendBox(context)),
        const SizedBox(height: 8),
        // 4. 接收区卡片（不再显示「接收」标题与图标）
        _sectionCard(
          colorScheme,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildReceiveBox(context),
              // 「自动保存」开关（持久化）：开启后收到文件清单直接自动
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
          ),
        ),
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
    final canSend = _socketReady && !_transferring && hasSelection;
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
    return InkWell(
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
    );
  }

  /// 统一发现区：生成配对码 / 扫描配对码（与 WiFi 直连页一致）+ 输码配对 +
  /// 「发现设备」列表 + 收藏设备。UDP 进页即常驻自动发现。
  Widget _buildUnifiedDiscoveryArea(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 左：生成配对码（弹窗二维码 + 配对码） / 右：扫描配对码
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_busy || _socketReady) ? null : _showPairQr,
                icon: const Icon(Icons.qr_code, size: 18),
                label: Text(L10n.of(context).quick_transfer_pair_show),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_busy || _socketReady) ? null : _scanPairQr,
                icon: const Icon(Broken.scan, size: 18),
                label: Text(L10n.of(context).quick_transfer_pair_scan),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // 输入对方 6 位配对码 → UDP 匹配 → 直连（同网段，无需知道 IP）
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
              onPressed: (_busy || _socketReady || _lanScanning)
                  ? null
                  : _submitPairCode,
              icon: _lanScanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Broken.link, size: 18),
              label: Text(L10n.of(context).qt_pair_code_connect),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // 发现设备标题
        Text(
          L10n.of(context).qt_lan_discovered_devices,
          style: theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        // 发现设备列表（无结果时提示）
        if (_lanPeers.isEmpty && !_lanScanning)
          Text(
            L10n.of(context).quick_transfer_tap_to_connect,
            style: theme.textTheme.bodySmall,
          ),
        // 同网段设备（UDP 广播自动发现，无需任何操作）
        for (int i = 0; i < _lanPeers.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _lanDeviceRowCard(
            context,
            host: _lanPeers[i].host,
            name: _lanPeers[i].name,
            subtitle: '${_lanPeers[i].host}:${_lanPeers[i].port}',
            onTap: (_busy || _socketReady)
                ? null
                : () => _connectLanHost(_lanPeers[i].host,
                    port: _lanPeers[i].port, name: _lanPeers[i].name),
          ),
        ],
        // 收藏设备（LAN 直连成功自动收藏；长按删除）
        if (_lanFavorites.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            L10n.of(context).qt_lan_favorites,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < _lanFavorites.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _lanDeviceRowCard(
              context,
              host: _lanFavorites[i].host,
              name: _lanFavorites[i].name,
              subtitle: '${_lanFavorites[i].host}:${_lanFavorites[i].port}',
              onTap: (_busy || _socketReady)
                  ? null
                  : () => _connectLanHost(_lanFavorites[i].host,
                      port: _lanFavorites[i].port, name: _lanFavorites[i].name),
              onLongPress: () async {
                _lanFavorites = await QuickLanService.removeFavorite(
                    _lanFavorites[i].host, _lanFavorites[i].port);
                if (mounted) setState(() {});
              },
            ),
          ],
          const SizedBox(height: 6),
          Text(
            L10n.of(context).qt_lan_favorite_hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  /// 生成配对码：弹窗展示本机二维码（IP+端口+6 位 PIN），二维码上方列出
  /// 配对码与 5 分钟倒计时（超时自动刷新；可直接输码或扫码直连）。
  Future<void> _showPairQr() async {
    if (_busy || _socketReady || !mounted || _pairQrDialogVisible) return;
    _pairQrDialogVisible = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => QuickPairQrDialog(
        code: () => _lanPairCode,
        uri: () => _lanPairUri,
        expiresAt: () => _pairCodeExpiresAt,
      ),
    ).whenComplete(() => _pairQrDialogVisible = false);
  }

  /// 连接成功后自动关闭「生成配对码」弹窗（无论哪一端发起连接）。
  void _closePairQrDialog() {
    if (!_pairQrDialogVisible || !mounted) return;
    _pairQrDialogVisible = false;
    Navigator.of(context, rootNavigator: true).pop();
  }

  /// 输码配对提交：6 位数字才发起 UDP 匹配直连。
  void _submitPairCode() {
    final code = _pairCodeInputController.text.trim();
    if (code.length != 6) return;
    unawaited(_connectByCode(code));
  }


  /// 局域网设备行卡片：右侧状态随主机地址联动（连接中转圈 / 已连接打勾）。
  Widget _lanDeviceRowCard(
    BuildContext context, {
    required String host,
    required String name,
    required String subtitle,
    required VoidCallback? onTap,
    VoidCallback? onLongPress,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isConnecting = _lanConnectingHost == host && _busy;
    final isConnected = _socketReady && _connectingPeer?.address == host;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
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
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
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
          // 右侧：连接按钮（与 WiFi 直连页一致）；连接中转圈、已连接打勾。
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: isConnecting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : isConnected
                    ? FilledButton.tonal(
                        onPressed: null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Broken.tick_circle, size: 16),
                            const SizedBox(width: 4),
                            Text(L10n.of(context)
                                .quick_transfer_connected_btn),
                          ],
                        ),
                      )
                    : FilledButton.tonal(
                        onPressed: onTap,
                        child:
                            Text(L10n.of(context).quick_transfer_connect_btn),
                      ),
          ),
        ],
      ),
    );
  }

  /// 发现刷新：重新触发一轮 UDP 广播发现（同网段设备会即时出现）。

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

