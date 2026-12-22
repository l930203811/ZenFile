import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import '../../providers/media_provider.dart';
import '../../services/preferences_service.dart';
import '../widgets/persistent_nav_bar_scope.dart';
import '../widgets/quick_categories_grid.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'home_screen.dart';
import 'more_settings_screen.dart';
import 'internal_file_picker_screen.dart';
import '../widgets/circled_back_button.dart';

/// 「分类页设置」子页面：收纳作用于主屏幕（分类页）的全部设置项。
///
/// 纯 UI 重组（自原主列表 /「常规与行为」分流而来）：本页不持有任何新状态，
/// 读写仍是同一份 provider / 偏好存储。原「自定义快捷方式」对话框分隔线下方的
/// 分类页呈现设置（每行显示 / 卡片样式 / 添加快捷方式 / 拖动提示）已平铺迁入本页，
/// 对话框上半区为导航栏设置、下半区仅剩分类列表本身。
/// （原 selectionActionBarList 的「导航栏设置」入口与「隐藏操作栏文字」开关
/// 分别上移为顶层「导航栏与底栏」入口与 NavBarSettingsSheet 面板项，见
/// more_settings_screen.dart 主列表与 nav_bar_settings_sheet.dart。）
class CategorySettingsScreen extends StatelessWidget {
  const CategorySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fileManager = context.watch<FileManagerProvider>();
    final mediaProvider = context.watch<MediaProvider>();
    // 「导航栏常驻其他页面」：开启时本页（全屏路由）也显示与首页同款的底部
    // 4-tab —— 点击经 HomeScreen.pendingTabSwitch 回首页并切换到对应 tab；
    // 开关关闭时原样返回本页，行为与接入前一致。
    return PersistentNavBarScope(
      child: Scaffold(
      appBar: AppBar(
        title: Text(L10n.of(context).ui_settings_category_page),
        leading: const CircledBackButton(),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(top: 16, left: 16, right: 16, bottom: MediaQuery.paddingOf(context).bottom + 16),
          children: [
            // 分类页总开关：关闭后启动应用直接进浏览页，底部导航不再显示
            // 分类入口（IndexedStack 里的分类页仍在，只是不可达 = 不可见）。
            SettingsTile(
              icon: Broken.category,
              title: L10n.of(context).ui_category_page_enable,
              subtitle: L10n.of(context).ui_category_page_enable_desc,
              trailing: Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: fileManager.enableCategoryPage,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (val) => _setEnabled(context, val),
                ),
              ),
              trailingInteractive: true,
              onTap: () =>
                  _setEnabled(context, !fileManager.enableCategoryPage),
            ),

            // ===== 原「自定义快捷方式」对话框分隔线下方的分类页设置区 =====
            // 类别开关列表（系统 / 存储 / 空间 / 下载 / 音频 / 视频 / 图片 …）：
            // 上次迁移漏掉的就是这批由对话框 itemBuilder 渲染的列表项，现补齐。
            _buildCategoryToggleList(context, mediaProvider),
            // ===== 每行显示（2 / 3 / 4 列）=====
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.of(context).ui_columns_per_row,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                      ),
                    ),
                    child: DropdownButton<int>(
                      value: fileManager.categoriesGridColumns,
                      isDense: true,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down),
                      borderRadius: BorderRadius.circular(8),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 2,
                          child: Text(L10n.of(context).ui_2columns),
                        ),
                        DropdownMenuItem(
                          value: 3,
                          child: Text(L10n.of(context).ui_3columns),
                        ),
                        DropdownMenuItem(
                          value: 4,
                          child: Text(L10n.of(context).ui_4columns),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          fileManager.setCategoriesGridColumns(val);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            // ===== 分类卡片样式（底框 + 边框 / 极简 / 列表）=====
            // 0/1 只切换分类页网格卡片的**装饰层**（底色 / 边框 / 阴影），
            // 图标、标题、计数与说明一律保留；2 = 列表样式，整个网格
            // 变为纵向单列行（左图标 + 名称、右侧计数）。默认极简。
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.of(context).ui_category_card_style,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                      ),
                    ),
                    child: DropdownButton<int>(
                      value: fileManager.categoryCardStyle,
                      isDense: true,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down),
                      borderRadius: BorderRadius.circular(8),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 0,
                          child: Text(L10n.of(context).ui_category_card_style_filled),
                        ),
                        DropdownMenuItem(
                          value: 1,
                          child: Text(L10n.of(context).ui_category_card_style_minimal),
                        ),
                        DropdownMenuItem(
                          value: 2,
                          child: Text(L10n.of(context).ui_category_card_style_list),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          fileManager.setCategoryCardStyle(val);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            // ===== 添加文件 / 文件夹快捷方式 =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
              child: OutlinedButton.icon(
                icon: const Icon(Broken.add, size: 20),
                label: Text(
                  L10n.of(context).msg944d5ecd,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  foregroundColor: theme.colorScheme.primary,
                  side: BorderSide(
                    color: theme.colorScheme.primary.withValues(
                      alpha: 0.5,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () async {
                  final paths = await InternalFilePickerScreen.show(
                    context,
                    rootPath: fileManager.rootPath,
                  );
                  if (paths != null && paths.isNotEmpty) {
                    for (final p in paths) {
                      context.read<MediaProvider>().addCustomShortcut(p);
                    }
                  }
                },
              ),
            ),
            // 「长按图标拖动排列分类图标」提示：原紧贴对话框分类列表上方，
            // 现分类页呈现设置集中到本页，拖拽排序仍在分类页/对话框内进行，
            // 故保留此提示以说明列表项可长按拖动。
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 4.0,
                vertical: 4.0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  L10n.of(context).msg445a43cb,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  /// 类别开关列表：原「自定义快捷方式」对话框分隔线**下方**由
  /// ReorderableListView.itemBuilder 渲染的类别项（系统 / 存储 / 空间 / 下载 /
  /// 音频 / 视频 / 图片 …）。上次迁移只搬了 header 里的呈现设置，漏掉了这批
  /// 列表项，故这里用对话框同款 [CategoryItemWidget] 完整复现——读写仍是
  /// 同一份 provider / 偏好，与分类页网格双向同步；长按拖动、开关、重命名、
  /// 删除自定义项功能一并保留。系统入口标记（__sys_*__）不属于「类别开关」，
  /// 且原对话框用另一套组件渲染，这里跳过。
  Widget _buildCategoryToggleList(
    BuildContext context,
    MediaProvider provider,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categoriesMap = QuickCategoriesGrid.getAllCategoriesMap(
      context,
      isDark,
      (index) {},
    );
    final fullOrder = PreferencesService.resolveFullOrder(
      provider.categoryOrder,
    );
    final activeCats = provider.activeCategories;
    // 仅保留 categoriesMap 中的真实分类项（过滤系统入口标记）。
    final items = fullOrder
        .where((key) => categoriesMap.containsKey(key))
        .toList();

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex -= 1;
        final order = List<String>.from(items);
        if (oldIndex < 0 || oldIndex >= order.length) return;
        final moved = order.removeAt(oldIndex);
        order.insert(newIndex.clamp(0, order.length), moved);
        provider.setCategoryOrder(order);
        // 同步 fullOrder：系统入口维持尾部，分类部分写回新顺序。
        final sysEntries = PreferencesService.resolveFullOrder(order)
            .where((k) => PreferencesService.isSysEntryKey(k))
            .toList();
        PreferencesService.saveFullGridOrder([...order, ...sysEntries]);
      },
      itemBuilder: (context, index) {
        final key = items[index];
        final cat = categoriesMap[key]!;
        return Material(
          key: ValueKey(key),
          color: Colors.transparent,
          child: CategoryItemWidget(
            label: key,
            cat: cat,
            isEnabled: activeCats.contains(key),
            provider: provider,
            index: index,
          ),
        );
      },
    );
  }

  /// 应用分类页总开关。关闭时若首页正停在分类页（本页盖在首页之上的全屏
  /// 路由），经跨路由请求回首页并落到浏览页；开启无需额外处理（底栏经
  /// provider select 订阅即时恢复分类 tab）。
  void _setEnabled(BuildContext context, bool val) {
    context.read<FileManagerProvider>().setEnableCategoryPage(val);
    if (!val) HomeScreen.requestCrossRouteTabSwitch(1);
  }
}
