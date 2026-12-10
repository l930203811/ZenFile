import 'package:flutter/material.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import '../../models/category_filter_type.dart';

class SortModal {
  static void show(BuildContext context, FileManagerProvider provider) {
    final theme = Theme.of(context);
    // 在弹窗外取 MediaQuery：showModalBottomSheet 内部默认会 removePadding(top)，
    // 在 builder 里再取顶部安全区会失真。
    final media = MediaQuery.of(context);
    final size = media.size;
    final viewPadding = media.viewPadding;
    // 低分辨率 / 低 dpi 机型（如部分华为）可用高度很小，内容必须压缩间距，
    // 否则即使能滚也容易从底部系统手势区起手，表现为「拉不到底」。
    final compact = size.height < 760;
    bool isAppearanceExpanded = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // 低屏高机型关闭弹窗自身的纵向拖动：它与内部 SingleChildScrollView
      // 争抢手势，会导致列表滚不动；关闭后由 X 按钮 / 点外部关闭。
      // 正常屏高机型保留原有下拉关闭手感。
      enableDrag: !compact,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) {
        // 华为等手势导航机型：底部系统手势区会盖住弹窗最后一项，且从该区域
        // 上滑会被系统「返回桌面」手势抢走，表现为「拉不到底 / 最后一项看不见」。
        // 透明手势条机型 viewPadding.bottom=0，但手势区客观存在，所以保底 20 +
        // 20，把最后一项抬到手势区之上。
        final systemBottom = viewPadding.bottom;
        final bottomPadding = (systemBottom > 20.0 ? systemBottom : 20.0) + 20.0;
        // 紧凑间距：低屏高机型减少纵向占位，尽量一屏放下；仍放不下时靠滚动兜底。
        final shortGap = compact ? 8.0 : 12.0;
        final midGap = compact ? 12.0 : 16.0;
        final longGap = compact ? 14.0 : 20.0;
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                // 不再固定 0.92×屏高：按可用高度撑满，给滚动区最大可视面积。
                maxHeight: (size.height - viewPadding.top - 8.0).clamp(240.0, double.infinity),
              ),
              child: SingleChildScrollView(
                // 保留原有回弹手感，同时保证内容不足一屏时也可滚动，避免
                // 低端机因 ScrollPhysics 判定边界而卡住。
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, compact ? 14.0 : 20.0, 24, bottomPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(L10n.of(context).msg97301f64, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, fontSize: compact ? 20.0 : null)),
                          IconButton(icon: const Icon(Broken.close_circle), onPressed: () => Navigator.pop(context)),
                        ],
                      ),
                      SizedBox(height: midGap),
                      Text(L10n.of(context).ui_layout_mode, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      SizedBox(height: shortGap),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                provider.setGridView(false);
                                setStateModal(() {});
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: compact ? 8.0 : 12.0),
                                decoration: BoxDecoration(
                                  color: !provider.isGridView ? theme.colorScheme.primary : theme.colorScheme.surfaceVariant,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Broken.row_vertical, color: !provider.isGridView ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface),
                                    const SizedBox(width: 8),
                                    Text(L10n.of(context).msg829cb1dd, style: TextStyle(fontWeight: FontWeight.bold, color: !provider.isGridView ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InkWell(
                              onTap: () {
                                provider.setGridView(true);
                                setStateModal(() {});
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: compact ? 8.0 : 12.0),
                                decoration: BoxDecoration(
                                  color: provider.isGridView ? theme.colorScheme.primary : theme.colorScheme.surfaceVariant,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Broken.element_3, color: provider.isGridView ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface),
                                    const SizedBox(width: 8),
                                    Text(L10n.of(context).ui_grid_view, style: TextStyle(fontWeight: FontWeight.bold, color: provider.isGridView ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: longGap),
                      Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.1)),
                          ),
                          child: ExpansionTile(
                            initiallyExpanded: isAppearanceExpanded,
                            onExpansionChanged: (exp) {
                              isAppearanceExpanded = exp;
                            },
                            leading: Icon(Broken.setting_2, color: theme.colorScheme.primary),
                            title: Text(L10n.of(context).msg0a4ebb8d, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                            childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(L10n.of(context).msg88062f93, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                                  Text('${(provider.iconScale * 100).round()}%', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                                ],
                              ),
                              Slider(
                                value: provider.iconScale,
                                min: 0.7,
                                max: 1.5,
                                divisions: 8,
                                activeColor: theme.colorScheme.primary,
                                onChanged: (val) {
                                  provider.setIconScale(val);
                                  setStateModal(() {});
                                },
                              ),
                              SizedBox(height: shortGap),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(L10n.of(context).msga7c781f5, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                                  Text('${(provider.itemPaddingMultiplier * 100).round()}%', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                                ],
                              ),
                              Slider(
                                value: provider.itemPaddingMultiplier,
                                min: -0.5,
                                max: 2.0,
                                divisions: 25,
                                activeColor: theme.colorScheme.primary,
                                onChanged: (val) {
                                  provider.setItemPaddingMultiplier(val);
                                  setStateModal(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: shortGap),
                      Text(L10n.of(context).ui_filter_by_category, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      SizedBox(height: shortGap),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: CategoryFilterType.values.map((type) {
                          return _buildFilterChip(
                            context,
                            provider,
                            setStateModal,
                            type,
                          );
                        }).toList(),
                      ),
                      SizedBox(height: compact ? 6.0 : 8.0),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  L10n.of(context).ui_remember_filter,
                                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  L10n.of(context).msg_remember_filter_desc,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                            Switch.adaptive(
                              value: provider.rememberCategoryFilter,
                              activeColor: theme.colorScheme.primary,
                              onChanged: (val) {
                                provider.setRememberCategoryFilter(val);
                                setStateModal(() {});
                              },
                            ),
                        ],
                      ),
                      SizedBox(height: shortGap),
                      Text(L10n.of(context).msga2946a1a, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      SizedBox(height: shortGap),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).ui_name_asc, FileSortType.nameAsc),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).za, FileSortType.nameDesc),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).ui_newest, FileSortType.dateNewest),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).ui_oldest, FileSortType.dateOldest),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).msg2e2a26bb, FileSortType.sizeLargest),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).ui_size_small, FileSortType.sizeSmallest),
                          _buildSortChip(context, provider, setStateModal, L10n.of(context).ui_type, FileSortType.type),
                        ],
                      ),
                      SizedBox(height: longGap),
                      Container(
                        padding: EdgeInsets.all(compact ? 12.0 : 16.0),
                        decoration: BoxDecoration(
                          color: provider.isFolderOverrideEnabled(provider.currentPath)
                              ? theme.colorScheme.primary.withValues(alpha: 0.08)
                              : theme.colorScheme.surfaceVariant.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: provider.isFolderOverrideEnabled(provider.currentPath)
                                ? theme.colorScheme.primary.withValues(alpha: 0.25)
                                : theme.dividerColor.withValues(alpha: 0.08),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Broken.folder_favorite,
                              color: provider.isFolderOverrideEnabled(provider.currentPath)
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                              size: 24,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.of(context).msgf437ace4,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    L10n.of(context).msg4dfc167a,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: provider.isFolderOverrideEnabled(provider.currentPath),
                              activeColor: theme.colorScheme.primary,
                              onChanged: (val) {
                                provider.setFolderOverrideEnabled(provider.currentPath, val);
                                setStateModal(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Widget _buildSortChip(
    BuildContext context,
    FileManagerProvider provider,
    void Function(void Function()) setStateModal,
    String label,
    FileSortType type,
  ) {
    final theme = Theme.of(context);
    final isSelected = provider.sortType == type;
    return InkWell(
      onTap: () {
        provider.setSortType(type);
        setStateModal(() {});
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.25) : theme.dividerColor.withValues(alpha: 0.08),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface.withValues(alpha: 0.8),
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  static Widget _buildFilterChip(
    BuildContext context,
    FileManagerProvider provider,
    void Function(void Function()) setStateModal,
    CategoryFilterType type,
  ) {
    final theme = Theme.of(context);
    final isSelected = type == CategoryFilterType.none
        ? !provider.isCategoryFilterActive
        : provider.isCategoryFilterSelected(type);
    return InkWell(
      onTap: () {
        provider.toggleCategoryFilter(type);
        setStateModal(() {});
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.25) : theme.dividerColor.withValues(alpha: 0.08),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              type.icon,
              size: 14,
              color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 6),
            Text(
              type.label(context),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}