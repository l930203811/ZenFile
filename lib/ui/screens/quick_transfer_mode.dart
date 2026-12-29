import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../l10n/generated/app_localizations.dart';

/// 快传双模式：WiFi 直连 (P2P) / 局域网 (LAN)。两个模式是**独立页面**
/// （各自独立 StatefulWidget，状态互不串扰），由顶部模式切换控件切换。
enum QuickTransferMode { p2p, lan }

/// 模式切换控件：放在各页面 AppBar.bottom，切换仅由外壳 [IndexedStack]
/// 控制显示哪个页面，页面本身状态保留、互不污染。
class QuickTransferModeToggle extends StatelessWidget
    implements PreferredSizeWidget {
  const QuickTransferModeToggle({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final QuickTransferMode mode;
  final ValueChanged<QuickTransferMode> onChanged;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SizedBox(
        height: 40,
        child: SegmentedButton<QuickTransferMode>(
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor:
                colorScheme.primaryContainer.withAlpha(140),
            selectedForegroundColor: colorScheme.onPrimaryContainer,
            backgroundColor: colorScheme.surfaceContainerHighest.withAlpha(70),
            side: BorderSide.none,
          ),
          segments: [
            ButtonSegment(
              value: QuickTransferMode.p2p,
              icon: const Icon(Broken.bluetooth, size: 18),
              label: Text(L10n.of(context).qt_mode_p2p),
            ),
            ButtonSegment(
              value: QuickTransferMode.lan,
              icon: const Icon(Broken.wifi, size: 18),
              label: Text(L10n.of(context).qt_mode_lan),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selection) => onChanged(selection.first),
        ),
      ),
    );
  }
}

/// 入站 socket 通道：外壳的常驻 8989 监听按当前连接状态把 socket 路由给
/// 对应页面（WiFi 直连 / 局域网），页面在 initState 注册 handler。
class QuickSocketChannel {
  void Function(Socket socket)? handler;

  void handle(Socket socket) {
    final h = handler;
    if (h != null) {
      h(socket);
    } else {
      socket.destroy();
    }
  }
}

/// 快传「生成配对码」弹窗（WiFi 直连 / 局域网共用）：二维码上方列出 6 位
/// 配对码与倒计时，每秒刷新显示（超时由页面自动刷新配对码）。
/// 通过回调读取页面最新配对码/二维码/到期时间，避免弹窗持有旧值。
class QuickPairQrDialog extends StatefulWidget {
  const QuickPairQrDialog({
    super.key,
    required this.code,
    required this.uri,
    required this.expiresAt,
  });

  final String Function() code;
  final String Function() uri;
  final int Function() expiresAt;

  @override
  State<QuickPairQrDialog> createState() => _QuickPairQrDialogState();
}

class _QuickPairQrDialogState extends State<QuickPairQrDialog> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final code = widget.code();
    final uri = widget.uri();
    final remaining = code.isEmpty
        ? Duration.zero
        : Duration(
            milliseconds:
                (widget.expiresAt() - DateTime.now().millisecondsSinceEpoch)
                    .clamp(0, 1 << 31),
          );
    final mm = remaining.inMinutes.clamp(0, 5).toString().padLeft(2, '0');
    final ss = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Broken.scan, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(L10n.of(context).quick_transfer_pair_show)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 二维码上方列出 6 位配对码 + 倒计时
          Text(
            code.isEmpty ? '------' : code,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 8,
              fontFamily: 'monospace',
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${L10n.of(context).qt_pair_code_expires_hint} ($mm:$ss)',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          // 深色主题下强制白底黑码 + quiet zone
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: QrImageView(
              data: uri.isEmpty ? code : uri,
              version: QrVersions.auto,
              size: 210,
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            L10n.of(context).quick_transfer_pair_hint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
