import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../services/quick_transfer_pair.dart';
import '../../services/quick_transfer_service.dart';
import 'quick_transfer_lan_page.dart';
import 'quick_transfer_mode.dart';
import 'quick_transfer_p2p_page.dart';

/// 快传入口外壳：WiFi 直连 (P2P) 与局域网 (LAN) 两个**独立页面**的容器。
///
/// - 两个页面各自是独立的 StatefulWidget（状态彻底隔离，切换不串显）；
/// - 外壳仅负责决定初始落点与 IndexedStack 显示哪个页面，页面状态在
///   切换间保留；
/// - 8989 常驻 TCP 监听**只在外壳建一次**（页面各自 bind 会因端口冲突
///   报 SocketException，华为等设备上表现为「建立快传连接失败」但传输
///   仍走另一页面的监听继续）：入站 socket 按 P2P 原生连接状态路由——
///   P2P 组已连接交给 WiFi 直连页，否则交给局域网页；
/// - 「分享 → 快传」（autoShowPairQr / 旧版 P2P 配对码）落在 WiFi 直连页
///   ——面对面分享无法保证同一网段，P2P 无需路由器、普适性最强；
/// - 「局域网直连码」（zenfile://quick-lan）落在局域网页。
class QuickTransferScreen extends StatefulWidget {
  const QuickTransferScreen({
    super.key,
    this.pairPayload,
    this.initialSendPaths,
    this.autoShowPairQr = false,
    this.initialLanPair,
  });

  /// 扫一扫识别到的 WiFi 直连配对码（旧版 zenfile://quick-transfer）。
  /// 非空时落在 WiFi 直连页并自动完成 P2P 配对连接。
  final String? pairPayload;

  /// 「分享 → 快传」预置的发送文件（原始路径，不脱敏）。
  /// 连接就绪后自动发送一次，接收端仍走确认弹窗。
  final List<String>? initialSendPaths;

  /// 进入后落在 WiFi 直连页并自动展示配对二维码（配合 [initialSendPaths]）。
  final bool autoShowPairQr;

  /// 扫一扫识别到的「局域网直连码」：落在局域网页并按 IP 直连（或退化按码发现）。
  final QuickLanPair? initialLanPair;

  @override
  State<QuickTransferScreen> createState() => _QuickTransferScreenState();
}

class _QuickTransferScreenState extends State<QuickTransferScreen> {
  QuickTransferMode _mode = QuickTransferMode.p2p;

  // 常驻 8989 监听与入站路由（页面共享，避免重复 bind 端口冲突）。
  final _p2pChannel = QuickSocketChannel();
  final _lanChannel = QuickSocketChannel();
  ServerSocket? _server;
  bool _p2pConnected = false;
  StreamSubscription? _connSub;

  @override
  void initState() {
    super.initState();
    // 初始落点：默认 WiFi 直连；局域网直连码 → 局域网页。
    if (widget.initialLanPair != null) {
      _mode = QuickTransferMode.lan;
    }
    // 跟踪 P2P 原生连接状态，决定入站 socket 路由目标。
    _connSub = QuickTransferService().connectionStream.listen((c) {
      _p2pConnected = c.connected;
    });
    unawaited(_ensureServer());
  }

  @override
  void dispose() {
    _connSub?.cancel();
    _server?.close();
    super.dispose();
  }

  /// 常驻 8989 监听：入站连接按 P2P 状态路由到对应页面。
  Future<void> _ensureServer() async {
    try {
      _server = await ServerSocket.bind(
          InternetAddress.anyIPv4, QuickTransferService.transferPort);
    } catch (e) {
      // 端口被占（如残留实例）：主动接收不可用，但本端主动外连仍可用。
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
      return;
    }
    _server!.listen((socket) {
      (_p2pConnected ? _p2pChannel : _lanChannel).handle(socket);
    });
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: _mode.index,
      children: [
        QuickTransferP2pPage(
          pairPayload: widget.pairPayload,
          initialSendPaths: widget.initialSendPaths,
          autoShowPairQr: widget.autoShowPairQr,
          socketChannel: _p2pChannel,
          mode: _mode,
          onModeChanged: _switchMode,
        ),
        QuickTransferLanPage(
          initialSendPaths: widget.initialSendPaths,
          initialLanPair: widget.initialLanPair,
          socketChannel: _lanChannel,
          mode: _mode,
          onModeChanged: _switchMode,
        ),
      ],
    );
  }

  void _switchMode(QuickTransferMode mode) {
    if (mode == _mode) return;
    setState(() => _mode = mode);
  }
}
