import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/file_manager_provider.dart';
import '../models/custom_shortcut_model.dart';
import '../models/category_filter_type.dart';
import '../services/mpv_audio_output_service.dart';
import 'duplicate_scan_config.dart';
import 'file_analyzer_config.dart';

class PreferencesService {
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyAppLocale = 'app_locale';
  static const String _keyShowHiddenFiles = 'show_hidden_files';
  // 剪切板胶囊悬浮位置：{scope: {dx,dy}}，scope = single / pane0 / pane1。
  // 坐标是相对所属窗口区域左上角的「中心点」局部坐标，窗口尺寸变化后 clamp 即可。
  static const String _keyClipboardFabPositions = 'clipboard_fab_positions';
  static const String _keyAutoOpenCreatedFolder = 'auto_open_created_folder';
  static const String _keyKeepClipboardAfterPaste =
      'keep_clipboard_after_paste';
  static const String _keyShowFloatingAddButton = 'show_floating_add_button';
  static const String _keyShowRemoteCloudBadge = 'show_remote_cloud_badge';
  static const String _keyCategoryFilter = 'category_filter';
  static const String _keyRememberCategoryFilter = 'remember_category_filter';
  static const String _keyDefaultToBrowseScreen = 'default_to_browse_screen';
  /// 分类页总开关：false = 启动进浏览页、不显示分类页、底部导航隐藏分类入口。
  static const String _keyEnableCategoryPage = 'enable_category_page';
  static const String _keyIsGridView = 'is_grid_view';
  static const String _keyIconScale = 'icon_scale';
  static const String _keyItemPaddingMultiplier = 'item_padding_multiplier';
  static const String _keySortType = 'sort_type';
  static const String _keyCategoryOrder = 'category_order';
  static const String _keyActiveCategories = 'active_categories';
  static const String _keyCategoriesMigratedVersion =
      'categories_migrated_version';
  // 当前迁移版本：每次新增分类需要补全到 active 列表时递增。
  // 旧版本(< 当前版本)的用户启动时才补全新分类到 active，
  // 之后不再干预用户主动关闭的分类，避免重启后被重新启用。
  static const int kCurrentCategoriesMigratedVersion = 8;
  static const String _keyShowBottomActionBar = 'show_bottom_action_bar';
  static const String _keyEnableMultipleTabs = 'enable_multiple_tabs';
  static const String _keyEnableSplitScreen = 'enable_split_screen';
  /// 双窗口布局方向：false=左右分屏，true=上下分屏（上半区/下半区）。
  static const String _keySplitPaneVertical = 'split_pane_vertical';
  // 多标签页的适用范围：singleOnly / splitOnly / all
  static const String _keyMultiTabPaneMode = 'multi_tab_pane_mode';
  static const String _keyShowAddressBar = 'show_address_bar';
  static const String _keyAmoledMode = 'amoled_mode';
  static const String _keyFolderSortTypes = 'folder_sort_types';
  static const String _keyHideActionText = 'hide_action_text';
  static const String _keyMenuIconStyle = 'menu_icon_style';
  static const String _keyRememberLastFolder = 'remember_last_folder';
  static const String _keyEditorWordWrap = 'editor_word_wrap';
  static const String _keyEditorShowLineNumbers = 'editor_show_line_numbers';
  static const String _keyEditorReadOnly = 'editor_read_only';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    // 快传旧版会把配对过的对端设备名持久化下来，但实际重连仍要重新打开
    // 「附近设备」扫描，偶尔还会因此连不上。新版不再保存/展示设备名，
    // 启动时顺手清掉老版本残留的数据。
    await _prefs?.remove(_keyQuickTransferKnownPeers);
    await _applyUiNavBarMigration();
    await _applyFontFamilyOptionMigration();
    // 预载 Google Drive token（secure storage → 内存缓存），使同步 getter 可用
    await _ensureGdriveTokensLoaded();
  }

  /// UI 导航栏版本迁移（v2.1.7）：旧版本导航栏位置默认在顶部（false），
  /// 本次起强制默认底部（true）。仅在升级后首次启动执行一次，之后用户可自由切换。
  static const String _keyUiNavBarVersion = 'ui_nav_bar_version';
  static Future<void> _applyUiNavBarMigration() async {
    final seen = _prefs?.getInt(_keyUiNavBarVersion) ?? 0;
    if (seen >= 1) return;
    await _prefs?.setBool(_keyShowBottomActionBar, true);
    await _prefs?.setInt(_keyUiNavBarVersion, 1);
  }

  // --- Theme Mode ---
  static ThemeMode getThemeMode() {
    final str = _prefs?.getString(_keyThemeMode) ?? 'system';
    if (str == 'light') return ThemeMode.light;
    if (str == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  static Future<void> saveThemeMode(ThemeMode mode) async {
    String str = 'system';
    if (mode == ThemeMode.light) str = 'light';
    if (mode == ThemeMode.dark) str = 'dark';
    await _prefs?.setString(_keyThemeMode, str);
  }

  // --- Amoled Mode ---
  static bool getAmoledMode() {
    return _prefs?.getBool(_keyAmoledMode) ?? false;
  }

  static Future<void> saveAmoledMode(bool val) async {
    await _prefs?.setBool(_keyAmoledMode, val);
  }

  // --- File Manager Settings ---
  static bool getDefaultToBrowseScreen() {
    return _prefs?.getBool(_keyDefaultToBrowseScreen) ?? false;
  }

  static Future<void> saveDefaultToBrowseScreen(bool val) async {
    await _prefs?.setBool(_keyDefaultToBrowseScreen, val);
  }

  /// 分类页总开关，默认开启。
  static bool getEnableCategoryPage() {
    return _prefs?.getBool(_keyEnableCategoryPage) ?? true;
  }

  static Future<void> saveEnableCategoryPage(bool val) async {
    await _prefs?.setBool(_keyEnableCategoryPage, val);
  }

  /// 「记住上次打开的文件夹」：**默认关闭**。
  /// 未显式设置过时返回 false（新装/未改动过该开关的用户不恢复上次标签页）；
  /// 用户手动开启后会写入 true，之后按用户选择走。
  static bool getRememberLastFolder() {
    return _prefs?.getBool(_keyRememberLastFolder) ?? false;
  }

  static Future<void> saveRememberLastFolder(bool val) async {
    await _prefs?.setBool(_keyRememberLastFolder, val);
  }

  static bool getShowHiddenFiles() {
    return _prefs?.getBool(_keyShowHiddenFiles) ?? false;
  }

  static Future<void> saveShowHiddenFiles(bool val) async {
    await _prefs?.setBool(_keyShowHiddenFiles, val);
  }

  /// 读取某个 scope 的剪切板悬浮按钮位置（相对所属窗口区域左上角的中心点局部坐标）。
  /// 未悬浮过返回 null。
  static Offset? getClipboardFabPosition(String scope) {
    final raw = _prefs?.getString(_keyClipboardFabPositions);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final value = decoded[scope] as Map<String, dynamic>?;
      if (value == null) return null;
      return Offset(
        (value['dx'] as num).toDouble(),
        (value['dy'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  /// 保存某个 scope 的剪切板悬浮按钮位置；传 null 表示复位到顶部横条原位。
  static Future<void> saveClipboardFabPosition(
    String scope,
    Offset? pos,
  ) async {
    final raw = _prefs?.getString(_keyClipboardFabPositions);
    Map<String, dynamic> decoded = {};
    if (raw != null && raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        decoded = {};
      }
    }
    if (pos == null) {
      decoded.remove(scope);
    } else {
      decoded[scope] = {'dx': pos.dx, 'dy': pos.dy};
    }
    await _prefs?.setString(_keyClipboardFabPositions, jsonEncode(decoded));
  }

  static bool getAutoOpenCreatedFolder() {
    return _prefs?.getBool(_keyAutoOpenCreatedFolder) ?? true;
  }

  static Future<void> saveAutoOpenCreatedFolder(bool val) async {
    await _prefs?.setBool(_keyAutoOpenCreatedFolder, val);
  }

  /// 剪贴板「粘贴后保留剪贴板内容」勾选状态（持久化记住，默认不勾选=粘贴后清空）。
  static bool getKeepClipboardAfterPaste() {
    return _prefs?.getBool(_keyKeepClipboardAfterPaste) ?? false;
  }

  static Future<void> saveKeepClipboardAfterPaste(bool val) async {
    await _prefs?.setBool(_keyKeepClipboardAfterPaste, val);
  }

  static bool getShowFloatingAddButton() {
    return _prefs?.getBool(_keyShowFloatingAddButton) ?? true;
  }

  static Future<void> saveShowFloatingAddButton(bool val) async {
    await _prefs?.setBool(_keyShowFloatingAddButton, val);
  }

  static bool getShowRemoteCloudBadge() {
    return _prefs?.getBool(_keyShowRemoteCloudBadge) ?? true;
  }

  static Future<void> saveShowRemoteCloudBadge(bool val) async {
    await _prefs?.setBool(_keyShowRemoteCloudBadge, val);
  }

  static Set<CategoryFilterType> getCategoryFilters() {
    final str = _prefs?.getString(_keyCategoryFilter);
    return categoryFilterTypeSetFromString(str);
  }

  static Future<void> saveCategoryFilters(
    Set<CategoryFilterType> values,
  ) async {
    await _prefs?.setString(
      _keyCategoryFilter,
      categoryFilterTypesToString(values),
    );
  }

  static bool getRememberCategoryFilter() {
    return _prefs?.getBool(_keyRememberCategoryFilter) ?? false;
  }

  static Future<void> saveRememberCategoryFilter(bool val) async {
    await _prefs?.setBool(_keyRememberCategoryFilter, val);
  }

  static bool getShowBottomActionBar() {
    return _prefs?.getBool(_keyShowBottomActionBar) ?? true;
  }

  static Future<void> saveShowBottomActionBar(bool val) async {
    await _prefs?.setBool(_keyShowBottomActionBar, val);
  }

  static const String _keyShowHomeBrowseNav = 'show_home_browse_nav';

  static bool getShowHomeBrowseNav() {
    return _prefs?.getBool(_keyShowHomeBrowseNav) ?? true;
  }

  static Future<void> saveShowHomeBrowseNav(bool val) async {
    await _prefs?.setBool(_keyShowHomeBrowseNav, val);
  }

  /// 是否已成功完成「所有文件管理」权限配置。
  /// 该标志持久化在 SharedPreferences；清除应用数据会被清空，从而让
  /// 清除数据后的下一次启动重新引导用户授予／重新开启「所有文件管理」权限
  /// （部分 ROM 在清除数据后系统仍报告已授权，但实际访问被拒——幽灵授权）。
  static bool getPermissionSetupDone() {
    return _prefs?.getBool(_keyPermissionSetupDone) ?? false;
  }

  static Future<void> setPermissionSetupDone(bool val) async {
    await _prefs?.setBool(_keyPermissionSetupDone, val);
  }

  static const String _keyPermissionSetupDone = 'permission_setup_done';

  static const String _keyHomeDirectoryLeft = 'home_directory_left';
  static const String _keyHomeDirectoryRight = 'home_directory_right';

  static String? getHomeDirectoryLeft() {
    return _prefs?.getString(_keyHomeDirectoryLeft);
  }

  static Future<void> saveHomeDirectoryLeft(String? path) async {
    if (path == null) {
      await _prefs?.remove(_keyHomeDirectoryLeft);
    } else {
      await _prefs?.setString(_keyHomeDirectoryLeft, path);
    }
  }

  static String? getHomeDirectoryRight() {
    return _prefs?.getString(_keyHomeDirectoryRight);
  }

  static Future<void> saveHomeDirectoryRight(String? path) async {
    if (path == null) {
      await _prefs?.remove(_keyHomeDirectoryRight);
    } else {
      await _prefs?.setString(_keyHomeDirectoryRight, path);
    }
  }

  static const String _keyShowMediaPreviews = 'show_media_previews';

  static bool getShowMediaPreviews() {
    return _prefs?.getBool(_keyShowMediaPreviews) ?? true;
  }

  static Future<void> saveShowMediaPreviews(bool val) async {
    await _prefs?.setBool(_keyShowMediaPreviews, val);
  }

  static bool getEnableMultipleTabs() {
    return _prefs?.getBool(_keyEnableMultipleTabs) ?? true;
  }

  static Future<void> saveEnableMultipleTabs(bool val) async {
    await _prefs?.setBool(_keyEnableMultipleTabs, val);
  }

  static bool getEnableSplitScreen() {
    return _prefs?.getBool(_keyEnableSplitScreen) ?? false;
  }

  static Future<void> saveEnableSplitScreen(bool val) async {
    await _prefs?.setBool(_keyEnableSplitScreen, val);
  }

  static bool getSplitPaneVertical() {
    return _prefs?.getBool(_keySplitPaneVertical) ?? false;
  }

  static Future<void> saveSplitPaneVertical(bool val) async {
    await _prefs?.setBool(_keySplitPaneVertical, val);
  }

  /// 多标签页的适用范围，默认 'all'（单窗口与双窗口均启用多标签页）。
  static String getMultiTabPaneMode() {
    return _prefs?.getString(_keyMultiTabPaneMode) ?? 'all';
  }

  static Future<void> saveMultiTabPaneMode(String val) async {
    await _prefs?.setString(_keyMultiTabPaneMode, val);
  }

  static bool getIsGridView() {
    return _prefs?.getBool(_keyIsGridView) ?? false;
  }

  static Future<void> saveIsGridView(bool val) async {
    await _prefs?.setBool(_keyIsGridView, val);
  }

  // 媒体分类页面按类别独立存储列表/网格视图偏好
  static const String _keyMediaCategoryGridView = 'media_category_grid_view_';

  // 媒体分类页面按类别独立存储「是否显示远程文件」偏好（true=显示远程，false=仅本地）
  static const String _keyShowRemoteFilesInCategory =
      'show_remote_files_in_category_';

  static bool getShowRemoteFilesInCategory(
    String mediaType, {
    bool defaultValue = true,
  }) {
    return _prefs?.getBool('$_keyShowRemoteFilesInCategory$mediaType') ??
        defaultValue;
  }

  static Future<void> saveShowRemoteFilesInCategory(
    String mediaType,
    bool val,
  ) async {
    await _prefs?.setBool('$_keyShowRemoteFilesInCategory$mediaType', val);
  }

  static bool getMediaCategoryGridView(
    String mediaType, {
    bool defaultValue = false,
  }) {
    return _prefs?.getBool('$_keyMediaCategoryGridView$mediaType') ??
        defaultValue;
  }

  static Future<void> saveMediaCategoryGridView(
    String mediaType,
    bool val,
  ) async {
    await _prefs?.setBool('$_keyMediaCategoryGridView$mediaType', val);
  }

  // 媒体分类页面按类别独立排序方式（持久化，重启后保留）
  static const String _keyCategorySortOrder = 'category_sort_order_';

  static String? getCategorySortOrder(String mediaType) {
    return _prefs?.getString('$_keyCategorySortOrder$mediaType');
  }

  static Future<void> saveCategorySortOrder(
    String mediaType,
    String order,
  ) async {
    await _prefs?.setString('$_keyCategorySortOrder$mediaType', order);
  }

  // 媒体分类页面是否显示「继续播放」音频/视频控制器
  static const String _keyShowResumeAudio = 'show_resume_audio_controller';
  static const String _keyShowResumeVideo = 'show_resume_video_controller';

  static bool getShowResumeAudio({bool defaultValue = true}) {
    return _prefs?.getBool(_keyShowResumeAudio) ?? defaultValue;
  }

  static Future<void> saveShowResumeAudio(bool val) async {
    await _prefs?.setBool(_keyShowResumeAudio, val);
  }

  static bool getShowResumeVideo({bool defaultValue = true}) {
    return _prefs?.getBool(_keyShowResumeVideo) ?? defaultValue;
  }

  static Future<void> saveShowResumeVideo(bool val) async {
    await _prefs?.setBool(_keyShowResumeVideo, val);
  }

  static double getIconScale() {
    return _prefs?.getDouble(_keyIconScale) ?? 1.0;
  }

  static Future<void> saveIconScale(double val) async {
    await _prefs?.setDouble(_keyIconScale, val);
  }

  static double getItemPaddingMultiplier() {
    return _prefs?.getDouble(_keyItemPaddingMultiplier) ?? 0.0;
  }

  static Future<void> saveItemPaddingMultiplier(double val) async {
    await _prefs?.setDouble(_keyItemPaddingMultiplier, val);
  }

  // ===== 浏览页双指缩放比例（单 / 双窗口各一份，互不影响）=====
  // 旧版「查看和排序 → 大小和间距选项」的两个滑块已移除，改为浏览页双指
  // 捏合直接缩放；比例单独持久化，旧 icon_scale 仅作首次迁移基准（见
  // FileManagerProvider 初始化）。
  static const String _keySingleWindowZoom = 'single_window_zoom';
  static const String _keyDualWindowZoom = 'dual_window_zoom';

  static double getSingleWindowZoom() {
    return _prefs?.getDouble(_keySingleWindowZoom) ?? 1.0;
  }

  static Future<void> saveSingleWindowZoom(double val) async {
    await _prefs?.setDouble(_keySingleWindowZoom, val);
  }

  static double getDualWindowZoom() {
    return _prefs?.getDouble(_keyDualWindowZoom) ?? 1.0;
  }

  static Future<void> saveDualWindowZoom(double val) async {
    await _prefs?.setDouble(_keyDualWindowZoom, val);
  }

  static FileSortType getSortType() {
    final index = _prefs?.getInt(_keySortType) ?? 0;
    if (index >= 0 && index < FileSortType.values.length) {
      return FileSortType.values[index];
    }
    return FileSortType.nameAsc;
  }

  static Future<void> saveSortType(FileSortType type) async {
    await _prefs?.setInt(_keySortType, type.index);
  }

  static Map<String, FileSortType> getFolderSortTypes() {
    final str = _prefs?.getString(_keyFolderSortTypes);
    if (str == null) return {};
    try {
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((key, value) {
        final idx = value as int;
        if (idx >= 0 && idx < FileSortType.values.length) {
          return MapEntry(key, FileSortType.values[idx]);
        }
        return MapEntry(key, FileSortType.nameAsc);
      });
    } catch (e) {
      debugPrint('Error loading folder sort types: $e');
      return {};
    }
  }

  static Future<void> saveFolderSortTypes(Map<String, FileSortType> map) async {
    final jsonMap = map.map((key, value) => MapEntry(key, value.index));
    await _prefs?.setString(_keyFolderSortTypes, jsonEncode(jsonMap));
  }

  // --- Home Screen Shortcuts ---
  static List<String>? getCategoryOrder() {
    return _prefs?.getStringList(_keyCategoryOrder);
  }

  static Future<void> saveCategoryOrder(List<String> list) async {
    await _prefs?.setStringList(_keyCategoryOrder, list);
  }

  static List<String>? getActiveCategories() {
    return _prefs?.getStringList(_keyActiveCategories);
  }

  static Future<void> saveActiveCategories(List<String> list) async {
    await _prefs?.setStringList(_keyActiveCategories, list);
  }

  static int getCategoriesMigratedVersion() {
    return _prefs?.getInt(_keyCategoriesMigratedVersion) ?? 0;
  }

  static Future<void> saveCategoriesMigratedVersion(int version) async {
    await _prefs?.setInt(_keyCategoriesMigratedVersion, version);
  }

  static int getCategoryCount(String category) {
    return _prefs?.getInt('cat_count_$category') ?? 0;
  }

  static Future<void> saveCategoryCount(String category, int count) async {
    await _prefs?.setInt('cat_count_$category', count);
  }

  static const String _keyCategorySizes = 'cat_sizes';

  /// 批量保存各分类的文件总大小（字节，序列化为 JSON Map 字符串）。
  static Future<void> saveCategorySizes(Map<String, String> sizes) async {
    final str = jsonEncode(sizes);
    await _prefs?.setString(_keyCategorySizes, str);
  }

  /// 获取单个分类的文件总大小缓存（字节），无数据返回 null。
  static int? getCategorySize(String category) {
    final str = _prefs?.getString(_keyCategorySizes);
    if (str == null || str.isEmpty) return null;
    try {
      final map = jsonDecode(str) as Map<String, dynamic>;
      final v = map[category];
      if (v == null) return null;
      return int.tryParse(v.toString());
    } catch (_) {
      return null;
    }
  }

  static const String _keyCustomShortcuts = 'custom_shortcuts';

  static List<CustomShortcutModel>? getCustomShortcuts() {
    final str = _prefs?.getString(_keyCustomShortcuts);
    if (str == null) return null;
    try {
      final list = jsonDecode(str) as List;
      return list
          .map((e) => CustomShortcutModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveCustomShortcuts(
    List<CustomShortcutModel> list,
  ) async {
    final str = jsonEncode(list.map((e) => e.toJson()).toList());
    await _prefs?.setString(_keyCustomShortcuts, str);
  }

  static const String _keyPinnedFolderShortcuts = 'pinned_folder_shortcuts';

  static List<CustomShortcutModel> getPinnedFolderShortcuts() {
    final str = _prefs?.getString(_keyPinnedFolderShortcuts);
    if (str == null) return [];
    try {
      final list = jsonDecode(str) as List;
      return list
          .map((e) => CustomShortcutModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> savePinnedFolderShortcuts(
    List<CustomShortcutModel> list,
  ) async {
    final str = jsonEncode(list.map((e) => e.toJson()).toList());
    await _prefs?.setString(_keyPinnedFolderShortcuts, str);
  }

  static const String _keyAccentColor = 'accent_color';
  static const String _keyFontFamily = 'font_family';

  /// 「应用排版/字体」升级为单选项后，首次启动统一把默认值迁移到「跟随系统字体」。
  /// 旧版本保存的 `font_family=default` 只是历史默认，不代表用户主动选过应用字体。
  static const String _keyFontFamilyOptionVersion =
      'font_family_option_version';
  static const int kFontFamilyOptionVersion = 1;

  static String getAccentColor() {
    return _prefs?.getString(_keyAccentColor) ?? 'blue';
  }

  static Future<void> saveAccentColor(String val) async {
    await _prefs?.setString(_keyAccentColor, val);
  }

  /// 一次性迁移：旧安装的 `font_family` 由历史默认值写成 'default'，
  /// 升级到本版本后必须默认选中「跟随系统字体」，不能让用户误以为自己选过。
  /// 迁移只做一次；之后用户手动选择的字体不会被覆盖。
  static Future<void> _applyFontFamilyOptionMigration() async {
    final seen = _prefs?.getInt(_keyFontFamilyOptionVersion) ?? 0;
    if (seen >= kFontFamilyOptionVersion) return;
    await _prefs?.setString(_keyFontFamily, 'system');
    // 旧独立开关已废弃，清掉避免后续版本再次误读。
    await _prefs?.remove(_keyFollowSystemFont);
    await _prefs?.setInt(_keyFontFamilyOptionVersion, kFontFamilyOptionVersion);
  }

  static String getFontFamily() {
    return _prefs?.getString(_keyFontFamily) ?? 'system';
  }

  static Future<void> saveFontFamily(String val) async {
    await _prefs?.setString(_keyFontFamily, val);
    await _prefs?.setInt(_keyFontFamilyOptionVersion, kFontFamilyOptionVersion);
  }

  /// 是否跟随系统字体（默认开启）：开启时不套用任何应用内字体，全部走系统默认，
  /// 解决「中文跟随系统、英文跟随应用」的割裂现象；关闭后才用 getFontFamily 的选择。
  static const String _keyFollowSystemFont = 'follow_system_font';

  static bool getFollowSystemFont() {
    return _prefs?.getBool(_keyFollowSystemFont) ?? true;
  }

  static Future<void> saveFollowSystemFont(bool val) async {
    await _prefs?.setBool(_keyFollowSystemFont, val);
  }

  static Color getSeedColor(String name) {
    switch (name) {
      case 'orange':
        return const Color(0xFFFF6D00);
      case 'purple':
        return const Color(0xFF8E24AA);
      case 'green':
        return const Color(0xFF03FCE3);
      case 'red':
        return const Color(0xFFD50000);
      case 'gold':
        return const Color(0xFFFFD600);
      case 'pink':
        return const Color(0xFFFF2E93);
      case 'sapphire':
        return const Color(0xFF0F52BA);
      case 'forest':
        return const Color(0xFFA9FC03);
      case 'peach':
        return const Color(0xFFFF7F50);
      case 'blue':
        return const Color(0xFF369FE7);
      case 'custom':
        return getCustomAccentColor();
      case 'dynamic':
      default:
        return const Color(0xFF369FE7);
    }
  }

  static const String _keyCustomAccentColor = 'custom_accent_color';

  static Color getCustomAccentColor() {
    final int? value = _prefs?.getInt(_keyCustomAccentColor);
    if (value != null) return Color(value);
    return const Color(0xFF03FCE3); // 默认霓虹青
  }

  static Future<void> saveCustomAccentColor(Color color) async {
    await _prefs?.setInt(_keyCustomAccentColor, color.value);
  }

  static const String _keyFolderIconStyle = 'folder_icon_style';

  static String getFolderIconStyle() {
    return _prefs?.getString(_keyFolderIconStyle) ?? 'solid';
  }

  static Future<void> saveFolderIconStyle(String val) async {
    await _prefs?.setString(_keyFolderIconStyle, val);
  }

  static String getMenuIconStyle() {
    return _prefs?.getString(_keyMenuIconStyle) ?? 'hamburger';
  }

  static Future<void> saveMenuIconStyle(String val) async {
    await _prefs?.setString(_keyMenuIconStyle, val);
  }

  // --- Preferred Media Category default view & Open With preferences ---
  // 媒体分类页面按类别独立存储「文件夹查看」偏好（true=按文件夹查看，false=按全部项目查看）
  static const String _keyPreferFoldersInMedia = 'prefer_folders_in_media_';
  static const String _keyHideNavigationBar = 'hide_navigation_bar';
  static const String _keyDefaultOpenActionPrefix = 'default_open_action_';
  /// 「打开方式」选「仅此一次」的外部应用按扩展名记忆，用于下次弹窗默认勾选并置顶。
  static const String _keyLastOnceOpenWithPrefix = 'last_once_open_with_';
  static const String _keySkipOpenWithDialog = 'skip_open_with_dialog';

  static bool getPreferFoldersInMedia(
    String mediaType, {
    bool defaultValue = true,
  }) {
    return _prefs?.getBool('$_keyPreferFoldersInMedia$mediaType') ??
        defaultValue;
  }

  static Future<void> savePreferFoldersInMedia(
    String mediaType,
    bool val,
  ) async {
    await _prefs?.setBool('$_keyPreferFoldersInMedia$mediaType', val);
  }

  // --- Media Category Noise Filter Settings ---
  // 按媒体类别启用"过滤小文件/短音视频/0字节/损坏"的噪音过滤。默认全部开启，
  // 用户在"自定义快捷方式"页面可单独关闭任一类。键名格式 `media_noise_filter_<类别名>`。
  static const String _keyMediaNoiseFilterPrefix = 'media_noise_filter_';

  /// 媒体类别噪音过滤的默认档位：
  /// 默认全部开启（true）。关闭后该类别不再按尺寸/时长过滤，保留全部文件。
  static bool getMediaNoiseFilter(String category, {bool defaultValue = true}) {
    return _prefs?.getBool('$_keyMediaNoiseFilterPrefix$category') ??
        defaultValue;
  }

  static Future<void> saveMediaNoiseFilter(
    String category,
    bool enabled,
  ) async {
    await _prefs?.setBool('$_keyMediaNoiseFilterPrefix$category', enabled);
  }

  static bool getHideNavigationBar() {
    return _prefs?.getBool(_keyHideNavigationBar) ?? false;
  }

  static Future<void> saveHideNavigationBar(bool val) async {
    await _prefs?.setBool(_keyHideNavigationBar, val);
  }

  static bool getSkipOpenWithDialog() {
    return _prefs?.getBool(_keySkipOpenWithDialog) ?? false;
  }

  static Future<void> saveSkipOpenWithDialog(bool val) async {
    await _prefs?.setBool(_keySkipOpenWithDialog, val);
  }

  // --- 删除文件二次确认开关 ---
  // 默认开启（删除前显示确认弹窗）；关闭后直接删除不再提示。
  // 弹窗内勾选"删除不再提示"或设置页关闭开关都会持久化此值。
  static const String _keyDeleteConfirmEnabled = 'delete_confirm_enabled';

  static bool getDeleteConfirmEnabled() {
    return _prefs?.getBool(_keyDeleteConfirmEnabled) ?? true;
  }

  static Future<void> saveDeleteConfirmEnabled(bool val) async {
    await _prefs?.setBool(_keyDeleteConfirmEnabled, val);
  }

  static String? getDefaultOpenAction(String ext) {
    final sanitizedExt = ext.toLowerCase().replaceAll('.', '');
    return _prefs?.getString('$_keyDefaultOpenActionPrefix$sanitizedExt');
  }

  static Future<void> saveDefaultOpenAction(String ext, String action) async {
    final sanitizedExt = ext.toLowerCase().replaceAll('.', '');
    await _prefs?.setString(
      '$_keyDefaultOpenActionPrefix$sanitizedExt',
      action,
    );
  }

  static bool getPdfResetDone() {
    return _prefs?.getBool('pdf_reset_done_v1') ?? false;
  }

  static Future<void> savePdfResetDone() async {
    await _prefs?.setBool('pdf_reset_done_v1', true);
  }

  static String? getLastOnceOpenWithApp(String ext) {
    final sanitizedExt = ext.toLowerCase().replaceAll('.', '');
    return _prefs?.getString('$_keyLastOnceOpenWithPrefix$sanitizedExt');
  }

  static Future<void> saveLastOnceOpenWithApp(String ext, String packageName) async {
    final sanitizedExt = ext.toLowerCase().replaceAll('.', '');
    await _prefs?.setString(
      '$_keyLastOnceOpenWithPrefix$sanitizedExt',
      packageName,
    );
  }

  static Future<void> clearLastOnceOpenWithApp(String ext) async {
    final sanitizedExt = ext.toLowerCase().replaceAll('.', '');
    await _prefs?.remove('$_keyLastOnceOpenWithPrefix$sanitizedExt');
  }

  static Future<void> clearAllDefaultOpenActions() async {
    final keys = _prefs?.getKeys() ?? {};
    final keysToRemove = keys
        .where((k) =>
            k.startsWith(_keyDefaultOpenActionPrefix) ||
            k.startsWith(_keyLastOnceOpenWithPrefix))
        .toList();
    for (final key in keysToRemove) {
      await _prefs?.remove(key);
    }
  }

  // --- Address Bar Settings ---
  static bool getShowAddressBar() {
    return _prefs?.getBool(_keyShowAddressBar) ?? true;
  }

  static Future<void> saveShowAddressBar(bool val) async {
    await _prefs?.setBool(_keyShowAddressBar, val);
  }

  // --- Swipe Mode Settings ---
  // 2026-12-19：单指滑动切页已移除，仅保留 'dual'（双指切页）/'none'（关闭）。
  // 历史值 'single' 一律按 'dual' 处理，老用户升级后自动切到新的默认行为。
  static const String _keySwipeMode = 'swipe_mode';

  static String getSwipeMode() {
    final value = _prefs?.getString(_keySwipeMode);
    return value == 'none' ? 'none' : 'dual';
  }

  static Future<void> saveSwipeMode(String val) async {
    await _prefs?.setString(_keySwipeMode, val == 'none' ? 'none' : 'dual');
  }

  static const String _keyShowRecentFiles = 'show_recent_files';
  static const String _keyEnableFolderHighlight = 'enable_folder_highlight';

  static bool getShowRecentFiles() {
    return _prefs?.getBool(_keyShowRecentFiles) ?? true;
  }

  static Future<void> saveShowRecentFiles(bool val) async {
    await _prefs?.setBool(_keyShowRecentFiles, val);
  }

  static bool getEnableFolderHighlight() {
    return _prefs?.getBool(_keyEnableFolderHighlight) ?? true;
  }

  static Future<void> saveEnableFolderHighlight(bool val) async {
    await _prefs?.setBool(_keyEnableFolderHighlight, val);
  }

  static const String _keyEnableDragDrop = 'enable_drag_drop';
  static const String _keyShowDragDropDialog = 'show_drag_drop_dialog';

  static bool getEnableDragDrop() {
    return _prefs?.getBool(_keyEnableDragDrop) ?? true;
  }

  static Future<void> saveEnableDragDrop(bool val) async {
    await _prefs?.setBool(_keyEnableDragDrop, val);
  }

  static bool getShowDragDropDialog() {
    return _prefs?.getBool(_keyShowDragDropDialog) ?? false;
  }

  static Future<void> saveShowDragDropDialog(bool val) async {
    await _prefs?.setBool(_keyShowDragDropDialog, val);
  }

  static const String _keyUse24HourFormat = 'use_24_hour_format';
  static const String _keyDateFormat = 'date_format';
  static const String _keyHideTimeAndDate = 'hide_time_and_date';
  static const String _keyShowFolderContentsCount =
      'show_folder_contents_count';

  static bool getUse24HourFormat() {
    return _prefs?.getBool(_keyUse24HourFormat) ?? true;
  }

  static Future<void> saveUse24HourFormat(bool val) async {
    await _prefs?.setBool(_keyUse24HourFormat, val);
  }

  /// 用户选择的日期格式（intl DateFormat 模式，默认 yyyy-MM-dd）。
  static String getDateFormat() {
    return _prefs?.getString(_keyDateFormat) ?? 'yyyy-MM-dd';
  }

  static Future<void> saveDateFormat(String val) async {
    await _prefs?.setString(_keyDateFormat, val);
  }

  static bool getHideTimeAndDate() {
    return _prefs?.getBool(_keyHideTimeAndDate) ?? false;
  }

  static Future<void> saveHideTimeAndDate(bool val) async {
    await _prefs?.setBool(_keyHideTimeAndDate, val);
  }

  static bool getShowFolderContentsCount() {
    return _prefs?.getBool(_keyShowFolderContentsCount) ?? false;
  }

  static Future<void> saveShowFolderContentsCount(bool val) async {
    await _prefs?.setBool(_keyShowFolderContentsCount, val);
  }

  static const String _keyShowFolderSizes = 'show_folder_sizes';

  static bool getShowFolderSizes() {
    return _prefs?.getBool(_keyShowFolderSizes) ?? false;
  }

  static Future<void> saveShowFolderSizes(bool val) async {
    await _prefs?.setBool(_keyShowFolderSizes, val);
  }

  // --- 底部操作栏位置 (#2) ---
  static const String _keyBottomBarPosition =
      'bottom_bar_position'; // 'spread' | 'left' | 'center' | 'right' | 'full'

  static String getBottomBarPosition() {
    return _prefs?.getString(_keyBottomBarPosition) ?? 'spread';
  }

  static Future<void> saveBottomBarPosition(String val) async {
    await _prefs?.setString(_keyBottomBarPosition, val);
  }

  // --- 首页分类图标显示标签 (#8) ---
  static const String _keyShowCategoryLabels = 'show_category_labels';

  static bool getShowCategoryLabels() {
    return _prefs?.getBool(_keyShowCategoryLabels) ?? true;
  }

  static Future<void> saveShowCategoryLabels(bool val) async {
    await _prefs?.setBool(_keyShowCategoryLabels, val);
  }

  // --- 图片编辑器 DPI 模式 (#1) ---
  static const String _keyImageEditorDpiMode =
      'image_editor_dpi_mode'; // 'pixel' | 'physical'
  static const String _keyImageEditorTargetDpi = 'image_editor_target_dpi';
  static const String _keyImageEditorFileSizeLimit =
      'image_editor_file_size_limit'; // KB, 0=无限制

  static String getImageEditorDpiMode() {
    return _prefs?.getString(_keyImageEditorDpiMode) ?? 'pixel';
  }

  static Future<void> saveImageEditorDpiMode(String val) async {
    await _prefs?.setString(_keyImageEditorDpiMode, val);
  }

  static int getImageEditorTargetDpi() {
    return _prefs?.getInt(_keyImageEditorTargetDpi) ?? 200;
  }

  static Future<void> saveImageEditorTargetDpi(int val) async {
    await _prefs?.setInt(_keyImageEditorTargetDpi, val);
  }

  static int getImageEditorFileSizeLimit() {
    return _prefs?.getInt(_keyImageEditorFileSizeLimit) ?? 0;
  }

  static Future<void> saveImageEditorFileSizeLimit(int val) async {
    await _prefs?.setInt(_keyImageEditorFileSizeLimit, val);
  }

  // --- 视频硬解码模式 (#11) ---
  static const String _keyVideoHwDec =
      'video_hw_dec'; // 'auto' | 'auto-safe' | 'no'

  static String getVideoHwDec() {
    return _prefs?.getString(_keyVideoHwDec) ?? 'auto-safe';
  }

  static Future<void> saveVideoHwDec(String val) async {
    await _prefs?.setString(_keyVideoHwDec, val);
  }

  // --- 音频均衡器预设 (#12) ---
  static const String _keyAudioEqPreset =
      'audio_eq_preset'; // 'flat' | 'vocal' | 'bass' | 'live' | 'jazz'

  static String getAudioEqPreset() {
    return _prefs?.getString(_keyAudioEqPreset) ?? 'flat';
  }

  static Future<void> saveAudioEqPreset(String val) async {
    await _prefs?.setString(_keyAudioEqPreset, val);
  }

  // --- AMOLED 纯黑主题扩展：应用到所有页面 (#9) ---
  static const String _keyAmoledPureBlackAllPages =
      'amoled_pure_black_all_pages';

  static bool getAmoledPureBlackAllPages() {
    return _prefs?.getBool(_keyAmoledPureBlackAllPages) ?? true;
  }

  static Future<void> saveAmoledPureBlackAllPages(bool val) async {
    await _prefs?.setBool(_keyAmoledPureBlackAllPages, val);
  }

  // --- VirusTotal API Key (#5a) ---
  static const String _keyVirusTotalApiKey = 'virustotal_api_key';

  static String? getVirusTotalApiKey() {
    return _prefs?.getString(_keyVirusTotalApiKey);
  }

  static Future<void> saveVirusTotalApiKey(String key) async {
    await _prefs?.setString(_keyVirusTotalApiKey, key);
  }

  // --- VirusTotal 扫描开关（独立于 API Key，关闭不清空 Key） ---
  static const String _keyVirusTotalScanEnabled = 'virustotal_scan_enabled';

  static bool getVirusTotalScanEnabled() {
    return _prefs?.getBool(_keyVirusTotalScanEnabled) ?? false;
  }

  static Future<void> saveVirusTotalScanEnabled(bool val) async {
    await _prefs?.setBool(_keyVirusTotalScanEnabled, val);
  }

  // --- APK 静默安装（root/shizuku） ---
  static const String _keySilentInstall = 'silent_install_enabled';

  static bool getSilentInstall() {
    // 默认开启：检测到 root/shizuku 权限时自动静默安装
    return _prefs?.getBool(_keySilentInstall) ?? true;
  }

  static Future<void> saveSilentInstall(bool val) async {
    await _prefs?.setBool(_keySilentInstall, val);
  }

  // --- 安装后保留安装包（防止系统安装器自动删除源 APK） ---
  static const String _keyKeepApkAfterInstall = 'keep_apk_after_install';

  static bool getKeepApkAfterInstall() {
    return _prefs?.getBool(_keyKeepApkAfterInstall) ?? false;
  }

  static Future<void> saveKeepApkAfterInstall(bool val) async {
    await _prefs?.setBool(_keyKeepApkAfterInstall, val);
  }

  // --- APK 打开方式：'builtin'（内置安装器）/ 'chooser'（系统选择器，允许第三方安装器接管） ---
  static const String _keyApkOpenMode = 'apk_open_mode';

  static String getApkOpenMode() {
    // 默认内置安装器（保持历史行为），用户可在「APK 安装设置」中切换为系统选择器
    return _prefs?.getString(_keyApkOpenMode) ?? 'builtin';
  }

  static Future<void> saveApkOpenMode(String mode) async {
    await _prefs?.setString(_keyApkOpenMode, mode);
  }

  // --- 指纹解锁总开关（默认关闭；与凭据是否登记解耦，确保新用户默认关闭） ---
  static const String _keyBiometricUnlockEnabled = 'biometric_unlock_enabled';

  static bool getBiometricUnlockEnabled() {
    return _prefs?.getBool(_keyBiometricUnlockEnabled) ?? false;
  }

  static Future<void> saveBiometricUnlockEnabled(bool val) async {
    await _prefs?.setBool(_keyBiometricUnlockEnabled, val);
  }

  // --- Google Drive 集成 (#7) ---
  static const String _keyGdriveAccessToken = 'gdrive_access_token';
  static const String _keyGdriveRefreshToken = 'gdrive_refresh_token';

  static const FlutterSecureStorage _gdriveSecure = FlutterSecureStorage();
  static String? _gdriveAccessTokenCache;
  static String? _gdriveRefreshTokenCache;
  static bool _gdriveSecureLoaded = false;

  /// 首次使用前把 secure storage 中的 token 载入内存缓存，
  /// 并将旧版明文 SharedPreferences 记录迁入 secure storage。
  static Future<void> _ensureGdriveTokensLoaded() async {
    if (_gdriveSecureLoaded) return;
    _gdriveSecureLoaded = true;
    try {
      _gdriveAccessTokenCache = await _gdriveSecure.read(
        key: _keyGdriveAccessToken,
      );
      _gdriveRefreshTokenCache = await _gdriveSecure.read(
        key: _keyGdriveRefreshToken,
      );
    } catch (_) {
      return; // secure storage 不可用时回退读明文旧值，保证功能可用
    }
    // 一次性迁移旧明文 token
    final legacyAccess = _prefs?.getString(_keyGdriveAccessToken);
    final legacyRefresh = _prefs?.getString(_keyGdriveRefreshToken);
    if ((legacyAccess != null && legacyAccess.isNotEmpty) ||
        (legacyRefresh != null && legacyRefresh.isNotEmpty)) {
      try {
        if (legacyAccess != null && legacyAccess.isNotEmpty) {
          await _gdriveSecure.write(
            key: _keyGdriveAccessToken,
            value: legacyAccess,
          );
        }
        if (legacyRefresh != null && legacyRefresh.isNotEmpty) {
          await _gdriveSecure.write(
            key: _keyGdriveRefreshToken,
            value: legacyRefresh,
          );
        }
        await _prefs?.remove(_keyGdriveAccessToken);
        await _prefs?.remove(_keyGdriveRefreshToken);
        _gdriveAccessTokenCache ??= legacyAccess;
        _gdriveRefreshTokenCache ??= legacyRefresh;
      } catch (_) {}
    }
  }

  static String? getGoogleDriveAccessToken() {
    return _gdriveAccessTokenCache;
  }

  static Future<void> saveGoogleDriveAccessToken(String token) async {
    await _ensureGdriveTokensLoaded();
    _gdriveAccessTokenCache = token.isEmpty ? null : token;
    try {
      if (token.isEmpty) {
        await _gdriveSecure.delete(key: _keyGdriveAccessToken);
      } else {
        await _gdriveSecure.write(key: _keyGdriveAccessToken, value: token);
      }
    } catch (_) {}
    await _prefs?.remove(_keyGdriveAccessToken);
  }

  static String? getGoogleDriveRefreshToken() {
    return _gdriveRefreshTokenCache;
  }

  static Future<void> saveGoogleDriveRefreshToken(String token) async {
    await _ensureGdriveTokensLoaded();
    _gdriveRefreshTokenCache = token.isEmpty ? null : token;
    try {
      if (token.isEmpty) {
        await _gdriveSecure.delete(key: _keyGdriveRefreshToken);
      } else {
        await _gdriveSecure.write(key: _keyGdriveRefreshToken, value: token);
      }
    } catch (_) {}
    await _prefs?.remove(_keyGdriveRefreshToken);
  }

  // --- 后台播放电池优化白名单提示 (#13) ---
  static const String _keyBatteryOptDismissed = 'battery_opt_dismissed';

  static bool getBatteryOptDismissed() {
    return _prefs?.getBool(_keyBatteryOptDismissed) ?? false;
  }

  static Future<void> saveBatteryOptDismissed(bool val) async {
    await _prefs?.setBool(_keyBatteryOptDismissed, val);
  }

  static const String _keyCachedTotalStorage = 'cached_total_storage';
  static const String _keyCachedUsedStorage = 'cached_used_storage';

  static int getCachedTotalStorage() {
    return _prefs?.getInt(_keyCachedTotalStorage) ?? 0;
  }

  static Future<void> saveCachedTotalStorage(int val) async {
    await _prefs?.setInt(_keyCachedTotalStorage, val);
  }

  static int getCachedUsedStorage() {
    return _prefs?.getInt(_keyCachedUsedStorage) ?? 0;
  }

  static Future<void> saveCachedUsedStorage(int val) async {
    await _prefs?.setInt(_keyCachedUsedStorage, val);
  }

  // --- 存储分析（space）扫描结果缓存 ---
  //
  // 目录递归统计一次要遍历整个内部存储，冷启动后必然会重跑一遍 ⇒ 用户感知
  // 「关掉应用就重新算」。这里持久化上次的分类体积，进页面先秒开渲染缓存，
  // 后台再静默重扫并覆盖。`updatedAt` 用于判定缓存是否足够新。
  static const String _keySpaceScanCache = 'space_scan_cache_v1';

  /// 读缓存。返回 null 表示没有可用缓存（首次安装 / 已损坏）。
  static Map<String, dynamic>? getSpaceScanCache() {
    final str = _prefs?.getString(_keySpaceScanCache);
    if (str == null || str.isEmpty) return null;
    try {
      final decoded = jsonDecode(str);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  static Future<void> saveSpaceScanCache(Map<String, dynamic> data) async {
    try {
      await _prefs?.setString(_keySpaceScanCache, jsonEncode(data));
    } catch (_) {}
  }

  // --- 已装应用列表缓存 ---
  //
  // 原生 getInstalledApps 会对每个包做 queryStatsForPackage / getPackageInfo
  // （逐包 IPC + 磁盘 io），几百个包时是秒级开销。缓存列表后进页面先秒开，
  // 后台再刷新。图标不入缓存（体积大且随主题变化），由内存 `_iconCache` 负责。
  static const String _keyInstalledAppsCache = 'installed_apps_cache_v1';

  static List<Map<String, dynamic>> getInstalledAppsCache() {
    final str = _prefs?.getString(_keyInstalledAppsCache);
    if (str == null || str.isEmpty) return [];
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveInstalledAppsCache(
    List<Map<String, dynamic>> list,
  ) async {
    try {
      await _prefs?.setString(_keyInstalledAppsCache, jsonEncode(list));
    } catch (_) {}
  }

  static const String _keyAdaptiveMultiLineNames = 'adaptive_multiline_names';
  static const String _keyFileNameMaxLines = 'file_name_max_lines';

  /// 旧版布尔开关的兼容读取（1 = 关闭多行，8 = 开启自动完整）。
  static bool getAdaptiveMultiLineNames() {
    return _prefs?.getBool(_keyAdaptiveMultiLineNames) ?? true;
  }

  static Future<void> saveAdaptiveMultiLineNames(bool val) async {
    await _prefs?.setBool(_keyAdaptiveMultiLineNames, val);
  }

  /// 文件名最大显示行数：1（紧凑）/ 3 / 8（自动完整，对标 MT 管理器）。
  /// 从旧版布尔开关平滑迁移：旧「开启」→ 8，旧「关闭」→ 1。
  static int getFileNameMaxLines() {
    final saved = _prefs?.getInt(_keyFileNameMaxLines);
    if (saved != null) {
      if (saved >= 8) return 8;
      if (saved >= 3) return 3;
      return 1;
    }
    return getAdaptiveMultiLineNames() ? 8 : 1;
  }

  static Future<void> saveFileNameMaxLines(int lines) async {
    final clamped = lines >= 8 ? 8 : (lines >= 3 ? 3 : 1);
    await _prefs?.setInt(_keyFileNameMaxLines, clamped);
    await _prefs?.setBool(_keyAdaptiveMultiLineNames, clamped > 1);
  }

  static const String _keyHideActionMenuButtons = 'hide_action_menu_buttons';

  static bool getHideActionMenuButtons() {
    return _prefs?.getBool(_keyHideActionMenuButtons) ?? true;
  }

  static Future<void> saveHideActionMenuButtons(bool val) async {
    await _prefs?.setBool(_keyHideActionMenuButtons, val);
  }

  // 显示三点操作按钮（与 hide_action_menu_buttons 语义相反，默认开启显示）
  static const String _keyShowActionMenuButtons = 'show_action_menu_buttons';

  static bool getShowActionMenuButtons() {
    return _prefs?.getBool(_keyShowActionMenuButtons) ?? true;
  }

  static Future<void> saveShowActionMenuButtons(bool val) async {
    await _prefs?.setBool(_keyShowActionMenuButtons, val);
  }

  // 三点按钮显示模式：'all' | 'single' | 'dual'
  static const String _keyActionMenuDisplayMode = 'action_menu_display_mode';

  static String getActionMenuDisplayMode() {
    return _prefs?.getString(_keyActionMenuDisplayMode) ?? 'all';
  }

  static Future<void> saveActionMenuDisplayMode(String val) async {
    await _prefs?.setString(_keyActionMenuDisplayMode, val);
  }

  static const String _keyAudioBackgroundPlay = 'audio_background_play';
  static const String _keyActiveAppIcon = 'active_app_icon';
  static const String _keyDesktopLyricEnabled = 'desktop_lyric_enabled';
  static const String _keyOpenSLESOutput = 'opensles_output';

  /// mpv AO 兼容模式（[MpvAoMode.key]）。旧键 [_keyOpenSLESOutput] 仅作迁移来源。
  static const String _keyAudioOutputMode = 'audio_output_mode';

  static bool getAudioBackgroundPlay() {
    return _prefs?.getBool(_keyAudioBackgroundPlay) ?? false;
  }

  static Future<void> saveAudioBackgroundPlay(bool val) async {
    await _prefs?.setBool(_keyAudioBackgroundPlay, val);
  }

  /// mpv 音频输出（AO）兼容模式，默认 [MpvAoMode.auto]（audiotrack 优先，可被
  /// 音效类应用接管）。档位语义见 [MpvAoMode]。
  ///
  /// ⚠️ 旧实现是布尔开关 `opensles_output`，其注释「默认走 AudioTrack、开启才切
  /// OpenSL ES」是**错的**：media_kit 在 Android 真机上默认就已把 `ao` 写成单值
  /// `opensles`，所以那个开关开/关时实际 AO 完全一样。这里保留旧键做迁移：
  /// 老用户若开过开关，迁移为 [MpvAoMode.openSlEs]（保持其原有行为）。
  static MpvAoMode getAudioOutputMode() {
    final stored = _prefs?.getString(_keyAudioOutputMode);
    if (stored != null) return MpvAoMode.fromKey(stored);
    final legacy = _prefs?.getBool(_keyOpenSLESOutput) ?? false;
    return legacy ? MpvAoMode.openSlEs : MpvAoMode.auto;
  }

  static Future<void> saveAudioOutputMode(MpvAoMode mode) async {
    await _prefs?.setString(_keyAudioOutputMode, mode.key);
    // 旧键同步维护：让回退到旧版本时行为不至于完全跳变（旧版本只认这个布尔值，
    // 且它当年是「要不要把 audiotrack 加进候选」）。降级场景下的档位语义本就
    // 无法一一对应，这里只保证布尔值处于「合理」一侧：非 auto 视为开。
    await _prefs?.setBool(_keyOpenSLESOutput, mode != MpvAoMode.auto);
  }

  static bool getDesktopLyricEnabled() {
    return _prefs?.getBool(_keyDesktopLyricEnabled) ?? false;
  }

  static Future<void> saveDesktopLyricEnabled(bool val) async {
    await _prefs?.setBool(_keyDesktopLyricEnabled, val);
  }

  // --- 音频频谱可视化 ---
  /// 播放页频谱可视化开关（默认**开启**）。关闭后频谱区不渲染，
  /// Visualizer 也会随之释放（省电，且不再产生原生采集回调）。
  static const String _keyAudioSpectrumEnabled = 'audio_spectrum_enabled';

  static bool getAudioSpectrumEnabled() {
    return _prefs?.getBool(_keyAudioSpectrumEnabled) ?? true;
  }

  static Future<void> saveAudioSpectrumEnabled(bool val) async {
    await _prefs?.setBool(_keyAudioSpectrumEnabled, val);
  }

  // --- 自动下载歌词 ---
  /// 本地找不到歌词时自动在线搜索（默认**开启**：用户要的是「打开就有歌词」）。
  /// 只控制「自动」这一路；手动「在线搜索歌词」不受此开关影响。
  static const String _keyAutoDownloadLyrics = 'auto_download_lyrics';

  static bool getAutoDownloadLyrics() {
    return _prefs?.getBool(_keyAutoDownloadLyrics) ?? false;
  }

  static Future<void> saveAutoDownloadLyrics(bool val) async {
    await _prefs?.setBool(_keyAutoDownloadLyrics, val);
  }

  // --- Audio Playback Mode (0=sequential, 1=list loop, 2=single loop, 3=shuffle) ---
  static const String _keyAudioPlaybackMode = 'audio_playback_mode';

  static int getAudioPlaybackMode() {
    return _prefs?.getInt(_keyAudioPlaybackMode) ?? 0;
  }

  static Future<void> saveAudioPlaybackMode(int mode) async {
    await _prefs?.setInt(_keyAudioPlaybackMode, mode.clamp(0, 3));
  }

  static String getActiveAppIcon() {
    return _prefs?.getString(_keyActiveAppIcon) ?? 'default';
  }

  static Future<void> saveActiveAppIcon(String val) async {
    await _prefs?.setString(_keyActiveAppIcon, val);
  }

  static bool getHideActionText() {
    return _prefs?.getBool(_keyHideActionText) ?? false;
  }

  static Future<void> saveHideActionText(bool val) async {
    await _prefs?.setBool(_keyHideActionText, val);
  }

  static const String _keyCustomCategoryPaths = 'custom_category_paths';

  // --- Remote Server Cache Settings ---
  static const String _keyRemoteCacheAutoCleanDays =
      'remote_cache_auto_clean_days';
  static const String _keyRemoteCacheAutoCleanMinutes =
      'remote_cache_auto_clean_minutes';
  static const String _keyRemoteCacheLastCleanTime =
      'remote_cache_last_clean_time';
  static const String _keyRemoteMediaThumbnailPreview =
      'remote_media_thumbnail_preview';
  static const String _keyWebSharePort = 'web_share_port';
  static const String _keyFtpPort = 'ftp_port';

  /// 崩溃取证：已经提示过用户的报告文件名（避免同一份报告反复提示）。
  static const String _keyNotifiedCrashReports = 'crash_notified_reports';

  /// 崩溃取证：**曾经交付到公共归档目录**的报告文件名（「已交付台账」）。
  ///
  /// 与 `_keyNotifiedCrashReports` 是两件事，别合并：提示集合只在真正弹出提示后
  /// 才写、且只含 `exit_*` / `java_crash_*`；台账覆盖原生镜像会拷的**全部**文件，
  /// 用来判断「公共目录里少掉的那份是不是用户删的」—— 是的话就不再补回来。
  static const String _keyDeliveredCrashReports = 'crash_delivered_reports';

  /// 用户反馈：**已成功上传到反馈端点**的报告文件名（避免重复上传）。
  ///
  /// 与「已提示 / 已交付」台账互不替代：提示只管 UI 只弹一次，交付只管原生
  /// 镜像补拷，本集合只管「这份日志已经发到开发者手里了」。
  static const String _keyUploadedCrashReports = 'crash_uploaded_reports';

  /// 自定义更新源（镜像 / 自建接口）地址。空 = 使用 GitHub 官方 API。
  static const String _keyUpdateApiUrl = 'update_api_url';

  /// 读取自定义更新源；空串表示使用 GitHub 官方源。
  static String getUpdateApiUrl() => _prefs?.getString(_keyUpdateApiUrl) ?? '';

  /// 保存自定义更新源；传空串 / 纯空白 = 恢复官方源（移除键）。
  static Future<void> saveUpdateApiUrl(String url) async {
    final v = url.trim();
    if (v.isEmpty) {
      await _prefs?.remove(_keyUpdateApiUrl);
    } else {
      await _prefs?.setString(_keyUpdateApiUrl, v);
    }
  }

  /// 启动时「发现新版本」弹窗被用户点「忽略」的那一版（存远端 tag，如 `v2.1.7`）。
  ///
  /// 语义：**只要远端 tag 不高于这个值就不再弹窗**。用比较而非相等，
  /// 是为了让用户忽略 2.1.7 之后，出现 2.2.0 时仍能被提示一次；
  /// 也顺带避免「忽略某个比当前还旧的 tag」这种脏数据把后续提示全堵死。
  static const String _keyIgnoredUpdateVersion = 'update_ignored_version';

  /// 读取已忽略的版本号；空串 = 没有忽略任何版本。
  static String getIgnoredUpdateVersion() =>
      _prefs?.getString(_keyIgnoredUpdateVersion) ?? '';

  /// 记住「已忽略该版本的启动提示」；传空串 = 清除（恢复提示）。
  static Future<void> saveIgnoredUpdateVersion(String tag) async {
    final v = tag.trim();
    if (v.isEmpty) {
      await _prefs?.remove(_keyIgnoredUpdateVersion);
    } else {
      await _prefs?.setString(_keyIgnoredUpdateVersion, v);
    }
  }

  /// 「启动时发现新版本弹窗提醒」总开关（默认开）。
  ///
  /// 三处共用**同一个键**，不存在第二套状态：「版本更新」页卡片里的开关、
  /// 启动弹窗的「不再提醒」按钮、[ZenFileApp] 启动检测的早退判据。
  static const String _keyUpdatePromptEnabled = 'update_prompt_enabled';

  /// 是否在启动时弹窗提示新版本。默认 `true`（老用户行为不变）。
  static bool getUpdatePromptEnabled() =>
      _prefs?.getBool(_keyUpdatePromptEnabled) ?? true;

  /// 保存「启动弹窗提醒」开关；回到默认（开）时**移除键**，避免留下与默认同值的脏数据。
  static Future<void> saveUpdatePromptEnabled(bool enabled) async {
    if (enabled) {
      await _prefs?.remove(_keyUpdatePromptEnabled);
    } else {
      await _prefs?.setBool(_keyUpdatePromptEnabled, false);
    }
  }

  /// 获取自动清理天数，0表示不自动清理
  /// @deprecated 保留兼容旧版本，新代码使用 getRemoteCacheAutoCleanMinutes
  static int getRemoteCacheAutoCleanDays() {
    return _prefs?.getInt(_keyRemoteCacheAutoCleanDays) ?? 0;
  }

  /// @deprecated 保留兼容旧版本
  static Future<void> saveRemoteCacheAutoCleanDays(int days) async {
    await _prefs?.setInt(_keyRemoteCacheAutoCleanDays, days);
  }

  /// 获取自动清理间隔（分钟）。
  /// 默认 0（不自动清理）。
  /// 0 表示不自动清理。
  static int getRemoteCacheAutoCleanMinutes() {
    // 兼容旧版本：如果新键不存在但旧键有值，转换为新单位
    if (_prefs?.containsKey(_keyRemoteCacheAutoCleanMinutes) ?? false) {
      return _prefs?.getInt(_keyRemoteCacheAutoCleanMinutes) ?? 0;
    }
    // 旧版本值转换为分钟
    final oldDays = _prefs?.getInt(_keyRemoteCacheAutoCleanDays) ?? 0;
    if (oldDays > 0) {
      return oldDays * 24 * 60;
    }
    // 首次安装默认不自动清理
    return 0;
  }

  static Future<void> saveRemoteCacheAutoCleanMinutes(int minutes) async {
    await _prefs?.setInt(_keyRemoteCacheAutoCleanMinutes, minutes);
  }

  static int getRemoteCacheLastCleanTime() {
    return _prefs?.getInt(_keyRemoteCacheLastCleanTime) ?? 0;
  }

  static Future<void> saveRemoteCacheLastCleanTime(int timestamp) async {
    await _prefs?.setInt(_keyRemoteCacheLastCleanTime, timestamp);
  }

  /// 崩溃取证的「已提示过」报告名集合。
  ///
  /// 判据必须是**报告名**而不是「本次新增份数」：报告文件一旦被删（缓存清理 /
  /// 用户手删 / 重装），按份数判就会把同一份报告再提示一次，形成无限重复提示
  /// （2026-09-25 用户实测）。名字里含崩溃时间戳，天然唯一。
  static List<String> getNotifiedCrashReports() {
    return _prefs?.getStringList(_keyNotifiedCrashReports) ?? const <String>[];
  }

  static Future<void> saveNotifiedCrashReports(List<String> names) async {
    await _prefs?.setStringList(_keyNotifiedCrashReports, names);
  }

  /// 崩溃取证的「已交付台账」：曾经出现在公共归档目录里的报告名。
  ///
  /// 用途只有一个：**用户删掉的报告不要再补回来**。原生每次启动都会把私有存档里
  /// 公共目录缺的补过去（互为兜底），于是用户手删后旧报告会原样复活、看起来像
  /// 「又崩了一堆」（2026-09-28 用户实测）。台账减去公共目录现状 = 用户删过的那些。
  static List<String> getDeliveredCrashReports() {
    return _prefs?.getStringList(_keyDeliveredCrashReports) ?? const <String>[];
  }

  static Future<void> saveDeliveredCrashReports(List<String> names) async {
    await _prefs?.setStringList(_keyDeliveredCrashReports, names);
  }

  /// 用户反馈：已成功上传的报告文件名集合。
  static List<String> getUploadedCrashReports() {
    return _prefs?.getStringList(_keyUploadedCrashReports) ?? const <String>[];
  }

  static Future<void> saveUploadedCrashReports(List<String> names) async {
    await _prefs?.setStringList(_keyUploadedCrashReports, names);
  }

  /// 获取远程媒体文件缩略图预览开关
  static bool getRemoteMediaThumbnailPreview() {
    return _prefs?.getBool(_keyRemoteMediaThumbnailPreview) ?? false;
  }

  static Future<void> saveRemoteMediaThumbnailPreview(bool val) async {
    await _prefs?.setBool(_keyRemoteMediaThumbnailPreview, val);
  }

  /// 获取 Web 共享端口，默认 8080
  static int getWebSharePort() {
    return _prefs?.getInt(_keyWebSharePort) ?? 8080;
  }

  static Future<void> saveWebSharePort(int port) async {
    await _prefs?.setInt(_keyWebSharePort, port);
  }

  /// 获取 FTP 共享端口，默认 9999
  static int getFtpPort() {
    return _prefs?.getInt(_keyFtpPort) ?? 9999;
  }

  static Future<void> saveFtpPort(int port) async {
    await _prefs?.setInt(_keyFtpPort, port);
  }

  static const String _keyFtpUsername = 'ftp_username';
  static const String _keyFtpPassword = 'ftp_password';
  static const String _keyFtpAnonymous = 'ftp_anonymous';

  static String getFtpUsername() {
    return _prefs?.getString(_keyFtpUsername) ?? 'Anonymous';
  }

  static Future<void> saveFtpUsername(String username) async {
    await _prefs?.setString(_keyFtpUsername, username);
  }

  static String getFtpPassword() {
    return _prefs?.getString(_keyFtpPassword) ?? '';
  }

  static Future<void> saveFtpPassword(String password) async {
    await _prefs?.setString(_keyFtpPassword, password);
  }

  /// FTP 是否匿名模式，默认 true
  static bool getFtpAnonymous() {
    return _prefs?.getBool(_keyFtpAnonymous) ?? true;
  }

  static Future<void> saveFtpAnonymous(bool anonymous) async {
    await _prefs?.setBool(_keyFtpAnonymous, anonymous);
  }

  static const String _keyWebSharePassword = 'web_share_password';

  /// Web 分享访问口令；为空表示不启用鉴权（仅限本机网络信任场景）
  static String getWebSharePassword() {
    return _prefs?.getString(_keyWebSharePassword) ?? '';
  }

  static Future<void> saveWebSharePassword(String password) async {
    await _prefs?.setString(_keyWebSharePassword, password);
  }

  static Map<String, List<String>> getCustomCategoryPaths() {
    final str = _prefs?.getString(_keyCustomCategoryPaths);
    if (str == null) return {};
    try {
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((key, value) => MapEntry(key, List<String>.from(value)));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveCustomCategoryPaths(
    Map<String, List<String>> map,
  ) async {
    await _prefs?.setString(_keyCustomCategoryPaths, jsonEncode(map));
  }

  static const String _keyExcludedDefaultPaths = 'excluded_default_paths';

  static Map<String, List<String>> getExcludedDefaultPaths() {
    final str = _prefs?.getString(_keyExcludedDefaultPaths);
    if (str == null) return {};
    try {
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((key, value) => MapEntry(key, List<String>.from(value)));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveExcludedDefaultPaths(
    Map<String, List<String>> map,
  ) async {
    await _prefs?.setString(_keyExcludedDefaultPaths, jsonEncode(map));
  }

  // --- 分类屏蔽文件夹（添加后该分类不再扫描/索引此文件夹下的文件） ---
  static const String _keyExcludedFolders = 'excluded_folders';

  static Map<String, List<String>> getExcludedFolders() {
    final str = _prefs?.getString(_keyExcludedFolders);
    if (str == null) return {};
    try {
      final map = jsonDecode(str) as Map<String, dynamic>;
      return map.map((key, value) => MapEntry(key, List<String>.from(value)));
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveExcludedFolders(Map<String, List<String>> map) async {
    await _prefs?.setString(_keyExcludedFolders, jsonEncode(map));
  }

  static const String _keyCustomCategoryLabels = 'custom_category_labels';

  static Map<String, String> getCustomCategoryLabels() {
    final str = _prefs?.getString(_keyCustomCategoryLabels);
    if (str == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(str) as Map<String, dynamic>);
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveCustomCategoryLabels(Map<String, String> map) async {
    await _prefs?.setString(_keyCustomCategoryLabels, jsonEncode(map));
  }

  static const String _keyCustomFontPath = 'custom_font_path';

  static String? getCustomFontPath() {
    return _prefs?.getString(_keyCustomFontPath);
  }

  static Future<void> saveCustomFontPath(String? val) async {
    if (val == null) {
      await _prefs?.remove(_keyCustomFontPath);
    } else {
      await _prefs?.setString(_keyCustomFontPath, val);
    }
  }

  static const String _keyCustomAppIconPath = 'custom_app_icon_path';

  static String? getCustomAppIconPath() {
    return _prefs?.getString(_keyCustomAppIconPath);
  }

  static Future<void> saveCustomAppIconPath(String? val) async {
    if (val == null) {
      await _prefs?.remove(_keyCustomAppIconPath);
    } else {
      await _prefs?.setString(_keyCustomAppIconPath, val);
    }
  }

  static const String _keyDisableLeftBackGesture = 'disable_left_back_gesture';

  static bool getDisableLeftBackGesture() {
    return _prefs?.getBool(_keyDisableLeftBackGesture) ?? false;
  }

  static Future<void> saveDisableLeftBackGesture(bool val) async {
    await _prefs?.setBool(_keyDisableLeftBackGesture, val);
  }

  static const String _keyTabsList = 'tabs_list';

  static List<Map<String, dynamic>> getSavedTabs() {
    final str = _prefs?.getString(_keyTabsList);
    if (str == null) return [];
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveSavedTabs(List<Map<String, dynamic>> list) async {
    await _prefs?.setString(_keyTabsList, jsonEncode(list));
  }

  // --- Hide Navigation Labels ---
  static const String _keyHideNavLabels = 'hide_nav_labels';

  static bool getHideNavLabels() {
    return _prefs?.getBool(_keyHideNavLabels) ?? false;
  }

  static Future<void> saveHideNavLabels(bool val) async {
    await _prefs?.setBool(_keyHideNavLabels, val);
  }

  // --- Trailing Info Type ---
  static const String _keyTrailingInfoType = 'trailing_info_type';

  static String getTrailingInfoType() {
    return _prefs?.getString(_keyTrailingInfoType) ?? 'none';
  }

  static Future<void> saveTrailingInfoType(String val) async {
    await _prefs?.setString(_keyTrailingInfoType, val);
  }

  // --- Category Icon Shape ---
  static const String _keyCategoryIconShape = 'category_icon_shape';

  static String getCategoryIconShape() {
    return _prefs?.getString(_keyCategoryIconShape) ?? 'square';
  }

  static Future<void> saveCategoryIconShape(String val) async {
    await _prefs?.setString(_keyCategoryIconShape, val);
  }

  static String getAppLocale() {
    return _prefs?.getString(_keyAppLocale) ?? 'system';
  }

  static Future<void> saveAppLocale(String val) async {
    await _prefs?.setString(_keyAppLocale, val);
  }

  // --- 快传接收路径 ---
  static const String _keyQuickTransferReceivePath =
      'quick_transfer_receive_path';

  /// 快传接收页默认保存路径，默认 /storage/emulated/0/ZenFile/Receive
  static String getQuickTransferReceivePath() {
    return _prefs?.getString(_keyQuickTransferReceivePath) ??
        '/storage/emulated/0/ZenFile/Receive';
  }

  static Future<void> saveQuickTransferReceivePath(String val) async {
    await _prefs?.setString(_keyQuickTransferReceivePath, val);
  }

  // --- 快传已记住设备（历史遗留键，已停用） ---
  // 只保留这个键用于在启动时清理旧版本残留数据；新版本不再读取/写入设备名。
  static const String _keyQuickTransferKnownPeers =
      'quick_transfer_known_peers';

  // --- 快传「自动保存」开关 ---
  static const String _keyQuickTransferAutoSave = 'quick_transfer_auto_save';

  /// 快传自动保存：开启后接收方无需手动点「接收」，收到文件清单直接自动接受落盘。
  static bool getQuickTransferAutoSave() {
    return _prefs?.getBool(_keyQuickTransferAutoSave) ?? false;
  }

  static Future<void> saveQuickTransferAutoSave(bool val) async {
    await _prefs?.setBool(_keyQuickTransferAutoSave, val);
  }

  // --- 快传局域网模式收藏设备（参考 LocalSend Favorite devices） ---
  static const String _keyQuickTransferLanFavorites =
      'quick_transfer_lan_favorites';

  /// 局域网模式收藏设备列表（JSON 数组：[{name, host, port}]）。
  /// 收藏的设备跨网段可达（VPN / 路由可达）即可直连——跨局域网传输入口。
  static List<Map<String, dynamic>> getQuickTransferLanFavorites() {
    final raw = _prefs?.getString(_keyQuickTransferLanFavorites);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveQuickTransferLanFavorites(
      List<Map<String, dynamic>> favorites) async {
    await _prefs?.setString(
        _keyQuickTransferLanFavorites, jsonEncode(favorites));
  }

  // --- 快传局域网模式设备指纹（UDP 报文去重） ---
  static const String _keyQuickTransferLanFingerprint =
      'quick_transfer_lan_fingerprint';

  static String getQuickTransferLanFingerprint() {
    return _prefs?.getString(_keyQuickTransferLanFingerprint) ?? '';
  }

  static Future<void> saveQuickTransferLanFingerprint(String val) async {
    await _prefs?.setString(_keyQuickTransferLanFingerprint, val);
  }

  static const String _keyHasSelectedLanguage = 'has_selected_language';

  /// 已同意的《隐私政策》版本（0 = 从未同意）。
  ///
  /// 政策发生实质性变更时把 [kPrivacyPolicyVersion]（见
  /// `privacy_policy_dialog.dart`）+1，所有老用户下次启动会重新弹窗征求同意
  /// （合规要求：变更后需再次取得同意）。
  static const String _keyPrivacyPolicyAcceptedVersion =
      'privacy_policy_accepted_version';

  static int getPrivacyPolicyAcceptedVersion() {
    return _prefs?.getInt(_keyPrivacyPolicyAcceptedVersion) ?? 0;
  }

  static Future<void> setPrivacyPolicyAcceptedVersion(int version) async {
    await _prefs?.setInt(_keyPrivacyPolicyAcceptedVersion, version);
  }

  static bool hasSelectedLanguage() {
    return _prefs?.getBool(_keyHasSelectedLanguage) ?? false;
  }

  static Future<void> setHasSelectedLanguage(bool val) async {
    await _prefs?.setBool(_keyHasSelectedLanguage, val);
  }

  // --- Text Editor Settings ---
  static bool getEditorWordWrap() {
    return _prefs?.getBool(_keyEditorWordWrap) ?? true;
  }

  static Future<void> saveEditorWordWrap(bool val) async {
    await _prefs?.setBool(_keyEditorWordWrap, val);
  }

  static bool getEditorShowLineNumbers() {
    return _prefs?.getBool(_keyEditorShowLineNumbers) ?? false;
  }

  static Future<void> saveEditorShowLineNumbers(bool val) async {
    await _prefs?.setBool(_keyEditorShowLineNumbers, val);
  }

  /// 「打开文档时是否只读」的**历史**偏好键。
  ///
  /// ⚠️ 已**不再被读取**：产品口径改为「每次打开文档都从查看（只读）模式进入，
  /// 要编辑必须主动点锁按钮切换」（见 `text_editor_screen.dart` 的 `_readOnly`）。
  /// 保留读写接口只为兼容既有安装里残留的值，避免升级时出现「读了旧值又不生效」的
  /// 隐性不一致；新代码不要再依赖它来判断打开模式。
  static bool getEditorReadOnly() {
    return _prefs?.getBool(_keyEditorReadOnly) ?? true;
  }

  static Future<void> saveEditorReadOnly(bool val) async {
    await _prefs?.setBool(_keyEditorReadOnly, val);
  }

  static String? getDefaultConflictResolution() {
    return _prefs?.getString('default_conflict_resolution');
  }

  static void saveDefaultConflictResolution(String? value) {
    if (value == null) {
      _prefs?.remove('default_conflict_resolution');
    } else {
      _prefs?.setString('default_conflict_resolution', value);
    }
  }

  // --- Lyric Search Source ---
  /// 在线歌词搜索首选源（auto / qq / kugou / lrclib；auto 为默认）。
  /// 只存字符串，避免 preferences_service 反向依赖歌词源枚举。
  /// 选定源搜不到时由 LyricSearchService 自动依次回退其余源。
  static const String _keyLyricSearchSource = 'lyric_search_source';

  static String? getLyricSearchSource() =>
      _prefs?.getString(_keyLyricSearchSource);

  static Future<void> saveLyricSearchSource(String sourceName) async =>
      _prefs?.setString(_keyLyricSearchSource, sourceName) ?? Future.value();

  // --- Lyric Animation Style ---
  /// 歌词动画风格名（classic / typewriter / meteor / pv / echo / mixed；
  /// 见 LyricAnimationStyle；mixed 为默认）。
  /// 只存字符串，避免 preferences_service 反向依赖风格枚举。
  static const String _keyLyricAnimationStyle = 'lyric_animation_style';

  static String? getLyricAnimationStyleName() =>
      _prefs?.getString(_keyLyricAnimationStyle);

  static Future<void> saveLyricAnimationStyleName(String styleName) async =>
      _prefs?.setString(_keyLyricAnimationStyle, styleName) ?? Future.value();

  // --- Lyric Source Priority ---
  /// 内嵌歌词与本地同名 .lrc 同时存在时的读取优先级：
  /// [lyricPriorityEmbedded] 内嵌优先（默认，沿用既有行为，避免自动下载残留的
  /// .lrc 盖掉内嵌歌词）；[lyricPriorityLocal] 本地优先（issue #125 建议：
  /// 同名 .lrc 更可控，WAV 等格式内嵌歌词兼容性弱）。
  static const String _keyLyricPriority = 'lyric_priority';
  static const String lyricPriorityEmbedded = 'embedded';
  static const String lyricPriorityLocal = 'local';

  static String getLyricPriority() {
    final v = _prefs?.getString(_keyLyricPriority);
    return v == lyricPriorityLocal ? lyricPriorityLocal : lyricPriorityEmbedded;
  }

  static Future<void> saveLyricPriority(String priority) async =>
      _prefs?.setString(_keyLyricPriority, priority) ?? Future.value();

  // --- Lyrics Display Mode ---
  /// 歌词显示模式：0=关闭, 1=单行, 2=多行内联（半屏）。
  /// 全屏（3）为瞬时态，不落盘。读取时钳制在 0..2，异常值回落 1（默认单行）。
  /// 2026-12-17：默认由半屏改为单行——单行会显示封面卡片，符合 #110 反馈；
  /// 仅影响首次安装/无历史偏好的用户，老用户已保存的模式不受影响。
  static const String _keyLyricsDisplayMode = 'lyrics_display_mode';

  static int getLyricsDisplayMode() {
    final v = _prefs?.getInt(_keyLyricsDisplayMode) ?? 1;
    return (v >= 0 && v <= 2) ? v : 1;
  }

  static Future<void> saveLyricsDisplayMode(int mode) async =>
      _prefs?.setInt(_keyLyricsDisplayMode, mode) ?? Future.value();

  // --- Lyrics Colors ---
  /// 歌词三色（null = 跟随主题默认）：
  /// [unplayed] 未唱到的歌词，默认 colorScheme.onSurface；
  /// [current] 正在演唱的字/行，默认主题强调色；
  /// [played] 已唱过的歌词，默认主题强调色。
  /// 存 ARGB int；删除 key 即恢复默认。
  static const String _keyLyricColorUnplayed = 'lyric_color_unplayed';
  static const String _keyLyricColorCurrent = 'lyric_color_current';
  static const String _keyLyricColorPlayed = 'lyric_color_played';

  static Color? getLyricColorUnplayed() {
    final v = _prefs?.getInt(_keyLyricColorUnplayed);
    return v == null ? null : Color(v);
  }

  static Color? getLyricColorCurrent() {
    final v = _prefs?.getInt(_keyLyricColorCurrent);
    return v == null ? null : Color(v);
  }

  static Color? getLyricColorPlayed() {
    final v = _prefs?.getInt(_keyLyricColorPlayed);
    return v == null ? null : Color(v);
  }

  static Future<void> saveLyricColorUnplayed(Color? color) async {
    if (color == null) {
      await _prefs?.remove(_keyLyricColorUnplayed);
    } else {
      await _prefs?.setInt(_keyLyricColorUnplayed, color.toARGB32());
    }
  }

  static Future<void> saveLyricColorCurrent(Color? color) async {
    if (color == null) {
      await _prefs?.remove(_keyLyricColorCurrent);
    } else {
      await _prefs?.setInt(_keyLyricColorCurrent, color.toARGB32());
    }
  }

  static Future<void> saveLyricColorPlayed(Color? color) async {
    if (color == null) {
      await _prefs?.remove(_keyLyricColorPlayed);
    } else {
      await _prefs?.setInt(_keyLyricColorPlayed, color.toARGB32());
    }
  }

  // --- Lyric Time Offset ---
  // 全局偏移 + 单曲覆盖（单曲设置过即覆盖全局，仅对该歌曲生效）。
  // 单位毫秒；正值 = 歌词延后，负值 = 歌词提前。范围 ±30s。
  static const String _keyLyricOffsetGlobal = 'lyric_offset_global';
  static const String _keyLyricOffsetPerSong = 'lyric_offset_per_song';
  static const int lyricOffsetMinMs = -30000;
  static const int lyricOffsetMaxMs = 30000;

  /// 全局歌词偏移（毫秒），默认 0。
  static int getLyricOffsetGlobal() {
    final v = _prefs?.getInt(_keyLyricOffsetGlobal) ?? 0;
    return v.clamp(lyricOffsetMinMs, lyricOffsetMaxMs);
  }

  static Future<void> saveLyricOffsetGlobal(int ms) async {
    await _prefs?.setInt(
      _keyLyricOffsetGlobal,
      ms.clamp(lyricOffsetMinMs, lyricOffsetMaxMs),
    );
  }

  /// 单曲歌词偏移（毫秒）；null = 未设置（回落全局）。
  static int? getLyricOffsetForSong(String audioPath) {
    if (audioPath.isEmpty) return null;
    final json = _prefs?.getString(_keyLyricOffsetPerSong);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final v = map[audioPath];
      if (v is int) return v.clamp(lyricOffsetMinMs, lyricOffsetMaxMs);
      if (v is num) {
        return v.toInt().clamp(lyricOffsetMinMs, lyricOffsetMaxMs);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 保存单曲歌词偏移（覆盖全局，仅对 [audioPath] 生效）。
  static Future<void> saveLyricOffsetForSong(String audioPath, int ms) async {
    if (audioPath.isEmpty) return;
    final json = _prefs?.getString(_keyLyricOffsetPerSong);
    Map<String, dynamic> map = {};
    if (json != null) {
      try {
        map = jsonDecode(json) as Map<String, dynamic>;
      } catch (_) {
        map = {};
      }
    }
    map[audioPath] = ms.clamp(lyricOffsetMinMs, lyricOffsetMaxMs);
    await _prefs?.setString(_keyLyricOffsetPerSong, jsonEncode(map));
  }

  /// 清除单曲偏移（回落到全局）。
  static Future<void> removeLyricOffsetForSong(String audioPath) async {
    if (audioPath.isEmpty) return;
    final json = _prefs?.getString(_keyLyricOffsetPerSong);
    if (json == null) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      map.remove(audioPath);
      await _prefs?.setString(_keyLyricOffsetPerSong, jsonEncode(map));
    } catch (_) {}
  }

  // --- Lyric File Mappings ---
  static const String _keyLyricMappings = 'lyric_file_mappings';

  /// 获取音频文件对应的歌词文件路径
  static String? getLyricMapping(String audioPath) {
    final json = _prefs?.getString(_keyLyricMappings);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return map[audioPath] as String?;
    } catch (_) {
      return null;
    }
  }

  /// 保存音频文件与歌词文件的映射关系
  static Future<void> saveLyricMapping(String audioPath, String lrcPath) async {
    final json = _prefs?.getString(_keyLyricMappings);
    Map<String, dynamic> map = {};
    if (json != null) {
      try {
        map = jsonDecode(json) as Map<String, dynamic>;
      } catch (_) {
        map = {};
      }
    }
    map[audioPath] = lrcPath;
    await _prefs?.setString(_keyLyricMappings, jsonEncode(map));
  }

  /// 移除音频文件的歌词映射
  static Future<void> removeLyricMapping(String audioPath) async {
    final json = _prefs?.getString(_keyLyricMappings);
    if (json == null) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      map.remove(audioPath);
      await _prefs?.setString(_keyLyricMappings, jsonEncode(map));
    } catch (_) {}
  }

  // --- Audio Playback Position Memory ---
  static const String _keyLastPlaybackPosition = 'last_playback_position';
  static const String _keyLastPlayedAudio = 'last_played_audio';

  /// 获取音频文件保存的播放进度（毫秒），返回 null 表示无记录
  /// 仅返回最后一次播放的音频文件的进度
  static int? getPlaybackPosition(String audioPath) {
    final json = _prefs?.getString(_keyLastPlaybackPosition);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final savedPath = map['path'] as String?;
      final position = map['position'];
      if (savedPath == audioPath && position != null) {
        if (position is int) return position;
        if (position is num) return position.toInt();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 保存音频文件的播放进度（毫秒）
  /// 仅保存最后一次播放的音频文件的进度
  static Future<void> savePlaybackPosition(
    String audioPath,
    int positionMs,
  ) async {
    final map = {'path': audioPath, 'position': positionMs};
    await _prefs?.setString(_keyLastPlaybackPosition, jsonEncode(map));
  }

  /// 清除指定音频的播放进度记录
  static Future<void> clearPlaybackPosition(String audioPath) async {
    final json = _prefs?.getString(_keyLastPlaybackPosition);
    if (json == null) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final savedPath = map['path'] as String?;
      if (savedPath == audioPath) {
        await _prefs?.remove(_keyLastPlaybackPosition);
      }
    } catch (_) {}
  }

  /// 获取上次播放的音频信息 {path, title, artist}
  static Map<String, String>? getLastPlayedAudio() {
    final json = _prefs?.getString(_keyLastPlayedAudio);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final path = map['path'] as String?;
      if (path == null || path.isEmpty) return null;
      return {
        'path': path,
        'title': map['title'] as String? ?? '',
        'artist': map['artist'] as String? ?? '',
      };
    } catch (_) {
      return null;
    }
  }

  /// 保存上次播放的音频信息
  static Future<void> saveLastPlayedAudio(
    String path,
    String title,
    String artist,
  ) async {
    final map = {'path': path, 'title': title, 'artist': artist};
    await _prefs?.setString(_keyLastPlayedAudio, jsonEncode(map));
  }

  // --- Video Playback Position Memory ---
  static const String _keyVideoPlaybackPositions = 'video_playback_positions';
  static const String _keyLastPlayedVideo = 'last_played_video';
  static const String _keyVideoCustomAspectRatio = 'video_custom_aspect_ratio';
  static const String _keySubtitleFontSize = 'video_subtitle_font_size';
  static const String _keySubtitlePosition = 'video_subtitle_position';
  static const String _keySubtitleNoBackground = 'video_subtitle_no_background';
  static const String _keyVideoHwdec =
      'video_hwdec'; // true=硬解(auto-safe), false=软解(no)
  static const String _keyVideoProgressAlwaysShow =
      'video_progress_always_show';
  static const String _keyVideoPlaybackSpeed = 'video_playback_speed';
  static const String _keyVideoLongPressSpeed = 'video_long_press_speed';
  static const String _keyVideoBrightnessOnLeft = 'video_brightness_on_left';
  static const String _keyVideoVolume = 'video_volume';
  static const String _keyImageFitMode =
      'image_fit_mode'; // 0=适应宽度(contained) 1=适应高度 2=原始大小
  static const String _keyImageSeamlessMode =
      'image_seamless_mode'; // 图片查看器无缝浏览（纵向连续滚动）开关
  static const String _keyVideoBackgroundMode = 'video_background_mode';

  /// 获取视频解码方式：true=硬解, false=软解，默认 true（硬解）
  static bool getUseHardwareDecode({bool defaultValue = true}) {
    return _prefs?.getBool(_keyVideoHwdec) ?? defaultValue;
  }

  /// 保存视频解码方式：true=硬解, false=软解
  static Future<void> saveUseHardwareDecode(bool useHardware) async {
    await _prefs?.setBool(_keyVideoHwdec, useHardware);
  }

  /// 获取视频文件保存的播放进度（毫秒），返回 null 表示无记录
  static int? getVideoPlaybackPosition(String videoPath) {
    final json = _prefs?.getString(_keyVideoPlaybackPositions);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final pos = map[videoPath];
      if (pos is int) return pos;
      if (pos is num) return pos.toInt();
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 保存视频文件的播放进度（毫秒）
  static Future<void> saveVideoPlaybackPosition(
    String videoPath,
    int positionMs,
  ) async {
    final json = _prefs?.getString(_keyVideoPlaybackPositions);
    Map<String, dynamic> map = {};
    if (json != null) {
      try {
        map = jsonDecode(json) as Map<String, dynamic>;
      } catch (_) {
        map = {};
      }
    }
    map[videoPath] = positionMs;
    await _prefs?.setString(_keyVideoPlaybackPositions, jsonEncode(map));
  }

  /// 清除指定视频的播放进度记录
  static Future<void> clearVideoPlaybackPosition(String videoPath) async {
    final json = _prefs?.getString(_keyVideoPlaybackPositions);
    if (json == null) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      map.remove(videoPath);
      await _prefs?.setString(_keyVideoPlaybackPositions, jsonEncode(map));
    } catch (_) {}
  }

  /// 获取上次播放的视频信息 {path, title}
  static Map<String, String>? getLastPlayedVideo() {
    final json = _prefs?.getString(_keyLastPlayedVideo);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final path = map['path'] as String?;
      if (path == null || path.isEmpty) return null;
      return {'path': path, 'title': map['title'] as String? ?? ''};
    } catch (_) {
      return null;
    }
  }

  /// 保存上次播放的视频信息
  static Future<void> saveLastPlayedVideo(String path, String title) async {
    final map = {'path': path, 'title': title};
    await _prefs?.setString(_keyLastPlayedVideo, jsonEncode(map));
  }

  // --- 「记住播放位置」开关（默认开启） ---
  // 关闭时不写入任何播放进度/上次播放信息；开关关闭动作会同时清空已有记录。
  static const String _keyRememberAudioPosition = 'remember_audio_position';
  static const String _keyRememberVideoPosition = 'remember_video_position';

  /// 是否记住音频播放位置，默认 true
  static bool getRememberAudioPosition() {
    return _prefs?.getBool(_keyRememberAudioPosition) ?? true;
  }

  static Future<void> saveRememberAudioPosition(bool val) async {
    await _prefs?.setBool(_keyRememberAudioPosition, val);
  }

  /// 是否记住视频播放位置，默认 true
  static bool getRememberVideoPosition() {
    return _prefs?.getBool(_keyRememberVideoPosition) ?? true;
  }

  static Future<void> saveRememberVideoPosition(bool val) async {
    await _prefs?.setBool(_keyRememberVideoPosition, val);
  }

  /// 清空音频播放进度记录（保留 last_played_audio：
  /// 关闭「记住播放位置」后顶部「继续播放」卡片仍显示最后播放的文件）
  static Future<void> clearAudioPlaybackPositions() async {
    await _prefs?.remove(_keyLastPlaybackPosition);
  }

  /// 清空视频播放进度 map（保留 last_played_video，语义同上）
  static Future<void> clearVideoPlaybackPositions() async {
    await _prefs?.remove(_keyVideoPlaybackPositions);
  }

  /// 获取视频自定义缩放比例，默认 16:9
  static double getVideoCustomAspectRatio() {
    return _prefs?.getDouble(_keyVideoCustomAspectRatio) ?? 16 / 9;
  }

  /// 保存视频自定义缩放比例
  static Future<void> saveVideoCustomAspectRatio(double value) async {
    await _prefs?.setDouble(_keyVideoCustomAspectRatio, value);
  }

  /// 获取字幕字体大小，默认 24
  static double getSubtitleFontSize() {
    return _prefs?.getDouble(_keySubtitleFontSize) ?? 24;
  }

  /// 保存字幕字体大小
  static Future<void> saveSubtitleFontSize(double value) async {
    await _prefs?.setDouble(_keySubtitleFontSize, value);
  }

  /// 获取字幕垂直位置（0-100，100=底部，0=顶部），默认 100
  static double getSubtitlePosition() {
    return _prefs?.getDouble(_keySubtitlePosition) ?? 100;
  }

  /// 保存字幕垂直位置
  static Future<void> saveSubtitlePosition(double value) async {
    await _prefs?.setDouble(_keySubtitlePosition, value);
  }

  /// 获取是否移除字幕背景（true=透明无背景），默认 false
  static bool getSubtitleNoBackground() {
    return _prefs?.getBool(_keySubtitleNoBackground) ?? false;
  }

  /// 保存字幕背景移除开关
  static Future<void> saveSubtitleNoBackground(bool value) async {
    await _prefs?.setBool(_keySubtitleNoBackground, value);
  }

  // --- 视频文件与手动添加字幕的映射（持久化，避免退出重播后需重新添加）---
  static const String _keySubtitleMappings = 'video_subtitle_mappings';

  /// 获取某视频手动指定的外挂字幕路径（无则返回 null）。
  static String? getSubtitleMapping(String videoPath) {
    final json = _prefs?.getString(_keySubtitleMappings);
    if (json == null) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return map[videoPath] as String?;
    } catch (_) {
      return null;
    }
  }

  /// 保存某视频手动指定的外挂字幕路径。
  static Future<void> saveSubtitleMapping(
    String videoPath,
    String subtitlePath,
  ) async {
    final json = _prefs?.getString(_keySubtitleMappings);
    Map<String, dynamic> map = {};
    if (json != null) {
      try {
        map = jsonDecode(json) as Map<String, dynamic>;
      } catch (_) {
        map = {};
      }
    }
    map[videoPath] = subtitlePath;
    await _prefs?.setString(_keySubtitleMappings, jsonEncode(map));
  }

  /// 获取视频进度条常驻开关，默认 false（控制条隐藏时进度条一并隐藏）
  static bool getVideoProgressAlwaysShow() {
    return _prefs?.getBool(_keyVideoProgressAlwaysShow) ?? false;
  }

  /// 保存视频进度条常驻开关
  static Future<void> saveVideoProgressAlwaysShow(bool value) async {
    await _prefs?.setBool(_keyVideoProgressAlwaysShow, value);
  }

  /// 获取视频默认播放倍速，默认 1.0
  static double getVideoPlaybackSpeed() {
    return _prefs?.getDouble(_keyVideoPlaybackSpeed) ?? 1.0;
  }

  /// 保存视频默认播放倍速
  static Future<void> saveVideoPlaybackSpeed(double value) async {
    await _prefs?.setDouble(_keyVideoPlaybackSpeed, value);
  }

  /// 获取长按倍速值，默认 2.0（issue #33 反馈：长按倍速自定义）
  static double getVideoLongPressSpeed() {
    return _prefs?.getDouble(_keyVideoLongPressSpeed) ?? 2.0;
  }

  /// 保存长按倍速值
  static Future<void> saveVideoLongPressSpeed(double value) async {
    await _prefs?.setDouble(_keyVideoLongPressSpeed, value);
  }

  /// 左侧上下滑是否调节亮度（默认 true：左亮度右音量，与主流播放器一致；
  /// false = 左音量右亮度旧版习惯）。issue #33 反馈：希望可配置。
  static bool getVideoBrightnessOnLeft() {
    return _prefs?.getBool(_keyVideoBrightnessOnLeft) ?? true;
  }

  /// 保存左侧上下滑调节亮度的开关
  static Future<void> saveVideoBrightnessOnLeft(bool value) async {
    await _prefs?.setBool(_keyVideoBrightnessOnLeft, value);
  }

  /// 获取视频音量（0-1），默认 1.0
  static double getVideoVolume() {
    return _prefs?.getDouble(_keyVideoVolume) ?? 1.0;
  }

  /// 保存视频音量（0-1）
  static Future<void> saveVideoVolume(double value) async {
    await _prefs?.setDouble(_keyVideoVolume, value);
  }

  /// 获取图片显示模式：0=适应宽度(contained) 1=适应高度 2=原始大小，默认 0
  static int getImageFitMode() {
    return _prefs?.getInt(_keyImageFitMode) ?? 0;
  }

  /// 保存图片显示模式
  static Future<void> saveImageFitMode(int value) async {
    await _prefs?.setInt(_keyImageFitMode, value);
  }

  /// 获取图片查看器无缝浏览模式开关，默认 false（左右翻页）
  static bool getImageSeamlessMode() {
    return _prefs?.getBool(_keyImageSeamlessMode) ?? false;
  }

  /// 保存图片查看器无缝浏览模式开关
  static Future<void> saveImageSeamlessMode(bool value) async {
    await _prefs?.setBool(_keyImageSeamlessMode, value);
  }

  /// 获取视频后台播放偏好（记住上次选择），默认 false
  static bool getVideoBackgroundMode() {
    return _prefs?.getBool(_keyVideoBackgroundMode) ?? false;
  }

  /// 保存视频后台播放偏好
  static Future<void> saveVideoBackgroundMode(bool value) async {
    await _prefs?.setBool(_keyVideoBackgroundMode, value);
  }

  /// 移除某视频的手手动字幕映射。
  static Future<void> removeSubtitleMapping(String videoPath) async {
    final json = _prefs?.getString(_keySubtitleMappings);
    if (json == null) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      map.remove(videoPath);
      await _prefs?.setString(_keySubtitleMappings, jsonEncode(map));
    } catch (_) {}
  }

  // --- Drawer Section Expanded State ---
  static const String _keyDrawerSectionExpanded = 'drawer_section_expanded_';

  /// 获取抽屉栏目是否展开，默认折叠（false）
  static bool getDrawerSectionExpanded(
    String sectionKey, {
    bool defaultValue = false,
  }) {
    return _prefs?.getBool('$_keyDrawerSectionExpanded$sectionKey') ??
        defaultValue;
  }

  /// 保存抽屉栏目展开/折叠状态
  static Future<void> saveDrawerSectionExpanded(
    String sectionKey,
    bool expanded,
  ) async {
    await _prefs?.setBool('$_keyDrawerSectionExpanded$sectionKey', expanded);
  }

  // --- Pin browse action bar (issue #86) ---
  /// 固定浏览操作栏：开启后滚动时操作栏不再自动折叠。默认 false = 维持
  /// 现有「滚动折叠让出空间」行为，老用户升级无感。
  static const String _keyPinBrowseActionBar = 'pin_browse_action_bar';

  static bool getPinBrowseActionBar() =>
      _prefs?.getBool(_keyPinBrowseActionBar) ?? false;

  static Future<void> savePinBrowseActionBar(bool pinned) async {
    await _prefs?.setBool(_keyPinBrowseActionBar, pinned);
  }

  // --- Swipe-up-to-open Favorites (issue #85) ---
  /// 上滑底部导航栏 / 浏览操作栏打开收藏夹的总开关。默认开启；关闭后
  /// 系统手势导航的误触不再弹面板，收藏夹仍可从抽屉 / 全局搜索进入。
  static const String _keySwipeUpToFavorites = 'swipe_up_to_favorites';

  /// 默认 true：老用户升级后行为不变。
  static bool getSwipeUpToFavorites() =>
      _prefs?.getBool(_keySwipeUpToFavorites) ?? true;

  static Future<void> saveSwipeUpToFavorites(bool enabled) async {
    await _prefs?.setBool(_keySwipeUpToFavorites, enabled);
  }

  // --- Favorites Group Collapsed State ---
  static const String _keyFavoritesGroupCollapsed = 'favorites_group_collapsed';

  /// 获取被折叠的收藏分组 key 集合（默认空集合 = 全部展开）
  static Set<String> getFavoritesGroupCollapsed() {
    final str = _prefs?.getString(_keyFavoritesGroupCollapsed);
    if (str == null) return {};
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded.map((e) => e as String).toSet();
    } catch (_) {
      return {};
    }
  }

  /// 保存被折叠的收藏分组 key 集合
  static Future<void> saveFavoritesGroupCollapsed(Set<String> collapsed) async {
    await _prefs?.setString(
      _keyFavoritesGroupCollapsed,
      jsonEncode(collapsed.toList()),
    );
  }

  // --- Categories Grid Columns ---
  static const String _keyCategoriesGridColumns = 'categories_grid_columns';

  /// 分类页网格末尾「自定义」入口是否可见（默认开启）
  static const String _keyCustomEntryVisible = 'custom_entry_visible';

  static bool getCustomEntryVisible({bool defaultValue = true}) {
    return _prefs?.getBool(_keyCustomEntryVisible) ?? defaultValue;
  }

  static Future<void> saveCustomEntryVisible(bool visible) async {
    await _prefs?.setBool(_keyCustomEntryVisible, visible);
  }

  /// 获取分类页网格列数，默认 3 列
  static int getCategoriesGridColumns({int defaultValue = 3}) {
    return _prefs?.getInt(_keyCategoriesGridColumns) ?? defaultValue;
  }

  /// 保存分类页网格列数
  static Future<void> saveCategoriesGridColumns(int columns) async {
    await _prefs?.setInt(_keyCategoriesGridColumns, columns);
  }

  /// 分类卡片样式：1 = 极简（默认），0 = 仅保留边框。
  ///
  /// 只影响网格卡片的装饰层（底色 / 边框 / 阴影），图标、标题、计数与说明
  /// 一律保留 —— 供用户对比「有卡片框」与「纯图标文字」哪种更清晰。
  static const String _keyCategoryCardStyle = 'category_card_style';

  static int getCategoryCardStyle({int defaultValue = 1}) {
    return _prefs?.getInt(_keyCategoryCardStyle) ?? defaultValue;
  }

  static Future<void> saveCategoryCardStyle(int style) async {
    await _prefs?.setInt(_keyCategoryCardStyle, style);
  }

  // --- Bottom nav tab customization ---
  // 底部导航第 2/3 槽位可被自定义快捷方式页中的任意入口替换（第 1/2 个「分类/浏览」为滑动轴心，固定）。
  // 配置格式 JSON：{"type":"builtin","key":"tab_transfers"|"tab_settings"}
  //               {"type":"category","key":"<分类 labelKey>"}
  //               {"type":"shortcut","key":"<自定义快捷方式 id>"}
  static const String _keyBottomTabSlot0 = 'bottom_tab_slot0';
  static const String _keyBottomTabSlot1 = 'bottom_tab_slot1';
  static const String _keyBottomTabSlot2 = 'bottom_tab_slot2';
  static const String _keyBottomTabSlot3 = 'bottom_tab_slot3';
  // 第 5 槽（index 4）：默认关闭；开启后未配置时显示「工具箱」。
  static const String _keyBottomTabSlot4 = 'bottom_tab_slot4';

  static String _bottomTabSlotKey(int slot) {
    switch (slot) {
      case 0:
        return _keyBottomTabSlot0;
      case 1:
        return _keyBottomTabSlot1;
      case 3:
        return _keyBottomTabSlot3;
      case 4:
        return _keyBottomTabSlot4;
      default:
        return _keyBottomTabSlot2;
    }
  }

  /// 读取底部导航槽位配置；未配置或损坏返回 null（即默认内置页）。
  static Map<String, String>? getBottomTabSlotConfig(int slot) {
    final key = _bottomTabSlotKey(slot);
    final str = _prefs?.getString(key);
    if (str == null || str.isEmpty) return null;
    try {
      final decoded = jsonDecode(str) as Map<String, dynamic>;
      final type = decoded['type'] as String?;
      final k = decoded['key'] as String?;
      if (type == null || k == null || k.isEmpty) return null;
      return {'type': type, 'key': k};
    } catch (_) {
      return null;
    }
  }

  /// 保存底部导航槽位配置；传 null 恢复默认内置页。
  static Future<void> saveBottomTabSlotConfig(
    int slot,
    Map<String, String>? config,
  ) async {
    final key = _bottomTabSlotKey(slot);
    if (config == null) {
      await _prefs?.remove(key);
    } else {
      await _prefs?.setString(key, jsonEncode(config));
    }
  }

  /// 槽位是否显示在底部导航栏（「自定义入口」选择页可选「关闭」）。
  ///
  /// 「槽位开关」与「槽位配置了哪个页面」是两个正交维度：关闭只影响可见性，
  /// 不清空原配置；重新选择页面即视为重新开启（覆盖配置 + 置 true）。
  /// 这里用独立 bool key 而不是把「关闭」编码成槽位配置的哨兵值：
  /// [getBottomTabSlotConfig] 返回 null 的语义是「未配置 = 默认内置页」，
  /// 混入哨兵会让所有按 null 判断默认页的调用点都要加特判。
  ///
  /// 默认：槽位 1-4（index 0-3）开启，第 5 槽（index 4）关闭 —— 老用户没有
  /// 该 key，读到的默认值即旧行为（原 4 槽原样显示），无需任何迁移。
  static String _bottomTabSlotEnabledKey(int slot) =>
      'bottom_tab_slot${slot}_enabled';

  static bool getBottomTabSlotEnabled(int slot) {
    // 只有第 5 槽默认关闭，其余默认开启。
    return _prefs?.getBool(_bottomTabSlotEnabledKey(slot)) ?? slot != 4;
  }

  static Future<void> saveBottomTabSlotEnabled(int slot, bool enabled) async {
    await _prefs?.setBool(_bottomTabSlotEnabledKey(slot), enabled);
  }

  /// 清除槽位开关的自定义值，回到默认（1-4 开、5 关）。选择页「恢复默认」时调用。
  static Future<void> clearBottomTabSlotEnabled(int slot) async {
    await _prefs?.remove(_bottomTabSlotEnabledKey(slot));
  }

  /// 底部导航栏总开关（自定义快捷方式页配置）：关闭时底部 4-tab 折叠隐藏，默认开启。
  static const String _keyBottomNavBarEnabled = 'bottom_nav_bar_enabled';

  static bool getBottomNavBarEnabled({bool defaultValue = true}) {
    return _prefs?.getBool(_keyBottomNavBarEnabled) ?? defaultValue;
  }

  static Future<void> saveBottomNavBarEnabled(bool enabled) async {
    await _prefs?.setBool(_keyBottomNavBarEnabled, enabled);
  }

  /// 「导航栏常驻」：是否让底部 4-tab 在其他（壳内）页面也保持显示，默认关闭。
  /// 关闭后，从分类页 / 抽屉等进入的页面恢复为整页全屏（旧行为）。
  static const String _keyPersistentTabBar = 'persistent_tab_bar';

  static bool getPersistentTabBar({bool defaultValue = false}) {
    return _prefs?.getBool(_keyPersistentTabBar) ?? defaultValue;
  }

  static Future<void> savePersistentTabBar(bool enabled) async {
    await _prefs?.setBool(_keyPersistentTabBar, enabled);
  }

  /// 「导航栏不透明度」（issue #42：深色主题下底栏太透明，需可调 / 可关闭）。
  ///
  /// 取值 = 底栏玻璃层的**有效不透明度** 0.20~1.00；`null` 表示「未设置」，
  /// 由使用处按主题默认值渲染 —— 深色 0.42（v3.5.9 起的玻璃观感）、
  /// 浅色 0.90（主题色混白）。这样新增设置**不改变任何老用户的默认外观**，
  /// 只有主动拖动滑杆的用户才会写入真实值。
  ///
  /// 1.00 = 完全不透明（纯实底）：此时使用处会**跳过背景模糊**
  /// （BackdropFilter 在不透明面板下纯属浪费，且在列表滚动时逐帧重算，
  /// 是浏览页卡顿的来源之一）。
  ///
  /// 键名与「导航栏」开关（`bottom_nav_bar_enabled`）刻意分开：一个是可见性、
  /// 一个是外观，互不牵连，升级时也不会互相覆盖。
  static const String _keyNavBarOpacity = 'nav_bar_opacity';

  /// 底栏默认不透明度：100%（完全实底）。
  ///
  /// v3.6.5 起默认改为实底（用户反馈实底在深色 / 浅色下都可读性更好，
  /// 且实底会整层跳过 BackdropFilter，滚动性能也更好）；想要玻璃观感的
  /// 用户可通过滑杆自行调低。
  static const double kNavBarDefaultOpacity = 1.0;

  /// 滑杆下限：再低就几乎全透明，底栏文字会与内容糊在一起，失去可读性。
  static const double kNavBarMinOpacity = 0.20;

  /// 读取已保存的不透明度；未设置时返回 `null`（由使用处取主题默认值）。
  static double? getNavBarOpacity() {
    final v = _prefs?.getDouble(_keyNavBarOpacity);
    if (v == null) return null;
    return v.clamp(kNavBarMinOpacity, 1.0);
  }

  static Future<void> saveNavBarOpacity(double opacity) async {
    await _prefs?.setDouble(
      _keyNavBarOpacity,
      opacity.clamp(kNavBarMinOpacity, 1.0),
    );
  }

  /// 清除自定义不透明度，恢复「跟随主题默认」。
  static Future<void> clearNavBarOpacity() async {
    await _prefs?.remove(_keyNavBarOpacity);
  }

  /// 自定义入口（「自定义」开关）在分类列表中的插入位置（0..分类数，等于分类数=末尾）。
  /// 默认 -1 = 未设置（使用处按分类数末尾处理），避免新装用户自定义卡片跑到最前。
  static const String _keyCustomEntryPosition = 'custom_entry_position';

  static int getCustomEntryPosition({int defaultValue = -1}) {
    return _prefs?.getInt(_keyCustomEntryPosition) ?? defaultValue;
  }

  static Future<void> saveCustomEntryPosition(int position) async {
    await _prefs?.setInt(_keyCustomEntryPosition, position);
  }

  /// 自定义入口的重命名显示名（空 = 使用 l10n「自定义」）。
  static const String _keyCustomEntryLabel = 'custom_entry_label';

  static String? getCustomEntryLabel() {
    final v = _prefs?.getString(_keyCustomEntryLabel);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> saveCustomEntryLabel(String label) async {
    await _prefs?.setString(_keyCustomEntryLabel, label);
  }

  // --- 系统入口（传输/设置）：分类页卡片显示开关 + 重命名显示名 ---
  static const String _keyTransfersEntryVisible = 'transfers_entry_visible';
  static const String _keySettingsEntryVisible = 'settings_entry_visible';
  static const String _keyTransfersEntryLabel = 'transfers_entry_label';
  static const String _keySettingsEntryLabel = 'settings_entry_label';

  static bool getTransfersEntryVisible() {
    return _prefs?.getBool(_keyTransfersEntryVisible) ?? true;
  }

  static Future<void> saveTransfersEntryVisible(bool v) async {
    await _prefs?.setBool(_keyTransfersEntryVisible, v);
  }

  static bool getSettingsEntryVisible() {
    // 默认关闭：设置入口不在分类页卡片区显示（可从左抽屉/自定义快捷方式页进入）
    return _prefs?.getBool(_keySettingsEntryVisible) ?? false;
  }

  static Future<void> saveSettingsEntryVisible(bool v) async {
    await _prefs?.setBool(_keySettingsEntryVisible, v);
  }

  static String? getTransfersEntryLabel() {
    final v = _prefs?.getString(_keyTransfersEntryLabel);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> saveTransfersEntryLabel(String label) async {
    await _prefs?.setString(_keyTransfersEntryLabel, label);
  }

  static String? getSettingsEntryLabel() {
    final v = _prefs?.getString(_keySettingsEntryLabel);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> saveSettingsEntryLabel(String label) async {
    await _prefs?.setString(_keySettingsEntryLabel, label);
  }

  // --- 统一顺序（full_grid_order）：分类 label + 系统入口标记的完整序列，
  //     配置区列表与分类页网格共用，任一侧拖动都会双向同步 ---
  static const String _keyFullGridOrder = 'full_grid_order';

  /// 系统入口标记
  static const String sysCustomKey = '__sys_custom__';
  static const String sysTransfersKey = '__sys_transfers__';
  static const String sysSettingsKey = '__sys_settings__';

  static bool isSysEntryKey(String key) =>
      key == sysCustomKey || key == sysTransfersKey || key == sysSettingsKey;

  static List<String>? getFullGridOrder() {
    final v = _prefs?.getStringList(_keyFullGridOrder);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> saveFullGridOrder(List<String> order) async {
    await _prefs?.setStringList(_keyFullGridOrder, order);
  }

  /// 解析统一顺序：未设置时按 base（分类顺序）+ 系统入口生成默认。
  /// 默认尾部顺序：传输 → 自定义 → 设置（设置默认关闭不显示；自定义在分类页最底部）。
  static List<String> resolveFullOrder(List<String> base) {
    final saved = getFullGridOrder();
    if (saved != null && saved.isNotEmpty) return saved;
    final order = [...base];
    order.addAll([sysTransfersKey, sysCustomKey, sysSettingsKey]);
    return order;
  }

  // --- Favorites ---
  static const String _keyFavorites = 'favorites';

  static List<Map<String, dynamic>> getFavorites() {
    final str = _prefs?.getString(_keyFavorites);
    if (str == null) return [];
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveFavorites(List<Map<String, dynamic>> list) async {
    await _prefs?.setString(_keyFavorites, jsonEncode(list));
  }

  // --- Search History (issue #125) ---
  /// 全局搜索的历史关键词（最近优先，最多 8 条）。
  static const String _keySearchHistory = 'search_history';
  static const int maxSearchHistory = 8;

  static List<String> getSearchHistory() {
    final list = _prefs?.getStringList(_keySearchHistory);
    if (list == null) return const <String>[];
    return list.where((s) => s.trim().isNotEmpty).toList();
  }

  static Future<void> addSearchHistory(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final list = getSearchHistory().where((s) => s != q).toList();
    list.insert(0, q);
    if (list.length > maxSearchHistory) {
      list.removeRange(maxSearchHistory, list.length);
    }
    await _prefs?.setStringList(_keySearchHistory, list);
  }

  static Future<void> clearSearchHistory() async {
    await _prefs?.remove(_keySearchHistory);
  }

  // --- 音源插件索引（脚本正文单独存 .js 文件，这里只存元信息索引） ---
  static const String _keyAudioSourceScripts = 'audio_source_scripts';
  static const String _keyAudioSourceActiveSpec = 'audio_source_active_spec';
  static const String _keyAudioSourceActiveSpecs = 'audio_source_active_specs';
  static const String _keyAudioSourceDownloadDir = 'audio_source_download_dir';

  /// 音源下载默认保存目录。
  static const String kDefaultAudioSourceDownloadDir =
      '/storage/emulated/0/Music';

  /// 音源插件在线搜索下载的保存目录（持久化，默认 Music）。
  static String getAudioSourceDownloadDir() =>
      _prefs?.getString(_keyAudioSourceDownloadDir) ??
      kDefaultAudioSourceDownloadDir;

  static Future<void> saveAudioSourceDownloadDir(String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs?.remove(_keyAudioSourceDownloadDir);
    } else {
      await _prefs?.setString(_keyAudioSourceDownloadDir, value);
    }
  }

  static List<Map<String, dynamic>> getAudioSourceScripts() {
    final str = _prefs?.getString(_keyAudioSourceScripts);
    if (str == null || str.isEmpty) return [];
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveAudioSourceScripts(
      List<Map<String, dynamic>> list) async {
    await _prefs?.setString(_keyAudioSourceScripts, jsonEncode(list));
  }

  /// 当前选中的「脚本 id + 源 key」，用于记住上次使用的音源。
  static String? getAudioSourceActiveSpec() =>
      _prefs?.getString(_keyAudioSourceActiveSpec);

  static Future<void> saveAudioSourceActiveSpec(String? value) async {
    if (value == null || value.isEmpty) {
      await _prefs?.remove(_keyAudioSourceActiveSpec);
    } else {
      await _prefs?.setString(_keyAudioSourceActiveSpec, value);
    }
  }

  /// 多选的「脚本 id + 源 key」列表；兼容旧的单值键。
  static List<String> getAudioSourceActiveSpecs() {
    final str = _prefs?.getString(_keyAudioSourceActiveSpecs);
    if (str != null && str.isNotEmpty) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
      return const [];
    }
    final legacy = getAudioSourceActiveSpec();
    return legacy == null || legacy.isEmpty ? const [] : [legacy];
  }

  static Future<void> saveAudioSourceActiveSpecs(List<String>? value) async {
    if (value == null || value.isEmpty) {
      await _prefs?.remove(_keyAudioSourceActiveSpecs);
    } else {
      await _prefs?.setString(_keyAudioSourceActiveSpecs, jsonEncode(value));
    }
  }

  // --- 音频多队列持久化（本地 / 在线试听 / 自定义队列） ---
  static const String _keyAudioPlayQueues = 'audio_play_queues';
  static const String _keyAudioPlayQueueActiveId = 'audio_play_queue_active_id';
  static const String _keyAudioPlayQueueCurrentPath =
      'audio_play_queue_current_path';

  static List<Map<String, dynamic>> getAudioPlayQueues() {
    final str = _prefs?.getString(_keyAudioPlayQueues);
    if (str == null || str.isEmpty) return [];
    try {
      final decoded = jsonDecode(str) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveAudioPlayQueues(
      List<Map<String, dynamic>> queues) async {
    await _prefs?.setString(_keyAudioPlayQueues, jsonEncode(queues));
  }

  static String? getAudioPlayQueueActiveId() =>
      _prefs?.getString(_keyAudioPlayQueueActiveId);

  static Future<void> saveAudioPlayQueueActiveId(String? id) async {
    if (id == null || id.isEmpty) {
      await _prefs?.remove(_keyAudioPlayQueueActiveId);
    } else {
      await _prefs?.setString(_keyAudioPlayQueueActiveId, id);
    }
  }

  static String? getAudioPlayQueueCurrentPath() =>
      _prefs?.getString(_keyAudioPlayQueueCurrentPath);

  static Future<void> saveAudioPlayQueueCurrentPath(String? path) async {
    if (path == null || path.isEmpty) {
      await _prefs?.remove(_keyAudioPlayQueueCurrentPath);
    } else {
      await _prefs?.setString(_keyAudioPlayQueueCurrentPath, path);
    }
  }

  static const String _keyDupScanConfig = 'dup_scan_config';

  static DupScanConfig getDupScanConfig() {
    final raw = _prefs?.getString(_keyDupScanConfig);
    return raw == null ? DupScanConfig.defaults : DupScanConfig.fromJsonString(raw);
  }

  static Future<void> saveDupScanConfig(DupScanConfig config) async {
    await _prefs?.setString(_keyDupScanConfig, config.toJsonString());
  }

  static const String _keyAnalyzerConfig = 'file_analyzer_config';

  static AnalyzerConfig getAnalyzerConfig() {
    final raw = _prefs?.getString(_keyAnalyzerConfig);
    return raw == null ? AnalyzerConfig.defaults : AnalyzerConfig.fromJsonString(raw);
  }

  static Future<void> saveAnalyzerConfig(AnalyzerConfig config) async {
    await _prefs?.setString(_keyAnalyzerConfig, config.toJsonString());
  }
}
