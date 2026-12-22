import 'package:flutter/material.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import '../screens/decibel_meter_screen.dart';
import '../screens/ftp_server_screen.dart';
import '../screens/network_category_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../screens/quick_transfer_screen.dart';
import '../screens/text_editor_screen.dart';
import '../screens/vault_lock_screen.dart';
import '../screens/wake_on_lan_screen.dart';
import '../screens/web_sharing_screen.dart';

/// 可作为底部 4-tab 自定义入口的「工具箱 / 连接」子功能。
///
/// 这些功能原本只能先进入「工具箱」或「连接」聚合页再二次点击；注册到这里后，
/// 用户可在「自定义入口」选择页把它们中的任意一个直接占一个底部 tab，
/// 点该 tab 即直达对应页面，不再依赖聚合入口。
///
/// [type] 统一为 `extra`，[key] 为稳定标识（写入 PreferencesService 的槽位配置），
/// 三处消费方共用本表：
///  - 选择页 QuickCategoriesGrid.showBottomTabPicker：列出候选
///  - ZenFileBottomNavBar._resolveTabSlot：解析图标 / 标题
///  - HomeScreen._openBottomTabEntry：推入对应页面
class BottomTabExtraEntry {
  final String key;
  final String label;
  final IconData icon;
  final Widget Function() buildPage;

  const BottomTabExtraEntry({
    required this.key,
    required this.label,
    required this.icon,
    required this.buildPage,
  });
}

/// 构建全部可占槽位的「工具箱 / 连接」子功能入口。
List<BottomTabExtraEntry> bottomTabExtraEntries(BuildContext context) {
  final l10n = L10n.of(context);
  return [
    // ===== 工具箱 =====
    BottomTabExtraEntry(
      key: 'extra_vault',
      label: l10n.msgbb590f19,
      icon: Broken.security_safe,
      buildPage: () => const VaultLockScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_wol',
      label: l10n.wol_title,
      icon: Broken.electricity,
      buildPage: () => const WakeOnLanScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_decibel',
      label: l10n.decibel_meter_title,
      icon: Icons.graphic_eq_rounded,
      buildPage: () => const DecibelMeterScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_scan',
      label: l10n.toolbox_scan,
      icon: Broken.scan,
      buildPage: () => const QrScannerScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_text_editor',
      label: l10n.toolbox_text_editor,
      icon: Broken.document_text,
      buildPage: () => const TextEditorScreen(),
    ),
    // ===== 连接 =====
    BottomTabExtraEntry(
      key: 'extra_remote',
      label: l10n.msgf13fc21c,
      icon: Broken.cloud_connection,
      buildPage: () => NetworkCategoryScreen(onNavigateTab: (_) {}),
    ),
    BottomTabExtraEntry(
      key: 'extra_ftp',
      label: l10n.ftp2,
      icon: Broken.wifi,
      buildPage: () => const FtpServerScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_web_share',
      label: l10n.ui_web_share,
      icon: Icons.language_rounded,
      buildPage: () => const WebSharingScreen(),
    ),
    BottomTabExtraEntry(
      key: 'extra_quick_transfer',
      label: l10n.quick_transfer,
      icon: Broken.send_2,
      buildPage: () => const QuickTransferScreen(),
    ),
  ];
}

/// 按稳定 key 查找单个入口（供 nav bar / home 路由分发）。
BottomTabExtraEntry? findBottomTabExtraEntry(
  BuildContext context,
  String key,
) {
  for (final e in bottomTabExtraEntries(context)) {
    if (e.key == key) return e;
  }
  return null;
}
