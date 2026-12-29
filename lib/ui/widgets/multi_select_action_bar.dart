import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import 'liquid_bottom_bar.dart';
import 'liquid_glass_panel.dart' show kLiquidGlassBlurSigma;
import 'multi_select_action_dialog.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

/// 多选态专用底栏：4 个纯图标按钮（全选 / 反选 / 退出多选 / 更多）。
///
/// 替代原 [SelectionActionBar]（复制/剪切/重命名/全选/删除/更多 两行高栏）。
/// 视觉与普通态浏览操作栏一致：左右留白 16dp、44dp 高、[LiquidBarSurface]
/// 玻璃胶囊；「更多」点开 [MultiSelectActionDialog] 居中动作弹窗。
///
/// 默认作用于 [FileManagerProvider.selectedPaths]（浏览页）。分类页等
/// 自持选择状态的页面可传入 onXxx 回调接管四个按钮（见
/// media_category_screen 的 _buildSelectionBar）。
class MultiSelectActionBar extends StatelessWidget {
  final FileManagerProvider provider;
  final bool attached;

  /// 全选（默认 provider.selectAll）。分类页传「全选只选当前月份」逻辑。
  final VoidCallback? onSelectAll;

  /// 反选（默认 provider.invertSelection）。
  final VoidCallback? onInvertSelection;

  /// 退出多选（默认 provider.clearSelection）。
  final VoidCallback? onExitSelection;

  /// 「更多」（默认打开 provider 版动作弹窗）。
  final VoidCallback? onMore;

  const MultiSelectActionBar({
    super.key,
    required this.provider,
    this.attached = false,
    this.onSelectAll,
    this.onInvertSelection,
    this.onExitSelection,
    this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final iconColor = scheme.primary;

    // ⚠️ 不自带 SafeArea（2026-12-19）：定位与普通浏览操作栏完全同源——
    // 由宿主页在 bottomNavigationBar 的 Column 里垫
    // 「底栏注入高度 − kLiquidNavTopGap」的空白，底沿精确落在 4-tab
    // 胶囊顶部、零间距紧贴（此前自带 SafeArea 会多抬高一个 topGap，
    // 且多选态隐藏 4-tab 时整栏悬浮在手势区上方，与普通态不一致）。
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LiquidBarSurface(
        borderRadius: attached
            ? const BorderRadius.vertical(top: Radius.circular(22))
            : BorderRadius.circular(22),
        bottomBorderOpacity: attached ? 0 : 1,
        blurSigma: kLiquidGlassBlurSigma,
        opacity: context.select<FileManagerProvider, double>(
          (p) => p.navBarOpacityFor(scheme.brightness),
        ),
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // 全选：done_all 为双勾，比单勾 tick_square 更直观表达"全部选中"
              IconButton(
                tooltip: L10n.of(context).ui_select_all,
                icon: Icon(Icons.done_all, color: iconColor),
                onPressed: onSelectAll ?? () => provider.selectAll(),
              ),
              // 反选：flip_to_front 表达"翻转选中状态"，与顶栏"互换左右窗口"
              // 的 arrow_swap_horizontal 双向箭头区分，避免混淆。
              IconButton(
                tooltip: L10n.of(context).ui_invert_selection,
                icon: Icon(Icons.flip_to_front, color: iconColor),
                onPressed:
                    onInvertSelection ?? () => provider.invertSelection(),
              ),
              // 退出多选（清除选择）
              IconButton(
                tooltip: L10n.of(context).ui_cancel,
                icon: Icon(Broken.close_circle, color: iconColor),
                onPressed: onExitSelection ?? () => provider.clearSelection(),
              ),
              // 更多：居中动作弹窗（标题用选中数，与长按项标题区分）
              IconButton(
                tooltip: L10n.of(context).ui_more,
                icon: Icon(Broken.more, color: iconColor),
                onPressed: onMore ??
                    () => MultiSelectActionDialog.show(
                          context,
                          provider,
                          title: L10n.of(context).selectedcount(
                            provider.selectedPaths.length,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
