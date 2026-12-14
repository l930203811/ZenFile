import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/utils.dart';
import '../widgets/quick_categories_grid.dart';
import '../widgets/nav_bar_settings_sheet.dart';
import '../widgets/persistent_nav_bar_scope.dart';
import '../../services/preferences_service.dart';
import '../../services/heif_image_provider.dart';
import '../../services/cache_clean_service.dart';
import '../../services/app_manager_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'internal_file_picker_screen.dart';
import 'backup_settings_screen.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../../main.dart';
import '../../services/root_shizuku_service.dart';
import '../../services/virus_total_service.dart';
import 'virus_total_settings_screen.dart';
import 'security_settings_screen.dart';
import 'category_settings_screen.dart';
import 'browse_settings_screen.dart';
import '../widgets/circled_back_button.dart';

class MoreSettingsScreen extends StatefulWidget {
  /// 是否作为首页 IndexedStack 的**内嵌页面**（底部导航第 4 项）渲染。
  ///
  /// - `false`（默认）：全屏路由页，带返回箭头（抽屉「个性化设置」走这条）。
  /// - `true`：内嵌页 —— 非搜索态**不显示返回箭头**（没有可 pop 的路由，箭头会误
  ///   把整个首页 pop 掉），且必须 `Scaffold.primary: false` + `AppBar.primary: false`：
  ///   首页顶部栏在 `Scaffold.body` 里、body 不去掉状态栏 padding，内层 AppBar 若仍
  ///   `primary` 会再吃一次状态栏高度并铺成一条 surface 色背景带（项目铁律）。
  const MoreSettingsScreen({
    super.key,
    this.embedded = false,
    this.initialQuery,
    this.searchRequestId = 0,
    this.onSearchActiveChanged,
  });

  final bool embedded;

  /// 内嵌模式下把「搜索态」上报宿主：搜索中按返回只退出搜索，宿主不该再触发
  /// 「再按一次退出」（嵌套 PopScope 的 onPopInvoked 会被全部调用）。
  final ValueChanged<bool>? onSearchActiveChanged;

  /// 由全局搜索「在设置中搜索」注入的初始查询词（null / 空串 = 不进入搜索态）。
  ///
  /// 设置页自身**不再提供搜索入口**（v2.1.7 移除 AppBar 搜索按钮）：搜索统一走
  /// 全局搜索，命中后把查询词注入本页过滤 —— 这样「设置页各二级页里的开关」也能
  /// 被搜到，而不必为上百个条目手工维护一份搜索索引。
  final String? initialQuery;

  /// 外部搜索请求序号：**每请求一次自增**。据此判断「即使查询词与上次相同也要重新
  /// 进入搜索态」（用户可能已经手动退出过搜索）。
  final int searchRequestId;

  @override
  State<MoreSettingsScreen> createState() => _MoreSettingsScreenState();
}

class _MoreSettingsScreenState extends State<MoreSettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  /// 统一切换搜索态：内嵌模式下同步上报宿主，避免返回键被 home_screen 二次处理。
  void _setSearching(bool value) {
    if (_isSearching != value) {
      widget.onSearchActiveChanged?.call(value);
    }
    setState(() {
      _isSearching = value;
    });
  }

  @override
  void initState() {
    super.initState();
    _applyExternalQuery();
    _loadShizukuStatus();
  }

  // —— Root/Shizuku 可用性（原 APK 安装子页逻辑随迁）——
  // 决定搜索态「静默安装」开关是否可启用，与「通用设置」子页同一判定。
  RootShizukuStatus? _shizukuStatus;

  Future<void> _loadShizukuStatus() async {
    final status = await RootShizukuService.checkStatus();
    if (mounted) setState(() => _shizukuStatus = status);
  }

  bool get _canSilentInstall {
    final s = _shizukuStatus;
    if (s == null) return false;
    return s.isRootAvailable ||
        (s.isShizukuAvailable && s.shizukuPermissionGranted);
  }

  @override
  void didUpdateWidget(covariant MoreSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 请求序号变化即重新应用（查询词相同也要重新进入搜索态）。
    if (widget.searchRequestId != oldWidget.searchRequestId) {
      _applyExternalQuery();
    }
  }

  /// 应用全局搜索注入的查询词：进入搜索态并过滤出匹配的设置项。
  ///
  /// 不在这里 setState —— 直接赋值字段，本次 build 即生效；[initState] 里也不允许
  /// setState。（onSearchActiveChanged 只是让宿主记录状态，宿主不应在此时重建。）
  void _applyExternalQuery() {
    final query = widget.initialQuery;
    if (query == null || query.isEmpty) return;
    _searchQuery = query;
    _searchController.text = query;
    _isSearching = true;
    widget.onSearchActiveChanged?.call(true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _shouldShow(String title, String subtitle) {
    if (_searchQuery.isEmpty) return true;
    final query = _searchQuery.toLowerCase();
    return title.toLowerCase().contains(query) ||
        subtitle.toLowerCase().contains(query);
  }

  bool _shouldShowHeader(List<bool> visibilities) {
    if (_searchQuery.isEmpty) return true;
    return visibilities.contains(true);
  }

  // 「三点禁用尾部信息」的文案与选择弹窗已随「浏览页设置」迁至
  // browse_settings_screen.dart（getTrailingInfoTypeLabel /
  // showTrailingInfoTypePickerDialog），此处经 import 直接复用。

  Widget _buildCategoryCard(
    BuildContext context,
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget targetScreen,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: theme.colorScheme.surface.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.primary, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          size: 22,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => targetScreen),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fileManager = context.watch<FileManagerProvider>();

    // ===== 全局搜索过滤（v2.2 设置页重组）=====
    // 设置项已按「通用 / 分类页 / 浏览页 / 导航栏与底栏」四个子页面（区）重新
    // 分组，搜索态沿用旧模式：命中的条目平铺内联展示，按新分组加小标题。
    // 各条目的 prefs key / provider 读写不变，这里只调整分组归属。
    final languageVis = _shouldShow(
      L10n.of(context).ui_language,
      _getCurrentLocaleName(context, PreferencesService.getAppLocale()),
    );
    final defaultBrowseVis = _shouldShow(
      L10n.of(context).msga432d127,
      L10n.of(context).msge1157984,
    );
    final swipeModeVis = _shouldShow(
      L10n.of(context).msgd48a082d,
      L10n.of(context).msgae1854a2,
    );
    final rememberLastFolderVis = _shouldShow(
      L10n.of(context).msg59c7debc,
      L10n.of(context).msgd1591ba4,
    );
    final use24HourVis = _shouldShow(
      L10n.of(context).ui_use_24h_format,
      L10n.of(context).ampm24,
    );
    final hideTimeDateVis = _shouldShow(
      L10n.of(context).msg25ee6612,
      L10n.of(context).msg337359a6,
    );
    final mediaPreviewsVis = _shouldShow(
      L10n.of(context).ui_show_media_previews,
      L10n.of(context).msg57736228,
    );
    final skipDialogVis = _shouldShow(
      L10n.of(context).msg6fdc09ac,
      L10n.of(context).msg0a4b0442,
    );
    final resetViewersVis = _shouldShow(
      L10n.of(context).ui_reset_default_viewers,
      L10n.of(context).msg50923c95,
    );

    // —— APK 安装（原独立子页迁入「通用设置」，搜索态归入通用组）——
    // 匹配串除各自标题外并入组名「APK 安装设置」：直接搜组名也能带出整组条目。
    final apkGroupTitle = L10n.of(context).vt_install_settings_title;
    final silentInstallVis = _shouldShow(
      L10n.of(context).vt_silent_install,
      apkGroupTitle,
    );
    final keepApkVis = _shouldShow(L10n.of(context).vt_keep_apk, apkGroupTitle);
    final securityScanVis = _shouldShow(
      L10n.of(context).vt_settings_title,
      apkGroupTitle,
    );
    final apkOpenModeVis = _shouldShow(
      L10n.of(context).apk_open_mode_title,
      apkGroupTitle,
    );
    final transferModeVis = _shouldShow(
      L10n.of(context).transfer_mode_title,
      L10n.of(context).transfer_mode_desc,
    );

    final accentColorVis = _shouldShow(
      L10n.of(context).msg1b9633fe,
      _getAccentColorLabel(context, fileManager.accentColorOption),
    );
    final folderIconVis = _shouldShow(
      L10n.of(context).msg64db4c2d,
      _getFolderIconLabel(context, fileManager.folderIconOption),
    );
    final amoledVis = _shouldShow(
      L10n.of(context).amoled1,
      L10n.of(context).amoled2,
    );
    final appIconVis = _shouldShow(
      L10n.of(context).ui_app_icon,
      _getAppIconLabel(context, fileManager.activeAppIcon),
    );
    final typographyVis = _shouldShow(
      L10n.of(context).msg5228b59f,
      _getFontFamilyLabel(context, fileManager.fontFamilyOption),
    );

    // —— 通用设置：语言 / 主题外观 / 通用行为 / 时间日期 / 媒体与默认操作 / APK 安装 ——
    final generalGroupList = [
      languageVis,
      defaultBrowseVis,
      swipeModeVis,
      rememberLastFolderVis,
      use24HourVis || hideTimeDateVis,
      accentColorVis,
      folderIconVis,
      amoledVis,
      appIconVis,
      typographyVis,
      mediaPreviewsVis,
      skipDialogVis,
      resetViewersVis,
      silentInstallVis,
      keepApkVis,
      securityScanVis,
      apkOpenModeVis,
      transferModeVis,
    ];

    // —— 分类页设置：主屏幕自定义 ——
    final customizeShortcutsVis = _shouldShow(
      L10n.of(context).msge7d18d73,
      L10n.of(context).msg036fe6a4,
    );
    final categoryGroupList = [customizeShortcutsVis];

    // —— 浏览页设置：文件浏览器与导航 + 列表与布局样式 ——
    final showAddressBarVis = _shouldShow(
      L10n.of(context).msg26e4c5d6,
      L10n.of(context).windows1,
    );
    final showFloatingVis = _shouldShow(
      L10n.of(context).ui_show_action_bar,
      L10n.of(context).msg11b1ec65,
    );
    final showHiddenVis = _shouldShow(
      L10n.of(context).msg124d9054,
      L10n.of(context).msg7e7765b6,
    );
    final autoOpenCreatedVis = _shouldShow(
      L10n.of(context).auto_open_created_folder,
      L10n.of(context).auto_open_created_folder_desc,
    );
    final highlightFolderVis = _shouldShow(
      L10n.of(context).msgd33e3082,
      L10n.of(context).msgdd69671b,
    );
    final multipleTabsVis = _shouldShow(
      L10n.of(context).ui_enable_multi_tabs,
      L10n.of(context).msg4b0a7063,
    );
    final splitScreenVis = _shouldShow(
      L10n.of(context).ui_enable_split_screen,
      L10n.of(context).msgf04ac00d,
    );
    final dragDropVis = _shouldShow(
      L10n.of(context).ui_enable_drag_drop,
      L10n.of(context).msgad54815d,
    );
    final confirmDragVis =
        fileManager.enableDragDrop &&
        _shouldShow(
          L10n.of(context).ui_confirm_drag_drop,
          L10n.of(context).msg5dff8f2d,
        );
    final folderFileCountVis = _shouldShow(
      L10n.of(context).msg86f3d70f,
      L10n.of(context).msg40e9c325,
    );
    final folderContentsVis = _shouldShow(
      L10n.of(context).ui_show_folder_contents_count,
      L10n.of(context).msga517863e,
    );
    final folderSizesVis = _shouldShow(
      L10n.of(context).ui_show_folder_size,
      L10n.of(context).msg59a24fcb,
    );
    final adaptiveNamesVis = _shouldShow(
      L10n.of(context).ui_adaptive_multiline_names,
      L10n.of(context).msg1eda8a50,
    );
    final hideActionButtonsVis = _shouldShow(
      L10n.of(context).ui_show_action_menu_buttons,
      L10n.of(context).ui_action_menu_subtitle,
    );

    final browseGroupList = [
      showAddressBarVis,
      showFloatingVis,
      showHiddenVis,
      autoOpenCreatedVis,
      highlightFolderVis,
      multipleTabsVis,
      splitScreenVis,
      dragDropVis,
      confirmDragVis,
      folderFileCountVis,
      folderContentsVis,
      folderSizesVis,
      adaptiveNamesVis,
      hideActionButtonsVis,
    ];

    // —— 导航栏与底栏：面板入口 + 并入面板的三个开关（隐藏导航标签 /
    //    隐藏安卓导航栏 / 隐藏操作栏文字）。「隐藏导航标签」与旧版一致，
    //    不参与过滤、始终展示，故用 true 占位保证分组标题可见性判断正确。
    // 入口标题已改为「导航栏设置」（issue #42），过滤用的标题必须同步，
    // 否则在设置里搜索「导航栏」会匹配不到这一项。
    final navBarVis = _shouldShow(
      L10n.of(context).ui_nav_bar_settings,
      L10n.of(context).msg309e2a28,
    );
    final hideNavBarVis = _shouldShow(
      L10n.of(context).msga1fbf3c6,
      L10n.of(context).msg02dddc02,
    );
    final hideActionTextVis = _shouldShow(
      L10n.of(context).ui_hide_action_text,
      L10n.of(context).msg9b7639ac,
    );
    final navGroupList = [navBarVis, true, hideNavBarVis, hideActionTextVis];

    final hasAnyMatch =
        generalGroupList.contains(true) ||
        categoryGroupList.contains(true) ||
        browseGroupList.contains(true) ||
        navGroupList.contains(true);

    return PopScope(
      canPop: !_isSearching,
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_isSearching) {
          _searchQuery = '';
          _searchController.clear();
          _setSearching(false);
        }
      },
      child: Scaffold(
        // 内嵌时不能吃状态栏 padding（首页顶部栏在 body 里），否则顶部多一条背景带。
        primary: !widget.embedded,
        appBar: AppBar(
          // 同上：AppBar.primary 为 true 会把工具栏包进 SafeArea，再加一次状态栏高度。
          primary: !widget.embedded,
          // 内嵌页对齐传输页样式：标题由 body 内的大字渲染，AppBar 收缩到 0 高并去底
          // 色，否则顶部会多出一条 surface 色背景带、标题字号/位置也与其他页不一致。
          // 搜索态仍需完整 AppBar（输入框 + 退出按钮），故只在「内嵌且非搜索」时收缩。
          toolbarHeight: (widget.embedded && !_isSearching) ? 0 : null,
          backgroundColor: widget.embedded ? Colors.transparent : null,
          surfaceTintColor: widget.embedded ? Colors.transparent : null,
          scrolledUnderElevation: widget.embedded ? 0 : null,
          // 内嵌页没有可 pop 的路由，禁用自动返回箭头，避免误 pop 掉整个首页。
          automaticallyImplyLeading: false,
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: L10n.of(context).msgead3e5c5,
                    border: InputBorder.none,
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                )
              : Text(L10n.of(context).ui_personalize_settings),
          // 内嵌页（第 4 页）：非搜索态隐藏返回箭头（无处可返回）；搜索态保留，
          // 用它退出搜索。自动返回箭头已在上面显式关闭。
          leading: (widget.embedded && !_isSearching)
              ? null
              : IconButton(
                  icon: const Icon(Broken.arrow_left),
                  onPressed: () {
                    if (_isSearching) {
                      _searchQuery = '';
                      _searchController.clear();
                      _setSearching(false);
                    } else {
                      Navigator.pop(context);
                    }
                  },
                ),
          // 注意：此处**不再提供「进入搜索」的按钮**（v2.1.7 起移除）。
          // 搜索统一由全局搜索发起（命中设置项 → 「在设置中搜索」→ 经 initialQuery
          // 注入本页），避免两套搜索入口；这里只保留搜索态下的「关闭过滤」按钮。
          actions: [
            if (_isSearching)
              IconButton(
                icon: const Icon(Icons.clear_rounded),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                  });
                  _setSearching(false);
                },
              ),
          ],
        ),
        body: SafeArea(
          // 内嵌在第 4 个 tab 里时**不吃底部安全区**：HomeScreen 开了 extendBody，
          // 这里拿到的是「底栏总高」（约 80dp）。若默认把它吃掉，列表会在 4-tab
          // 上沿一刀切断，卡片边框紧贴着胶囊画成半个方框 —— 用户看到的就是
          // 「导航栏多层嵌套」。改为让列表穿到底栏后面，底部留白统一由
          // ListView 的 padding（paddingOf.bottom + 16）负责，与浏览页一致。
          bottom: !widget.embedded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 内嵌页（第 4 页）大标题已上移至 home_screen 的全屏头部
              // （圆圈返回 + 标题），这里不再重复渲染（搜索态不受影响）。
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: 16,
                    left: 16,
                    right: 16,
                    bottom: MediaQuery.paddingOf(context).bottom + 16,
                  ),
                  // ↑ paddingOf（按 aspect 订阅）：整取 MediaQuery.of 会订阅整份 MediaQueryData，
                  // 键盘 Insets 动画期间本页（IndexedStack 常驻 tab）会每帧重建全部设置卡片。
                  children: [
                    if (_searchQuery.isEmpty) ...[
                      // ===== 主列表（v2.2 重组后）=====
                      // 四个分区入口 + 原样保留的顶层入口。原「语言」「外观与主题」
                      // 「文件浏览器选项」「列表与布局样式」「媒体偏好」独立入口全部并入
                      // 前三个子页面；「常规与行为」取消（各项分流至通用/分类页/浏览页/
                      // 导航栏与底栏）。
                      // 「APK 安装设置」顶层入口已迁入「通用设置」新手风琴组（主列表
                      // 由 8 个入口减为 7 个），四个设置项与 prefs 读写逻辑原样随迁。
                      _buildCategoryCard(
                        context,
                        theme,
                        icon: Broken.setting_2,
                        title: L10n.of(context).ui_settings_general,
                        subtitle: L10n.of(context).ui_settings_general_desc,
                        targetScreen: const GeneralSettingsScreen(),
                      ),
                      _buildCategoryCard(
                        context,
                        theme,
                        icon: Broken.category,
                        title: L10n.of(context).ui_settings_category_page,
                        subtitle: L10n.of(
                          context,
                        ).ui_settings_category_page_desc,
                        targetScreen: const CategorySettingsScreen(),
                      ),
                      _buildCategoryCard(
                        context,
                        theme,
                        icon: Broken.folder_open,
                        title: L10n.of(context).ui_settings_browse_page,
                        subtitle: L10n.of(context).ui_settings_browse_page_desc,
                        targetScreen: const BrowseSettingsScreen(),
                      ),
                      SettingsTile(
                        icon: Broken.menu,
                        // 顶层「导航栏设置」入口：直接打开统一设置面板
                        // （NavBarSettingsSheet），面板内含显示/位置/不透明度/常驻 Tab
                        // 与三个迁移来的文字/标签开关。
                        title: L10n.of(context).ui_settings_nav_and_bar,
                        // 副标题同时表达「开 / 关」与「位置」：关闭时复用通用的「关闭 / Off」
                        // 文案（crypt_filename_enc_off，与其 crypt 用途无关），免得为 10 种语言新增键。
                        subtitle: !fileManager.bottomNavBarEnabled
                            ? L10n.of(context).crypt_filename_enc_off
                            : (fileManager.showBottomActionBar
                                  ? L10n.of(context).msg8c414b06
                                  : L10n.of(context).msge34c23ff),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        onTap: () => NavBarSettingsSheet.show(context),
                      ),
                      // （原「文件操作与查看器」子页已移除：唯一剩余项「删除文件确认」
                      // 迁入「通用设置 → 媒体与默认操作」，见 GeneralSettingsScreen。
                      //  原「APK 安装」顶层入口已迁入「通用设置 → APK 安装」手风琴组。）
                      SettingsTile(
                        icon: Broken.lock,
                        title: L10n.of(context).ui_security_settings,
                        subtitle: L10n.of(context).security_settings_subtitle,
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        onTap: () => SecuritySettingsScreen.show(context),
                      ),
                      SettingsTile(
                        icon: Broken.refresh_circle,
                        title: L10n.of(context).msgb4fbc92c,
                        subtitle: L10n.of(context).msg9edfaff3,
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BackupSettingsScreen(),
                          ),
                        ),
                      ),
                    ] else ...[
                      if (!hasAnyMatch) ...[
                        const SizedBox(height: 60),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Broken.search_normal,
                                  size: 40,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                L10n.of(context).ui_no_settings_found,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                L10n.of(context).msg99c9cc56,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        // ===== 搜索态分组一：通用设置 =====
                        // （原「常规与行为」+「外观与主题」+「媒体与默认操作」合并）
                        if (_shouldShowHeader(generalGroupList)) ...[
                          _buildSectionHeader(
                            theme,
                            L10n.of(context).ui_settings_general,
                          ),
                          if (languageVis)
                            SettingsTile(
                              icon: Broken.language_circle,
                              title: L10n.of(context).ui_language,
                              subtitle: _getCurrentLocaleName(
                                context,
                                PreferencesService.getAppLocale(),
                              ),
                              onTap: () => _showLanguagePickerDialog(context),
                            ),
                          if (defaultBrowseVis)
                            SettingsTile(
                              icon: Broken.folder_favorite,
                              title: L10n.of(context).msga432d127,
                              subtitle: fileManager.defaultToBrowseScreen
                                  ? L10n.of(context).msg2c8a394a
                                  : L10n.of(context).msg226fc6ae,
                              trailing: Icon(
                                Broken.arrow_right_3,
                                size: 18,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                              onTap: () =>
                                  _showDefaultHomeDialog(context, fileManager),
                            ),
                          if (swipeModeVis)
                            SettingsTile(
                              icon: Broken.arrow_swap,
                              title: L10n.of(context).msgd48a082d,
                              subtitle: fileManager.swipeMode == 'single'
                                  ? L10n.of(context).msgaac01f32
                                  : L10n.of(context).msgbc9bf336,
                              trailing: Icon(
                                Broken.arrow_right_3,
                                size: 18,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                              onTap: () =>
                                  _showSwipeModeDialog(context, fileManager),
                            ),
                          if (rememberLastFolderVis)
                            SettingsTile(
                              icon: Broken.folder_open,
                              title: L10n.of(context).msg59c7debc,
                              subtitle: L10n.of(context).msgd1591ba4,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.rememberLastFolder,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleRememberLastFolder(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleRememberLastFolder(),
                            ),
                          if (use24HourVis || hideTimeDateVis)
                            SettingsTile(
                              icon: Icons.access_time_rounded,
                              title: L10n.of(context).ui_time_date_format,
                              subtitle: _getTimeDateSubtitle(
                                context,
                                fileManager,
                              ),
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  // 开启=显示时间/日期（即 !hideTimeAndDate），关闭=隐藏
                                  value: !fileManager.hideTimeAndDate,
                                  activeColor: theme.colorScheme.primary,
                                  // 仅在「开启（显示）」时弹出设置面板；关闭不弹。
                                  onChanged: (val) {
                                    fileManager.setHideTimeAndDate(!val);
                                    if (val) {
                                      _showTimeDateFormatPicker(
                                        context,
                                        fileManager,
                                        theme,
                                      );
                                    }
                                  },
                                ),
                              ),
                              trailingInteractive: true,
                              onTap: () => _showTimeDateFormatPicker(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (accentColorVis)
                            SettingsTile(
                              icon: Broken.colorfilter,
                              title: L10n.of(context).msg1b9633fe,
                              subtitle: _getAccentColorLabel(
                                context,
                                fileManager.accentColorOption,
                              ),
                              onTap: () => _showThemePickerDialog(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (folderIconVis)
                            SettingsTile(
                              icon: FileUtils.getFolderIcon(
                                fileManager.folderIconOption,
                              ),
                              title: L10n.of(context).msg64db4c2d,
                              subtitle: _getFolderIconLabel(
                                context,
                                fileManager.folderIconOption,
                              ),
                              onTap: () => _showFolderIconPickerDialog(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (amoledVis)
                            SettingsTile(
                              icon: Broken.moon,
                              title: L10n.of(context).amoled1,
                              subtitle: L10n.of(context).amoled2,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.amoledMode,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleAmoledMode(),
                                ),
                              ),
                              onTap: () => fileManager.toggleAmoledMode(),
                            ),
                          if (appIconVis)
                            SettingsTile(
                              icon: Broken.category,
                              title: L10n.of(context).ui_app_icon,
                              subtitle: _getAppIconLabel(
                                context,
                                fileManager.activeAppIcon,
                              ),
                              onTap: () => _showAppIconPickerDialog(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (typographyVis)
                            SettingsTile(
                              icon: Broken.text,
                              title: L10n.of(context).msg5228b59f,
                              subtitle: _getFontFamilyLabel(
                                context,
                                fileManager.fontFamilyOption,
                              ),
                              onTap: () => _showFontFamilyPickerDialog(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (mediaPreviewsVis)
                            SettingsTile(
                              icon: Broken.image,
                              title: L10n.of(context).ui_show_media_previews,
                              subtitle: L10n.of(context).msg57736228,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showMediaPreviews,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleMediaPreviews(),
                                ),
                              ),
                              onTap: () => fileManager.toggleMediaPreviews(),
                            ),
                          if (skipDialogVis)
                            SettingsTile(
                              icon: Broken.setting_3,
                              title: L10n.of(context).msg6fdc09ac,
                              subtitle: L10n.of(context).msg0a4b0442,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.skipOpenWithDialog,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleSkipOpenWithDialog(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleSkipOpenWithDialog(),
                            ),
                          if (resetViewersVis)
                            SettingsTile(
                              icon: Broken.refresh_2,
                              title: L10n.of(context).ui_reset_default_viewers,
                              subtitle: L10n.of(context).msg50923c95,
                              onTap: () async {
                                await PreferencesService.clearAllDefaultOpenActions();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        L10n.of(context).msg72b1f919,
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              },
                            ),
                          // —— APK 安装四项（原独立子页迁入「通用设置」手风琴组，
                          //    搜索态保留内联条目以便检索；值直接读写
                          //    PreferencesService 同一份 key，与子页共享落盘）——
                          if (silentInstallVis)
                            SettingsTile(
                              icon: Icons.install_mobile_rounded,
                              title: L10n.of(context).vt_silent_install,
                              subtitle: _canSilentInstall
                                  ? L10n.of(context).vt_silent_install_ready
                                  : L10n.of(context).vt_silent_install_requires,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: PreferencesService.getSilentInstall(),
                                  activeColor: theme.colorScheme.primary,
                                  // 未获取 Root/Shizuku 时开关禁用（与子页 enabled 判定一致）
                                  onChanged: _canSilentInstall
                                      ? (val) {
                                          PreferencesService.saveSilentInstall(
                                            val,
                                          );
                                          setState(() {});
                                        }
                                      : null,
                                ),
                              ),
                              trailingInteractive: true,
                            ),
                          if (keepApkVis)
                            SettingsTile(
                              icon: Icons.save_alt_rounded,
                              title: L10n.of(context).vt_keep_apk,
                              subtitle: L10n.of(context).vt_keep_apk_desc,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value:
                                      PreferencesService.getKeepApkAfterInstall(),
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (val) {
                                    PreferencesService.saveKeepApkAfterInstall(
                                      val,
                                    );
                                    setState(() {});
                                  },
                                ),
                              ),
                              onTap: () {
                                PreferencesService.saveKeepApkAfterInstall(
                                  !PreferencesService.getKeepApkAfterInstall(),
                                );
                                setState(() {});
                              },
                            ),
                          if (securityScanVis)
                            SettingsTile(
                              icon: Icons.security_rounded,
                              title: L10n.of(context).vt_settings_title,
                              subtitle: L10n.of(context).vt_settings_subtitle,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value:
                                      PreferencesService.getVirusTotalScanEnabled(),
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (val) async {
                                    if (val) {
                                      // 打开开关：先进配置页，返回后按是否配置 Key 决定启用
                                      await _openVirusTotalConfigAndSync(
                                        context,
                                      );
                                      if (mounted) setState(() {});
                                    } else {
                                      // 关闭开关：只禁用扫描，不清空 API Key
                                      await PreferencesService.saveVirusTotalScanEnabled(
                                        false,
                                      );
                                      if (mounted) setState(() {});
                                    }
                                  },
                                ),
                              ),
                              trailingInteractive: true,
                              onTap: () async {
                                // 点击条目本体：进入配置页重新配置 Key（不改开关状态）
                                await _openVirusTotalConfigAndSync(context);
                                if (mounted) setState(() {});
                              },
                            ),
                          if (apkOpenModeVis)
                            SettingsTile(
                              icon: Icons.open_in_new_rounded,
                              title: L10n.of(context).apk_open_mode_title,
                              subtitle: L10n.of(context).apk_open_mode_desc,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value:
                                      PreferencesService.getApkOpenMode() ==
                                      'chooser',
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (val) {
                                    PreferencesService.saveApkOpenMode(
                                      val ? 'chooser' : 'builtin',
                                    );
                                    setState(() {});
                                  },
                                ),
                              ),
                              onTap: () {
                                PreferencesService.saveApkOpenMode(
                                  PreferencesService.getApkOpenMode() ==
                                          'chooser'
                                      ? 'builtin'
                                      : 'chooser',
                                );
                                setState(() {});
                              },
                            ),
                          if (transferModeVis)
                            SettingsTile(
                              icon: Icons.swap_vert_rounded,
                              title: L10n.of(context).transfer_mode_title,
                              subtitle: L10n.of(context).transfer_mode_desc,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value:
                                      PreferencesService.getTransferSequentialMode(),
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (val) {
                                    PreferencesService.saveTransferSequentialMode(
                                      val,
                                    );
                                    setState(() {});
                                  },
                                ),
                              ),
                              trailingInteractive: true,
                              onTap: () {
                                PreferencesService.saveTransferSequentialMode(
                                  !PreferencesService.getTransferSequentialMode(),
                                );
                                setState(() {});
                              },
                            ),
                        ],
                        // ===== 搜索态分组二：分类页设置 =====
                        if (_shouldShowHeader(categoryGroupList)) ...[
                          _buildSectionHeader(
                            theme,
                            L10n.of(context).ui_settings_category_page,
                          ),
                          if (customizeShortcutsVis)
                            SettingsTile(
                              icon: Broken.setting_2,
                              title: L10n.of(context).msge7d18d73,
                              subtitle: L10n.of(context).msg036fe6a4,
                              onTap: () =>
                                  QuickCategoriesGrid.showCustomizeDialog(
                                    context,
                                  ),
                            ),
                        ],
                        // （原「外观与主题」独立分组已并入上方「通用设置」组）
                        // ===== 搜索态分组三：浏览页设置（文件浏览器与导航）=====
                        if (_shouldShowHeader(browseGroupList)) ...[
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            theme,
                            L10n.of(context).msg1cfeaace,
                          ),
                          if (showAddressBarVis)
                            SettingsTile(
                              icon: Broken.edit,
                              title: L10n.of(context).msg26e4c5d6,
                              subtitle: L10n.of(context).windows1,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showAddressBar,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleShowAddressBar(),
                                ),
                              ),
                              onTap: () => fileManager.toggleShowAddressBar(),
                            ),
                          if (showFloatingVis)
                            SettingsTile(
                              icon: Broken.add_square,
                              title: L10n.of(context).ui_show_action_bar,
                              subtitle: L10n.of(context).msg11b1ec65,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showFloatingAddButton,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleFloatingAddButton(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleFloatingAddButton(),
                            ),
                          if (showHiddenVis)
                            SettingsTile(
                              icon: Broken.folder_open,
                              title: L10n.of(context).msg124d9054,
                              subtitle: L10n.of(context).msg7e7765b6,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showHiddenFiles,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleHiddenFiles(),
                                ),
                              ),
                              onTap: () => fileManager.toggleHiddenFiles(),
                            ),
                          if (autoOpenCreatedVis)
                            SettingsTile(
                              icon: Broken.folder_add,
                              title: L10n.of(context).auto_open_created_folder,
                              subtitle: L10n.of(
                                context,
                              ).auto_open_created_folder_desc,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.autoOpenCreatedFolder,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleAutoOpenCreatedFolder(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleAutoOpenCreatedFolder(),
                            ),
                          if (highlightFolderVis)
                            SettingsTile(
                              icon: Broken.colorfilter,
                              title: L10n.of(context).msgd33e3082,
                              subtitle: L10n.of(context).msgdd69671b,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.enableFolderHighlight,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleEnableFolderHighlight(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleEnableFolderHighlight(),
                            ),
                          if (multipleTabsVis)
                            SettingsTile(
                              icon: Broken.category,
                              title: L10n.of(context).ui_enable_multi_tabs,
                              subtitle: L10n.of(context).msg4b0a7063,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.enableMultipleTabs,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) => toggleMultiTabsWithScope(
                                    context,
                                    fileManager,
                                    theme,
                                  ),
                                ),
                              ),
                              onTap: () => toggleMultiTabsWithScope(
                                context,
                                fileManager,
                                theme,
                              ),
                            ),
                          if (splitScreenVis)
                            SettingsTile(
                              icon: Icons.splitscreen,
                              title: L10n.of(context).ui_enable_split_screen,
                              subtitle: L10n.of(context).msgf04ac00d,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.enableSplitScreen,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleSplitScreen(),
                                ),
                              ),
                              onTap: () => fileManager.toggleSplitScreen(),
                            ),
                          if (dragDropVis)
                            SettingsTile(
                              icon: Broken.folder_connection,
                              title: L10n.of(context).ui_enable_drag_drop,
                              subtitle: L10n.of(context).msgad54815d,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.enableDragDrop,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleEnableDragDrop(),
                                ),
                              ),
                              onTap: () => fileManager.toggleEnableDragDrop(),
                            ),
                          if (confirmDragVis)
                            Padding(
                              padding: const EdgeInsets.only(left: 16.0),
                              child: SettingsTile(
                                icon: Broken.task_square,
                                title: L10n.of(context).ui_confirm_drag_drop,
                                subtitle: L10n.of(context).msg5dff8f2d,
                                trailing: Transform.scale(
                                  scale: 0.85,
                                  child: Switch(
                                    value: fileManager.showDragDropDialog,
                                    activeColor: theme.colorScheme.primary,
                                    onChanged: (_) =>
                                        fileManager.toggleShowDragDropDialog(),
                                  ),
                                ),
                                onTap: () =>
                                    fileManager.toggleShowDragDropDialog(),
                              ),
                            ),
                        ],
                        // ===== 搜索态分组三（续）：浏览页设置（列表与布局样式）=====
                        if (_shouldShowHeader(browseGroupList)) ...[
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            theme,
                            L10n.of(context).ui_list_layout_style,
                          ),
                          if (folderFileCountVis)
                            SettingsTile(
                              icon: Broken.document_text_1,
                              title: L10n.of(context).msg86f3d70f,
                              subtitle: L10n.of(context).msg40e9c325,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showFolderFileCount,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleFolderFileCount(),
                                ),
                              ),
                              onTap: () => fileManager.toggleFolderFileCount(),
                            ),
                          if (folderContentsVis)
                            SettingsTile(
                              icon: Broken.folder_open,
                              title: L10n.of(
                                context,
                              ).ui_show_folder_contents_count,
                              subtitle: L10n.of(context).msga517863e,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showFolderContentsCount,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleFolderContentsCount(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleFolderContentsCount(),
                            ),
                          if (folderSizesVis)
                            SettingsTile(
                              icon: Broken.document_text_1,
                              title: L10n.of(context).ui_show_folder_size,
                              subtitle: L10n.of(context).msg59a24fcb,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showFolderSizes,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleShowFolderSizes(),
                                ),
                              ),
                              onTap: () => fileManager.toggleShowFolderSizes(),
                            ),
                          // 「时间与日期显示」已迁往「通用设置」分组（见上方），此处不再重复。
                          if (adaptiveNamesVis)
                            SettingsTile(
                              icon: Broken.text,
                              title: L10n.of(
                                context,
                              ).ui_adaptive_multiline_names,
                              subtitle: L10n.of(context).msg1eda8a50,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.adaptiveMultiLineNames,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) => fileManager
                                      .toggleAdaptiveMultiLineNames(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleAdaptiveMultiLineNames(),
                            ),
                          if (hideActionButtonsVis) ...[
                            SettingsTile(
                              icon: Icons.more_vert_rounded,
                              title: L10n.of(
                                context,
                              ).ui_show_action_menu_buttons,
                              subtitle: fileManager.showActionMenuButtons
                                  ? getActionMenuModeLabel(
                                      context,
                                      fileManager.actionMenuDisplayMode,
                                    )
                                  : L10n.of(context).ui_action_menu_subtitle,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.showActionMenuButtons,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (val) {
                                    fileManager.setShowActionMenuButtons(val);
                                    // 开启时弹出显示模式选择；关闭时不弹
                                    if (val) {
                                      showActionMenuModePicker(
                                        context,
                                        fileManager,
                                        theme,
                                      );
                                    }
                                  },
                                ),
                              ),
                              trailingInteractive: true,
                              onTap: () {
                                fileManager.setShowActionMenuButtons(true);
                                showActionMenuModePicker(
                                  context,
                                  fileManager,
                                  theme,
                                );
                              },
                            ),
                          ],
                          SettingsTile(
                            icon: Icons.info_outline_rounded,
                            title: L10n.of(
                              context,
                            ).ui_trailing_info_when_hidden,
                            subtitle: getTrailingInfoTypeLabel(
                              context,
                              fileManager.trailingInfoType,
                            ),
                            onTap: () => showTrailingInfoTypePickerDialog(
                              context,
                              fileManager,
                              theme,
                            ),
                          ),
                        ],
                        // ===== 搜索态分组四：导航栏与底栏 =====
                        // （原「媒体与默认操作」分组已并入上方「通用设置」组；
                        //   面板入口与三个开关从「常规与行为」分流至此。）
                        if (_shouldShowHeader(navGroupList)) ...[
                          const SizedBox(height: 24),
                          _buildSectionHeader(
                            theme,
                            L10n.of(context).ui_settings_nav_and_bar,
                          ),
                          if (navBarVis)
                            SettingsTile(
                              icon: Broken.menu,
                              // issue #42：入口标题由「导航栏」改为「导航栏设置」，
                              // 副标题仍同时表达「开 / 关」与「位置」。
                              title: L10n.of(context).ui_nav_bar_settings,
                              // 副标题同时表达「开 / 关」与「位置」：关闭时复用通用的「关闭 / Off」
                              // 文案（crypt_filename_enc_off，与其 crypt 用途无关），免得为 10 种语言新增键。
                              subtitle: !fileManager.bottomNavBarEnabled
                                  ? L10n.of(context).crypt_filename_enc_off
                                  : (fileManager.showBottomActionBar
                                        ? L10n.of(context).msg8c414b06
                                        : L10n.of(context).msge34c23ff),
                              trailing: Icon(
                                Broken.arrow_right_3,
                                size: 18,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                              onTap: () => NavBarSettingsSheet.show(context),
                            ),
                          // 以下三个开关与 NavBarSettingsSheet 面板内是同一份 provider
                          // 状态（纯 UI 双入口），搜索态保留内联条目以便检索。
                          SettingsTile(
                            icon: Broken.menu_1,
                            title: L10n.of(context).ui_hide_nav_labels,
                            subtitle: L10n.of(context).msgce732d8a,
                            trailing: Transform.scale(
                              scale: 0.85,
                              child: Switch(
                                value: fileManager.hideNavLabels,
                                activeColor: theme.colorScheme.primary,
                                onChanged: (_) =>
                                    fileManager.toggleHideNavLabels(),
                              ),
                            ),
                            onTap: () => fileManager.toggleHideNavLabels(),
                          ),
                          if (hideNavBarVis)
                            SettingsTile(
                              icon: Icons.android,
                              title: L10n.of(context).msga1fbf3c6,
                              subtitle: L10n.of(context).msg02dddc02,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.hideNavigationBar,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleHideNavigationBar(),
                                ),
                              ),
                              onTap: () =>
                                  fileManager.toggleHideNavigationBar(),
                            ),
                          if (hideActionTextVis)
                            SettingsTile(
                              icon: Icons.label_off_rounded,
                              title: L10n.of(context).ui_hide_action_text,
                              subtitle: L10n.of(context).msg9b7639ac,
                              trailing: Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: fileManager.hideActionText,
                                  activeColor: theme.colorScheme.primary,
                                  onChanged: (_) =>
                                      fileManager.toggleHideActionText(),
                                ),
                              ),
                              onTap: () => fileManager.toggleHideActionText(),
                            ),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分组小标题（原为 State 方法，重组后「通用设置」子页与搜索态都要用，
/// 提升为顶层私有函数供本文件内多处复用）。
Widget _buildSectionHeader(ThemeData theme, String title) {
  return Padding(
    padding: const EdgeInsets.only(left: 8, bottom: 8, top: 8),
    child: Text(
      title.toUpperCase(),
      style: TextStyle(
        color: theme.colorScheme.primary.withValues(alpha: 0.8),
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    ),
  );
}

/// 打开 VirusTotal 配置页，返回后按「是否已配置 API Key」同步扫描开关的落盘值
///（原 APK 安装子页「安全扫描」逻辑随迁，搜索态与「通用设置」子页共用）。
/// 返回同步后的启用状态，供调用方刷新各自的界面状态。
Future<bool> _openVirusTotalConfigAndSync(BuildContext context) async {
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const VirusTotalSettingsScreen()),
  );
  final key = VirusTotalService.getApiKey();
  final enabled = key != null && key.isNotEmpty;
  await PreferencesService.saveVirusTotalScanEnabled(enabled);
  return enabled;
}

// ----------------------------------------------------
// 三点操作按钮显示模式：弹窗单选（已迁至 browse_settings_screen.dart，
// 此处保留时间与日期副标题等「通用设置」仍在用的顶层工具）
// ----------------------------------------------------

/// 时间与日期格式设置的副标题：当前日期格式 + 12/24 小时制。
String _getTimeDateSubtitle(
  BuildContext context,
  FileManagerProvider fileManager,
) {
  final l10n = L10n.of(context);
  final time = fileManager.use24HourFormat
      ? l10n.ui_time_fmt_24h
      : l10n.ui_time_fmt_12h;
  return '${fileManager.dateFormat} · $time';
}

// （「显示三点操作按钮」模式选择弹窗及其选项控件已随「浏览页设置」迁至
// browse_settings_screen.dart 的 showActionMenuModePicker / _buildActionMenuModeOption。）

// ----------------------------------------------------
// 时间与日期格式选择弹窗（顶层函数，供多个设置页面复用）
// ----------------------------------------------------

/// 「时间与日期格式」选择弹窗：日期格式 3 选 + 时间格式 2 选，点选即时生效。
Future<void> _showTimeDateFormatPicker(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) async {
  final l10n = L10n.of(context);
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    // 面板内容较高（日期 3 选 + 时间 2 选 + 隐藏开关）：默认底部弹窗被限制在
    // 9/16 屏高，底部的「确定」会被裁掉、点不到 ⇒ 选择无法应用。这里放开高度
    // 上限并允许内部滚动；同时把「点选即时生效」作为兜底。
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.of(context).size.height * 0.85,
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (_, setSheetState) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    l10n.ui_select_time_date_format,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildPickerSectionLabel(theme, l10n.ui_date_format),
                _buildDateFormatOption(
                  sheetContext,
                  setSheetState,
                  theme,
                  fmt: 'dd/MM/yyyy',
                  label: l10n.ui_date_fmt_dmy,
                  sample: '30/09/2026',
                  selected: fileManager.dateFormat,
                  onSelect: (v) {
                    fileManager.setDateFormat(v);
                    setSheetState(() {});
                  },
                ),
                _buildDateFormatOption(
                  sheetContext,
                  setSheetState,
                  theme,
                  fmt: 'MM/dd/yyyy',
                  label: l10n.ui_date_fmt_mdy,
                  sample: '09/30/2026',
                  selected: fileManager.dateFormat,
                  onSelect: (v) {
                    fileManager.setDateFormat(v);
                    setSheetState(() {});
                  },
                ),
                _buildDateFormatOption(
                  sheetContext,
                  setSheetState,
                  theme,
                  fmt: 'yyyy-MM-dd',
                  label: l10n.ui_date_fmt_ymd,
                  sample: '2026-09-30',
                  selected: fileManager.dateFormat,
                  onSelect: (v) {
                    fileManager.setDateFormat(v);
                    setSheetState(() {});
                  },
                ),
                _buildPickerSectionLabel(theme, l10n.ui_time_format),
                _buildTimeFormatOption(
                  sheetContext,
                  setSheetState,
                  theme,
                  use24: true,
                  label: l10n.ui_time_fmt_24h,
                  sample: '21:30',
                  selectedUse24: fileManager.use24HourFormat,
                  onSelect: (v) {
                    fileManager.setUse24HourFormat(v);
                    setSheetState(() {});
                  },
                ),
                _buildTimeFormatOption(
                  sheetContext,
                  setSheetState,
                  theme,
                  use24: false,
                  label: l10n.ui_time_fmt_12h,
                  sample: '09:30 PM',
                  selectedUse24: fileManager.use24HourFormat,
                  onSelect: (v) {
                    fileManager.setUse24HourFormat(v);
                    setSheetState(() {});
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      // 选择已即时生效，此处只需关闭面板。
                      onPressed: () => Navigator.pop(sheetContext),
                      child: Text(l10n.ui_confirm),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// 弹窗内分组标题（日期格式 / 时间格式）。
Widget _buildPickerSectionLabel(ThemeData theme, String text) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

/// 日期格式单选选项（带样例预览）。
Widget _buildDateFormatOption(
  BuildContext sheetContext,
  StateSetter setSheetState,
  ThemeData theme, {
  required String fmt,
  required String label,
  required String sample,
  required String selected,
  required ValueChanged<String> onSelect,
}) {
  final isSelected = selected == fmt;
  return ListTile(
    leading: Icon(
      Icons.calendar_today_outlined,
      color: isSelected
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
    ),
    title: Text(label),
    subtitle: Text(
      sample,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
      ),
    ),
    trailing: Icon(
      isSelected
          ? Icons.radio_button_checked_rounded
          : Icons.radio_button_off_rounded,
      color: isSelected
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurface.withValues(alpha: 0.3),
      size: 22,
    ),
    onTap: () => onSelect(fmt),
  );
}

/// 时间格式单选选项（12 小时制 / 24 小时制，带样例预览）。
Widget _buildTimeFormatOption(
  BuildContext sheetContext,
  StateSetter setSheetState,
  ThemeData theme, {
  required bool use24,
  required String label,
  required String sample,
  required bool selectedUse24,
  required ValueChanged<bool> onSelect,
}) {
  final isSelected = use24 == selectedUse24;
  return ListTile(
    leading: Icon(
      Icons.schedule_rounded,
      color: isSelected
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurface.withValues(alpha: 0.5),
    ),
    title: Text(label),
    subtitle: Text(
      sample,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
      ),
    ),
    trailing: Icon(
      isSelected
          ? Icons.radio_button_checked_rounded
          : Icons.radio_button_off_rounded,
      color: isSelected
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurface.withValues(alpha: 0.3),
      size: 22,
    ),
    onTap: () => onSelect(use24),
  );
}

// ----------------------------------------------------
// Reusable Settings Tile
// ----------------------------------------------------
class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// 是否允许 trailing（如 Switch）自身接收点击。默认 false 时 trailing 被
  /// IgnorePointer 包裹，整行点击只触发 [onTap]；设为 true 后开关可单独点按，
  /// 用于「点击开关即切换并弹窗」的设置项。
  final bool trailingInteractive;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.trailingInteractive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: theme.colorScheme.surface.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.primary, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        trailing: trailing != null
            ? (trailingInteractive ? trailing : IgnorePointer(child: trailing))
            : null,
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

/// 设置页「分组入口」卡片（v2.3）：取代原手风琴折叠头 —— 点击经 MaterialPageRoute
/// 进入对应全屏子页面，不再是下拉展开。
///
/// 视觉沿用原 CollapsibleSection 卡片头：圆角 16 描边卡片 + primary 10% 图标方块
/// + w600 16 标题；行尾箭头为 Icons.chevron_right，用 primary 色高亮（与普通行
/// 40% 透明度箭头区分，明确「可进入」）。供「通用设置」与「浏览页设置」两组
/// 入口列表跨文件复用（browse_settings_screen.dart 也 import 本文件使用）。
class SettingsGroupEntryCard extends StatelessWidget {
  const SettingsGroupEntryCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  /// 分组建模图标（primary 10% 底圆角 12 方块内 primary 色展示）。
  final IconData icon;

  /// 分组标题。
  final String title;

  /// 可选副标题：一句话概括本组包含的设置项。null 时不渲染 subtitle（ListTile
  /// 保持单行行高）；有值时行高随文案自然变高 —— 样式与 [SettingsTile] 的
  /// subtitle 完全一致（13px、onSurface 60%），保证同页行观感统一。
  final String? subtitle;

  /// 点击进入对应全屏子页面。
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: theme.colorScheme.surface.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: theme.colorScheme.primary, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        // subtitle 为 null 时 ListTile 保持单行；有值时行高自然变高，
        // 文字样式与 SettingsTile 的 subtitle 一致（13px、60% 透明度）。
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
        trailing: Icon(
          Icons.chevron_right,
          size: 22,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// Sub-Category Settings Screens
// ----------------------------------------------------

/// 「通用设置」子页面（v2.3 重组）：改为「入口列表」—— 语言行 + 四个分组入口
/// 卡片，点击经 MaterialPageRoute 进入对应全屏子页面（不再使用手风琴折叠）。
///
/// 分组内容拆为四个子页：外观与主题 / 常规与行为 / 媒体与默认操作 / APK 安装
/// （见下方 _AppearanceGroupScreen 等）。各开关的 prefs key 与 provider 读写
/// 语义不变，仅从手风琴组迁至子页；原 State 内的缓存清理 / Shizuku 状态等
/// 字段与方法随迁至对应子页 State。
class GeneralSettingsScreen extends StatelessWidget {
  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 「导航栏常驻其他页面」：开启时本页（全屏路由）也显示与首页同款的底部
    // 4-tab —— 点击经 HomeScreen.pendingTabSwitch 回首页并切换到对应 tab；
    // 开关关闭时原样返回本页，行为与接入前一致。
    return PersistentNavBarScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(L10n.of(context).ui_settings_general),
          leading: const CircledBackButton(),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 16,
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              // —— 语言：恢复为「带 subtitle」形态 —— 副标题实时显示当前选中的
              // 语言名（复用语言选择弹窗同一取值逻辑 _getCurrentLocaleName；
              // 切换语言经 appStateKey 全局重建后本行自动刷新）。入口卡也有
              // subtitle，整页行高保持一致。
              SettingsGroupEntryCard(
                icon: Broken.language_circle,
                title: L10n.of(context).ui_language,
                subtitle: _getCurrentLocaleName(
                  context,
                  PreferencesService.getAppLocale(),
                ),
                onTap: () => _showLanguagePickerDialog(context),
              ),
              // ===== 外观与主题：入口卡片 → 全屏子页面 =====
              SettingsGroupEntryCard(
                icon: Broken.color_swatch,
                title: L10n.of(context).ui_appearance_theme,
                subtitle: L10n.of(context).ui_settings_appearance_desc,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _AppearanceGroupScreen(),
                  ),
                ),
              ),
              // ===== 常规与行为：入口卡片 → 全屏子页面 =====
              SettingsGroupEntryCard(
                icon: Broken.setting,
                title: L10n.of(context).msgfdae44c3,
                subtitle: L10n.of(context).ui_settings_behavior_desc,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _BehaviorGroupScreen(),
                  ),
                ),
              ),
              // ===== 媒体与默认操作：入口卡片 → 全屏子页面 =====
              SettingsGroupEntryCard(
                icon: Broken.play_circle,
                title: L10n.of(context).msga4333788,
                subtitle: L10n.of(context).ui_settings_media_ops_desc,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _MediaDefaultOpsGroupScreen(),
                  ),
                ),
              ),
              // ===== APK 安装：入口卡片 → 全屏子页面 =====
              SettingsGroupEntryCard(
                icon: Broken.mobile,
                title: L10n.of(context).vt_install_settings_title,
                subtitle: L10n.of(context).ui_settings_apk_install_desc,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _ApkInstallGroupScreen(),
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

/// 「外观与主题」全屏子页面（原手风琴组 0 内容原样迁入，共 6 项）。
///
/// 纯 UI 迁移：仍读写 [FileManagerProvider] 同一份字段并落盘到
/// [PreferencesService]，视觉与语义不变。
class _AppearanceGroupScreen extends StatelessWidget {
  const _AppearanceGroupScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fileManager = context.watch<FileManagerProvider>();

    // 「导航栏常驻其他页面」接入（详见 GeneralSettingsScreen 同款包装）。
    return PersistentNavBarScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(L10n.of(context).ui_appearance_theme),
          leading: const CircledBackButton(),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 16,
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              SettingsTile(
                icon: Broken.colorfilter,
                title: L10n.of(context).msg1b9633fe,
                subtitle: _getAccentColorLabel(
                  context,
                  fileManager.accentColorOption,
                ),
                onTap: () =>
                    _showThemePickerDialog(context, fileManager, theme),
              ),
              SettingsTile(
                icon: FileUtils.getFolderIcon(fileManager.folderIconOption),
                title: L10n.of(context).msg64db4c2d,
                subtitle: _getFolderIconLabel(
                  context,
                  fileManager.folderIconOption,
                ),
                onTap: () =>
                    _showFolderIconPickerDialog(context, fileManager, theme),
              ),
              SettingsTile(
                icon: Broken.moon,
                title: L10n.of(context).amoled1,
                subtitle: L10n.of(context).amoled2,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: fileManager.amoledMode,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (_) => fileManager.toggleAmoledMode(),
                  ),
                ),
                onTap: () => fileManager.toggleAmoledMode(),
              ),
              SettingsTile(
                icon: Broken.category,
                title: L10n.of(context).ui_app_icon,
                subtitle: _getAppIconLabel(context, fileManager.activeAppIcon),
                onTap: () =>
                    _showAppIconPickerDialog(context, fileManager, theme),
              ),
              SettingsTile(
                icon: Broken.text,
                title: L10n.of(context).msg5228b59f,
                subtitle: _getFontFamilyLabel(
                  context,
                  fileManager.fontFamilyOption,
                ),
                onTap: () =>
                    _showFontFamilyPickerDialog(context, fileManager, theme),
              ),
              SettingsTile(
                icon: Broken.shapes,
                title: L10n.of(context).msg2c3c5a35,
                subtitle: fileManager.categoryIconShape == 'square'
                    ? L10n.of(context).ui_square
                    : L10n.of(context).ui_circle,
                onTap: () => _showCategoryIconShapePickerDialog(
                  context,
                  fileManager,
                  theme,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 「常规与行为」全屏子页面（原手风琴组 1 内容原样迁入，共 4 项）。
///
/// 纯 UI 迁移：默认主页 / 滑动模式 / 记住最后文件夹 / 时间与日期格式，
/// 读写语义不变。
class _BehaviorGroupScreen extends StatelessWidget {
  const _BehaviorGroupScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fileManager = context.watch<FileManagerProvider>();

    // 「导航栏常驻其他页面」接入（详见 GeneralSettingsScreen 同款包装）。
    return PersistentNavBarScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(L10n.of(context).msgfdae44c3),
          leading: const CircledBackButton(),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 16,
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              SettingsTile(
                icon: Broken.folder_favorite,
                title: L10n.of(context).msga432d127,
                subtitle: fileManager.defaultToBrowseScreen
                    ? L10n.of(context).msg2c8a394a
                    : L10n.of(context).msg226fc6ae,
                trailing: Icon(
                  Broken.arrow_right_3,
                  size: 18,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                onTap: () => _showDefaultHomeDialog(context, fileManager),
              ),
              SettingsTile(
                icon: Broken.arrow_swap,
                title: L10n.of(context).msgd48a082d,
                subtitle: fileManager.swipeMode == 'single'
                    ? L10n.of(context).msgaac01f32
                    : L10n.of(context).msgbc9bf336,
                trailing: Icon(
                  Broken.arrow_right_3,
                  size: 18,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
                onTap: () => _showSwipeModeDialog(context, fileManager),
              ),
              SettingsTile(
                icon: Broken.folder_open,
                title: L10n.of(context).msg59c7debc,
                subtitle: L10n.of(context).msgd1591ba4,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: fileManager.rememberLastFolder,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (_) => fileManager.toggleRememberLastFolder(),
                  ),
                ),
                onTap: () => fileManager.toggleRememberLastFolder(),
              ),
              // —— 顺序传输（单文件稳定模式）：v3.8.8 新增，与主页搜索态共用词条 ——
              // 子页是无状态 StatelessWidget，开关自刷新用 StatefulBuilder 局部重建。
              StatefulBuilder(
                builder: (ctx, setLocalState) => SettingsTile(
                  icon: Icons.swap_vert_rounded,
                  title: L10n.of(ctx).transfer_mode_title,
                  subtitle: L10n.of(ctx).transfer_mode_desc,
                  trailing: Transform.scale(
                    scale: 0.85,
                    child: Switch(
                      value: PreferencesService.getTransferSequentialMode(),
                      activeColor: theme.colorScheme.primary,
                      onChanged: (val) {
                        PreferencesService.saveTransferSequentialMode(val);
                        setLocalState(() {});
                      },
                    ),
                  ),
                  trailingInteractive: true,
                  onTap: () {
                    PreferencesService.saveTransferSequentialMode(
                      !PreferencesService.getTransferSequentialMode(),
                    );
                    setLocalState(() {});
                  },
                ),
              ),
              // —— 时间与日期显示（原「列表与布局样式」迁入）——
              SettingsTile(
                icon: Icons.access_time_rounded,
                title: L10n.of(context).ui_time_date_format,
                subtitle: _getTimeDateSubtitle(context, fileManager),
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    // 开启=显示时间/日期，关闭=隐藏
                    value: !fileManager.hideTimeAndDate,
                    activeColor: theme.colorScheme.primary,
                    // 仅在「开启（显示）」时弹出设置面板；关闭不弹。
                    onChanged: (val) {
                      fileManager.setHideTimeAndDate(!val);
                      if (val) {
                        _showTimeDateFormatPicker(context, fileManager, theme);
                      }
                    },
                  ),
                ),
                trailingInteractive: true,
                onTap: () =>
                    _showTimeDateFormatPicker(context, fileManager, theme),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 「媒体与默认操作」全屏子页面（原手风琴组 2 内容原样迁入，共 7 项）。
///
/// 纯 UI 迁移：原「媒体偏好」子页的远程缓存清理状态（_autoCleanMinutes /
/// _remoteThumbnailPreview）随迁至本 State，「删除文件确认」（原「文件操作与
/// 查看器」子页唯一剩余项）也在此页。读写语义不变。
class _MediaDefaultOpsGroupScreen extends StatefulWidget {
  const _MediaDefaultOpsGroupScreen();

  @override
  State<_MediaDefaultOpsGroupScreen> createState() =>
      _MediaDefaultOpsGroupScreenState();
}

class _MediaDefaultOpsGroupScreenState
    extends State<_MediaDefaultOpsGroupScreen> {
  // —— 以下字段与方法自原 _GeneralSettingsScreenState（「媒体偏好」部分）原样迁移 ——
  int _autoCleanMinutes = 0;
  bool _remoteThumbnailPreview = false;

  @override
  void initState() {
    super.initState();
    _autoCleanMinutes = PreferencesService.getRemoteCacheAutoCleanMinutes();
    _remoteThumbnailPreview =
        PreferencesService.getRemoteMediaThumbnailPreview();
  }

  /// 将分钟数拆分为天、小时、分钟
  List<int> _splitDuration(int totalMinutes) {
    final days = totalMinutes ~/ (24 * 60);
    final hours = (totalMinutes % (24 * 60)) ~/ 60;
    final minutes = totalMinutes % 60;
    return [days, hours, minutes];
  }

  /// 将天、小时、分钟合并为总分钟数
  int _mergeDuration(int days, int hours, int minutes) {
    return days * 24 * 60 + hours * 60 + minutes;
  }

  String _getAutoCleanLabel(int totalMinutes) {
    if (totalMinutes <= 0) {
      return L10n.of(context).ui_no_auto_clean;
    }
    final parts = <String>[];
    final d = _splitDuration(totalMinutes);
    if (d[0] > 0)
      parts.add('${d[0]} ${L10n.of(context).msg_cache_clean_unit_day}');
    if (d[1] > 0)
      parts.add('${d[1]} ${L10n.of(context).msg_cache_clean_unit_hour}');
    if (d[2] > 0)
      parts.add('${d[2]} ${L10n.of(context).msg_cache_clean_unit_minute}');
    if (parts.isEmpty) {
      return L10n.of(context).ui_no_auto_clean;
    }
    return parts.join(' ');
  }

  Future<void> _clearRemoteCache() async {
    try {
      // 与「自动清理」走**同一份实现**（CacheCleanService 是唯一入口）：只清缓存，
      // 绝不动诊断数据与用户数据（Backups / crash / Receive / webdav_debug.log）。
      // 此前这里是逐行重复的第二份拷贝，两处一旦不同步就会把崩溃现场删掉
      // （2026-09-25 事故根因，详见 CacheCleanService 的类注释）。
      await CacheCleanService.wipe();

      // 同时清理旧版残留的缓存位置
      final oldCacheDirs = [
        '/storage/emulated/0/Android/data/com.sequl.zenfile/cache/remote_cache',
        '/storage/emulated/0/Android/data/com.sequl.zenfile/cache/remote_thumbnails',
      ];
      for (final dir in oldCacheDirs) {
        final d = Directory(dir);
        if (d.existsSync()) await d.delete(recursive: true);
      }
      await PreferencesService.saveRemoteCacheLastCleanTime(
        DateTime.now().millisecondsSinceEpoch,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).ui_clear_remote_cache_success),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).ui_clear_remote_cache_failed),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showAutoCleanPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // 禁用下拉关闭：否则在滚轮上向下滑时，drag 会穿透到弹窗把它拽收缩。
      // 仍可通过点击弹窗外部 / 返回键关闭。
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.8,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L10n.of(context).msgd9f142c4,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: Icon(
                      Broken.trash,
                      color: Theme.of(ctx).colorScheme.error,
                    ),
                    title: Text(L10n.of(context).ui_clear_remote_cache),
                    subtitle: Text(
                      L10n.of(context).msg5472ef41,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _clearRemoteCache();
                    },
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  // 不自动清理选项
                  ListTile(
                    leading: Icon(
                      _autoCleanMinutes <= 0
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: _autoCleanMinutes <= 0
                          ? Theme.of(ctx).colorScheme.primary
                          : Colors.grey,
                    ),
                    title: Text(L10n.of(context).ui_no_auto_clean),
                    onTap: () {
                      setState(() => _autoCleanMinutes = 0);
                      PreferencesService.saveRemoteCacheAutoCleanMinutes(0);
                      // 取消自动清理定时器
                      startAutoCleanTimer();
                      Navigator.pop(ctx);
                    },
                  ),
                  const Divider(height: 1),
                  // 自动清理 - 时间间隔选择器
                  ListTile(
                    leading: Icon(
                      _autoCleanMinutes > 0
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: _autoCleanMinutes > 0
                          ? Theme.of(ctx).colorScheme.primary
                          : Colors.grey,
                    ),
                    title: Text(L10n.of(context).msg_auto_clean_cache),
                    subtitle: _autoCleanMinutes > 0
                        ? Text(
                            _getAutoCleanLabel(_autoCleanMinutes),
                            style: const TextStyle(fontSize: 12),
                          )
                        : Text(
                            L10n.of(context).msg_auto_clean_cache_hint,
                            style: const TextStyle(fontSize: 12),
                          ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showDurationPicker();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 显示天/小时/分钟滑动选择器
  void _showDurationPicker() {
    final current = _splitDuration(_autoCleanMinutes);
    int selectedDays = current[0];
    int selectedHours = current[1];
    int selectedMinutes = current[2];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // 禁用下拉关闭：否则在滚轮上向下滑时，drag 会穿透到弹窗把它拽收缩。
      // 仍可通过点击弹窗外部 / 返回键关闭。
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      L10n.of(context).msg_auto_clean_cache,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      L10n.of(context).msg_auto_clean_cache_picker_hint,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 200,
                      child: Row(
                        children: [
                          // 天数选择器 0-31
                          Expanded(
                            child: _buildDurationWheel(
                              context: ctx,
                              label: L10n.of(context).msg_cache_clean_unit_day,
                              itemCount: 32, // 0-31
                              initialItem: selectedDays,
                              onChanged: (index) {
                                setSheetState(() => selectedDays = index);
                              },
                            ),
                          ),
                          // 小时选择器 0-24
                          Expanded(
                            child: _buildDurationWheel(
                              context: ctx,
                              label: L10n.of(context).msg_cache_clean_unit_hour,
                              itemCount: 25, // 0-24
                              initialItem: selectedHours,
                              onChanged: (index) {
                                setSheetState(() => selectedHours = index);
                              },
                            ),
                          ),
                          // 分钟选择器 0-60
                          Expanded(
                            child: _buildDurationWheel(
                              context: ctx,
                              label: L10n.of(
                                context,
                              ).msg_cache_clean_unit_minute,
                              itemCount: 61, // 0-60
                              initialItem: selectedMinutes,
                              onChanged: (index) {
                                setSheetState(() => selectedMinutes = index);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(L10n.of(context).ui_cancel),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () {
                              final total = _mergeDuration(
                                selectedDays,
                                selectedHours,
                                selectedMinutes,
                              );
                              setState(() => _autoCleanMinutes = total);
                              PreferencesService.saveRemoteCacheAutoCleanMinutes(
                                total,
                              );
                              // 重启自动清理定时器以应用新的间隔
                              startAutoCleanTimer();
                              Navigator.pop(ctx);
                            },
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              L10n.of(context).msg_cache_clean_confirm,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// 构建单个时间单位的滚动选择轮
  Widget _buildDurationWheel({
    required BuildContext context,
    required String label,
    required int itemCount,
    required int initialItem,
    required ValueChanged<int> onChanged,
  }) {
    final theme = Theme.of(context);
    final controller = FixedExtentScrollController(initialItem: initialItem);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 中心选择高亮条
              Container(
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.4,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollEndNotification) {
                    final selectedIndex =
                        (controller.selectedItem).round() % itemCount;
                    if (selectedIndex < 0) {
                      onChanged(0);
                    } else {
                      onChanged(selectedIndex);
                    }
                  }
                  return false;
                },
                child: ListWheelScrollView.useDelegate(
                  controller: controller,
                  itemExtent: 36,
                  perspective: 0.003,
                  diameterRatio: 1.2,
                  physics: const FixedExtentScrollPhysics(),
                  childDelegate: ListWheelChildBuilderDelegate(
                    builder: (ctx, index) {
                      if (index < 0 || index >= itemCount) return null;
                      return Center(
                        child: Text(
                          '$index',
                          style: TextStyle(
                            fontSize: 18,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      );
                    },
                    childCount: itemCount,
                  ),
                  onSelectedItemChanged: (index) {
                    onChanged(index);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fileManager = context.watch<FileManagerProvider>();

    // 「导航栏常驻其他页面」接入（详见 GeneralSettingsScreen 同款包装）。
    return PersistentNavBarScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(L10n.of(context).msga4333788),
          leading: const CircledBackButton(),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 16,
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              SettingsTile(
                icon: Broken.image,
                title: L10n.of(context).ui_show_media_previews,
                subtitle: L10n.of(context).msg57736228,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: fileManager.showMediaPreviews,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (_) => fileManager.toggleMediaPreviews(),
                  ),
                ),
                onTap: () => fileManager.toggleMediaPreviews(),
              ),
              SettingsTile(
                icon: Broken.setting_3,
                title: L10n.of(context).msg6fdc09ac,
                subtitle: L10n.of(context).msg0a4b0442,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: fileManager.skipOpenWithDialog,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (_) => fileManager.toggleSkipOpenWithDialog(),
                  ),
                ),
                onTap: () => fileManager.toggleSkipOpenWithDialog(),
              ),
              // 「删除文件确认」（自已移除的「文件操作与查看器」子页迁入）：
              // 关闭后删除文件不再弹二次确认弹窗。
              SettingsTile(
                icon: Broken.trash,
                title: L10n.of(context).ui_delete_confirm_enabled,
                subtitle: L10n.of(context).ui_delete_confirm_subtitle,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: fileManager.deleteConfirmEnabled,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (_) => fileManager.toggleDeleteConfirmEnabled(),
                  ),
                ),
                onTap: () => fileManager.toggleDeleteConfirmEnabled(),
              ),
              SettingsTile(
                icon: Broken.refresh_2,
                title: L10n.of(context).ui_reset_default_viewers,
                subtitle: L10n.of(context).msg50923c95,
                onTap: () async {
                  await PreferencesService.clearAllDefaultOpenActions();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(L10n.of(context).msg72b1f919),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              SettingsTile(
                icon: Broken.image,
                title: L10n.of(context).ui_remote_media_thumbnail,
                subtitle: L10n.of(context).msg225f6249,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: _remoteThumbnailPreview,
                    activeColor: theme.colorScheme.primary,
                    onChanged: (val) {
                      setState(() => _remoteThumbnailPreview = val);
                      PreferencesService.saveRemoteMediaThumbnailPreview(val);
                    },
                  ),
                ),
                onTap: () {
                  final val = !_remoteThumbnailPreview;
                  setState(() => _remoteThumbnailPreview = val);
                  PreferencesService.saveRemoteMediaThumbnailPreview(val);
                },
              ),
              SettingsTile(
                icon: Broken.folder_open,
                title: L10n.of(context).ui_view_cache_dir,
                subtitle: L10n.of(context).msgac7687d9,
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                onTap: () {
                  final provider = context.read<FileManagerProvider>();
                  // 设置待导航路径，让 HomeScreen 切页后加载目录
                  provider.setPendingBrowseNavigation(
                    '/storage/emulated/0/ZenFile',
                    [],
                  );
                  provider.setNavigateToBrowseTab(true);
                  // 关闭所有设置页面回到首页
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
              SettingsTile(
                icon: Broken.clock,
                title: L10n.of(context).msgd9f142c4,
                subtitle: _getAutoCleanLabel(_autoCleanMinutes),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                ),
                onTap: _showAutoCleanPicker,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 「APK 安装」全屏子页面（原手风琴组 3 内容原样迁入，共 4 项）。
///
/// 纯 UI 迁移：原「APK 安装设置」子页的安装开关 / Shizuku 状态字段与方法随迁至
/// 本 State（未获取 Root/Shizuku 时「静默安装」开关为禁用态；「安全扫描」开关
/// 打开时进配置页、返回后按是否已配置 Key 同步落盘）。读写语义不变。
class _ApkInstallGroupScreen extends StatefulWidget {
  const _ApkInstallGroupScreen();

  @override
  State<_ApkInstallGroupScreen> createState() => _ApkInstallGroupScreenState();
}

class _ApkInstallGroupScreenState extends State<_ApkInstallGroupScreen> {
  // —— 以下字段与方法自原 _GeneralSettingsScreenState（「APK 安装」部分）原样迁移 ——
  bool _silentInstall = false;
  bool _keepApk = false;
  bool _securityScan = false;
  bool _useExternalInstaller = false;
  RootShizukuStatus? _status;

  @override
  void initState() {
    super.initState();
    _silentInstall = PreferencesService.getSilentInstall();
    _keepApk = PreferencesService.getKeepApkAfterInstall();
    // 扫描开关独立于 API Key：关闭开关只禁用扫描，不清空 Key
    _securityScan = PreferencesService.getVirusTotalScanEnabled();
    // APK 打开方式：'builtin'（内置安装器）/ 'chooser'（系统选择器，交给第三方安装器）
    _useExternalInstaller = PreferencesService.getApkOpenMode() == 'chooser';
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final status = await RootShizukuService.checkStatus();
    if (mounted) setState(() => _status = status);
  }

  bool get _canSilentInstall {
    final s = _status;
    if (s == null) return false;
    return s.isRootAvailable ||
        (s.isShizukuAvailable && s.shizukuPermissionGranted);
  }

  Future<void> _setSilentInstall(bool val) async {
    setState(() => _silentInstall = val);
    await PreferencesService.saveSilentInstall(val);
  }

  Future<void> _setKeepApk(bool val) async {
    setState(() => _keepApk = val);
    await PreferencesService.saveKeepApkAfterInstall(val);
  }

  /// 「安全扫描」开关：打开时始终进入配置页（即便已配置过 Key 也能重新配置/
  /// 修改），返回后按是否配置了 Key 决定是否启用扫描；关闭时只禁用扫描，
  /// 不清空 API Key（Key 持久化保留）。
  Future<void> _onSecurityScanChanged(bool val) async {
    if (val) {
      final enabled = await _openVirusTotalConfigAndSync(context);
      if (mounted) setState(() => _securityScan = enabled);
    } else {
      await PreferencesService.saveVirusTotalScanEnabled(false);
      if (mounted) setState(() => _securityScan = false);
    }
  }

  /// 点击条目本体：进入配置页重新配置 Key（不改开关状态），返回后同步开关。
  Future<void> _openSecurityScanConfig() async {
    final enabled = await _openVirusTotalConfigAndSync(context);
    if (mounted) setState(() => _securityScan = enabled);
  }

  Future<void> _setUseExternalInstaller(bool val) async {
    setState(() => _useExternalInstaller = val);
    await PreferencesService.saveApkOpenMode(val ? 'chooser' : 'builtin');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // 「导航栏常驻其他页面」接入（详见 GeneralSettingsScreen 同款包装）。
    return PersistentNavBarScope(
      child: Scaffold(
        appBar: AppBar(
          title: Text(L10n.of(context).vt_install_settings_title),
          leading: const CircledBackButton(),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              top: 16,
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
            ),
            children: [
              // 静默安装：需 Root 或 Shizuku 权限，未获取时开关为禁用态
              //（与原子页 enabled: _canSilentInstall 一致），条目本体不可点。
              SettingsTile(
                icon: Icons.install_mobile_rounded,
                title: L10n.of(context).vt_silent_install,
                subtitle: _canSilentInstall
                    ? L10n.of(context).vt_silent_install_ready
                    : L10n.of(context).vt_silent_install_requires,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: _silentInstall,
                    activeColor: theme.colorScheme.primary,
                    onChanged: _canSilentInstall ? _setSilentInstall : null,
                  ),
                ),
                trailingInteractive: true,
              ),
              SettingsTile(
                icon: Icons.save_alt_rounded,
                title: L10n.of(context).vt_keep_apk,
                subtitle: L10n.of(context).vt_keep_apk_desc,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: _keepApk,
                    activeColor: theme.colorScheme.primary,
                    onChanged: _setKeepApk,
                  ),
                ),
                onTap: () => _setKeepApk(!_keepApk),
              ),
              // 安全扫描（VirusTotal）：开关打开始终先进配置页，返回后按是否已配置
              // Key 决定启用；点条目本体进入配置页重新配置（不改开关状态）。
              SettingsTile(
                icon: Icons.security_rounded,
                title: L10n.of(context).vt_settings_title,
                subtitle: L10n.of(context).vt_settings_subtitle,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: _securityScan,
                    activeColor: theme.colorScheme.primary,
                    onChanged: _onSecurityScanChanged,
                  ),
                ),
                trailingInteractive: true,
                onTap: _openSecurityScanConfig,
              ),
              SettingsTile(
                icon: Icons.open_in_new_rounded,
                title: L10n.of(context).apk_open_mode_title,
                subtitle: L10n.of(context).apk_open_mode_desc,
                trailing: Transform.scale(
                  scale: 0.85,
                  child: Switch(
                    value: _useExternalInstaller,
                    activeColor: theme.colorScheme.primary,
                    onChanged: _setUseExternalInstaller,
                  ),
                ),
                onTap: () => _setUseExternalInstaller(!_useExternalInstaller),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// Global Helper Labels & Dialogs for Themes & Settings
// ----------------------------------------------------

String _getAccentColorLabel(BuildContext context, String option) {
  switch (option) {
    case 'dynamic':
      return L10n.of(context).materialyou;
    case 'orange':
      return L10n.of(context).msg05cff3ad;
    case 'purple':
      return L10n.of(context).msg5ed35657;
    case 'green':
      return L10n.of(context).ui_emerald_green;
    case 'red':
      return L10n.of(context).ui_deep_red;
    case 'gold':
      return L10n.of(context).msge74a7283;
    case 'pink':
      return L10n.of(context).msg3904ba87;
    case 'sapphire':
      return L10n.of(context).msgd58d230a;
    case 'forest':
      return L10n.of(context).msg508b005e;
    case 'peach':
      return L10n.of(context).msgefdde083;
    case 'blue':
    default:
      return L10n.of(context).msg628e73a9;
  }
}

String _getFolderIconLabel(BuildContext context, String option) {
  switch (option) {
    case 'solid':
      return L10n.of(context).msg8244d240;
    case 'rounded':
      return L10n.of(context).msgf08d9b15;
    case 'special':
      return L10n.of(context).msge5fba3dd;
    case 'snippet':
      return L10n.of(context).msgfe4254dc;
    case 'outlined':
      return L10n.of(context).msg84719fd5;
    case 'broken':
    default:
      return L10n.of(context).zenfile4;
  }
}

String _getAppIconLabel(BuildContext context, String option) {
  switch (option) {
    case 'custom':
      return L10n.of(context).msg7372dc9f;
    case 'classic2':
      return L10n.of(context).app_icon_classic2;
    case 'classic3':
      return L10n.of(context).app_icon_classic3;
    case 'classic4':
      return L10n.of(context).app_icon_classic4;
    case 'cyberpunk':
      return L10n.of(context).app_icon_cyberpunk;
    case 'glassmorphism':
      return L10n.of(context).app_icon_glassmorphism;
    case '3d_gradient':
      return L10n.of(context).app_icon_3d_gradient;
    case 'glossy_blue':
      return L10n.of(context).app_icon_glossy_blue;
    case 'm3_expressive':
      return L10n.of(context).app_icon_m3_expressive;
    case 'minimal_flat':
      return L10n.of(context).app_icon_minimal_flat;
    case 'neumorphism':
      return L10n.of(context).app_icon_neumorphism;
    case 'default':
    default:
      return L10n.of(context).msg3004e40a;
  }
}

String _getFontFamilyLabel(BuildContext context, String option) {
  switch (option) {
    case 'system':
      return L10n.of(context).ui_follow_system_font;
    case 'nothing':
      return L10n.of(context).msgc540e940;
    case 'outfit':
      return L10n.of(context).msg00ea5776;
    case 'jetbrains':
      return L10n.of(context).msg7bdbfaa5;
    case 'montserrat':
      return L10n.of(context).msgdcb4082d;
    case 'custom':
      return L10n.of(context).msg9d7001d9;
    case 'default':
    default:
      return L10n.of(context).msgc2f5e9e4;
  }
}

void _showDefaultHomeDialog(
  BuildContext context,
  FileManagerProvider fileManager,
) {
  final theme = Theme.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              L10n.of(context).msga432d127,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              L10n.of(context).msgfe76ae54,
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            _buildSelectionTile(
              ctx,
              theme,
              Broken.category,
              L10n.of(context).msg226fc6ae,
              L10n.of(context).msg8af2412a,
              selected: !fileManager.defaultToBrowseScreen,
              onTap: () {
                Navigator.pop(ctx);
                fileManager.setDefaultToBrowseScreen(false);
              },
            ),
            const SizedBox(height: 8),
            _buildSelectionTile(
              ctx,
              theme,
              Broken.folder_open,
              L10n.of(context).msg2c8a394a,
              L10n.of(context).msg245c3258,
              selected: fileManager.defaultToBrowseScreen,
              onTap: () {
                Navigator.pop(ctx);
                fileManager.setDefaultToBrowseScreen(true);
              },
            ),
          ],
        ),
      );
    },
  );
}

String _getCurrentLocaleName(BuildContext context, String locale) {
  switch (locale) {
    case 'system':
      return L10n.of(context).ui_follow_system;
    case 'en':
      return 'English';
    case 'zh_TW':
      return '繁體中文';
    case 'ja':
      return '日本語';
    case 'ko':
      return '한국어';
    case 'de':
      return 'Deutsch';
    case 'fr':
      return 'Français';
    case 'es':
      return 'Español';
    case 'ru':
      return 'Русский';
    case 'ar':
      return 'العربية';
    default:
      return '简体中文';
  }
}

void _showLanguagePickerDialog(BuildContext context) {
  final theme = Theme.of(context);
  final currentLocale = PreferencesService.getAppLocale();
  showModalBottomSheet(
    context: context,
    backgroundColor: theme.scaffoldBackgroundColor,
    // 列表型选项面板：禁用拖拽关闭。默认 enableDrag 会给整个 sheet 包一层
    // 竖直拖拽识别器，用户上下滑动浏览语言列表时极易误判为下滑手势把面板
    // 带走；关闭走点击遮罩 / 返回键 / 选中即关。
    enableDrag: false,
    // 受控高度：给内容限高，超出的部分由列表内部滚动（列表明细见下方
    // Flexible + SingleChildScrollView），避免非受控 sheet 默认半屏上限。
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  currentLocale == 'en'
                      ? 'Language'
                      : L10n.of(context).ui_language,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'system',
                        L10n.of(context).ui_follow_system,
                        'Auto / System',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'zh',
                        '简体中文',
                        'Simplified Chinese',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'en',
                        'English',
                        'English',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'zh_TW',
                        '繁體中文',
                        'Traditional Chinese',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'ja',
                        '日本語',
                        'Japanese',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'ko',
                        '한국어',
                        'Korean',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'de',
                        'Deutsch',
                        'German',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'fr',
                        'Français',
                        'French',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'es',
                        'Español',
                        'Spanish',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'ru',
                        'Русский',
                        'Russian',
                      ),
                      _buildLanguageOption(
                        ctx,
                        theme,
                        currentLocale,
                        'ar',
                        'العربية',
                        'Arabic',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      );
    },
  );
}

Widget _buildLanguageOption(
  BuildContext context,
  ThemeData theme,
  String currentLocale,
  String localeCode,
  String nativeName,
  String englishName,
) {
  final isSelected = currentLocale == localeCode;
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: isSelected
          ? theme.colorScheme.primary.withValues(alpha: 0.1)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (currentLocale != localeCode) {
            PreferencesService.saveAppLocale(localeCode);
            appStateKey.currentState?.setLocale(localeCode);
          }
          Navigator.pop(context);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.3)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nativeName,
                      style: TextStyle(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        fontSize: 16,
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      englishName,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: theme.colorScheme.primary),
            ],
          ),
        ),
      ),
    ),
  );
}

// （「多标签页」开关的范围选择弹窗已随「浏览页设置」迁至
// browse_settings_screen.dart 的 toggleMultiTabsWithScope。）

void _showSwipeModeDialog(
  BuildContext context,
  FileManagerProvider fileManager,
) {
  final theme = Theme.of(context);
  showModalBottomSheet(
    context: context,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              L10n.of(context).msgd48a082d,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              L10n.of(context).msg4439669d,
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            _buildSelectionTile(
              ctx,
              theme,
              Broken.arrow_swap,
              L10n.of(context).msgaac01f32,
              L10n.of(context).msg46978666,
              selected: fileManager.swipeMode == 'single',
              onTap: () {
                Navigator.pop(ctx);
                fileManager.setSwipeMode('single');
              },
            ),
            const SizedBox(height: 8),
            _buildSelectionTile(
              ctx,
              theme,
              Broken.arrow_swap_horizontal,
              L10n.of(context).msgbc9bf336,
              L10n.of(context).msg563871d3,
              selected: fileManager.swipeMode == 'dual',
              onTap: () {
                Navigator.pop(ctx);
                fileManager.setSwipeMode('dual');
              },
            ),
          ],
        ),
      );
    },
  );
}

// （原「导航栏」入口函数 _showNavBarDialog 已取消：主列表的顶层
// 「导航栏与底栏」入口与搜索态条目都直接调用 NavBarSettingsSheet.show。）

Widget _buildSelectionTile(
  BuildContext ctx,
  ThemeData theme,
  IconData icon,
  String title,
  String subtitle, {
  required bool selected,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: selected
            ? theme.colorScheme.primary.withValues(alpha: 0.08)
            : theme.colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.4)
              : theme.colorScheme.outline.withValues(alpha: 0.1),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: selected
                  ? theme.colorScheme.primary.withValues(alpha: 0.15)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            Icon(
              Broken.tick_circle,
              size: 22,
              color: theme.colorScheme.primary,
            ),
        ],
      ),
    ),
  );
}

void _showThemePickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final current = fileManager.accentColorOption;
      final options = [
        {
          'key': 'blue',
          'name': L10n.of(context).msg628e73a9,
          'color': Color(0xFF369FE7),
        },
        {
          'key': 'dynamic',
          'name': L10n.of(context).materialyou,
          'color': Colors.teal,
        },
        {
          'key': 'orange',
          'name': L10n.of(context).msg05cff3ad,
          'color': Color(0xFFFF6D00),
        },
        {
          'key': 'purple',
          'name': L10n.of(context).msg5ed35657,
          'color': Color(0xFF8E24AA),
        },
        {
          'key': 'green',
          'name': L10n.of(context).ui_emerald_green,
          'color': const Color(0xFF03FCE3),
        },
        {
          'key': 'red',
          'name': L10n.of(context).ui_deep_red,
          'color': const Color(0xFFD50000),
        },
        {
          'key': 'gold',
          'name': L10n.of(context).msge74a7283,
          'color': Color(0xFFFFD600),
        },
        {
          'key': 'pink',
          'name': L10n.of(context).msg3904ba87,
          'color': Color(0xFFFF2E93),
        },
        {
          'key': 'sapphire',
          'name': L10n.of(context).msgd58d230a,
          'color': Color(0xFF0F52BA),
        },
        {
          'key': 'forest',
          'name': L10n.of(context).msg508b005e,
          'color': Color(0xFFA9FC03),
        },
        {
          'key': 'peach',
          'name': L10n.of(context).msgefdde083,
          'color': Color(0xFFFF7F50),
        },
      ];

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      L10n.of(context).msgca71ac0c,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: options.length,
                    itemBuilder: (_, i) {
                      final opt = options[i];
                      final key = opt['key'] as String;
                      final name = opt['name'] as String;
                      final color = opt['color'] as Color;
                      final isSelected = current == key;

                      return ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: key == 'dynamic'
                                ? theme.colorScheme.primary
                                : color,
                            shape: BoxShape.circle,
                          ),
                          child: key == 'dynamic'
                              ? const Icon(
                                  Broken.colorfilter,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.radio_button_checked,
                                color: theme.colorScheme.primary,
                              )
                            : const Icon(
                                Icons.radio_button_unchecked,
                                color: Colors.grey,
                              ),
                        onTap: () {
                          fileManager.setAccentColorOption(key);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  // 自定义主题颜色按钮
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: current == 'custom'
                            ? PreferencesService.getCustomAccentColor()
                            : theme.colorScheme.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.3,
                          ),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.colorize,
                        color: current == 'custom'
                            ? Colors.white
                            : theme.colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      L10n.of(context).ui_custom_theme,
                      style: TextStyle(
                        fontWeight: current == 'custom'
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: current == 'custom'
                        ? Text(
                            '#${PreferencesService.getCustomAccentColor().value.toRadixString(16).toUpperCase().padLeft(8, '0').substring(2)}',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          )
                        : null,
                    trailing: current == 'custom'
                        ? Icon(
                            Icons.radio_button_checked,
                            color: theme.colorScheme.primary,
                          )
                        : const Icon(Icons.chevron_right, color: Colors.grey),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showCustomColorPickerDialog(context, fileManager, theme);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

void _showCustomColorPickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  final initialColor = PreferencesService.getCustomAccentColor();
  double r = initialColor.red.toDouble();
  double g = initialColor.green.toDouble();
  double b = initialColor.blue.toDouble();

  final presetColors = [
    const Color(0xFFE91E63),
    const Color(0xFFFF5722),
    const Color(0xFFFF9800),
    const Color(0xFFFFC107),
    const Color(0xFFFFEB3B),
    const Color(0xFFCDDC39),
    const Color(0xFF8BC34A),
    const Color(0xFF4CAF50),
    const Color(0xFF009688),
    const Color(0xFF00BCD4),
    const Color(0xFF03A9F4),
    const Color(0xFF2196F3),
    const Color(0xFF3F51B5),
    const Color(0xFF673AB7),
    const Color(0xFF9C27B0),
    const Color(0xFF000000),
    const Color(0xFFFFFFFF),
    const Color(0xFF795548),
  ];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      Color currentColor = Color.fromARGB(255, r.round(), g.round(), b.round());
      return StatefulBuilder(
        builder: (ctx, setState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L10n.of(context).ui_custom_theme,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 颜色预览
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: currentColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.2,
                          ),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: currentColor.withValues(alpha: 0.4),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      '#${currentColor.value.toRadixString(16).toUpperCase().padLeft(8, '0').substring(2)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 预设颜色
                  Text(
                    L10n.of(context).ui_preset_colors,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: presetColors.map((color) {
                      final isSelected = color.value == currentColor.value;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            r = color.red.toDouble();
                            g = color.green.toDouble();
                            b = color.blue.toDouble();
                            currentColor = color;
                          });
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.primary,
                                    width: 3,
                                  )
                                : Border.all(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.15),
                                    width: 1,
                                  ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  // RGB 滑块
                  _buildColorSlider(
                    'R',
                    r,
                    Colors.red,
                    (val) => setState(() {
                      r = val;
                      currentColor = Color.fromARGB(
                        255,
                        val.round(),
                        g.round(),
                        b.round(),
                      );
                    }),
                  ),
                  _buildColorSlider(
                    'G',
                    g,
                    Colors.green,
                    (val) => setState(() {
                      g = val;
                      currentColor = Color.fromARGB(
                        255,
                        r.round(),
                        val.round(),
                        b.round(),
                      );
                    }),
                  ),
                  _buildColorSlider(
                    'B',
                    b,
                    Colors.blue,
                    (val) => setState(() {
                      b = val;
                      currentColor = Color.fromARGB(
                        255,
                        r.round(),
                        g.round(),
                        val.round(),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  // 确认按钮
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: currentColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        await PreferencesService.saveCustomAccentColor(
                          currentColor,
                        );
                        if (fileManager.accentColorOption != 'custom') {
                          fileManager.setAccentColorOption('custom');
                        } else {
                          fileManager.notifyListeners();
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        L10n.of(context).ui_confirm,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildColorSlider(
  String label,
  double value,
  Color color,
  ValueChanged<double> onChanged,
) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(
          width: 24,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: 0,
            max: 255,
            divisions: 255,
            activeColor: color,
            inactiveColor: color.withValues(alpha: 0.2),
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            value.round().toString(),
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
      ],
    ),
  );
}

void _showFolderIconPickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final current = fileManager.folderIconOption;
      final options = [
        {
          'key': 'solid',
          'name': L10n.of(context).msg8244d240,
          'icon': Icons.folder,
        },
        {
          'key': 'broken',
          'name': L10n.of(context).zenfile4,
          'icon': Broken.folder,
        },
        {
          'key': 'rounded',
          'name': L10n.of(context).msgf08d9b15,
          'icon': Icons.folder_rounded,
        },
        {
          'key': 'special',
          'name': L10n.of(context).msge5fba3dd,
          'icon': Icons.folder_special_rounded,
        },
        {
          'key': 'snippet',
          'name': L10n.of(context).msgfe4254dc,
          'icon': Icons.snippet_folder_rounded,
        },
        {
          'key': 'outlined',
          'name': L10n.of(context).msg84719fd5,
          'icon': Icons.folder_outlined,
        },
      ];

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      L10n.of(context).msg732630c1,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: options.length,
                    itemBuilder: (_, i) {
                      final opt = options[i];
                      final key = opt['key'] as String;
                      final name = opt['name'] as String;
                      final icon = opt['icon'] as IconData;
                      final isSelected = current == key;

                      return ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            icon,
                            color: isSelected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.radio_button_checked,
                                color: theme.colorScheme.primary,
                              )
                            : const Icon(
                                Icons.radio_button_unchecked,
                                color: Colors.grey,
                              ),
                        onTap: () {
                          fileManager.setFolderIconOption(key);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

void _showCategoryIconShapePickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final current = fileManager.categoryIconShape;
      final options = [
        {
          'key': 'circle',
          'name': L10n.of(context).ui_circle,
          'icon': Broken.sun_fog,
        },
        {
          'key': 'square',
          'name': L10n.of(context).ui_square,
          'icon': Broken.stop,
        },
      ];

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      L10n.of(context).msgc337ecfa,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: options.length,
                    itemBuilder: (_, i) {
                      final opt = options[i];
                      final key = opt['key'] as String;
                      final name = opt['name'] as String;
                      final icon = opt['icon'] as IconData;
                      final isSelected = current == key;

                      return ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            icon,
                            color: isSelected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          name,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.radio_button_checked,
                                color: theme.colorScheme.primary,
                              )
                            : const Icon(
                                Icons.radio_button_unchecked,
                                color: Colors.grey,
                              ),
                        onTap: () {
                          fileManager.setCategoryIconShape(key);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

void _showAppIconPickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  final rootContext = context;
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'App Icon Picker',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (dialogContext, anim1, anim2) => const SizedBox.shrink(),
    transitionBuilder: (dialogContext, anim1, anim2, child) {
      return ScaleTransition(
        scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack),
        child: FadeTransition(
          opacity: anim1,
          child: AnimatedBuilder(
            animation: fileManager,
            builder: (context, child) {
              return AlertDialog(
                backgroundColor: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                title: Row(
                  children: [
                    Icon(
                      Broken.category,
                      color: theme.colorScheme.primary,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      L10n.of(context).msgf18bc3d9,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        L10n.of(context).logo,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Flexible(
                        child: SingleChildScrollView(
                          child: GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.85,
                            children: [
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'default',
                                title: L10n.of(context).app_icon_blue_gold,
                                imagePath: 'assets/logo/zf_blue_gold.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'original',
                                title: L10n.of(context).app_icon_original,
                                imagePath: 'assets/logo/zf_Classic1.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'classic2',
                                title: L10n.of(context).app_icon_classic2,
                                imagePath: 'assets/logo/zf_Classic2.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'classic3',
                                title: L10n.of(context).app_icon_classic3,
                                imagePath: 'assets/logo/zf_Classic3.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'cyberpunk',
                                title: L10n.of(context).app_icon_cyberpunk,
                                imagePath: 'assets/logo/zf_cyberpunk.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'glassmorphism',
                                title: L10n.of(context).app_icon_glassmorphism,
                                imagePath: 'assets/logo/zf_glassmorphism.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'm3_expressive',
                                title: L10n.of(context).app_icon_m3_expressive,
                                imagePath:
                                    'assets/logo/zf_m3_expressive_3.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'minimal_flat',
                                title: L10n.of(context).app_icon_minimal_flat,
                                imagePath: 'assets/logo/zf_minimal_flat.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'neumorphism',
                                title: L10n.of(context).app_icon_neumorphism,
                                imagePath: 'assets/logo/zf_neumorphism.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'classic4',
                                title: L10n.of(context).app_icon_classic4,
                                imagePath: 'assets/logo/zf_classic4.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: '3d_gradient',
                                title: L10n.of(context).app_icon_3d_gradient,
                                imagePath: 'assets/logo/zf_3d_gradient.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'glossy_blue',
                                title: L10n.of(context).app_icon_glossy_blue,
                                imagePath: 'assets/logo/zf_glossy_blue.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'paper_gray',
                                title: L10n.of(context).app_icon_paper_gray,
                                imagePath: 'assets/logo/zf_paper_gray.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'metal_frost',
                                title: L10n.of(context).app_icon_metal_frost,
                                imagePath: 'assets/logo/zf_metal_frost.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'blue_folder',
                                title: L10n.of(context).app_icon_blue_folder,
                                imagePath: 'assets/logo/zf_blue_folder.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'blue_folder_white',
                                title: L10n.of(
                                  context,
                                ).app_icon_blue_folder_white,
                                imagePath:
                                    'assets/logo/zf_blue_folder_white.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'blue_folder_gradient',
                                title: L10n.of(
                                  context,
                                ).app_icon_blue_folder_gradient,
                                imagePath:
                                    'assets/logo/zf_blue_folder_gradient.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'deep_blue_gold',
                                title: L10n.of(context).app_icon_deep_blue_gold,
                                imagePath: 'assets/logo/zf_deep_blue_gold.webp',
                              ),
                              _buildIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                id: 'sunset_zf',
                                title: L10n.of(context).app_icon_sunset_zf,
                                imagePath: 'assets/logo/zf_sunset_zf.webp',
                              ),
                              _buildCustomIconOptionCard(
                                context,
                                fileManager,
                                theme,
                                rootContext,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(L10n.of(context).ui_close),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

Widget _buildIconOptionCard(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme, {
  required String id,
  required String title,
  required String imagePath,
}) {
  final isSelected = fileManager.activeAppIcon == id;

  return Card(
    color: isSelected
        ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
        : theme.colorScheme.surfaceVariant.withValues(alpha: 0.15),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: isSelected
            ? theme.colorScheme.primary
            : theme.dividerColor.withValues(alpha: 0.08),
        width: isSelected ? 2.0 : 1.0,
      ),
    ),
    child: InkWell(
      onTap: () async {
        final ok = await fileManager.setActiveAppIcon(id);
        if (!context.mounted) return;
        // 切换失败（原生拒绝，如 alias 未在 AndroidManifest.xml 声明）时不弹提示：
        // 选中态已由 provider 回滚，再弹「已切换」反而误导。
        if (!ok) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).title(title)),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                imagePath,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 56,
                  height: 56,
                  color: Colors.grey.withValues(alpha: 0.2),
                  child: const Icon(Icons.broken_image, size: 24),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildCustomIconOptionCard(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
  BuildContext rootContext,
) {
  return StatefulBuilder(
    builder: (context, setState) {
      final customIconPath = PreferencesService.getCustomAppIconPath();
      final hasCustomIcon =
          customIconPath != null && File(customIconPath).existsSync();
      final isSelected = fileManager.activeAppIcon == 'custom';

      return Card(
        color: isSelected
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
            : theme.colorScheme.surfaceVariant.withValues(alpha: 0.15),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.dividerColor.withValues(alpha: 0.08),
            width: isSelected ? 2.0 : 1.0,
          ),
        ),
        child: InkWell(
          onTap: () async {
            // 已有图片 → 直接弹「添加到桌面」面板（可在面板里更换图片）；
            // 还没有图片 → 先选图，成功后同样弹面板。
            if (!hasCustomIcon) {
              final saved = await _pickAndSaveCustomIcon(context, rootContext);
              if (saved == null) return;
              setState(() {});
            }
            await fileManager.setActiveAppIcon('custom');
            setState(() {});
            // 先关掉图标选择弹窗，再在设置页上弹出面板
            if (context.mounted) Navigator.of(context).pop();
            await Future.delayed(const Duration(milliseconds: 150));
            if (!rootContext.mounted) return;
            await _showAddToHomeSheet(
              rootContext: rootContext,
              fileManager: fileManager,
              theme: theme,
              refreshCard: setState,
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: hasCustomIcon
                      ? Image(
                          image: imageProviderForFile(
                            File(customIconPath),
                            cacheWidth: 168,
                          ),
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _buildCustomIconPlaceholder(theme),
                        )
                      : _buildCustomIconPlaceholder(theme),
                ),
                const SizedBox(height: 8),
                Text(
                  hasCustomIcon
                      ? L10n.of(context).msg_custom_shortcut
                      : L10n.of(context).msg_add_custom_shortcut,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildCustomIconPlaceholder(ThemeData theme) {
  return Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      color: theme.colorScheme.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: theme.colorScheme.primary.withValues(alpha: 0.3),
        width: 1.5,
        style: BorderStyle.solid,
      ),
    ),
    child: Icon(Broken.add_square, size: 24, color: theme.colorScheme.primary),
  );
}

/// 选图片 → 落地到应用私有目录 → 记住路径。
///
/// 返回保存后的图片路径；用户取消或校验失败时返回 null。
/// 之所以要复制副本：外部图片随时可能被删除/移走，桌面上已添加的图标
/// 与小组件都依赖这份私有副本。
Future<String?> _pickAndSaveCustomIcon(
  BuildContext pickerContext,
  BuildContext rootContext,
) async {
  final result = await InternalFilePickerScreen.show(
    pickerContext,
    rootPath: '/storage/emulated/0',
  );

  if (result == null || result.isEmpty) {
    debugPrint('Custom icon picker: cancelled or empty result');
    return null;
  }

  final selectedPath = result.first;
  debugPrint('Custom icon picker: selected $selectedPath');
  final ext = p.extension(selectedPath).toLowerCase();
  const validExts = ['.png', '.jpg', '.jpeg', '.webp'];

  // 传取值函数而非字符串：await 之后再取 L10n 会有 context 跨异步间隙的问题，
  // 把 L10n.of 放到 mounted 守卫之内取值更安全。
  void toast(String Function(L10n l10n) build) {
    if (!rootContext.mounted) return;
    ScaffoldMessenger.of(rootContext).showSnackBar(
      SnackBar(
        content: Text(build(L10n.of(rootContext))),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  if (!validExts.contains(ext)) {
    debugPrint('Custom icon picker: invalid extension $ext');
    toast((l10n) => l10n.pngjpgwebp);
    return null;
  }

  final file = File(selectedPath);
  if (!await file.exists()) {
    debugPrint('Custom icon picker: selected file does not exist');
    toast((l10n) => l10n.msg_shortcut_failed);
    return null;
  }

  try {
    // 用 getApplicationDocumentsDirectory() 复制到应用私有目录，保证原生
    // （快捷方式 / 小组件）读到的路径始终可用。
    final appDir = await getApplicationDocumentsDirectory();
    final customDir = await Directory(
      p.join(appDir.path, 'custom_icons'),
    ).create(recursive: true);
    final destPath = p.join(customDir.path, 'custom_app_icon.png');
    debugPrint('Custom icon picker: copying to $destPath');
    await file.copy(destPath);
    await Future.delayed(const Duration(milliseconds: 100)); // 等待落盘
    await PreferencesService.saveCustomAppIconPath(destPath);
    debugPrint('Custom icon picker: saved path to preferences');
    return destPath;
  } catch (e, stack) {
    debugPrint('Custom icon picker error: $e');
    debugPrint('$stack');
    toast((l10n) => l10n.e12(e));
    return null;
  }
}

/// 「添加到桌面」面板：快捷方式 / 桌面小组件 / 更换图片。
///
/// 为什么需要两条通道：Android 的桌面**主图标**只能是打包进 APK 的编译期资源，
/// 系统没有 API 允许用运行时图片替换它，所以「用导出的图片替换应用图标」只能
/// 通过在桌面上新增一个用该图片绘制的入口来实现：
/// - 快捷方式：Image 直接作为图标，视觉最接近「换图标」，但部分 ROM 会禁用；
/// - 1×1 小组件：由启动器绘制，全启动器通用，作为兜底。
Future<void> _showAddToHomeSheet({
  required BuildContext rootContext,
  required FileManagerProvider fileManager,
  required ThemeData theme,
  required StateSetter refreshCard,
}) async {
  await showModalBottomSheet<void>(
    context: rootContext,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final l10n = L10n.of(sheetContext);

      Widget option({
        required IconData icon,
        required String title,
        required String desc,
        required VoidCallback onTap,
      }) {
        return Card(
          elevation: 0,
          color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            onTap: onTap,
            leading: Icon(icon, color: theme.colorScheme.primary),
            title: Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(desc, style: const TextStyle(fontSize: 12)),
          ),
        );
      }

      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.app_icon_add_title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.app_icon_add_body,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 16),
                option(
                  icon: Icons.shortcut,
                  title: l10n.app_icon_add_shortcut,
                  desc: l10n.app_icon_add_shortcut_desc,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _addIconToHome(rootContext: rootContext, pinWidget: false);
                  },
                ),
                const SizedBox(height: 8),
                option(
                  icon: Icons.widgets_outlined,
                  title: l10n.app_icon_add_widget,
                  desc: l10n.app_icon_add_widget_desc,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _addIconToHome(rootContext: rootContext, pinWidget: true);
                  },
                ),
                const SizedBox(height: 8),
                option(
                  icon: Icons.image_outlined,
                  title: l10n.app_icon_add_change_image,
                  desc: l10n.app_icon_add_change_image_desc,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final saved = await _pickAndSaveCustomIcon(
                      rootContext,
                      rootContext,
                    );
                    if (saved == null) return;
                    await fileManager.setActiveAppIcon('custom');
                    refreshCard(() {});
                    await Future.delayed(const Duration(milliseconds: 150));
                    if (!rootContext.mounted) return;
                    await _showAddToHomeSheet(
                      rootContext: rootContext,
                      fileManager: fileManager,
                      theme: theme,
                      refreshCard: refreshCard,
                    );
                  },
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(L10n.of(sheetContext).ui_cancel),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// 调用原生把自定义图标钉到桌面，并把**真实**结果如实反馈给用户
/// （不再像旧实现那样把「取消 / 启动器不支持」也说成「已添加」）。
Future<void> _addIconToHome({
  required BuildContext rootContext,
  required bool pinWidget,
}) async {
  final l10n = L10n.of(rootContext);
  final status = pinWidget
      ? await AppManagerService.requestPinIconWidget()
      : await AppManagerService.addHomeScreenShortcut(
          path: PreferencesService.getCustomAppIconPath(),
        );
  debugPrint('Custom icon: add to home (widget=$pinWidget) status=$status');
  if (!rootContext.mounted) return;
  ScaffoldMessenger.of(rootContext).showSnackBar(
    SnackBar(
      content: Text(_iconAddResultMessage(l10n, status)),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

/// 原生状态码 → 用户可读提示。
String _iconAddResultMessage(L10n l10n, String status) {
  switch (status) {
    case 'added':
      return l10n.msg_shortcut_added;
    case 'unsupported':
      return l10n.app_icon_add_unsupported;
    case 'cancelled':
      return l10n.app_icon_add_cancelled;
    default:
      return l10n.msg_shortcut_failed;
  }
}

void _showFontFamilyPickerDialog(
  BuildContext context,
  FileManagerProvider fileManager,
  ThemeData theme,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final current = fileManager.fontFamilyOption;
      final hasCustomFont = fileManager.customFontPath != null;
      final options = [
        {
          'key': 'system',
          'name': L10n.of(context).ui_follow_system_font,
          'desc': L10n.of(context).ui_follow_system_font_desc,
        },
        {
          'key': 'default',
          'name': L10n.of(context).msgc2f5e9e4,
          'desc': L10n.of(context).msg375c9eb8,
        },
        {
          'key': 'nothing',
          'name': L10n.of(context).msgc540e940,
          'desc': L10n.of(context).msg817e321b,
        },
        {
          'key': 'outfit',
          'name': L10n.of(context).msg00ea5776,
          'desc': L10n.of(context).msg3c2a24cc,
        },
        {
          'key': 'jetbrains',
          'name': L10n.of(context).msg7bdbfaa5,
          'desc': L10n.of(context).msg978f8d11,
        },
        {
          'key': 'montserrat',
          'name': L10n.of(context).msgdcb4082d,
          'desc': L10n.of(context).msg93b657aa,
        },
        if (hasCustomFont)
          {
            'key': 'custom',
            'name': L10n.of(
              context,
            ).ui_custom_font_with_name(p.basename(fileManager.customFontPath!)),
            'desc': L10n.of(context).msg9db40ad6,
          },
      ];

      return SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    L10n.of(context).msg5228b59f,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    L10n.of(context).zenfile5,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...options.map((opt) {
                    final isSelected = current == opt['key'];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      title: Text(
                        opt['name']!,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        opt['desc']!,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.radio_button_checked_rounded,
                              color: theme.colorScheme.primary,
                            )
                          : Icon(
                              Icons.radio_button_off_rounded,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.3,
                              ),
                            ),
                      onTap: () {
                        fileManager.setFontFamilyOption(opt['key']!);
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Broken.document_upload, size: 20),
                    label: Text(
                      hasCustomFont
                          ? L10n.of(context).msg7372efa5
                          : L10n.of(context).ui_import_custom_font,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: theme.colorScheme.primary,
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final picked = await InternalFilePickerScreen.show(
                        context,
                        rootPath: fileManager.rootPath,
                      );
                      if (picked != null && picked.isNotEmpty) {
                        final filePat = picked.first;
                        final ext = p.extension(filePat).toLowerCase();
                        if (ext == '.ttf' || ext == '.otf') {
                          final success = await fileManager.setCustomFontPath(
                            filePat,
                          );
                          if (success) {
                            fileManager.setFontFamilyOption('custom');
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    L10n.of(context).ui_custom_font_applied(
                                      p.basename(filePat),
                                    ),
                                  ),
                                ),
                              );
                            }
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(L10n.of(context).msg3186839b),
                                ),
                              );
                            }
                          }
                        } else {
                          if (context.mounted) {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: Text(
                                  L10n.of(context).ui_invalid_file_type,
                                ),
                                content: Text(
                                  L10n.of(context).opentypeotftruetypettf,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(L10n.of(context).ui_confirm),
                                  ),
                                ],
                              ),
                            );
                          }
                        }
                      }
                    },
                  ),
                  if (hasCustomFont) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      icon: const Icon(
                        Broken.trash,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                      label: Text(
                        L10n.of(context).msgcf42dedc,
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await fileManager.setCustomFontPath(null);
                        if (current == 'custom') {
                          fileManager.setFontFamilyOption('default');
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(L10n.of(context).msg2b9abfaa),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
