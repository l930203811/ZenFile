import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/services.dart';

import 'preferences_service.dart';
import 'quick_transfer_service.dart';

/// 快传局域网模式（参考 LocalSend 的发现与直连思路）
///
/// 与 WiFi Direct (P2P) 模式互补：
///  · 同一 WiFi / 热点下的设备经 UDP 广播自动发现（无需 P2P 组网、权限更少）；
///  · 不同网段（跨局域网 / VPN / 路由可达）的设备通过手动输入 IP:端口 直连，
///    连接成功可收藏（LocalSend 的 Favorite devices），后续一键直连；
///  · TCP 链路、peer_ready 双向握手与文件传输协议**完全复用** P2P 模式的
///    [QuickTransferService.transferPort] 端口与 [TransferSession] 对称会话——
///    两端都跑同一套代码，P2P 与局域网设备之间也能互通（IP 可达即可传）。
///
/// UDP 发现协议（端口 [discoveryPort] = 8988，JSON UTF-8 数据报）：
///   discover - 广播 {v,type,fp,name,port}，收到端单播回 announce（到来源端口）
///   announce - 应答 {v,type,fp,name,port}，收到端记录设备（fp 去重、12s 过期）
class QuickLanService {
  QuickLanService._internal();

  static final QuickLanService instance = QuickLanService._internal();

  /// UDP 发现端口
  static const int discoveryPort = 8988;

  /// 设备超时（未刷新 announce 视为离线）
  static const Duration _peerTimeout = Duration(seconds: 12);

  /// 广播间隔
  static const Duration _announceInterval = Duration(seconds: 3);

  final MethodChannel _channel = const MethodChannel(
      'com.sequl.zenfile/quick_transfer');

  RawDatagramSocket? _udp;
  Timer? _announceTimer;
  Timer? _cleanupTimer;

  /// 本机设备指纹：随机生成后持久化，用于 UDP 报文去重（排除自己）。
  String? _fingerprint;

  final Map<String, LanPeerDevice> _peers = {};
  final StreamController<List<LanPeerDevice>> _peersController =
      StreamController<List<LanPeerDevice>>.broadcast();

  /// 设备显示名（UI 注入 P2P 设备名）。Android 的 Platform.localHostname
  /// 恒为 "localhost"，不能直接用作发现名。
  static String? displayName;

  /// 本机 P2P 设备地址（WiFi 直连页展示配对码时注入）。announce 报文中
  /// 携带，供输码端经 6 位 PIN 发现后触发原生 P2P connect。
  static String? p2pAddress;

  List<InternetAddress>? _selfAddrsCache;
  DateTime _selfAddrsAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 本机非回环 IPv4（缓存 10s，用于同网段地址优选）。
  Future<List<InternetAddress>> _selfIpv4s() async {
    final now = DateTime.now();
    final cached = _selfAddrsCache;
    if (cached != null &&
        now.difference(_selfAddrsAt) < const Duration(seconds: 10)) {
      return cached;
    }
    List<InternetAddress> out = const [];
    try {
      out = (await NetworkInterface.list())
          .expand((i) => i.addresses)
          .where((a) =>
              a.type == InternetAddressType.IPv4 &&
              !a.address.startsWith('127.') &&
              a.address != '0.0.0.0')
          .toList();
    } catch (_) {}
    _selfAddrsCache = out;
    _selfAddrsAt = now;
    return out;
  }

  /// 同一设备可能经多个接口（WiFi / WiFi Direct P2P 虚拟网卡）广播，
  /// 对端会收到同一指纹的多个地址：/24 同网段判定，用于优选可达地址
  ///（P2P 网段 192.168.49.x 未建组时跨设备不可达）。
  static bool _sameSubnet(String a, String b) {
    final pa = a.split('.');
    final pb = b.split('.');
    return pa.length == 4 &&
        pb.length == 4 &&
        pa[0] == pb[0] &&
        pa[1] == pb[1] &&
        pa[2] == pb[2];
  }

  Stream<List<LanPeerDevice>> get peersStream => _peersController.stream;

  List<LanPeerDevice> get peers => _peers.values.toList();

  bool get isDiscovering => _udp != null;

  // ── 6 位数字配对码（参考 LocalSend 的 PIN 配对思路） ──
  /// 本端当前接受的配对码集合（空=不启用码过滤）。LAN 页与 WiFi 直连页
  /// 可能同时各自展示一个 6 位 PIN，用集合分别注册/撤销，互不覆盖。
  /// UDP 报文双方互相携带 code：输码端广播 discover(code)，生成端匹配
  /// 才单播应答 announce——同一 WiFi 下无需知道 IP 即可按码直连。
  final Set<String> _pairCodes = {};

  String? get pairCode => _pairCodes.isEmpty ? null : _pairCodes.last;

  Future<void> setPairCode(String? code) async {
    _pairCodes.clear();
    if (code != null && code.isNotEmpty) _pairCodes.add(code);
  }

  /// 注册一个额外配对码（WiFi 直连页展示 6 位 PIN 时调用）。
  void addPairCode(String code) {
    if (code.isNotEmpty) _pairCodes.add(code);
  }

  /// 撤销配对码（关闭配对码弹窗时调用，旧码立即失效）。
  void removePairCode(String code) => _pairCodes.remove(code);

  /// 按配对码发现对端：广播 discover(code)，在 [timeout] 内轮询应答，
  /// 找到 code 匹配的设备立即返回（跨网段不可用——UDP 广播不跨路由）。
  Future<LanPeerDevice?> discoverByCode(
    String code, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (_udp == null) {
      final ok = await startDiscovery();
      if (!ok) return null;
    }
    final deadline = DateTime.now().add(timeout);
    // 发一轮带码广播，随后周期重发（对端可能刚上线）
    var lastSent = DateTime.fromMillisecondsSinceEpoch(0);
    while (DateTime.now().isBefore(deadline)) {
      if (DateTime.now().difference(lastSent) >= const Duration(seconds: 2)) {
        lastSent = DateTime.now();
        unawaited(_broadcastDiscover(pairCode: code));
      }
      await Future.delayed(const Duration(milliseconds: 200));
      for (final p in _peers.values) {
        if (p.code == code) return p;
      }
    }
    return null;
  }

  // ======================= 发现 =======================

  /// 启动 UDP 广播发现：申请 MulticastLock（Android 默认过滤广播包）、
  /// 绑定 8988、周期广播 discover、监听并应答。
  Future<bool> startDiscovery() async {
    if (_udp != null) return true;
    try {
      // Android 通知栏默认丢弃广播/组播包，必须持锁才能收到对端 discover
      try {
        await _channel.invokeMethod('acquireMulticastLock');
      } catch (_) {}

      _udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
        reuseAddress: true,
        reusePort: true,
      );
      _udp!.broadcastEnabled = true;
      _udp!.listen(_onPacket);

      _fingerprint ??= await _loadOrCreateFingerprint();

      _announceTimer?.cancel();
      _announceTimer = Timer.periodic(_announceInterval, (_) => _broadcastDiscover());
      _cleanupTimer?.cancel();
      _cleanupTimer = Timer.periodic(_peerTimeout, (_) => _cleanupStale());
      // 立即广播一轮
      unawaited(_broadcastDiscover());
      return true;
    } catch (e) {
      await stopDiscovery();
      return false;
    }
  }

  Future<void> stopDiscovery() async {
    _announceTimer?.cancel();
    _announceTimer = null;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    try {
      _udp?.close();
    } catch (_) {}
    _udp = null;
    if (_peers.isNotEmpty) {
      _peers.clear();
      _emitPeers();
    }
    try {
      await _channel.invokeMethod('releaseMulticastLock');
    } catch (_) {}
  }

  void _onPacket(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final dg = _udp?.receive();
    if (dg == null) return;
    try {
      final map = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
      if (map['v'] != 1) return;
      final fp = map['fp'] as String?;
      if (fp == null || fp == _fingerprint) return; // 自己
      final type = map['type'] as String?;
      final hostAddr = dg.address.address;
      if (type == 'discover') {
        // 单播应答到来源端口（announce）；输码端带 code 时仅当本机注册了
        // 该 PIN 才应答，并回显对方询问的 code（支持两页同时持不同 PIN）。
        final askedCode = map['code'] as String?;
        final shouldAnswer = _pairCodes.isEmpty ||
            askedCode == null ||
            _pairCodes.contains(askedCode);
        if (shouldAnswer) {
          _sendPacket(hostAddr, dg.port, {
            'v': 1,
            'type': 'announce',
            'fp': _fingerprint,
            'name': _selfName,
            'port': QuickTransferService.transferPort,
            'code': askedCode ?? pairCode,
            if (p2pAddress != null && p2pAddress!.isNotEmpty)
              'p2pAddr': p2pAddress,
          });
        }
        // 同时记录对方（discover 报文里就带了设备信息，省一次往返）
        unawaited(_recordPeer(hostAddr, map));
      } else if (type == 'announce') {
        unawaited(_recordPeer(hostAddr, map));
      }
    } catch (_) {
      // 非法报文直接忽略
    }
  }

  String get _selfName =>
      (displayName?.isNotEmpty == true) ? displayName! : 'ZenFile';

  /// 记录对端：按设备指纹去重（同一设备双接口广播只保留一个条目），
  /// 并优选与本机同网段的地址作为主地址（其余入 altHosts 兜底重试）。
  Future<void> _recordPeer(String address, Map<String, dynamic> map) async {
    final fp = (map['fp'] as String?) ?? address;
    final port = (map['port'] as int?) ?? QuickTransferService.transferPort;
    if (address.isEmpty) return;
    final name = (map['name'] as String?)?.isNotEmpty == true
        ? map['name'] as String
        : fp;
    final code = map['code'] as String?;
    final p2pAddr = map['p2pAddr'] as String?;
    final existing = _peers[fp];
    if (existing == null) {
      _peers[fp] = LanPeerDevice(
        host: address,
        name: name,
        port: port,
        lastSeen: DateTime.now(),
        code: code,
        p2pAddress: (p2pAddr?.isNotEmpty == true) ? p2pAddr : null,
        fingerprint: fp,
      );
      _emitPeers();
      return;
    }
    var host = existing.host;
    var alt = List<String>.from(existing.altHosts);
    if (address != host && !alt.contains(address)) {
      // 新地址与本机同网段而当前主地址不同：交换为主地址（跨接口场景
      // 只有 WiFi 网段地址在未建组时可达）。
      final selfs = await _selfIpv4s();
      final newSame = selfs.any((a) => _sameSubnet(a.address, address));
      final oldSame = selfs.any((a) => _sameSubnet(a.address, host));
      if (newSame && !oldSame) {
        alt.remove(host);
        alt.insert(0, host);
        host = address;
      } else {
        alt.insert(0, address);
        if (alt.length > 3) alt = alt.sublist(0, 3);
      }
    }
    _peers[fp] = LanPeerDevice(
      host: host,
      altHosts: alt,
      name: name,
      port: port,
      lastSeen: DateTime.now(),
      code: (code?.isNotEmpty == true) ? code : existing.code,
      p2pAddress: (p2pAddr?.isNotEmpty == true) ? p2pAddr : existing.p2pAddress,
      fingerprint: fp,
    );
    _emitPeers();
  }

  void _cleanupStale() {
    final now = DateTime.now();
    final expired =
        _peers.keys.where((k) => now.difference(_peers[k]!.lastSeen) > _peerTimeout);
    if (expired.isEmpty) return;
    for (final k in expired) {
      _peers.remove(k);
    }
    _emitPeers();
  }

  void _emitPeers() {
    if (!_peersController.isClosed) {
      _peersController.add(_peers.values.toList());
    }
  }

  /// 向 255.255.255.255 与各接口的子网定向广播发送 discover。
  /// [pairCode] 非空时携带配对码（输码配对场景，见 [discoverByCode]）。
  Future<void> _broadcastDiscover({String? pairCode}) async {
    final fp = _fingerprint;
    if (_udp == null || fp == null) return;
    final payload = utf8.encode(jsonEncode({
      'v': 1,
      'type': 'discover',
      'fp': fp,
      'name': _selfName,
      'port': QuickTransferService.transferPort,
      if (pairCode != null) 'code': pairCode,
    }));
    final targets = <String>['255.255.255.255'];
    try {
      final interfaces = await NetworkInterface.list();
      for (final itf in interfaces) {
        for (final addr in itf.addresses) {
          if (addr.type != InternetAddressType.IPv4) continue;
          // 生成子网定向广播地址（x.y.z.255）；/32 等异常掩码跳过
          final parts = addr.address.split('.');
          if (parts.length == 4 && parts.every((p) => int.tryParse(p) != null)) {
            targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
          }
        }
      }
    } catch (_) {}
    for (final t in targets.toSet()) {
      try {
        _udp!.send(payload, InternetAddress(t), discoveryPort);
      } catch (_) {}
    }
  }

  void _sendPacket(String host, int port, Map<String, dynamic> json) {
    try {
      _udp?.send(utf8.encode(jsonEncode(json)), InternetAddress(host), port);
    } catch (_) {}
  }

  // ======================= 直连 =======================

  /// 本机第一个非回环 IPv4 地址（配对二维码用）。WiFi 未连接时可能为
  /// null（此时二维码退化为仅配对码发现）。
  static Future<String?> localAddress() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final itf in interfaces) {
        for (final addr in itf.addresses) {
          if (addr.type == InternetAddressType.IPv4 &&
              !addr.address.startsWith('127.') &&
              addr.address != '0.0.0.0') {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// 连接对端（同网段自动发现设备 / 手动输入 IP / 收藏设备均可）。
  /// 跨局域网的关键入口：只要 IP:端口 网络可达即可建链，无同网段限制。
  /// 成功返回已连接 Socket（由调用方走 peer_ready 握手 + TransferSession）。
  /// 连接对端并发送「入站意图」帧（4 字节大端长度前缀 + UTF-8 JSON，与
  /// SocketReader 帧格式一致），接收端据此分流：
  /// - `scan`：扫码 / 输码配对（对端已表达连接意图，入站直接握手）；
  /// - `tap`：点「附近设备 / 收藏 / 手动 IP」列表连接（双方都点连接才建立）。
  Future<Socket> connectTo(String host, {int? port, String intent = 'tap'}) async {
    final socket = await Socket.connect(
      host,
      port ?? QuickTransferService.transferPort,
      timeout: const Duration(seconds: 8),
    );
    if (intent.isNotEmpty) {
      try {
        final bytes = utf8.encode(jsonEncode({'type': 'lan_hello', 'intent': intent}));
        final header = Uint8List(4)
          ..buffer.asByteData().setUint32(0, bytes.length, Endian.big);
        socket.add(header);
        socket.add(bytes);
        await socket.flush();
      } catch (_) {
        // 意图帧发送失败不阻断连接：接收端读不到帧会按 tap 兜底处理。
      }
    }
    return socket;
  }

  // ======================= 收藏设备 =======================

  static List<LanFavorite> getFavorites() {
    return PreferencesService.getQuickTransferLanFavorites()
        .map(LanFavorite.fromMap)
        .toList();
  }

  /// 添加/更新收藏（按 host+port 去重）。返回更新后的列表。
  static Future<List<LanFavorite>> addFavorite(LanFavorite fav) async {
    final list = getFavorites()
        .where((f) => !(f.host == fav.host && f.port == fav.port))
        .toList();
    list.insert(0, fav);
    await _saveFavorites(list);
    return list;
  }

  static Future<List<LanFavorite>> removeFavorite(String host, int port) async {
    final list = getFavorites()
        .where((f) => !(f.host == host && f.port == port))
        .toList();
    await _saveFavorites(list);
    return list;
  }

  static Future<void> _saveFavorites(List<LanFavorite> list) async {
    await PreferencesService.saveQuickTransferLanFavorites(
        list.map((f) => f.toMap()).toList());
  }

  static Future<String> _loadOrCreateFingerprint() async {
    // 指纹随机生成一次后持久化；无网络标识依赖，重装才会变化。
    final saved = PreferencesService.getQuickTransferLanFingerprint();
    if (saved.isNotEmpty) return saved;
    final fp = DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
        (DateTime.now().hashCode.toRadixString(36));
    await PreferencesService.saveQuickTransferLanFingerprint(fp);
    return fp;
  }
}

/// 局域网模式发现的对端设备（按设备指纹去重，每设备一个条目）
class LanPeerDevice {
  final String host;
  final String name;
  final int port;
  final DateTime lastSeen;

  /// 同设备其他接口的地址（主地址连不上时依次兜底重试）。
  final List<String> altHosts;

  /// 对端当前展示的 6 位配对码（输码配对匹配用，普通发现可能为 null）。
  final String? code;

  /// 对端 WiFi 直连 (P2P) 设备地址：对方展示 P2P 配对码时经 announce 携带，
  /// 供输码端按 6 位 PIN 触发原生 P2P connect。
  final String? p2pAddress;

  /// 设备指纹（去重键）。
  final String? fingerprint;
  const LanPeerDevice({
    required this.host,
    required this.name,
    required this.port,
    required this.lastSeen,
    this.altHosts = const [],
    this.code,
    this.p2pAddress,
    this.fingerprint,
  });
}

/// 收藏设备（手动 IP 直连成功后可收藏，一键重连）
class LanFavorite {
  final String name;
  final String host;
  final int port;
  const LanFavorite({required this.name, required this.host, required this.port});

  Map<String, dynamic> toMap() => {'name': name, 'host': host, 'port': port};

  factory LanFavorite.fromMap(Map<String, dynamic> m) => LanFavorite(
        name: (m['name'] as String?) ?? (m['host'] as String? ?? ''),
        host: m['host'] as String? ?? '',
        port: (m['port'] as int?) ?? QuickTransferService.transferPort,
      );
}
