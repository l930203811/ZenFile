/// 快传扫码配对协议。
///
/// 配对码是一个 zenfile:// 深链，由「生成配对码」一方（P2P Group Owner）
/// 生成，另一端扫码后直接调用现有 WiFi Direct connect + TCP 直传链路，
/// 不需要再从系统相机里抄一串文本手动对接。
///
/// 格式：
///   zenfile://quick-transfer?p=1&n=<设备名>&d=<P2P设备地址>&a=<GO IP>&t=<毫秒>&s=<随机串>
///
/// 注意：这里的 `d` 是原生 P2P 设备地址（MAC），用于触发系统 connect；
/// `a` 是对端 GO 的 IP，仅作展示/兜底，真正建 Socket 用的是连接事件里
/// 系统返回的 groupOwnerAddress。
library;

class QuickTransferPair {
  static const String scheme = 'zenfile';
  static const String host = 'quick-transfer';
  static const String protocolVersion = '1';

  final String name;
  final String deviceAddress;
  final String groupOwnerAddress;
  final int createdAt;
  final String nonce;

  const QuickTransferPair({
    required this.name,
    required this.deviceAddress,
    required this.groupOwnerAddress,
    required this.createdAt,
    required this.nonce,
  });

  String toUriString() => Uri(
        scheme: scheme,
        host: host,
        queryParameters: <String, String>{
          'p': protocolVersion,
          'n': name,
          'd': deviceAddress,
          'a': groupOwnerAddress,
          't': createdAt.toString(),
          's': nonce,
        },
      ).toString();

  /// 解析配对码；非本应用快传配对码一律返回 null，交由普通扫码结果处理。
  static QuickTransferPair? tryParse(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.isScheme(scheme) || uri.host != host) return null;
    if (uri.queryParameters['p'] != protocolVersion) return null;
    final device = uri.queryParameters['d'];
    if (device == null || device.isEmpty) return null;
    // `a`（GO IP）可为空：生成端不预建组时还没有 GO，IP 由连接建立后
    // 系统广播的 groupOwnerAddress 提供，`a` 仅作展示/兜底。
    return QuickTransferPair(
      name: uri.queryParameters['n'] ?? device,
      deviceAddress: device,
      groupOwnerAddress: uri.queryParameters['a'] ?? '',
      createdAt: int.tryParse(uri.queryParameters['t'] ?? '') ?? 0,
      nonce: uri.queryParameters['s'] ?? '',
    );
  }

  /// 配对码有效期：10 分钟。超时后 GO 组与 IP 都可能已失效。
  bool get isExpired {
    if (createdAt <= 0) return false;
    final age = DateTime.now().millisecondsSinceEpoch - createdAt;
    return age > const Duration(minutes: 10).inMilliseconds;
  }
}
