class NetworkConnectionModel {
  final String id;
  final String name;
  final String type;
  final String host;
  final int port;
  final String username;
  final String password;
  final String rootPath;
  final String protocol;
  // SSH 密钥认证相关字段（仅 SFTP 使用）
  final String? sshKeyPath;
  final String? sshKeyPassword;
  final String authMethod; // 'password' or 'key'

  // ── 逐连接代理（SOCKS5）──
  // 用途：让 FTP / WebDAV / SMB / SFTP 连接经 SOCKS5 代理出网，
  // 以访问「虚拟内网」里的网盘 / 文件服务器。
  // proxyType == null / 'none' 表示不启用代理；'socks5' 表示走 SOCKS5。
  // proxyHost / proxyPort / proxyUsername 为明文配置（与 host/port 同级，
  // 不属高敏）；proxyPassword 属高敏，落 FlutterSecureStorage（见
  // network_connections_service 的 _secrets）。
  final String? proxyType;
  final String? proxyHost;
  final int? proxyPort;
  final String? proxyUsername;
  final String? proxyPassword;

  // ── 双路由 / 智能回退（issue #83）──
  // 一条连接存两个端点：主 = 本地局域网直连（恒绕过代理，内网带宽优先），
  // 备 = 远程地址（Tailscale 100.x 等，可走连接自身的 SOCKS5 代理）。
  // 打开存储时先短超时探测主地址，可达走直连、不可达无缝切备用；
  // 回家后每次打开连接都会重新探测，自动切回快的 LAN 路（Option B 方案）。
  // fallbackHost == null 表示未启用双路由（普通单端点连接）。
  final String? fallbackHost;
  final int? fallbackPort;
  final bool fallbackUseProxy;
  final bool showRouteIndicator;
  final bool showVpnIndicator;
  final bool blockVideoThumbOnTunnel;
  final int routePingIntervalSec;

  NetworkConnectionModel({
    required this.id,
    required this.name,
    required this.type,
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    this.rootPath = '/',
    this.protocol = 'http',
    this.sshKeyPath,
    this.sshKeyPassword,
    this.authMethod = 'password',
    this.proxyType,
    this.proxyHost,
    this.proxyPort,
    this.proxyUsername,
    this.proxyPassword,
    this.fallbackHost,
    this.fallbackPort,
    this.fallbackUseProxy = true,
    this.showRouteIndicator = true,
    this.showVpnIndicator = true,
    this.blockVideoThumbOnTunnel = true,
    this.routePingIntervalSec = 5,
  });

  /// 是否配置了可用的 SOCKS5 代理（类型正确且主机/端口齐全）。
  bool get hasProxy =>
      proxyType != null &&
      proxyType != 'none' &&
      proxyHost != null &&
      proxyHost!.isNotEmpty &&
      proxyPort != null &&
      proxyPort! > 0;

  /// 是否配置了双路由（备用远程地址 + 端口齐全）。
  bool get hasDualHost =>
      fallbackHost != null &&
      fallbackHost!.trim().isNotEmpty &&
      fallbackPort != null &&
      fallbackPort! > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'host': host,
        'port': port,
        'username': username,
        'password': password,
        'rootPath': rootPath,
        'protocol': protocol,
        'sshKeyPath': sshKeyPath,
        'sshKeyPassword': sshKeyPassword,
        'authMethod': authMethod,
        'proxyType': proxyType,
        'proxyHost': proxyHost,
        'proxyPort': proxyPort,
        'proxyUsername': proxyUsername,
        'proxyPassword': proxyPassword,
        'fallbackHost': fallbackHost,
        'fallbackPort': fallbackPort,
        'fallbackUseProxy': fallbackUseProxy,
        'showRouteIndicator': showRouteIndicator,
        'showVpnIndicator': showVpnIndicator,
        'blockVideoThumbOnTunnel': blockVideoThumbOnTunnel,
        'routePingIntervalSec': routePingIntervalSec,
      };

  factory NetworkConnectionModel.fromJson(Map<String, dynamic> json) =>
      NetworkConnectionModel(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        host: json['host'] as String,
        port: json['port'] as int,
        username: json['username'] as String,
        password: json['password'] as String,
        rootPath: (json['rootPath'] as String?) ?? '/',
        protocol: (json['protocol'] as String?) ?? 'http',
        sshKeyPath: json['sshKeyPath'] as String?,
        sshKeyPassword: json['sshKeyPassword'] as String?,
        authMethod: (json['authMethod'] as String?) ?? 'password',
        proxyType: (json['proxyType'] as String?) ?? 'none',
        proxyHost: json['proxyHost'] as String?,
        proxyPort: json['proxyPort'] as int?,
        proxyUsername: json['proxyUsername'] as String?,
        proxyPassword: json['proxyPassword'] as String?,
        fallbackHost: json['fallbackHost'] as String?,
        fallbackPort: json['fallbackPort'] as int?,
        fallbackUseProxy: (json['fallbackUseProxy'] as bool?) ?? true,
        showRouteIndicator: (json['showRouteIndicator'] as bool?) ?? true,
        showVpnIndicator: (json['showVpnIndicator'] as bool?) ?? true,
        blockVideoThumbOnTunnel: (json['blockVideoThumbOnTunnel'] as bool?) ?? true,
        routePingIntervalSec: (json['routePingIntervalSec'] as int?) ?? 5,
      );
}
