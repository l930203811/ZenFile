import 'package:zenfile/l10n/generated/app_localizations.dart';

import 'dart:io';
import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meta/meta.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zenfile/services/webdav_debug_log.dart';
import 'package:zenfile/services/remote/remote_error_localizer.dart';
import 'package:zenfile/services/build_trigger_counter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../models/file_item_model.dart';
import '../models/folder_tab_model.dart';
import '../models/file_filter_type.dart';
import '../models/category_filter_type.dart';
import 'media_provider.dart';
import 'package:mime/mime.dart';
// zip:// 条目浏览改用轻量索引（纯数据，不把 Archive 对象图带回主 isolate）。
import '../models/archive_index.dart';
import '../ui/screens/image_viewer_screen.dart';
import '../ui/screens/video_player/video_player_screen.dart';
import '../ui/screens/audio_player/audio_player_screen.dart';
import '../ui/screens/text_editor_screen.dart';
import '../ui/screens/document_viewer_screen.dart';
import '../ui/screens/database_reader_screen.dart';
import '../services/archive_service.dart';
import '../services/media_scanner_service.dart';
import '../services/wifi_lock_service.dart';
import '../services/apk_installer_service.dart';
import '../services/crypt_auto_encrypt_service.dart';
import '../ui/widgets/extract_archive_dialog.dart';
import '../core/utils.dart';
import '../core/restricted_path_variant.dart';
import '../core/file_name_validation.dart';
import '../services/preferences_service.dart';
import '../services/system_font_service.dart';
import '../services/app_manager_service.dart';
import '../services/category_sync_service.dart';
import '../models/custom_shortcut_model.dart';
import '../services/root_shizuku_service.dart';
import '../services/recycle_bin_service.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../ui/widgets/open_with_sheet.dart';
import '../ui/widgets/pick_file_type_sheet.dart';
import '../ui/widgets/conflict_dialog.dart';
import '../ui/widgets/file_action_dialogs.dart';
import '../ui/widgets/file_operation_progress_dialog.dart';
import '../ui/widgets/progress_overlay.dart';
import '../services/background_archive_service.dart';
import '../services/pin_service.dart';
import '../models/network_connection_model.dart';
import '../services/remote/remote_client.dart';
import '../services/remote/remote_media_playlist.dart';
import '../services/remote/remote_session_recovery.dart';
import '../services/crypt/crypt.dart';
import '../services/remote/lan_client.dart';
import '../services/remote_streaming_service.dart';
import '../services/network_connections_service.dart';
import '../core/navigator_key.dart';
import '../ui/screens/vault_session_unlock_dialog.dart';

enum FileSortType {
  nameAsc,
  nameDesc,
  dateNewest,
  dateOldest,
  sizeLargest,
  sizeSmallest,
  type,
}

/// 多标签页功能的适用范围。
///
/// 由于双窗口（分屏）模式下左右两个 pane 各自显示一个标签页，多标签页在
/// 双窗口下的行为与单窗口不同，因此允许用户在设置里选择生效范围：
/// * [singleOnly] 仅在单窗口模式下启用
/// * [splitOnly] 仅在双窗口模式下启用
/// * [all]       单窗口与双窗口都启用
enum MultiTabPaneMode { singleOnly, splitOnly, all }

/// 多文件并发上传相关的纯数据结构（库级私有类）。
/// 抽出到顶层，避免被误置于方法体内导致「类声明在方法内」的解析错误，
/// 同时保证 [FileManagerProvider] 内的上传逻辑都能直接引用。

/// 单个待上传文件的作业描述（已扁平化，不再嵌套目录结构）。
///
/// [stagedPath] 非空表示该文件来自受限目录、经 shell 暂存到 app 缓存，
/// 上传完成后由 [runUploadJobs] 负责清理（与旧实现 try/finally 行为一致）。
/// [srcPath]/[isCut]/[bypassUseRoot] 仅用于「剪切」模式下上传成功后删除本地源。
class _UploadJob {
  const _UploadJob({
    required this.name,
    required this.localPath,
    required this.remotePath,
    required this.size,
    this.stagedPath,
    this.srcPath,
    this.isCut = false,
    this.bypassUseRoot,
  });
  final String name;
  final String localPath;
  final String remotePath;
  final int size;
  final String? stagedPath;
  final String? srcPath;
  final bool isCut;
  final bool? bypassUseRoot;
}

/// 「剪切」模式下需要上传成功后删除的本地源（顶级条目可能延迟到并发上传
/// 完成后才删除，故先收集）。
class _CutItem {
  const _CutItem({
    required this.srcPath,
    required this.isDir,
    this.bypassUseRoot,
  });
  final String srcPath;
  final bool isDir;
  final bool? bypassUseRoot;
}

/// 并发上传进度聚合器。
///
/// 为**每个文件**用唯一 [key]（目标远程路径）独立记录已传字节，
/// bytesDone = 已完成文件总字节 + 所有在途文件已传字节之和，天然支持并发，且
/// 不同目录的同名文件不会互相覆盖（旧实现用 basename 当 key，会让外圈偏低）。
///
/// 内圈（当前文件进度）改为取「焦点文件」= 最早进入、尚未完成的那个：它单调
/// 推进，只有该文件完成才切到下一个。旧实现让每次任意文件的回调都改写内圈，
/// 4 路并发时每 512KB 就在不同文件间跳变，且文件名固定为最先开始的那一个，
/// 出现「内圈乱跳 / 名字与进度对不上」。
class _UploadProgressTracker {
  _UploadProgressTracker(this.totalBytes, this.totalFiles);
  final int totalBytes;
  final int totalFiles;

  /// LinkedHashMap 保插入序 ⇒ values.first 即最早进入的在途文件（焦点）。
  final LinkedHashMap<String, _UploadFileState> _inFlight = LinkedHashMap();
  int _completedBytes = 0;
  int _completedFiles = 0;

  /// [key] 必须能唯一标识一个文件（并发上传用 remotePath）；[name] 仅供显示。
  void touch(String key, String name, int size, double prog) {
    final p = prog.isFinite ? prog.clamp(0.0, 1.0) : 0.0;
    if (p >= 1.0) {
      final done = _inFlight.remove(key);
      if (done != null) {
        // 用首次记录的 size 结算，避免回调里 size 抖动导致累计偏差。
        _completedBytes += done.size;
        _completedFiles++;
      }
      return;
    }
    final state = _inFlight.putIfAbsent(
      key,
      () => _UploadFileState(name: name, size: size),
    );
    state.bytes = (state.size * p).round();
  }

  int get bytesDone =>
      _completedBytes + _inFlight.values.fold(0, (a, s) => a + s.bytes);
  int get filesDone => _completedFiles;
  int get inFlight => _inFlight.length;

  _UploadFileState? get _focus {
    for (final state in _inFlight.values) {
      return state;
    }
    return null;
  }

  /// 焦点文件：界面内圈只反映它，名字与进度取自同一文件，单调不回退。
  String get focusName => _focus?.name ?? '';
  int get focusBytes => _focus?.bytes ?? 0;
  int get focusSize => _focus?.size ?? 0;
}

/// [_UploadProgressTracker] 内部单个在途文件的状态。
class _UploadFileState {
  _UploadFileState({required this.name, required this.size});
  final String name;
  final int size;
  int bytes = 0;
}

class StorageVolume {
  final String name;
  final String path;
  final bool isInternal;
  int totalBytes;
  int usedBytes;

  StorageVolume({
    required this.name,
    required this.path,
    required this.isInternal,
    this.totalBytes = 0,
    this.usedBytes = 0,
  });
}

int _calculateDirectorySizeSync(String path) {
  int totalSize = 0;
  try {
    final dir = Directory(path);
    if (dir.existsSync()) {
      final List<FileSystemEntity> entities = dir.listSync(followLinks: false);
      for (final entity in entities) {
        if (entity is File) {
          try {
            totalSize += entity.lengthSync();
          } catch (_) {}
        } else if (entity is Directory) {
          try {
            totalSize += _calculateDirectorySizeSync(entity.path);
          } catch (_) {}
        }
      }
    }
  } catch (_) {}
  return totalSize;
}

/// 递归统计单个路径的文件数和总字节数（同步实现，供 isolate 调用）。
/// 返回 [fileCount, totalBytes]。
List<int> _countSinglePathSync(String localPath) {
  final entity = FileSystemEntity.typeSync(localPath);
  if (entity == FileSystemEntityType.directory) {
    int count = 0;
    int bytes = 0;
    try {
      for (final item in Directory(localPath).listSync(followLinks: false)) {
        final r = _countSinglePathSync(item.path);
        count += r[0];
        bytes += r[1];
      }
    } catch (_) {}
    return [count, bytes];
  } else if (entity == FileSystemEntityType.file) {
    try {
      return [1, File(localPath).lengthSync()];
    } catch (_) {
      return [1, 0];
    }
  }
  return [0, 0];
}

/// 顶层函数：供 compute() 在独立 isolate 中递归统计多个路径的文件数和总字节数。
/// 避免在主线程执行同步递归遍历导致 UI 卡顿（粘贴前统计进度条分母）。
/// 返回 [fileCount, totalBytes]。
List<int> _countLocalFilesAndBytesIsolate(List<String> paths) {
  int count = 0;
  int bytes = 0;
  for (final path in paths) {
    final r = _countSinglePathSync(path);
    count += r[0];
    bytes += r[1];
  }
  return [count, bytes];
}

/// 顶层函数：在独立 isolate 中枚举目录子树，返回纯数据条目
/// `[path(String), isDir(bool), size(int)]`（目录 size 恒为 0）。
///
/// 目录的整树同步枚举 + 逐文件 `lengthSync()` 若在主 isolate 执行，
/// 大目录（上万条目 × FUSE/SDCardFS 高延迟）会阻塞 UI 线程 5 秒以上，
/// 直接触发「Input dispatching timed out」ANR（issue #62 取证）。
/// 枚举是纯 IO，移到 isolate 后主线程只做轻量的路径拼接与列表组装。
/// 不包含根目录本身（与 `listSync(recursive: true)` 语义一致）；
/// 单个条目枚举失败静默跳过（与原 try/catch 语义一致）。
List<List<Object?>> _enumerateDirSubtreeIsolate(
  String rootPath,
  bool followLinks,
) {
  final result = <List<Object?>>[];
  void walk(String dirPath) {
    List<FileSystemEntity> entries;
    try {
      entries = Directory(dirPath).listSync(followLinks: followLinks);
    } catch (_) {
      return;
    }
    for (final e in entries) {
      if (e is Directory) {
        result.add(<Object?>[e.path, true, 0]);
        walk(e.path);
      } else if (e is File) {
        int size = 0;
        try {
          size = e.lengthSync();
        } catch (_) {}
        result.add(<Object?>[e.path, false, size]);
      }
    }
  }

  walk(rootPath);
  return result;
}

/// 远程源目录因剪切/移动等操作发生变化后广播的事件。
/// 全屏 [RemoteExplorerScreen] 订阅此事件，当事件来源连接与自身一致时刷新
/// 当前目录，避免“原文件残留 / 返回后页面丢失”。（远程 tab 由 provider 直接刷新。）
class RemoteSourceChanged {
  final NetworkConnectionModel connection;
  final String dir;
  RemoteSourceChanged(this.connection, this.dir);
}

/// 剪贴板里的一个任务：一次复制/剪切操作产生的整批条目。
/// 本地任务存 [paths]；远程任务存 [remoteItems] + [remoteConnection]。
class ClipboardTask {
  final List<String> paths;
  final bool isCut;
  final String? sourceArchive;
  final List<String>? internalSourcePaths;
  final bool isRemote;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? remoteConnection;
  final DateTime createdAt;

  /// 「粘贴后保留剪贴板内容」勾选态：挂在任务对象上，
  /// 关闭再打开剪贴板弹窗仍保留；多任务各自独立。
  /// 剪切任务粘贴后始终清除（源文件已移走），此字段不生效。
  bool keepAfterPaste;

  ClipboardTask({
    required this.paths,
    required this.isCut,
    this.sourceArchive,
    this.internalSourcePaths,
    this.isRemote = false,
    this.remoteItems,
    this.remoteConnection,
    this.keepAfterPaste = false,
  }) : createdAt = DateTime.now();
}

class FileManagerProvider extends ChangeNotifier {
  @override
  void notifyListeners() {
    // ⚠️ 诊断计数（2026-11-27）：这里**只加一个整数自增**，不改变任何行为。
    //
    // 为什么要在这里数：浏览页整个被包在 `Consumer<FileManagerProvider>` 里，
    // 所以**每一次** notifyListeners 都会把浏览页整页重跑一遍 build。
    // 本 provider 有 185 处 notifyListeners，真机日志显示新版本仍残留
    // 41~106ms 的 build 段 —— 但日志本身看不出「是谁触发的」。
    //
    // 探针（services/tap_latency_probe.dart）会在打印掉帧日志时带上这个计数的
    // 增量，于是下一份日志能直接区分：
    //   · 计数在涨 ⇒ 是 provider 通知把整页重跑了 ⇒ 要收窄订阅范围；
    //   · 计数不动 ⇒ 是滚动/动画引起的 build+layout+paint ⇒ 要降绘制成本。
    // 两种成因的修法完全相反，所以必须先分清。
    BuildTriggerCounter.fileManagerNotifications++;
    super.notifyListeners();
  }

  /// 远程源目录变化广播：剪切/移动远程文件后，通知全屏 RemoteExplorerScreen 刷新，
  // 避免“原文件残留 / 返回后页面丢失”。远程 tab 由 provider 直接刷新。
  final StreamController<RemoteSourceChanged> _remoteSourceChangedController =
      StreamController<RemoteSourceChanged>.broadcast();
  Stream<RemoteSourceChanged> get remoteSourceChangedStream =>
      _remoteSourceChangedController.stream;

  FileManagerProvider() {
    _sortType = PreferencesService.getSortType();
    _isGridView = PreferencesService.getIsGridView();
    // 旧 icon_scale 偏好迁移：滑块已移除、改为浏览页双指捏合缩放后，
    // 单 / 双窗口两个模式首次均以用户已调好的图标大小为基准（新用户为 1.0），
    // 之后两个比例各自独立演化、互不影响。
    final migratedZoom = PreferencesService.getIconScale();
    _singleWindowZoom = migratedZoom;
    _dualWindowZoom = migratedZoom;
    _showHiddenFiles = PreferencesService.getShowHiddenFiles();
    _autoOpenCreatedFolder = PreferencesService.getAutoOpenCreatedFolder();
    _showFloatingAddButton = PreferencesService.getShowFloatingAddButton();
    _showRemoteCloudBadge = PreferencesService.getShowRemoteCloudBadge();
    _rememberCategoryFilter = PreferencesService.getRememberCategoryFilter();
    // 仅在「记住过滤」开启时才恢复上次保存的类别过滤；否则每次启动重置为空（不过滤）。
    // 修复：记住过滤关闭时，重启仍加载了上次过滤条件的问题。
    _categoryFilter = _rememberCategoryFilter
        ? PreferencesService.getCategoryFilters()
        : <CategoryFilterType>{};
    _categoryFilterVersion++;
    _defaultToBrowseScreen = PreferencesService.getDefaultToBrowseScreen();
    _enableCategoryPage = PreferencesService.getEnableCategoryPage();
    _swipeMode = PreferencesService.getSwipeMode();
    _showBottomActionBar = PreferencesService.getShowBottomActionBar();
    _bottomNavBarEnabled = PreferencesService.getBottomNavBarEnabled();
    _persistentTabBar = PreferencesService.getPersistentTabBar();
    _pinBrowseActionBar = PreferencesService.getPinBrowseActionBar();
    _navBarOpacity = PreferencesService.getNavBarOpacity();
    _showHomeBrowseNav = PreferencesService.getShowHomeBrowseNav();
    _showMediaPreviews = PreferencesService.getShowMediaPreviews();
    // 进度通知器在进度置空时清除最小化状态（字段初始化器无法访问实例方法，故在此赋值）。
    progressNotifier.onClosed = clearMinimizedProgress;
    _enableMultipleTabs = PreferencesService.getEnableMultipleTabs();
    _multiTabPaneMode = MultiTabPaneMode.values.firstWhere(
      (m) => m.name == PreferencesService.getMultiTabPaneMode(),
      orElse: () => MultiTabPaneMode.all,
    );
    _enableSplitScreen = PreferencesService.getEnableSplitScreen();
    _splitVertical = PreferencesService.getSplitPaneVertical();
    _accentColorOption = PreferencesService.getAccentColor();
    _fontFamilyOption = PreferencesService.getFontFamily();
    _customFontPath = PreferencesService.getCustomFontPath();
    _folderIconOption = PreferencesService.getFolderIconStyle();
    _menuIconStyle = PreferencesService.getMenuIconStyle();
    _pinnedFolderShortcuts = PreferencesService.getPinnedFolderShortcuts();
    _hideNavigationBar = PreferencesService.getHideNavigationBar();
    _skipOpenWithDialog = PreferencesService.getSkipOpenWithDialog();
    _deleteConfirmEnabled = PreferencesService.getDeleteConfirmEnabled();
    _showAddressBar = PreferencesService.getShowAddressBar();
    _amoledMode = PreferencesService.getAmoledMode();
    _showRecentFiles = PreferencesService.getShowRecentFiles();
    _enableFolderHighlight = PreferencesService.getEnableFolderHighlight();
    _folderSortTypes = PreferencesService.getFolderSortTypes();
    _enableDragDrop = PreferencesService.getEnableDragDrop();
    _showDragDropDialog = PreferencesService.getShowDragDropDialog();
    _use24HourFormat = PreferencesService.getUse24HourFormat();
    _dateFormat = PreferencesService.getDateFormat();
    // 同步全局时间/日期格式偏好到 FileUtils，文件列表等格式化函数即时生效。
    FileUtils.use24HourFormat = _use24HourFormat;
    FileUtils.datePattern = _dateFormat;
    _hideTimeAndDate = PreferencesService.getHideTimeAndDate();
    _showFolderContentsCount = PreferencesService.getShowFolderContentsCount();
    _showFolderSizes = PreferencesService.getShowFolderSizes();
    _fileNameMaxLines = PreferencesService.getFileNameMaxLines();
    _adaptiveMultiLineNames = _fileNameMaxLines > 1;
    _hideActionMenuButtons = PreferencesService.getHideActionMenuButtons();
    _showActionMenuButtons = PreferencesService.getShowActionMenuButtons();
    _actionMenuDisplayMode = PreferencesService.getActionMenuDisplayMode();
    _activeAppIcon = PreferencesService.getActiveAppIcon();
    // 旧版本可选用 design_* 备用图标；本版本已移除这些别名与对应资源，
    // 若仍持久化 design 值则回退为 default，避免界面状态与实际启动图标不一致。
    if (_activeAppIcon.startsWith('design')) {
      _activeAppIcon = 'default';
      PreferencesService.saveActiveAppIcon('default');
    }
    _hideActionText = PreferencesService.getHideActionText();
    _disableLeftBackGesture = PreferencesService.getDisableLeftBackGesture();
    _rememberLastFolder = PreferencesService.getRememberLastFolder();
    _hideNavLabels = PreferencesService.getHideNavLabels();
    _trailingInfoType = PreferencesService.getTrailingInfoType();
    _categoryIconShape = PreferencesService.getCategoryIconShape();
    _categoriesGridColumns = PreferencesService.getCategoriesGridColumns();
    _categoryCardStyle = PreferencesService.getCategoryCardStyle();
    _favorites = PreferencesService.getFavorites();

    // One-time migration: reset PDF (and other documents) default open action to 'native' if it was set to 'external'
    if (!PreferencesService.getPdfResetDone()) {
      const docExts = [
        '.pdf',
        '.doc',
        '.docx',
        '.xls',
        '.xlsx',
        '.ppt',
        '.pptx',
        '.epub',
        '.odt',
      ];
      for (final ext in docExts) {
        if (PreferencesService.getDefaultOpenAction(ext) == 'external') {
          PreferencesService.saveDefaultOpenAction(ext, 'native');
        }
      }
      PreferencesService.savePdfResetDone();
    }

    // Synchronously load cached storage sizes and pre-populate internal storage volume
    // to prevent any visual delay, shimmer, or refreshing animation on app startup!
    _totalStorageBytes = PreferencesService.getCachedTotalStorage();
    _usedStorageBytes = PreferencesService.getCachedUsedStorage();

    if (_totalStorageBytes > 0) {
      _storageVolumes = [
        StorageVolume(
          name: 'Internal Storage',
          path: '/storage/emulated/0',
          isInternal: true,
          totalBytes: _totalStorageBytes,
          usedBytes: _usedStorageBytes,
        ),
      ];
    } else {
      // 全新安装（缓存为空）时也须提供默认卷，避免 storageVolumes.first 崩溃
      _storageVolumes = [
        StorageVolume(
          name: 'Internal Storage',
          path: '/storage/emulated/0',
          isInternal: true,
          totalBytes: 0,
          usedBytes: 0,
        ),
      ];
    }

    // 自动加密服务把相机重建的同名明文目录并入密文容器后，刷新全部本地
    // 标签页：「密文 + 同名明文」并存态自动收敛为一条，无需手动刷新
    // （2026-10-02 用户报障：合并完成后浏览页仍显示旧的并存态）。
    CryptAutoEncryptService.instance.onMergeCompleted = () async {
      try {
        await refreshAllBrowserTabs();
      } catch (_) {}
    };

    // 首帧后异步注册字体资源（fire-and-forget，不 await）：
    // - 跟随系统：注册系统主题字体 + 固定出厂 CJK fallback；
    // - 应用字体：只注册 CJK fallback，避免中文回退到 vivo 主题字体。
    // 加载完 notifyListeners 触发主题重建；失败则保持 false 并回退原有行为。
    Future<void>.microtask(() async {
      if (_fontFamilyOption == 'system') {
        await _loadSystemThemeFont();
      } else {
        await _loadFallbackFont();
      }
    });
  }

  /// 进度条点击「后台」后是否处于最小化状态。为 true 时，对应页面（浏览页双窗口
  /// 状态栏 / 分类页工具栏）会显示一个可点击重新打开进度弹窗的浮窗按钮。
  final ValueNotifier<bool> progressMinimized = ValueNotifier<bool>(false);

  /// 重新打开「分类页备份进度」弹窗的回调（由分类页在点击后台时注册）。
  /// 浏览页复制/剪切进度在浮窗按钮内硬编码重开，无需此回调。
  VoidCallback? _resumeCategoryBackup;

  /// 自定义进度通知器：后台模式下忽略所有非 null 赋值，避免对话框重新弹出。
  /// 设置为 null 始终生效（用于关闭对话框，并清除最小化状态）。
  final _BackgroundAwareProgressNotifier progressNotifier =
      _BackgroundAwareProgressNotifier();

  /// 进入最小化：关闭进度弹窗后，标记置位，等待用户点击浮窗按钮重新打开。
  /// [resume] 为重新打开弹窗的回调（分类页备份用；浏览页复制/剪切传 null，由浮窗按钮硬编码重开）。
  void minimizeProgress([VoidCallback? resume]) {
    _resumeCategoryBackup = resume;
    progressMinimized.value = true;
  }

  /// 重新打开被最小化的「分类页备份进度」弹窗。
  void resumeProgress() {
    final r = _resumeCategoryBackup;
    _resumeCategoryBackup = null;
    progressMinimized.value = false;
    r?.call();
  }

  /// 清除最小化状态（传输完成 / 取消时调用），使浮窗按钮消失。
  void clearMinimizedProgress() {
    _resumeCategoryBackup = null;
    if (progressMinimized.value) progressMinimized.value = false;
  }

  bool _isOperationCancelled = false;
  RemoteClient? _activeServerOpClient;
  String? _activeServerOpDestPath;
  String? _activeServerOpRefreshDir;
  int? _activeServerOpExpectedSize;
  bool _isPasting = false;
  bool get isPasting => _isPasting;
  bool _isDragging = false;
  bool get isDragging => _isDragging;

  void setDragging(bool value) {
    // 故意不 notifyListeners（与 setFileDragInteracting / setCategoryReorderInteracting
    // 同一策略，2026-11-27）：isDragging 只被 home 的滑动 Listener 在**指针事件
    // 回调里**用 context.read 读取，不参与任何 build。
    //
    // 此前这里每通知一次，整棵 MaterialApp 就会重建一次（外层 Consumer），
    // 而长按拖拽的「开始 / 结束」各触发一次 ⇒ 拖一次文件 = 两次全量重建。
    // 低端机上这两次重建（各含 2 次 ColorScheme.fromSeed(fidelity) + 4 次
    // ThemeData 构造）足以把拖拽过程卡到掉帧。
    _isDragging = value;
  }

  /// 当前操作是否已被「取消」中断（长任务据此抛 `Cancelled`）。
  /// 调用方可用它把「备份失败」提示换成中性的「操作已取消」。
  bool get isOperationCancelled => _isOperationCancelled;

  void cancelOperation() {
    WebdavDebugLog.log('[OP] CANCEL pressed (serverOp=${_activeServerOpDestPath ?? 'none'}, transfer=${_activeTransferClient != null})');
    _isOperationCancelled = true;
    _abortedUploadCleanupDone = false;
    if (_activeServerOpClient != null) {
      final client = _activeServerOpClient!;
      final dest = _activeServerOpDestPath;
      final dir = _activeServerOpRefreshDir;
      final expectedSize = _activeServerOpExpectedSize;
      _activeServerOpClient = null;
      _activeServerOpDestPath = null;
      _activeServerOpRefreshDir = null;
      _activeServerOpExpectedSize = null;
      client.cancelActiveServerOp();
      if (dest != null) {
        unawaited(() async {
          await client.cleanupAbortedRemotePath(dest, expectedSize: expectedSize);
          if (dir != null && activeTab.isRemote && activeTab.currentPath == dir) {
            await loadDirectory(dir, showLoading: false, recordHistory: false, forceRefresh: true);
          }
        }());
      }
    }
    // 调用当前活跃客户端的 cancel() 中断进行中的传输
    _activeTransferClient?.cancel();
  }

  /// 设置活跃传输客户端，供 remote_explorer_screen 的上传流程使用，
  /// 使 cancelOperation() 能正确中断 _uploadFromLocalClipboard 中的传输。
  bool get hasActiveTransfer => _activeTransferClient != null;
  VoidCallback? _dismissCancelSnackBar;
  bool _abortedUploadCleanupDone = false;

  void setActiveTransferClient(RemoteClient? client) {
    _activeTransferClient = client;
  }

  /// 切换到后台运行：传输继续在后台执行。
  /// 仅设置 backgroundMode = true（不再将进度置空）：保留最后一次进度值，
  /// 便于后续通过浮窗按钮重新打开进度弹窗。弹窗关闭由调用方（进度对话框的
  /// 「后台」按钮）显式 pop。
  void runInBackground() {
    progressNotifier.backgroundMode = true;
  }

  RemoteClient? _activeTransferClient;

  List<CustomShortcutModel> _pinnedFolderShortcuts = [];
  List<CustomShortcutModel> get pinnedFolderShortcuts => _pinnedFolderShortcuts;

  List<Map<String, dynamic>> _favorites = [];
  List<Map<String, dynamic>> get favorites => _favorites;

  /// 添加收藏。返回是否真正写入（false = 已存在重复项）。
  ///
  /// 远程收藏的路径是纯服务器路径（根目录恒为 "/"），不同服务器的根目录
  /// 路径相同 —— 去重必须把 connectionId 算进去（用户反馈：收藏了 A 服务
  /// 器根目录后，再收藏 B 服务器根目录静默失败、收藏夹里不出现）。
  bool addFavorite(
    String path,
    String name,
    bool isDirectory, {
    bool isRemote = false,
    String? connectionId,
    String? group,
  }) {
    if (_favorites.any(
      (e) =>
          e['path'] == path &&
          (e['isRemote'] ?? false) == isRemote &&
          // 仅远程需要比 connectionId；本地路径全局唯一。旧数据可能没有
          // connectionId 字段，用空串兜底比较（旧条目与带 id 的新收藏并存，
          // 不强行合并，避免误伤用户已有收藏）。
          (!isRemote || (e['connectionId'] ?? '') == (connectionId ?? '')),
    )) {
      return false;
    }
    _favorites.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'path': path,
      'name': name,
      'isDirectory': isDirectory,
      'isRemote': isRemote,
      'group': group != null && group.trim().isNotEmpty ? group.trim() : null,
      if (isRemote && connectionId != null) 'connectionId': connectionId,
    });
    PreferencesService.saveFavorites(_favorites);
    notifyListeners();
    return true;
  }

  /// 删除收藏。远程收藏需带 connectionId：不同服务器根目录路径同为 "/"，
  /// 仅按 path 删会把其它服务器的同名收藏一起误删。
  void removeFavorite(String path, {String? connectionId}) {
    _favorites.removeWhere(
      (e) =>
          e['path'] == path &&
          (connectionId == null ||
              (e['connectionId'] ?? '') == connectionId),
    );
    PreferencesService.saveFavorites(_favorites);
    notifyListeners();
  }

  bool isFavorite(String path) {
    return _favorites.any((e) => e['path'] == path);
  }

  /// 编辑已有收藏：按 id（优先）或 原始 path 定位，更新名称 / 路径 / 分组。
  void updateFavorite(
    Map<String, dynamic> original, {
    String? name,
    String? path,
    String? group,
  }) {
    final id = original['id'] as String?;
    final index = id != null
        ? _favorites.indexWhere((e) => e['id'] == id)
        : _favorites.indexWhere(
            (e) =>
                e['path'] == original['path'] &&
                (e['isRemote'] ?? false) == (original['isRemote'] ?? false),
          );
    if (index < 0) return;
    final updated = Map<String, dynamic>.from(_favorites[index]);
    if (name != null) updated['name'] = name;
    if (path != null) updated['path'] = path;
    if (group != null) {
      final g = group.trim();
      updated['group'] = g.isNotEmpty ? g : null;
    }
    _favorites[index] = updated;
    PreferencesService.saveFavorites(_favorites);
    notifyListeners();
  }

  /// 返回所有非空分组的去重、排序列表（用于分组下拉框）。
  List<String> getFavoriteGroups() {
    final groups = <String>{};
    for (final fav in _favorites) {
      final group = (fav['group'] as String?)?.trim();
      if (group?.isNotEmpty == true) groups.add(group!);
    }
    return groups.toList()..sort();
  }

  /// 重命名分组：将该分组下所有收藏的 group 字段更新为新名称。
  /// 空分组名或新旧同名不做处理。
  void renameFavoriteGroup(String oldGroup, String newGroup) {
    final old = oldGroup.trim();
    final newG = newGroup.trim();
    if (old.isEmpty || newG.isEmpty || old == newG) return;
    var changed = false;
    for (final fav in _favorites) {
      final g = (fav['group'] as String?)?.trim();
      if (g != null && g == old) {
        fav['group'] = newG;
        changed = true;
      }
    }
    if (changed) {
      PreferencesService.saveFavorites(_favorites);
      notifyListeners();
    }
  }

  /// 删除分组：移除该分组下所有收藏（group 字段一致的项），默认分组不参与。
  void deleteFavoriteGroup(String group) {
    final g = group.trim();
    if (g.isEmpty) return;
    final before = _favorites.length;
    _favorites.removeWhere((e) {
      final favGroup = (e['group'] as String?)?.trim();
      return favGroup != null && favGroup == g;
    });
    if (_favorites.length != before) {
      PreferencesService.saveFavorites(_favorites);
      notifyListeners();
    }
  }

  /// 拖动排序：把 [groupKey] 分组内的第 [oldIndex] 项移到第 [newIndex] 项之前。
  ///
  /// ⚠️ [_favorites] 是**所有分组混在一张表里的单一有序列表**，UI 按 `group`
  /// 过滤后再展示，所以「组内下标」≠「全局下标」。这里先把本组在全局列表中
  /// 占的槽位收集出来（升序），**只在这些槽位上**写回新顺序——其他分组的
  /// 条目位置一个都不动，既不串组也不会因为下标错位把条目挪到别的组里。
  ///
  /// [groupKey] 为规范化后的分组名，默认分组传空串（与 UI 侧归类规则一致）。
  /// [oldIndex] / [newIndex] 直接取 `ReorderableListView.onReorderItem` 的值：
  /// 该回调已按「先移除再插入」换算过 newIndex，这里不再自行 -1。
  void reorderFavoriteInGroup(String groupKey, int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final slots = <int>[];
    for (var i = 0; i < _favorites.length; i++) {
      final g = (_favorites[i]['group'] as String?)?.trim() ?? '';
      if (g == groupKey) slots.add(i);
    }
    if (oldIndex < 0 || oldIndex >= slots.length) return;
    final items = slots.map((i) => _favorites[i]).toList();
    final moved = items.removeAt(oldIndex);
    items.insert(newIndex.clamp(0, items.length), moved);
    for (var k = 0; k < slots.length; k++) {
      _favorites[slots[k]] = items[k];
    }
    PreferencesService.saveFavorites(_favorites);
    notifyListeners();
  }

  /// 跨分组拖动：把 [fav] 移到 [targetGroupKey] 分组的第
  /// [insertIndexInGroup] 个位置，并同步更新其 `group` 字段。
  ///
  /// [_favorites] 是所有分组混在一张表里的单一有序列表，UI 按 `group`
  /// 过滤后展示；因此「组内顺序」= 该组条目在全局表中的相对顺序。做法是
  /// 先移除该收藏、更新 group，再在目标组的所有槽位中选择插入点写回，
  /// 其他分组的条目相对顺序一个都不动。
  ///
  /// [targetGroupKey] 为规范化分组名，默认分组传空串（与 UI 归类规则一致）。
  /// [insertIndexInGroup] 为目标组内从 0 起算的插入序号，超出则插到组末尾。
  void moveFavoriteToGroup(
    Map<String, dynamic> fav, {
    required String targetGroupKey,
    required int insertIndexInGroup,
  }) {
    final id = fav['id'] as String?;
    var oldIndex = id != null
        ? _favorites.indexWhere((e) => e['id'] == id)
        : -1;
    if (oldIndex < 0) {
      oldIndex = _favorites.indexWhere(
        (e) =>
            e['path'] == fav['path'] &&
            (e['isRemote'] ?? false) == (fav['isRemote'] ?? false),
      );
    }
    if (oldIndex < 0) return;

    final moved = Map<String, dynamic>.from(_favorites.removeAt(oldIndex));
    final g = targetGroupKey.trim();
    moved['group'] = g.isNotEmpty ? g : null;

    final slots = <int>[];
    for (var i = 0; i < _favorites.length; i++) {
      final sg = (_favorites[i]['group'] as String?)?.trim() ?? '';
      if (sg == g) slots.add(i);
    }
    final insertAt = insertIndexInGroup.clamp(0, slots.length);
    if (slots.isEmpty) {
      _favorites.add(moved);
    } else if (insertAt == slots.length) {
      _favorites.insert(slots.last + 1, moved);
    } else {
      _favorites.insert(slots[insertAt], moved);
    }
    PreferencesService.saveFavorites(_favorites);
    notifyListeners();
  }

  void addPinnedFolderShortcut(String path, String label) {
    if (_pinnedFolderShortcuts.any((e) => e.path == path)) return;
    final shortcut = CustomShortcutModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      label: label,
      path: path,
      isDirectory: true,
    );
    _pinnedFolderShortcuts.add(shortcut);
    PreferencesService.savePinnedFolderShortcuts(_pinnedFolderShortcuts);
    notifyListeners();
  }

  void removePinnedFolderShortcut(String id) {
    _pinnedFolderShortcuts.removeWhere((e) => e.id == id);
    PreferencesService.savePinnedFolderShortcuts(_pinnedFolderShortcuts);
    notifyListeners();
  }

  String _accentColorOption = 'blue';
  String get accentColorOption => _accentColorOption;

  /// 主题重建版本号：主题色变更时自增，供 main.dart 的主题缓存键使用。
  /// 只靠种子色值在个别 ROM / 自定义取色路径上可能出现「值没变但主题没刷新」，
  /// 显式版本号保证任何一次主题色提交都会让缓存键变化。
  int themeRevision = 0;

  void bumpThemeRevision() {
    themeRevision++;
  }

  void setAccentColorOption(String val) {
    if (_accentColorOption == val) return;
    _accentColorOption = val;
    PreferencesService.saveAccentColor(val);
    bumpThemeRevision();
    notifyListeners();
  }

  String _activeAppIcon = 'default';
  String get activeAppIcon => _activeAppIcon;

  Future<bool> setActiveAppIcon(String val) async {
    // ⚠️ 刻意不做「同值直接 return」的早退：prefs 里记录的值可能与系统实际生效的
    // alias 不一致（覆盖安装会把组件 enabled 状态重置回 manifest 声明值），此时用户
    // 再点同一张卡片必须真正重新应用一次，否则表现为「点了没反应」。
    final previous = _activeAppIcon;
    _activeAppIcon = val;
    await PreferencesService.saveActiveAppIcon(val);

    // Custom icons are handled via home screen shortcut (Option B), not via
    // activity-alias, because Android cannot reference a runtime image file
    // from an alias android:icon attribute.
    if (val == 'custom') {
      notifyListeners();
      return true;
    }

    // 预设备用图标 → 切换对应 activity-alias（桌面图标随 alias 启用状态变化）。
    // 与 AndroidManifest / MainActivity.changeAppIcon 中的别名一一对应；
    // 未匹配（如旧版本遗留的 design_*）回退默认别名。
    final alias = switch (val) {
      'classic2' => 'com.sequl.zenfile.MainActivityClassic2',
      'classic3' => 'com.sequl.zenfile.MainActivityClassic3',
      'classic4' => 'com.sequl.zenfile.MainActivityClassic4',
      'cyberpunk' => 'com.sequl.zenfile.MainActivityCyberpunk',
      'glassmorphism' => 'com.sequl.zenfile.MainActivityGlassmorphism',
      '3d_gradient' => 'com.sequl.zenfile.MainActivity3DGradient',
      'glossy_blue' => 'com.sequl.zenfile.MainActivityGlossyBlue',
      'paper_gray' => 'com.sequl.zenfile.MainActivityPaperGray',
      'metal_frost' => 'com.sequl.zenfile.MainActivityMetalFrost',
      'blue_folder' => 'com.sequl.zenfile.MainActivityBlueFolder',
      'blue_folder_white' => 'com.sequl.zenfile.MainActivityBlueFolderWhite',
      'blue_folder_gradient' =>
        'com.sequl.zenfile.MainActivityBlueFolderGradient',
      'deep_blue_gold' => 'com.sequl.zenfile.MainActivityDeepBlueGold',
      'sunset_zf' => 'com.sequl.zenfile.MainActivitySunsetZf',
      // 深蓝鎏金已升级为默认图标（application icon + MainActivityDefault），
      // 不再作为备选 alias；原默认图标改为备选（MainActivityOriginal）。
      'original' => 'com.sequl.zenfile.MainActivityOriginal',
      'm3_expressive' => 'com.sequl.zenfile.MainActivityM3Expressive',
      'minimal_flat' => 'com.sequl.zenfile.MainActivityMinimalFlat',
      'neumorphism' => 'com.sequl.zenfile.MainActivityNeumorphism',
      _ => 'com.sequl.zenfile.MainActivityDefault',
    };
    final ok = await AppManagerService.changeAppIcon(alias);
    if (!ok) {
      // 原生侧拒绝（例如 alias 未在 AndroidManifest.xml 声明）⇒ 回滚，
      // 避免「设置页显示已切换、桌面图标其实没变」的不一致状态。
      _activeAppIcon = previous;
      await PreferencesService.saveActiveAppIcon(previous);
    }
    notifyListeners();
    return ok;
  }

  String _fontFamilyOption = 'default';
  String get fontFamilyOption => _fontFamilyOption;

  void setFontFamilyOption(String val) {
    if (_fontFamilyOption == val) return;
    _fontFamilyOption = val;
    PreferencesService.saveFontFamily(val);
    notifyListeners();
    // 选中「跟随系统字体」时按需加载系统主题字体；
    // 选应用字体时仍需加载 CJK fallback，确保中文不被系统主题字体接管。
    if (val == 'system') {
      _loadSystemThemeFont();
    } else {
      _loadFallbackFont();
    }
  }

  /// 系统主题字体是否已成功注册为 FontLoader family。
  /// 主题构建据此决定 fontFamily 用 'SystemThemeFont' 还是 null（系统默认）。
  bool _systemFontReady = SystemFontService.isLoaded;
  bool get systemFontReady => _systemFontReady;

  /// 固定出厂 CJK fallback 是否已注册。非系统字体用它覆盖中文，
  /// 防止 vivo 等 ROM 把 sans-serif 替换为主题字体后中文仍跟着主题变。
  bool _cjkFallbackReady = SystemFontService.isFallbackLoaded;
  bool get cjkFallbackReady => _cjkFallbackReady;

  Future<void> _loadSystemThemeFont() async {
    final ok = await SystemFontService.ensureLoaded();
    var changed = false;
    if (ok != _systemFontReady) {
      _systemFontReady = ok;
      changed = true;
    }
    if (SystemFontService.isFallbackLoaded != _cjkFallbackReady) {
      _cjkFallbackReady = SystemFontService.isFallbackLoaded;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  Future<void> _loadFallbackFont() async {
    final ok = await SystemFontService.ensureFallbackLoaded();
    if (ok != _cjkFallbackReady) {
      _cjkFallbackReady = ok;
      notifyListeners();
    }
  }

  String? _customFontPath;
  String? get customFontPath => _customFontPath;

  Future<bool> setCustomFontPath(String? path) async {
    if (path != null) {
      final file = File(path);
      if (!file.existsSync()) return false;
      _customFontPath = path;
      await PreferencesService.saveCustomFontPath(path);
      // Dynamically load the font for the running app
      try {
        final loader = FontLoader('CustomFont');
        final bytes = await file.readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
      } catch (e) {
        debugPrint('Error loading custom font: $e');
        return false;
      }
    } else {
      _customFontPath = null;
      await PreferencesService.saveCustomFontPath(null);
    }
    notifyListeners();
    return true;
  }

  bool _disableLeftBackGesture = false;
  bool get disableLeftBackGesture => _disableLeftBackGesture;

  void toggleDisableLeftBackGesture() {
    _disableLeftBackGesture = !_disableLeftBackGesture;
    PreferencesService.saveDisableLeftBackGesture(_disableLeftBackGesture);
    notifyListeners();
  }

  String _folderIconOption = 'broken';
  String get folderIconOption => _folderIconOption;

  void setFolderIconOption(String val) {
    if (_folderIconOption == val) return;
    _folderIconOption = val;
    PreferencesService.saveFolderIconStyle(val);
    notifyListeners();
  }

  String _menuIconStyle = 'hamburger';
  String get menuIconStyle => _menuIconStyle;

  void setMenuIconStyle(String val) {
    if (_menuIconStyle == val) return;
    _menuIconStyle = val;
    PreferencesService.saveMenuIconStyle(val);
    notifyListeners();
  }

  FileSortType _sortType = FileSortType.nameAsc;
  FileSortType get sortType => _sortType;

  Map<String, FileSortType> _folderSortTypes = {};
  Map<String, FileSortType> get folderSortTypes => _folderSortTypes;

  bool isFolderOverrideEnabled(String path) {
    return _folderSortTypes.containsKey(path);
  }

  void setFolderOverrideEnabled(String path, bool enabled) {
    if (enabled) {
      _folderSortTypes[path] = getSortTypeForPath(path);
    } else {
      _folderSortTypes.remove(path);
    }
    PreferencesService.saveFolderSortTypes(_folderSortTypes);

    if (_tabs.isNotEmpty && currentPath == path) {
      final folders = currentFiles.where((e) => e.isDirectory).toList();
      final files = currentFiles.where((e) => !e.isDirectory).toList();
      _sortList(folders, path);
      _sortList(files, path);
      activeTab.currentFiles = [...folders, ...files];
    }
    notifyListeners();
  }

  FileSortType getSortTypeForPath(String path) {
    return _folderSortTypes[path] ?? _sortType;
  }

  void setSortType(FileSortType type) {
    final path = currentPath;
    final hasOverride = isFolderOverrideEnabled(path);

    if (hasOverride) {
      if (_folderSortTypes[path] == type) return;
      _folderSortTypes[path] = type;
      PreferencesService.saveFolderSortTypes(_folderSortTypes);
    } else {
      if (_sortType == type) return;
      _sortType = type;
      PreferencesService.saveSortType(_sortType);
    }

    if (_tabs.isNotEmpty) {
      // 双窗口下对所有已加载的标签重排，确保左右两面板同步生效
      for (final tab in _tabs) {
        if (tab.currentFiles.isEmpty) continue;
        final folders = tab.currentFiles.where((e) => e.isDirectory).toList();
        final files = tab.currentFiles.where((e) => !e.isDirectory).toList();
        _sortList(folders, tab.currentPath);
        _sortList(files, tab.currentPath);
        // 切到按大小排序时，目录大小可能还没算过——后台预热后自动重排归位
        _maybeWarmFolderSizesForSort(folders, tab.currentPath);
        tab.currentFiles = [...folders, ...files];
      }
    }
    notifyListeners();
  }

  FileFilterType _filterType = FileFilterType.all;
  FileFilterType get filterType => _filterType;

  void setFilterType(FileFilterType type) {
    if (_filterType == type) return;
    _filterType = type;
    loadDirectory(currentPath, showLoading: false);
    notifyListeners();
  }

  bool _hideFoldersInFilter = false;
  bool get hideFoldersInFilter => _hideFoldersInFilter;

  void toggleHideFoldersInFilter() {
    _hideFoldersInFilter = !_hideFoldersInFilter;
    if (_tabs.isNotEmpty) {
      loadDirectory(currentPath, showLoading: false);
    }
    notifyListeners();
  }

  static bool matchesFilterForType(String path, FileFilterType filter) {
    switch (filter) {
      case FileFilterType.all:
        return true;
      case FileFilterType.documents:
        final lower = path.toLowerCase();
        const docExts = [
          '.pdf',
          '.doc',
          '.docx',
          '.xls',
          '.xlsx',
          '.ppt',
          '.pptx',
          '.txt',
          '.csv',
          '.odt',
          '.ods',
          '.odp',
          '.rtf',
          '.epub',
        ];
        return docExts.any((ext) => lower.endsWith(ext)) ||
            FileUtils.isTextOrCode(path);
      case FileFilterType.images:
        return FileUtils.isImage(path);
      case FileFilterType.audio:
        return FileUtils.isAudio(path);
      case FileFilterType.videos:
        return FileUtils.isVideo(path);
      case FileFilterType.archives:
        return FileUtils.isArchive(path);
    }
  }

  bool _matchesFilter(String path) {
    return matchesFilterForType(path, _filterType);
  }

  final Map<String, int> _folderMatchingFileCounts = {};

  Future<int> getMatchingFileCount(
    String folderPath,
    FileFilterType filter,
  ) async {
    final cacheKey = '$folderPath:${filter.name}';
    if (_folderMatchingFileCounts.containsKey(cacheKey)) {
      return _folderMatchingFileCounts[cacheKey]!;
    }

    int count = 0;
    try {
      final dir = Directory(folderPath);
      if (await dir.exists()) {
        final List<FileSystemEntity> entities = await dir.list().toList();
        for (var entity in entities) {
          if (entity is File) {
            if (matchesFilterForType(entity.path, filter)) {
              count++;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error counting matching files in $folderPath: $e');
    }

    _folderMatchingFileCounts[cacheKey] = count;
    return count;
  }

  String getFilterTypeName(FileFilterType filter, int count) {
    switch (filter) {
      case FileFilterType.all:
        return '';
      case FileFilterType.documents:
        return count == 1 ? 'document' : 'documents';
      case FileFilterType.images:
        return count == 1 ? 'image' : 'images';
      case FileFilterType.audio:
        return count == 1 ? 'audio' : 'audios';
      case FileFilterType.videos:
        return count == 1 ? 'video' : 'videos';
      case FileFilterType.archives:
        return count == 1 ? 'archive' : 'archives';
    }
  }

  bool _isGridView = false;
  bool get isGridView => _isGridView;

  void setGridView(bool value) {
    if (_isGridView == value) return;
    _isGridView = value;
    PreferencesService.saveIsGridView(_isGridView);
    notifyListeners();
  }

  void toggleViewMode() {
    _isGridView = !_isGridView;
    PreferencesService.saveIsGridView(_isGridView);
    notifyListeners();
  }

  // ===== 浏览页大小与间距：双指缩放（单 / 双窗口独立比例）=====
  // 2026-12-24 起「查看和排序」里的「图标大小 / 大小和间距」两个滑块移除，
  // 改为浏览页双指捏合直接缩放：单一缩放比例 zoom ∈ [0.7, 1.5] 同时驱动
  // 图标大小（[iconScale]）与条目间距（[itemPaddingMultiplier] 由 zoom 派生）。
  // 单窗口与双窗口各持一份比例（[singleWindowZoom] / [dualWindowZoom]），
  // 切换布局互不牵连，避免单双窗口显示不协调。
  double _singleWindowZoom = 1.0;
  double _dualWindowZoom = 1.0;

  /// 当前是否处于双窗口模式（分屏开启且左右 pane 各有一个标签页）。
  bool get isDualPaneActive => _enableSplitScreen && _tabs.length >= 2;

  double get singleWindowZoom => _singleWindowZoom;
  double get dualWindowZoom => _dualWindowZoom;

  /// 当前模式（单 / 双窗口）的缩放比例。
  double get activeZoom => isDualPaneActive ? _dualWindowZoom : _singleWindowZoom;

  /// 写入当前模式的缩放比例（缩放手势运行时调用，节流由调用方负责）。
  /// [dual] 由手势包装器按所在布局分支显式传入；为 null 时按
  /// [isDualPaneActive] 运行时推断（兼容旧调用）。
  ///
  /// 注意：本方法**只更新内存并通知 UI**，不做磁盘持久化 —— 捏合期间
  /// 高频调用若每次都写 SharedPreferences 会排队大量写事务、叠加整页重建
  /// 造成主线程卡顿（见 issue #127 ANR）。持久化由 [persistCurrentZoom] 在
  /// 手势结束时一次性完成。
  void setZoomForCurrentMode(double zoom, {bool? dual}) {
    final clamped = zoom.clamp(0.7, 1.5);
    final useDual = dual ?? isDualPaneActive;
    if (useDual) {
      if (_dualWindowZoom == clamped) return;
      _dualWindowZoom = clamped;
    } else {
      if (_singleWindowZoom == clamped) return;
      _singleWindowZoom = clamped;
    }
    notifyListeners();
  }

  /// 捏合手势结束时一次性持久化当前模式的缩放比例（避免手势中高频写盘）。
  void persistCurrentZoom({bool? dual}) {
    final useDual = dual ?? isDualPaneActive;
    if (useDual) {
      PreferencesService.saveDualWindowZoom(_dualWindowZoom);
    } else {
      PreferencesService.saveSingleWindowZoom(_singleWindowZoom);
    }
  }

  /// 图标缩放：旧滑块字段已删除，现由当前模式的捏合缩放比例直接充当。
  /// 取值范围与旧滑块一致（0.7 ~ 1.5），所有既有消费点无需改动。
  double get iconScale => activeZoom;

  /// 条目间距倍率：由当前模式缩放比例派生（zoom 1.0 → 0%，两侧按 2 倍
  /// 系数放大），保持旧 itemPaddingMultiplier 语义（负值 = 收紧贴边）。
  double get itemPaddingMultiplier =>
      ((activeZoom - 1.0) * 2.0).clamp(-0.5, 2.0);

  void _sortList(List<FileItemModel> items, String path) {
    final activeSort = getSortTypeForPath(path);
    switch (activeSort) {
      case FileSortType.nameAsc:
      case FileSortType.nameDesc:
        // 排序键每项只算一次（decorate-sort）：键 = 拼音首字母键再转小写。
        // 旧实现每次比较都 toLowerCase 两个字符串（数千文件目录 ≈ 数万次
        // 字符串分配，全在主 isolate）；且中文按 UTF-16 码点排、全部堆在
        // 英文后面且互为乱序——现在中文名按拼音首字母与英文/数字统一混排。
        final desc = activeSort == FileSortType.nameDesc;
        final keyed = items
            .map(
              (e) => (
                item: e,
                lower: FileUtils.pinyinSortKey(e.name).toLowerCase(),
              ),
            )
            .toList();
        keyed.sort(
          (a, b) => desc
              ? FileUtils.compareNaturalKeys(b.lower, a.lower)
              : FileUtils.compareNaturalKeys(a.lower, b.lower),
        );
        for (var k = 0; k < items.length; k++) {
          items[k] = keyed[k].item;
        }
        break;
      case FileSortType.dateNewest:
        items.sort((a, b) => b.modified.compareTo(a.modified));
        break;
      case FileSortType.dateOldest:
        items.sort((a, b) => a.modified.compareTo(b.modified));
        break;
      case FileSortType.sizeLargest:
        // 文件夹按内容总大小参与排序（取 _folderSizes 缓存值；未算完时按 0
        // 占位，由 _maybeWarmFolderSizesForSort 异步算完后重排修正）。
        // 修复：旧实现用 item.size，文件夹恒为 0，「大小从大到小」下文件夹
        // 完全不参与排序（含大文件的文件夹排不到前面）。
        items.sort((a, b) => _sortSizeOf(b).compareTo(_sortSizeOf(a)));
        break;
      case FileSortType.sizeSmallest:
        items.sort((a, b) => _sortSizeOf(a).compareTo(_sortSizeOf(b)));
        break;
      case FileSortType.type:
        final keyed = items
            .map((e) => (item: e, ext: p.extension(e.name).toLowerCase()))
            .toList();
        keyed.sort((a, b) => a.ext.compareTo(b.ext));
        for (var k = 0; k < items.length; k++) {
          items[k] = keyed[k].item;
        }
        break;
    }

    // Stable-sort pinned files/folders to the top of the list!
    if (items.isNotEmpty) {
      final pinned = <FileItemModel>[];
      final unpinned = <FileItemModel>[];
      for (final item in items) {
        if (PinService.isPinned(item.path)) {
          pinned.add(item);
        } else {
          unpinned.add(item);
        }
      }
      items.clear();
      items.addAll(pinned);
      items.addAll(unpinned);
    }
  }

  /// 排序用尺寸：文件夹取内容总大小缓存（getFolderSize 共享缓存），文件取自身大小。
  int _sortSizeOf(FileItemModel item) =>
      item.isDirectory ? (_folderSizes[item.path] ?? 0) : item.size;

  Timer? _sizeSortRefreshTimer;
  final Set<String> _sizeSortWarmInFlight = <String>{};

  /// 「按大小排序」时异步预热子目录的内容总大小。
  ///
  /// 文件夹大小不在列目录时同步计算（太贵），而 _sortList 排序是同步的——
  /// 文件夹首次进列表时还没有大小数据。这里在列表加载/切换到大小排序后，
  /// 对未缓存的子目录后台调 getFolderSize（与「显示文件夹大小」共享缓存），
  /// 每次算完防抖重排当前目录，几秒内文件夹会按真实大小归位。
  ///
  /// 仅本地真实路径生效：远程/加密/SAF 虚拟路径传给 getFolderSize 会扫本地
  /// 磁盘得到错误的 0 并污染缓存，必须排除。
  void _maybeWarmFolderSizesForSort(List<FileItemModel> items, String path) {
    final activeSort = getSortTypeForPath(path);
    if (activeSort != FileSortType.sizeLargest &&
        activeSort != FileSortType.sizeSmallest) {
      return;
    }
    final pending = items
        .where(
          (e) =>
              e.isDirectory &&
              !_folderSizes.containsKey(e.path) &&
              !_sizeSortWarmInFlight.contains(e.path) &&
              e.path.startsWith('/') &&
              !e.path.contains(':'),
        )
        .toList();
    if (pending.isEmpty) return;
    for (final f in pending) {
      _sizeSortWarmInFlight.add(f.path);
      getFolderSize(f.path)
          .then((_) {
            _sizeSortWarmInFlight.remove(f.path);
            _scheduleSizeSortRefresh(path);
          })
          .catchError((_) {
            _sizeSortWarmInFlight.remove(f.path);
          });
    }
  }

  /// 子目录大小计算完成后的防抖重排：停顿 250ms 才刷新一次，
  /// 避免大批目录算完时每个都触发一次整页重排。
  void _scheduleSizeSortRefresh(String path) {
    _sizeSortRefreshTimer?.cancel();
    _sizeSortRefreshTimer = Timer(const Duration(milliseconds: 250), () {
      reSortCurrentDirectoryForSize(path);
    });
  }

  /// 用最新的大小缓存重排当前可见目录（用户仍停在该路径时才生效）。
  void reSortCurrentDirectoryForSize(String path) {
    if (_tabs.isEmpty) return;
    final tab = activeTab;
    if (tab.currentPath != path || tab.currentFiles.isEmpty) return;
    final folders = tab.currentFiles.where((e) => e.isDirectory).toList();
    final files = tab.currentFiles.where((e) => !e.isDirectory).toList();
    _sortList(folders, path);
    _sortList(files, path);
    tab.currentFiles = [...folders, ...files];
    notifyListeners();
  }

  bool _showHiddenFiles = false;
  bool get showHiddenFiles => _showHiddenFiles;

  /// 点开头文件（回收站等常见来源）的唯一过滤裁判是「显示隐藏文件」开关：
  /// 关 = 浏览页与分类页一律过滤 . 开头项；开 = 两处同步显示。
  /// 历史上的独立「排除点开头文件」开关已移除（与显示隐藏文件语义重复且
  /// 两开关可组合出矛盾状态：开了隐藏文件却仍被排除过滤拦住）。
  /// 分类页 MediaProvider 通过 toggleHiddenFiles 里的 applyDotFilterPreference
  /// 联动保持一致。

  /// 底部导航槽位配置版本号：选择/关闭/恢复默认槽位入口后 +1。
  /// 槽位配置存在 PreferencesService（磁盘）而非 provider 字段，HomeScreen 与
  /// 底栏都用细粒度 select 订阅，普通 notifyListeners() 不会触发它们重建。
  /// 底栏据此单独订阅，避免整页 watch 全量 provider 的性能回归。
  int _bottomTabSlotsVersion = 0;
  int get bottomTabSlotsVersion => _bottomTabSlotsVersion;

  /// 槽位配置已落盘，通知底栏重建（拿到最新的槽位可见性/入口配置）。
  void refreshBottomTabSlots() {
    _bottomTabSlotsVersion++;
    notifyListeners();
  }

  static bool isDotPrefixedPath(String path) {
    final normalized = stripRestrictedVariantMarkers(
      path,
    ).replaceAll('\\', '/');
    return normalized.split('/').any((segment) => segment.startsWith('.'));
  }

  bool _autoOpenCreatedFolder = true;
  bool get autoOpenCreatedFolder => _autoOpenCreatedFolder;

  void toggleAutoOpenCreatedFolder() {
    _autoOpenCreatedFolder = !_autoOpenCreatedFolder;
    PreferencesService.saveAutoOpenCreatedFolder(_autoOpenCreatedFolder);
    notifyListeners();
  }

  void toggleHiddenFiles() {
    _showHiddenFiles = !_showHiddenFiles;
    PreferencesService.saveShowHiddenFiles(_showHiddenFiles);
    // 分类页与浏览页共用「显示隐藏文件」这一唯一裁判：dot 过滤 = !showHidden。
    MediaProvider.instance?.applyDotFilterPreference(!_showHiddenFiles);
    notifyListeners();
    if (_tabs.isNotEmpty && currentPath.isNotEmpty) {
      loadDirectory(currentPath, showLoading: false);
    }
    // 分类页「最近」需与浏览页的隐藏文件可见性保持一致：开关一改就重建
    // 最近列表（只重扫最近，不触发整库刷新）。
    MediaProvider.instance?.refreshRecentFilesForHiddenSetting();
  }

  bool _showFloatingAddButton = false;
  bool get showFloatingAddButton => _showFloatingAddButton;

  void toggleFloatingAddButton() {
    _showFloatingAddButton = !_showFloatingAddButton;
    PreferencesService.saveShowFloatingAddButton(_showFloatingAddButton);
    notifyListeners();
  }

  bool _showRemoteCloudBadge = true;
  bool get showRemoteCloudBadge => _showRemoteCloudBadge;

  /// 实际是否显示远程云徽：用户开关开启 且 单窗口模式。双窗口下云徽会遮挡图标，故强制隐藏。
  bool get effectiveShowRemoteCloudBadge =>
      _showRemoteCloudBadge && !_enableSplitScreen;

  void toggleRemoteCloudBadge() {
    _showRemoteCloudBadge = !_showRemoteCloudBadge;
    PreferencesService.saveShowRemoteCloudBadge(_showRemoteCloudBadge);
    notifyListeners();
  }

  bool _defaultToBrowseScreen = false;
  bool get defaultToBrowseScreen => _defaultToBrowseScreen;

  void toggleDefaultToBrowseScreen() {
    _defaultToBrowseScreen = !_defaultToBrowseScreen;
    PreferencesService.saveDefaultToBrowseScreen(_defaultToBrowseScreen);
    notifyListeners();
  }

  void setDefaultToBrowseScreen(bool val) {
    if (_defaultToBrowseScreen == val) return;
    _defaultToBrowseScreen = val;
    PreferencesService.saveDefaultToBrowseScreen(_defaultToBrowseScreen);
    notifyListeners();
  }

  /// 分类页总开关（分类页设置顶部）：false = 应用不显示分类页——
  /// 启动直接进浏览页，底部导航不显示分类入口，一切指向分类页的切换落到浏览页。
  bool _enableCategoryPage = true;
  bool get enableCategoryPage => _enableCategoryPage;

  void setEnableCategoryPage(bool val) {
    if (_enableCategoryPage == val) return;
    _enableCategoryPage = val;
    PreferencesService.saveEnableCategoryPage(val);
    notifyListeners();
  }

  // 2026-12-19：滑动切页只剩双指一种手势，开关默认开启。
  bool get enableDualFingerSwipe => _swipeMode == 'dual';

  // 滑动切换页面模式：'dual'（双指切页）或 'none'（关闭）
  String _swipeMode = 'dual';
  String get swipeMode => _swipeMode;

  // 地址栏（面包屑）交互抑制页面滑动切换手势：
  // 面包屑区域按下/拖拽期间置为 true，home 的滑动 Listener 据此跳过本次手势追踪，
  // 避免左右滑动面包屑被误判为切换分类页/快捷操作页。
  bool _breadcrumbInteracting = false;
  bool get breadcrumbInteracting => _breadcrumbInteracting;
  void setBreadcrumbInteracting(bool value) {
    // 故意不 notifyListeners：仅 home 的滑动 Listener 直接读取当前值，无需重建整树。
    _breadcrumbInteracting = value;
  }

  // 标签页栏交互抑制页面滑动切换手势：
  // 标签页区域按下/拖拽期间置为 true，home 的滑动 Listener 据此跳过本次手势追踪，
  // 避免左右滑动标签页被误判为切换分类页/快捷操作页。
  bool _tabBarInteracting = false;
  bool get tabBarInteracting => _tabBarInteracting;
  void setTabBarInteracting(bool value) {
    // 故意不 notifyListeners：仅 home 的滑动 Listener 直接读取当前值，无需重建整树。
    _tabBarInteracting = value;
  }

  // 分类页“长按拖动类别排序”抑制页面滑动切换手势：
  // 在自定义对话框的 ReorderableListView 拖拽期间置为 true（onReorderStart→true /
  // onReorderEnd→false），home 的滑动 Listener 据此取消本次手势追踪，
  // 避免长按拖动排序被误判为切换分类页/快捷操作页。
  bool _categoryReorderInteracting = false;
  bool get categoryReorderInteracting => _categoryReorderInteracting;
  void setCategoryReorderInteracting(bool value) {
    // 故意不 notifyListeners：仅 home 的滑动 Listener 直接读取当前值，无需重建整树。
    _categoryReorderInteracting = value;
  }

  // 双窗口顶栏拖拽（左右换窗 / 上下换布局）抑制页面滑动切换手势：
  // 顶栏手势在 pane_browser 的 GestureDetector 赢得竞技场后，home 的
  // Listener 仍会收到同一指针的 move/up（Listener 不受竞技场裁决影响），
  // 若不抑制，长按顶栏往左拖换窗会被误判为左右滑切页。
  bool _splitTopBarInteracting = false;
  bool get splitTopBarInteracting => _splitTopBarInteracting;
  void setSplitTopBarInteracting(bool value) {
    // 故意不 notifyListeners：仅 home 的滑动 Listener 直接读取当前值，无需重建整树。
    _splitTopBarInteracting = value;
  }

  // 文件浏览页"长按拖放文件"抑制页面滑动切换手势：
  // 在 DraggableItem 长按开始/拖动期间置为 true，拖动结束/取消时置为 false，
  // home 的滑动 Listener 据此取消本次手势追踪，避免长按拖放被误判为左右切页。
  bool _fileDragInteracting = false;
  bool get fileDragInteracting => _fileDragInteracting;
  void setFileDragInteracting(bool value) {
    // 故意不 notifyListeners：仅 home 的滑动 Listener 直接读取当前值，无需重建整树。
    _fileDragInteracting = value;
  }

  void setSwipeMode(String mode) {
    final normalized = mode == 'none' ? 'none' : 'dual';
    if (_swipeMode == normalized) return;
    _swipeMode = normalized;
    PreferencesService.saveSwipeMode(normalized);
    notifyListeners();
  }

  void setDualFingerSwipeEnabled(bool enabled) {
    setSwipeMode(enabled ? 'dual' : 'none');
  }

  void toggleDualFingerSwipe() {
    setDualFingerSwipeEnabled(!enableDualFingerSwipe);
  }

  // 临时导航状态：从设置页面跳转到浏览标签
  bool _navigateToBrowseTab = false;
  bool get navigateToBrowseTab => _navigateToBrowseTab;
  final ValueNotifier<bool> _navigateToBrowseTabNotifier = ValueNotifier<bool>(
    false,
  );
  ValueNotifier<bool> get navigateToBrowseTabNotifier =>
      _navigateToBrowseTabNotifier;

  void setNavigateToBrowseTab(bool value) {
    _navigateToBrowseTab = value;
    // 强制通知：先取反再设值，确保 ValueNotifier 监听器始终被触发
    if (value) {
      _navigateToBrowseTabNotifier.value = false;
    }
    _navigateToBrowseTabNotifier.value = value;
  }

  // ==================== 全局搜索 → 功能入口的通道 ====================
  // 说明：全局搜索页是 push 出来的独立路由，它既改不了首页的 `_currentIndex`
  // （设置是首页 IndexedStack 的第 4 页），也拿不到首页/浏览页里那些「依赖当前
  // 页面状态」的回调（刷新 / 排序 / 主题切换 / 自定义快捷方式）。因此统一用
  // ValueNotifier 通道把请求抛给 home_screen，由它复用自己已有的实现执行，
  // 避免在搜索页里复制一份逻辑导致行为漂移。

  /// 「在设置中搜索」请求的查询词（配合 [settingsSearchRequestNotifier] 使用）。
  String? _pendingSettingsQuery;
  String? get pendingSettingsQuery => _pendingSettingsQuery;

  /// 设置页搜索请求计数器：**每请求一次自增**。
  ///
  /// 用计数器而不是直接比较查询词 —— 用户在设置页手动退出搜索后，再点同一条
  /// 搜索结果（查询词相同）也必须能重新进入搜索态。
  final ValueNotifier<int> _settingsSearchRequestNotifier = ValueNotifier<int>(
    0,
  );
  ValueNotifier<int> get settingsSearchRequestNotifier =>
      _settingsSearchRequestNotifier;
  int get settingsSearchRequestId => _settingsSearchRequestNotifier.value;

  /// 请求首页切到「设置」页并把 [query] 交给设置页过滤。
  void requestSettingsSearch(String query) {
    _pendingSettingsQuery = query;
    _settingsSearchRequestNotifier.value =
        _settingsSearchRequestNotifier.value + 1;
  }

  /// 待执行的快捷操作名（`refresh` / `sort` / `customize` / `toggle_theme`）。
  String? _pendingQuickAction;
  String? get pendingQuickAction => _pendingQuickAction;

  /// 快捷操作请求计数器（每请求一次自增，语义同 [settingsSearchRequestNotifier]）。
  final ValueNotifier<int> _quickActionRequestNotifier = ValueNotifier<int>(0);
  ValueNotifier<int> get quickActionRequestNotifier =>
      _quickActionRequestNotifier;

  /// 请求首页执行一个「依赖当前浏览页状态」的快捷操作。
  void requestQuickAction(String action) {
    _pendingQuickAction = action;
    _quickActionRequestNotifier.value = _quickActionRequestNotifier.value + 1;
  }

  // 解压后跳转到浏览页并高亮文件
  String? _pendingBrowsePath;
  String? get pendingBrowsePath => _pendingBrowsePath;
  List<String> _pendingHighlightedPaths = [];
  List<String> get pendingHighlightedPaths => _pendingHighlightedPaths;

  void setPendingBrowseNavigation(
    String targetPath,
    List<String> highlightedPaths,
  ) {
    _pendingBrowsePath = targetPath;
    _pendingHighlightedPaths = highlightedPaths;
    _navigateToBrowseTab = true;
    _navigateToBrowseTabNotifier.value = true;
  }

  void clearPendingBrowseNavigation() {
    _pendingBrowsePath = null;
    _pendingHighlightedPaths = [];
    _navigateToBrowseTab = false;
    _navigateToBrowseTabNotifier.value = false;
  }

  // 与 PreferencesService.getRememberLastFolder() 的默认值保持一致：默认关闭。
  bool _rememberLastFolder = false;
  bool get rememberLastFolder => _rememberLastFolder;

  void toggleRememberLastFolder() {
    _rememberLastFolder = !_rememberLastFolder;
    PreferencesService.saveRememberLastFolder(_rememberLastFolder);
    notifyListeners();
  }

  /// 文件/文件夹计数标题：开关已移除（2026-12-15），恒为常驻显示。
  /// 保留 getter 以兼容各处条件判断（单/双窗口顶栏布局均按 true 走）。
  bool get showFolderFileCount => true;

  bool _use24HourFormat = true;
  bool get use24HourFormat => _use24HourFormat;

  void toggleUse24HourFormat() {
    setUse24HourFormat(!_use24HourFormat);
  }

  /// 直接设置 12/24 小时制（弹窗选择用），并同步全局格式偏好。
  void setUse24HourFormat(bool val) {
    _use24HourFormat = val;
    FileUtils.use24HourFormat = val;
    PreferencesService.saveUse24HourFormat(val);
    notifyListeners();
  }

  String _dateFormat = 'yyyy-MM-dd';
  String get dateFormat => _dateFormat;

  /// 设置日期格式（dd/MM/yyyy、MM/dd/yyyy、yyyy-MM-dd 等），并同步全局格式偏好。
  void setDateFormat(String fmt) {
    _dateFormat = fmt;
    FileUtils.datePattern = fmt;
    PreferencesService.saveDateFormat(fmt);
    notifyListeners();
  }

  bool _hideTimeAndDate = false;
  bool get hideTimeAndDate => _hideTimeAndDate;

  void toggleHideTimeAndDate() {
    _hideTimeAndDate = !_hideTimeAndDate;
    PreferencesService.saveHideTimeAndDate(_hideTimeAndDate);
    notifyListeners();
  }

  /// 按值设置（供「时间与日期显示」开关使用：开启=显示 ⇔ hideTimeAndDate=false）。
  void setHideTimeAndDate(bool value) {
    if (_hideTimeAndDate == value) return;
    _hideTimeAndDate = value;
    PreferencesService.saveHideTimeAndDate(_hideTimeAndDate);
    notifyListeners();
  }

  bool _showFolderContentsCount = false;
  bool get showFolderContentsCount => _showFolderContentsCount;

  void toggleFolderContentsCount() {
    _showFolderContentsCount = !_showFolderContentsCount;
    PreferencesService.saveShowFolderContentsCount(_showFolderContentsCount);
    notifyListeners();
  }

  bool _showFolderSizes = false;
  bool get showFolderSizes => _showFolderSizes;

  void toggleShowFolderSizes() {
    _showFolderSizes = !_showFolderSizes;
    PreferencesService.saveShowFolderSizes(_showFolderSizes);
    notifyListeners();
  }

  final Map<String, int> _folderItemCounts = {};

  /// 计算文件夹的直接子项数量。
  /// 本地目录使用 dart:io 枚举；远程目录使用当前 tab 的 [RemoteClient.listDirectory]
  /// 统计，避免在远程路径上误用本地 [Directory] 导致始终返回 0。
  /// 同一路径「正在枚举中」的请求，用于并发合流（见 [getFolderItemCount]）。
  final Map<String, Future<int>> _folderItemCountInFlight = {};

  Future<int> getFolderItemCount(
    String folderPath, {
    bool isRemote = false,
  }) async {
    final cacheKey = isRemote && activeTab.remoteConnection != null
        ? '${activeTab.remoteConnection!.id}::$folderPath'
        : folderPath;

    if (_folderItemCounts.containsKey(cacheKey)) {
      return _folderItemCounts[cacheKey]!;
    }

    // 并发合流：同一个「尚未缓存」的路径被多个磁贴 / 多次 rebuild 同时请求时，
    // 只真正枚举一次，其余复用同一个 Future。
    //
    // 为什么必须做：远程客户端（SFTP / FTP）内部用单队列 `_serialize()` 串行化
    // 所有依赖目录列举的操作 —— 重复请求不会并行，而是**排队串行执行**，
    // N 次重复就是 N 倍等待，直接表现为「进入目录偶发卡一两秒」。
    final pending = _folderItemCountInFlight[cacheKey];
    if (pending != null) return pending;

    final future = folderPath.startsWith('zip://')
        ? _computeZipFolderItemCount(cacheKey, folderPath)
        : _computeFolderItemCount(cacheKey, folderPath, isRemote: isRemote);
    _folderItemCountInFlight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _folderItemCountInFlight.remove(cacheKey);
    }
  }

  /// zip:// 虚拟目录的「项数」统计（getFolderItemCount 的 zip 分流）。
  ///
  /// 直接复用 [_buildZipEntries] —— 与浏览页实际渲染的列表**严格同源**
  /// （隐藏文件过滤、深层条目折叠去重、目录在前完全一致），计数不会和
  /// 列表对不上；索引未命中 LRU 缓存时会在隔离区重解一次（有缓存兜底）。
  /// 失败记 0 并写缓存，与本地目录分支的失败行为一致。
  Future<int> _computeZipFolderItemCount(
    String cacheKey,
    String virtualPath,
  ) async {
    int count = 0;
    try {
      final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(virtualPath);
      final index = await _getZipArchiveCached(zipPath);
      if (index != null) {
        count = _buildZipEntries(index, zipPath, internalDir).length;
      }
    } catch (_) {
      count = 0;
    }
    _folderItemCounts[cacheKey] = count;
    return count;
  }

  Future<int> _computeFolderItemCount(
    String cacheKey,
    String folderPath, {
    required bool isRemote,
  }) async {
    int count = 0;

    if (isRemote && activeTab.remoteClient != null) {
      try {
        final items = await activeTab.remoteClient!.listDirectory(folderPath);
        final showHidden = _showHiddenFiles;
        for (final item in items) {
          final name = item.name;
          if (!showHidden && name.startsWith('.')) {
            continue;
          }
          count++;
        }
      } catch (_) {}
    } else {
      try {
        // 受限路径（如 /Android/data 根层或其它应用子目录）被 FUSE 拦截，
        // 标准 Directory.list() 会抛异常而返回 0 项。且 app 进程内的
        // listRawPath（Java File API）对「其它应用」的 Android/data 无权限
        // （File.list() 返回 null → 空列表），会误报 0 项。因此受限路径优先
        // 走 Root/Shizuku shell（find+stat 双路径），与浏览层一致；shell 不
        // 可用时再走路径变体（'/./' 与零宽字符注入）直列，最后才标准路径。
        if (isRestrictedPath(folderPath)) {
          final status = await RootShizukuService.checkStatus();
          final rootOk = status.isRootAvailable;
          final shizukuOk =
              status.isShizukuAvailable && status.shizukuPermissionGranted;
          if (rootOk || shizukuOk) {
            final shellItems = await RootShizukuService.listFiles(
              folderPath,
              useRoot: rootOk, // root 对底层路径有完全权限，优先
              showHiddenFiles: _showHiddenFiles,
            );
            if (shellItems.isNotEmpty) {
              _folderItemCounts[cacheKey] = shellItems.length;
              return shellItems.length;
            }
          }
          // 兜底：仅自身可读目录（如 ZenFile 自己的 data）等场景
          final rawItems = await RootShizukuService.listRawPath(
            folderPath,
            showHiddenFiles: _showHiddenFiles,
          );
          if (rawItems != null && rawItems.isNotEmpty) {
            _folderItemCounts[cacheKey] = rawItems.length;
            return rawItems.length;
          }
          // 再兜底：路径变体（'/./' 与零宽字符注入）直列——与浏览层
          // （loadDirectory 的 1b/1c 级）同一套绕过通道。root/Shizuku 均
          // 不可用时，部分设备上标准 API 经变体路径仍可列出真实子项，
          // 避免误报 0 项。逐个候选探测，全部失败则安静落到下方标准路径。
          final variantPaths = <String?>[
            _androidDotVariantPath(folderPath),
            ...androidRestrictedVariants(folderPath),
          ];
          for (final variant in variantPaths) {
            if (variant == null || variant.isEmpty) continue;
            try {
              // 流式计数，避免大目录一次性物化全部实体。
              var variantCount = 0;
              await for (final entity in Directory(variant).list()) {
                final name = p.basename(entity.path);
                if (!_showHiddenFiles && name.startsWith('.')) continue;
                variantCount++;
              }
              if (variantCount > 0) {
                _folderItemCounts[cacheKey] = variantCount;
                return variantCount;
              }
            } catch (_) {}
          }
        }
        final dir = Directory(folderPath);
        if (await dir.exists()) {
          final entities = await dir.list().toList();
          final showHidden = _showHiddenFiles;
          for (var entity in entities) {
            final name = p.basename(entity.path);
            if (!showHidden && name.startsWith('.')) {
              continue;
            }
            count++;
          }
        }
      } catch (_) {}
    }

    _folderItemCounts[cacheKey] = count;
    return count;
  }

  final Map<String, int> _folderSizes = {};

  Future<int> getFolderSize(String folderPath, {bool isRemote = false}) async {
    // 远程条目的 folderPath 是**服务端路径**，本地递归扫描扫不到任何东西，
    // 必然返回 0 B —— 既显示错误，又每次白 spawn 一个 isolate。远程文件夹的
    // 真实大小需要逐层递归列目录才能得到，代价远高于收益。
    // 因此这里直接短路返回 -1，由调用方把该项隐藏（调用方约定 -1 = 不可用）。
    if (isRemote) return -1;

    if (_folderSizes.containsKey(folderPath)) {
      return _folderSizes[folderPath]!;
    }

    // 受限路径（Android/data、Android/obb 等）下 Dart IO 被 FUSE 层拦截，
    // Directory.listSync 返回空 → 误报 0 B。与 getFolderItemCount 一致，
    // 优先走 Root/Shizuku shell（find+stat 底层/FUSE 双路径）统计真实字节数。
    if (isRestrictedPath(folderPath)) {
      final status = await RootShizukuService.checkStatus();
      final rootOk = status.isRootAvailable;
      final shizukuOk =
          status.isShizukuAvailable && status.shizukuPermissionGranted;
      if (rootOk || shizukuOk) {
        final shellSize = await RootShizukuService.getFolderSizeShell(
          folderPath,
          useRoot: rootOk, // root 对底层路径有完全权限，优先
        );
        if (shellSize != null) {
          _folderSizes[folderPath] = shellSize;
          return shellSize;
        }
      }
    }

    // Offload directory size calculation to a background isolate (compute)
    // to prevent blocking the main UI thread during recursive disk reads.
    int totalSize = await compute(_calculateDirectorySizeSync, folderPath);
    _folderSizes[folderPath] = totalSize;
    return totalSize;
  }

  void clearFolderItemCountsCache() {
    _folderItemCounts.clear();
    _folderSizes.clear();
  }

  bool _showBottomActionBar = false;
  bool get showBottomActionBar => _showBottomActionBar;

  void toggleBottomActionBar() {
    _showBottomActionBar = !_showBottomActionBar;
    PreferencesService.saveShowBottomActionBar(_showBottomActionBar);
    notifyListeners();
  }

  void setBottomActionBar(bool value) {
    if (_showBottomActionBar == value) return;
    _showBottomActionBar = value;
    PreferencesService.saveShowBottomActionBar(_showBottomActionBar);
    notifyListeners();
  }

  // 底部导航栏总开关（自定义快捷方式页配置）：关闭时底部 4-tab 折叠隐藏
  bool _bottomNavBarEnabled = true;
  bool get bottomNavBarEnabled => _bottomNavBarEnabled;

  void setBottomNavBarEnabled(bool value) {
    if (_bottomNavBarEnabled == value) return;
    _bottomNavBarEnabled = value;
    PreferencesService.saveBottomNavBarEnabled(_bottomNavBarEnabled);
    notifyListeners();
  }

  // 「导航栏常驻」总开关：开启时底部 4-tab 在其他（壳内）页面也保持显示
  // （分类页 / 抽屉等进入的页面只占 body 区域，底栏不动）；关闭时恢复整页全屏。
  bool _persistentTabBar = false;
  bool get persistentTabBar => _persistentTabBar;

  void setPersistentTabBar(bool value) {
    if (_persistentTabBar == value) return;
    _persistentTabBar = value;
    PreferencesService.savePersistentTabBar(_persistentTabBar);
    notifyListeners();
  }

  // 固定浏览操作栏（issue #86）：开启后滚动不再折叠操作栏。默认 false = 自动折叠。
  bool _pinBrowseActionBar = false;
  bool get pinBrowseActionBar => _pinBrowseActionBar;

  void setPinBrowseActionBar(bool value) {
    if (_pinBrowseActionBar == value) return;
    _pinBrowseActionBar = value;
    PreferencesService.savePinBrowseActionBar(_pinBrowseActionBar);
    notifyListeners();
  }

  // 「导航栏不透明度」（issue #42）：null = 未自定义，按默认值渲染。
  // 「设置 → 常规与行为 → 导航栏设置」面板与「自定义快捷方式」页共用这一份字段，
  // 所以两处滑杆天然双向同步（与导航栏开关 / 位置的做法一致）。
  double? _navBarOpacity;

  /// 用户自定义的底栏不透明度；`null` 表示尚未自定义（用默认值）。
  double? get navBarOpacity => _navBarOpacity;

  /// 实际用于渲染的不透明度：未自定义时回退到默认值 100%（完全实底）。
  ///
  /// 实底使 [navBarOpacityIsOpaque] 恒为真，底栏整层跳过背景模糊；
  /// 想要玻璃观感的用户可通过滑杆自行调低。
  double navBarOpacityFor(Brightness brightness) =>
      _navBarOpacity ?? PreferencesService.kNavBarDefaultOpacity;

  /// 是否处于「完全实底」（不透明 = 1.0）。
  ///
  /// 实底时底栏不需要背景模糊，使用处据此跳过 BackdropFilter。
  bool navBarOpacityIsOpaque(Brightness brightness) =>
      navBarOpacityFor(brightness) >= 0.999;

  void setNavBarOpacity(double value) {
    final clamped = value.clamp(PreferencesService.kNavBarMinOpacity, 1.0);
    if (_navBarOpacity == clamped) return;
    _navBarOpacity = clamped;
    PreferencesService.saveNavBarOpacity(clamped);
    notifyListeners();
  }

  /// 恢复「跟随主题默认」：清掉已存值并回到预设不透明度。
  void resetNavBarOpacity() {
    if (_navBarOpacity == null) return;
    _navBarOpacity = null;
    PreferencesService.clearNavBarOpacity();
    notifyListeners();
  }

  bool _showHomeBrowseNav = true;
  bool get showHomeBrowseNav => _showHomeBrowseNav;

  void toggleShowHomeBrowseNav() {
    _showHomeBrowseNav = !_showHomeBrowseNav;
    PreferencesService.saveShowHomeBrowseNav(_showHomeBrowseNav);
    notifyListeners();
  }

  bool _hideNavigationBar = false;
  bool get hideNavigationBar => _hideNavigationBar;

  void toggleHideNavigationBar() {
    _hideNavigationBar = !_hideNavigationBar;
    PreferencesService.saveHideNavigationBar(_hideNavigationBar);
    if (_hideNavigationBar) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top],
      );
    } else {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    }
    notifyListeners();
  }

  bool _showMediaPreviews = true;
  bool get showMediaPreviews => _showMediaPreviews;

  void toggleMediaPreviews() {
    _showMediaPreviews = !_showMediaPreviews;
    PreferencesService.saveShowMediaPreviews(_showMediaPreviews);
    notifyListeners();
  }

  bool _skipOpenWithDialog = false;
  bool get skipOpenWithDialog => _skipOpenWithDialog;

  void toggleSkipOpenWithDialog() {
    _skipOpenWithDialog = !_skipOpenWithDialog;
    PreferencesService.saveSkipOpenWithDialog(_skipOpenWithDialog);
    notifyListeners();
  }

  bool _deleteConfirmEnabled = true;
  bool get deleteConfirmEnabled => _deleteConfirmEnabled;

  void toggleDeleteConfirmEnabled() {
    _deleteConfirmEnabled = !_deleteConfirmEnabled;
    PreferencesService.saveDeleteConfirmEnabled(_deleteConfirmEnabled);
    notifyListeners();
  }

  /// 供删除确认弹窗内勾选"删除不再提示"后调用，同步持久化与内存状态。
  void setDeleteConfirmEnabled(bool val) {
    _deleteConfirmEnabled = val;
    PreferencesService.saveDeleteConfirmEnabled(val);
    notifyListeners();
  }

  bool _showAddressBar = false;
  bool get showAddressBar => _showAddressBar;

  void toggleShowAddressBar() {
    _showAddressBar = !_showAddressBar;
    PreferencesService.saveShowAddressBar(_showAddressBar);
    notifyListeners();
  }

  bool _amoledMode = false;
  bool get amoledMode => _amoledMode;

  void toggleAmoledMode() {
    _amoledMode = !_amoledMode;
    PreferencesService.saveAmoledMode(_amoledMode);
    notifyListeners();
  }

  void setAmoledMode(bool val) {
    if (_amoledMode == val) return;
    _amoledMode = val;
    PreferencesService.saveAmoledMode(val);
    notifyListeners();
  }

  bool _showRecentFiles = false;
  bool get showRecentFiles => _showRecentFiles;

  void toggleShowRecentFiles() {
    _showRecentFiles = !_showRecentFiles;
    PreferencesService.saveShowRecentFiles(_showRecentFiles);
    notifyListeners();
  }

  bool _enableFolderHighlight = true;
  bool get enableFolderHighlight => _enableFolderHighlight;

  void toggleEnableFolderHighlight() {
    _enableFolderHighlight = !_enableFolderHighlight;
    PreferencesService.saveEnableFolderHighlight(_enableFolderHighlight);
    notifyListeners();
  }

  /// 文件名最大行数档位：1 / 3 / 8（自动完整）。
  int _fileNameMaxLines = 8;
  int get fileNameMaxLines => _fileNameMaxLines;

  set fileNameMaxLines(int value) {
    final clamped = value >= 8 ? 8 : (value >= 3 ? 3 : 1);
    if (_fileNameMaxLines == clamped) return;
    _fileNameMaxLines = clamped;
    _adaptiveMultiLineNames = clamped > 1;
    PreferencesService.saveFileNameMaxLines(clamped);
    notifyListeners();
  }

  bool _adaptiveMultiLineNames = true;
  bool get adaptiveMultiLineNames => _adaptiveMultiLineNames;

  void toggleAdaptiveMultiLineNames() {
    fileNameMaxLines = _adaptiveMultiLineNames ? 1 : 8;
  }

  // 兼容旧代码：保留 _hideActionMenuButtons 字段（不再主动使用，但部分代码可能引用）
  bool _hideActionMenuButtons = false;
  // 新设置：是否显示三点操作按钮（默认开启）
  bool _showActionMenuButtons = true;
  bool get showActionMenuButtons => _showActionMenuButtons;
  // 新设置：显示模式 'all' | 'single' | 'dual'
  String _actionMenuDisplayMode = 'all';
  String get actionMenuDisplayMode => _actionMenuDisplayMode;

  /// 计算属性：根据 showActionMenuButtons 和 actionMenuDisplayMode 判断当前是否应隐藏三点按钮。
  /// 兼容旧的 hideActionMenuButtons 调用点（!hideActionMenuButtons 即显示）。
  bool get hideActionMenuButtons {
    if (!_showActionMenuButtons) return true;
    switch (_actionMenuDisplayMode) {
      case 'single':
        return enableSplitScreen; // 单窗口模式才显示 → 双窗口时隐藏
      case 'dual':
        return !enableSplitScreen; // 双窗口模式才显示 → 单窗口时隐藏
      default:
        return false; // 'all' 全部显示
    }
  }

  void setShowActionMenuButtons(bool val) {
    _showActionMenuButtons = val;
    PreferencesService.saveShowActionMenuButtons(val);
    notifyListeners();
  }

  void setActionMenuDisplayMode(String mode) {
    _actionMenuDisplayMode = mode;
    PreferencesService.saveActionMenuDisplayMode(mode);
    notifyListeners();
  }

  void toggleHideActionMenuButtons() {
    _hideActionMenuButtons = !_hideActionMenuButtons;
    PreferencesService.saveHideActionMenuButtons(_hideActionMenuButtons);
    notifyListeners();
  }

  bool _hideActionText = false;
  bool get hideActionText => _hideActionText;

  void toggleHideActionText() {
    _hideActionText = !_hideActionText;
    PreferencesService.saveHideActionText(_hideActionText);
    notifyListeners();
  }

  String _categoryIconShape = 'circle';
  String get categoryIconShape => _categoryIconShape;

  void setCategoryIconShape(String shape) {
    if (_categoryIconShape == shape) return;
    _categoryIconShape = shape;
    PreferencesService.saveCategoryIconShape(shape);
    notifyListeners();
  }

  int _categoriesGridColumns = 3;
  int get categoriesGridColumns => _categoriesGridColumns;

  void setCategoriesGridColumns(int columns) {
    if (_categoriesGridColumns == columns) return;
    _categoriesGridColumns = columns;
    PreferencesService.saveCategoriesGridColumns(columns);
    notifyListeners();
  }

  /// 分类卡片样式：1 = 极简（默认），0 = 仅保留边框。
  int _categoryCardStyle = 1;
  int get categoryCardStyle => _categoryCardStyle;

  void setCategoryCardStyle(int style) {
    if (_categoryCardStyle == style) return;
    _categoryCardStyle = style;
    PreferencesService.saveCategoryCardStyle(style);
    notifyListeners();
  }

  bool _hideNavLabels = false;
  bool get hideNavLabels => _hideNavLabels;

  void toggleHideNavLabels() {
    _hideNavLabels = !_hideNavLabels;
    PreferencesService.saveHideNavLabels(_hideNavLabels);
    notifyListeners();
  }

  String _trailingInfoType = 'none';
  String get trailingInfoType => _trailingInfoType;

  void setTrailingInfoType(String val) {
    if (_trailingInfoType == val) return;
    _trailingInfoType = val;
    PreferencesService.saveTrailingInfoType(val);
    notifyListeners();
  }

  bool _enableDragDrop = true;
  bool get enableDragDrop => _enableDragDrop;

  void toggleEnableDragDrop() {
    _enableDragDrop = !_enableDragDrop;
    PreferencesService.saveEnableDragDrop(_enableDragDrop);
    notifyListeners();
  }

  bool _showDragDropDialog = false;
  bool get showDragDropDialog => _showDragDropDialog;

  void toggleShowDragDropDialog() {
    _showDragDropDialog = !_showDragDropDialog;
    PreferencesService.saveShowDragDropDialog(_showDragDropDialog);
    notifyListeners();
  }

  bool _enableMultipleTabs = true;
  bool get enableMultipleTabs => _enableMultipleTabs;

  void toggleMultipleTabs() {
    _enableMultipleTabs = !_enableMultipleTabs;
    PreferencesService.saveEnableMultipleTabs(_enableMultipleTabs);
    if (!_enableMultipleTabs) {
      // 双窗口下两个 pane 各需要一个标签页，不能收敛到 1 个，否则右 pane 无内容。
      if (_enableSplitScreen && _tabs.length > 2) {
        _collapseTabsTo(2);
      } else {
        closeOtherTabs();
      }
    }
    notifyListeners();
  }

  /// 多标签页的适用范围，默认单窗口与双窗口均启用。
  MultiTabPaneMode _multiTabPaneMode = MultiTabPaneMode.all;
  MultiTabPaneMode get multiTabPaneMode => _multiTabPaneMode;

  void setMultiTabPaneMode(MultiTabPaneMode mode) {
    if (_multiTabPaneMode == mode) return;
    _multiTabPaneMode = mode;
    PreferencesService.saveMultiTabPaneMode(mode.name);
    // 切回「仅单窗口」时，双窗口下已堆积的多余标签页变得不可达
    // （pane 只显示前两个），需要收敛。
    if (_enableSplitScreen &&
        !isMultiTabEnabledInSplitPane &&
        _tabs.length > 2) {
      _collapseTabsTo(2);
    }
    notifyListeners();
  }

  /// 单窗口模式下多标签页是否启用。
  bool get isMultiTabEnabledInSinglePane =>
      _enableMultipleTabs &&
      (_multiTabPaneMode == MultiTabPaneMode.singleOnly ||
          _multiTabPaneMode == MultiTabPaneMode.all);

  /// 双窗口模式下多标签页是否启用。
  bool get isMultiTabEnabledInSplitPane =>
      _enableMultipleTabs &&
      (_multiTabPaneMode == MultiTabPaneMode.splitOnly ||
          _multiTabPaneMode == MultiTabPaneMode.all);

  /// 顶部标签页栏在当前窗口模式下是否需要显示。
  bool get showTabBar => _enableSplitScreen
      ? isMultiTabEnabledInSplitPane
      : isMultiTabEnabledInSinglePane;

  /// 双窗口 + 多标签页同时生效：此时标签页可超过 2 个，左右 pane 各自映射一个。
  bool get isSplitMultiTabActive =>
      _enableSplitScreen && isMultiTabEnabledInSplitPane;

  /// 双窗口下左右 pane 各自显示的标签页索引。
  /// 仅在 [isSplitMultiTabActive] 时有意义；否则固定为 0 / 1。
  final List<int> _paneTabIndexes = [0, 1];

  /// 当前获得焦点的 pane（0 = 左，1 = 右）。标签页栏高亮并跟随此 pane。
  int _activePaneIndex = 0;
  int get activePaneIndex => _activePaneIndex;

  /// 返回 [paneIndex] 对应的标签页索引，越界时自动回落到安全值。
  int paneTabIndex(int paneIndex) {
    if (_tabs.isEmpty) return 0;
    if (!isSplitMultiTabActive) {
      return paneIndex.clamp(0, _tabs.length - 1);
    }
    final raw = (paneIndex >= 0 && paneIndex < _paneTabIndexes.length)
        ? _paneTabIndexes[paneIndex]
        : 0;
    if (raw < 0 || raw >= _tabs.length) {
      return _activeTabIndex.clamp(0, _tabs.length - 1);
    }
    return raw;
  }

  /// 双窗口：返回「源路径所在 pane」的另一 pane 的目标 tab 索引。
  /// 单窗口、双窗口未开、或源路径无法归属任一 pane 时返回 -1。
  int otherPaneTabIndexForPath(String sourcePath) {
    if (!_enableSplitScreen || _tabs.length < 2) return -1;
    final p0 = _tabs[paneTabIndex(0)].currentPath;
    final p1 = _tabs[paneTabIndex(1)].currentPath;
    final parent = p.posix.dirname(sourcePath);
    if (parent == p0) return paneTabIndex(1);
    if (parent == p1) return paneTabIndex(0);
    return paneTabIndex(1);
  }

  /// 让 [paneIndex] 对应的 pane 获得焦点。
  void setActivePane(int paneIndex) {
    if (paneIndex < 0 || paneIndex > 1) return;
    _activePaneIndex = paneIndex;
    final target = paneTabIndex(paneIndex);
    if (target != _activeTabIndex) {
      clearSelection();
      _activeTabIndex = target;
    }
    _persistTabs();
    notifyListeners();
    // 该窗口对应的标签页可能是恢复出来的（从未列举），补一次。
    ensureTabContentLoaded(target);
  }

  /// 双窗口：互换左右两个 pane 的内容，焦点跟随原内容（而非跟随位置）。
  ///
  /// - 多标签双窗口：交换 `_paneTabIndexes[0]/[1]` 的 pane→tab 映射；
  /// - 普通双窗口：直接交换 `_tabs[0]/[1]` 两个标签页对象（左 pane 固定读
  ///   tab0、右 pane 固定读 tab1，换对象即换内容）。
  void swapPanes() {
    if (!_enableSplitScreen || _tabs.length < 2) return;
    // 焦点跟随原内容：交换后原焦点位置翻转到另一侧。
    final flippedPane = _activePaneIndex == 0 ? 1 : 0;
    if (isSplitMultiTabActive) {
      final t = _paneTabIndexes[0];
      _paneTabIndexes[0] = _paneTabIndexes[1];
      _paneTabIndexes[1] = t;
      _activePaneIndex = flippedPane;
      _activeTabIndex = paneTabIndex(flippedPane);
    } else {
      final t = _tabs[0];
      _tabs[0] = _tabs[1];
      _tabs[1] = t;
      _activePaneIndex = flippedPane;
      _activeTabIndex = flippedPane;
    }
    clearSelection();
    _persistTabsNow();
    notifyListeners();
  }

  /// 将标签页收敛到 [keep] 个：优先保留当前激活的标签页，其余从尾部丢弃。
  void _collapseTabsTo(int keep) {
    if (_tabs.length <= keep || keep <= 0) return;
    final activeIndex = _activeTabIndex.clamp(0, _tabs.length - 1);
    final active = _tabs[activeIndex];
    if (activeIndex >= keep) {
      // 激活的标签页不在保留范围内，把它挪到首位再截断。
      _tabs.removeAt(activeIndex);
      _tabs.insert(0, active);
    }
    _tabs = _tabs.take(keep).toList();
    _activeTabIndex = 0;
    _activePaneIndex = 0;
    _paneTabIndexes[0] = 0;
    _paneTabIndexes[1] = _tabs.length > 1 ? 1 : 0;
    _persistTabs();
  }

  bool _enableSplitScreen = false;
  bool get enableSplitScreen => _enableSplitScreen;

  /// 双窗口布局方向：false=左右分屏，true=上下分屏（上半区/下半区）。
  /// 顶栏手势切换（下拖=上下分屏，上拖=左右分屏），持久化保存。
  bool _splitVertical = false;
  bool get splitVertical => _splitVertical;

  void setSplitVertical(bool v) {
    if (_splitVertical == v) return;
    _splitVertical = v;
    PreferencesService.saveSplitPaneVertical(v);
    notifyListeners();
  }

  /// 顶栏拖拽的跟手预览位移（按 paneIndex 分通道，归一化占屏比例，
  /// AnimatedSlide 用）。只有被按住的那个窗口位移，另一窗保持不动；
  /// 拖动中 `splitDragFollow=true`（零时长直跟手指），松手置 false 并把
  /// 该通道归零 → AnimatedSlide 以缓动动画回弹。ValueNotifier 直连各
  /// PaneBrowser 的 ValueListenableBuilder，60fps 跟手不整页重建。
  final List<ValueNotifier<Offset>> splitDragPreviews = [
    ValueNotifier<Offset>(Offset.zero),
    ValueNotifier<Offset>(Offset.zero),
  ];
  bool _splitDragFollow = false;
  bool get splitDragFollow => _splitDragFollow;

  void setSplitDragFollow(bool v) {
    if (_splitDragFollow == v) return;
    _splitDragFollow = v;
    notifyListeners();
  }

  void setSplitDragPreview(int paneIndex, Offset v) {
    if (paneIndex < 0 || paneIndex > 1) return;
    splitDragPreviews[paneIndex].value = v;
  }

  Set<CategoryFilterType> _categoryFilter = {};
  Set<CategoryFilterType> get selectedCategoryFilters => _categoryFilter;
  bool get isCategoryFilterActive => _categoryFilter.isNotEmpty;
  bool isCategoryFilterSelected(CategoryFilterType type) =>
      _categoryFilter.contains(type);

  /// 过滤条件版本号：集合被原地增删时递增，使 [currentFiles] 的过滤缓存失效。
  int _categoryFilterVersion = 0;

  bool _rememberCategoryFilter = false;
  bool get rememberCategoryFilter => _rememberCategoryFilter;

  /// 多选切换：点击某个类别在集合中增删；点击「全部」清空集合（显示所有）。
  void toggleCategoryFilter(CategoryFilterType type, {bool? remember}) {
    if (type == CategoryFilterType.none) {
      _categoryFilter.clear();
    } else if (_categoryFilter.contains(type)) {
      _categoryFilter.remove(type);
    } else {
      _categoryFilter.add(type);
    }
    _categoryFilterVersion++;
    if (remember != null) {
      _rememberCategoryFilter = remember;
      PreferencesService.saveRememberCategoryFilter(remember);
    }
    if (_rememberCategoryFilter) {
      PreferencesService.saveCategoryFilters(_categoryFilter);
    }
    notifyListeners();
  }

  void setRememberCategoryFilter(bool val) {
    _rememberCategoryFilter = val;
    PreferencesService.saveRememberCategoryFilter(val);
    if (val) {
      PreferencesService.saveCategoryFilters(_categoryFilter);
    } else {
      // 关闭记住时清除已持久化的过滤条件，避免残留数据下次开启时复用旧条件。
      PreferencesService.saveCategoryFilters({});
    }
    notifyListeners();
  }

  void toggleSplitScreen() {
    _enableSplitScreen = !_enableSplitScreen;
    PreferencesService.saveEnableSplitScreen(_enableSplitScreen);

    if (_enableSplitScreen) {
      if (_tabs.length < 2) {
        final homeRight = PreferencesService.getHomeDirectoryRight();
        final rightPath = homeRight ?? (_rootPath.isNotEmpty ? _rootPath : '/');
        final newTab = FolderTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          currentPath: rightPath,
        );
        _tabs.add(newTab);
      }
      // 进入双窗口时重置 pane 映射，保证左右 pane 各指向一个存在的标签页
      _activePaneIndex = 0;
      _paneTabIndexes[0] = 0;
      _paneTabIndexes[1] = _tabs.length > 1 ? 1 : 0;
      final leftIndex = paneTabIndex(0);
      final rightIndex = paneTabIndex(1);
      loadDirectoryForTab(
        leftIndex,
        _tabs[leftIndex].currentPath,
        showLoading: false,
      );
      if (rightIndex != leftIndex) {
        loadDirectoryForTab(
          rightIndex,
          _tabs[rightIndex].currentPath,
          showLoading: false,
        );
      }
    } else {
      _activePaneIndex = 0;
      if (_activeTabIndex >= _tabs.length) {
        _activeTabIndex = 0;
      }
    }
    notifyListeners();
  }

  Future<void> loadDirectoryForTab(
    int tabIndex,
    String path, {
    bool showLoading = true,
    bool clearCache = false,
    bool forceRefresh = false,
    bool recordHistory = false,
  }) async {
    if (tabIndex < 0 || tabIndex >= _tabs.length) return;

    // 串行化：防止两个 pane 并发刷新导致 _activeTabIndex 被覆盖、刷新目标错乱。
    while (_loadDirectoryForTabLock != null) {
      try {
        await _loadDirectoryForTabLock!.future;
      } catch (_) {}
    }
    final lock = Completer<void>();
    _loadDirectoryForTabLock = lock;

    try {
      final oldIndex = _activeTabIndex;
      _activeTabIndex = tabIndex;
      try {
        await loadDirectory(
          path,
          showLoading: showLoading,
          clearCache: clearCache,
          forceRefresh: forceRefresh,
          recordHistory: recordHistory,
        );
      } finally {
        // 必须恢复原来的 activeTabIndex，否则异步刷新期间若用户切换了 pane
        // 或发生异常，activeTabIndex 会永久停留在目标 tab，导致地址栏/返回
        // 等全局状态错乱。
        _activeTabIndex = oldIndex;
        notifyListeners();
      }
    } finally {
      lock.complete();
      if (_loadDirectoryForTabLock == lock) {
        _loadDirectoryForTabLock = null;
      }
    }
  }

  // --- Tab Management ---
  List<FolderTab> _tabs = [];
  int _activeTabIndex = 0;

  /// 标签页内容按需补加载。
  ///
  /// 背景：开启「记住上次打开文件夹」后，标签页是从 SharedPreferences 恢复出来的，
  /// 而 [init] 只列举第一个标签页 —— 其余标签页的 `currentFiles` 全是空，
  /// 切过去就是一片空白，必须手动下拉刷新才有内容（用户实测，v3.5.9）。
  ///
  /// 这里在「标签页变为可见」的各个入口补一次列举：
  ///   · [setActiveTab] / [setActivePane] —— 单击标签页、点击某个窗口；
  ///   · 双窗口恢复后的右侧窗口由 [init] 直接加载（它一开机就可见，不能等切换）。
  ///
  /// 已加载过或正在加载的标签页直接跳过；加载失败也算「已尝试」，
  /// 让错误状态显示出来，用户仍可手动刷新。
  void ensureTabContentLoaded(int index, {bool showLoading = true}) {
    if (index < 0 || index >= _tabs.length) return;
    final tab = _tabs[index];
    if (tab.hasLoaded || tab.isLoading) return;
    unawaited(
      loadDirectoryForTab(
        index,
        tab.currentPath,
        showLoading: showLoading,
      ).catchError((_) {}),
    );
  }

  // loadDirectoryForTab 会临时切换全局 _activeTabIndex，若两个 pane 并发刷新
  // （如同时下拉刷新或后台轮询与手动刷新重叠），_activeTabIndex 会被覆盖，
  // 导致刷新目标错乱。用简单 Future 锁串行化。
  Completer<void>? _loadDirectoryForTabLock;

  /// 记录每个 tab 上哪些远程目录正处于上传后最终化等待中（后台轮询
  /// [scheduleRemoteRefreshAfterUpload] 尚未结束）。
  /// 用于在 [loadDirectory] 中抑制同一路径的可见目录刷新，防止手动刷新 /
  /// 自动刷新把 openlist 本机储存的 staging 中间态暴露给用户（问题2/3 的
  /// 补充防御：即使轮询逻辑之外还有刷新入口，也能保持隐藏）。
  final Map<int, Set<String>> _pendingFinalizePaths = {};

  // ── 加密挂载点（CryptVFS）缓存 ──────────────────────────────────────
  List<CryptMountPoint> _cryptMountPoints = [];
  bool _cryptMountsLoaded = false;

  /// 「按需临时挂载点」缓存：目录路径 → 挂载点。
  ///
  /// 用于**不允许持久化挂载点**、但目录内确实存在密文的情形 ——
  /// 典型是文件被原地加密在存储根目录（`/storage/emulated/0`）之下。
  /// 根目录严禁建持久化挂载点（`containsPath` 会命中全盘所有路径 → 整个存储
  /// 被当成加密目录，历史事故是「所有文件夹上锁、进入后内容空白」），
  /// 但排除之后其中的密文又只能显示成密文名。
  /// 于是改为「目录内确有密文时才临时挂载」，兼顾安全与正确显示。
  ///
  /// ⚠️ 必须缓存：[CryptMountPoint] 构造会跑一次 scrypt 密钥派生（百毫秒级），
  /// 每次浏览/打开都重建会造成明显卡顿；解密层也依赖同一实例。
  final Map<String, CryptMountPoint> _ephemeralCryptMounts = {};

  /// 「档案 ID → crypt 配置」缓存：避免同一份档案被反复反序列化。
  /// 在 [refreshCryptMountPoints] 中清空。
  final Map<String, RcloneCryptConfig> _cryptConfigCache = {};

  /// 加密挂载点版本号：每次 [refreshCryptMountPoints] 后自增，
  /// 供保险箱「原地加密」列表等订阅者感知变化并自动重扫（无需整机重启）。
  final ValueNotifier<int> cryptMountRevision = ValueNotifier<int>(0);

  /// 为 [path] 解析应使用的 crypt 配置。
  ///
  /// 优先走「路径 → 档案」绑定（不同文件/文件夹可用不同密钥），
  /// 未绑定时回退当前默认档案；两者都没有时回退 legacy 单组凭据。
  Future<RcloneCryptConfig?> _cryptConfigFor(String path) async {
    try {
      final profile = await CryptProfileService.instance.resolveFor(path);
      if (profile != null && profile.password.isNotEmpty) {
        final cached = _cryptConfigCache[profile.id];
        if (cached != null) return cached;
        final config = profile.toConfig();
        _cryptConfigCache[profile.id] = config;
        return config;
      }
    } catch (_) {}
    return VaultCryptService.instance.getMasterConfig(path: path);
  }

  /// 加载加密挂载点配置（懒加载，首次访问加密目录时加载）
  Future<void> _ensureCryptMountsLoaded() async {
    if (_cryptMountsLoaded) return;
    try {
      var mounts = await CryptMountService.loadMountPoints();
      // ⚠️ 持久化挂载点的密码来自安全存储（Android Keystore）。一旦读取失败
      // （换机恢复、Keystore 数据被清、应用数据迁移），`config.password` 会是空串，
      // 而密钥派生拿不到密码 → `decryptFileName` 必然抛错 → 浏览页只能显示**密文名**
      // （用户表现为「加密后浏览页看到的仍是加密后的文件」，且重启也无法恢复）。
      // 这里统一用「加密设置」里的主密码补齐，与保险箱页
      // `_loadMountsWithMasterPassword()` 的行为保持一致 —— 只补内存副本，不回写。
      if (mounts.any((m) => m.config.password.isEmpty)) {
        // 逐个挂载点按自身路径解析：该目录可能绑定了非默认档案，
        // 统一用默认档案补齐会导致它的文件名解不开（显示为密文）。
        final patched = <CryptMountPoint>[];
        for (final m in mounts) {
          if (m.config.password.isEmpty) {
            final cfg = await _cryptConfigFor(m.physicalPath);
            if (cfg != null) {
              patched.add(m.copyWith(password: cfg.password));
              continue;
            }
          }
          patched.add(m);
        }
        mounts = patched;
      }
      _cryptMountPoints = mounts;
    } catch (_) {
      _cryptMountPoints = [];
    }
    _cryptMountsLoaded = true;
    // 「自动关联」开关变化 ⇒ 回收自动登记的目录后必须刷新挂载点并重列当前
    // 目录：开关关闭时浏览页要**立刻**变回普通文件视图（密文名），否则用户
    // 看到的就是「关了开关还照样解密显示」。幂等赋值。
    CryptAutoEncryptService.onAutoAssocChanged = _onAutoAssocChanged;
    // 导入清单里的加密文件所在目录，按「加密设置」主密码构造临时挂载点，
    // 让浏览页无需整机重启即可解密这些目录（此前只在整机重启时由 import 扫描重建，
    // 表现为「导入/原地加密后浏览页仍是密文，重启才刷新」）。
    await _appendImportedDirMounts();
    // 「执行过原地加密的目录」登记表（可含存储根目录）→ 按需挂载。
    // 这是浏览页能正确显示/打开根目录下密文的**确定性依据**，
    // 不依赖任何启发式探测。
    await _appendRecordedDirMounts();
    // 「关联的远程加密目录」登记表 → 构造远程挂载点（客户端解密）并注册。
    await _appendRemoteDirMounts();
    // 初始化流式解密服务器并注册挂载点（用于视频/音频边解密边播放）
    try {
      await CryptStreamServer.instance.ensureInitialized();
      CryptStreamServer.instance.registerMounts(_cryptMountPoints);
    } catch (_) {}
  }

  /// 「自动关联」开关变化（[CryptAutoEncryptService.onAutoAssocChanged]）：
  /// 服务侧已经回收了自动登记的目录，这里负责让**浏览页当场跟上** ——
  /// 重新加载挂载点 + 重列当前目录。开关打开时同样走这里（重列后新识别的
  /// 密文目录立刻显示明文名）。
  Future<void> _onAutoAssocChanged() async {
    await refreshCryptMountPoints();
    final path = activeTab.currentPath;
    if (path.isEmpty) return;
    try {
      await loadDirectory(path, showLoading: false, clearCache: true);
    } catch (e) {
      debugPrint('[ZenFile] 自动关联开关变化后重列目录失败: $e');
    }
  }

  /// 为「导入清单」里每个**已加密**条目所在目录，按主密码补一个（不持久化的）挂载点。
  ///
  /// ⚠️ 挂载点必须建在条目的**父目录**：加密目录自身的名字也是密文，
  /// 只有父目录被挂载后，浏览页才能把这个密文名解密回原格式显示。
  /// （此前对目录条目直接用它自己的路径当挂载点，导致父目录不被覆盖 →
  /// 浏览页仍显示密文名。）
  ///
  /// 仅当该目录尚未被任何持久化/已补挂载点覆盖时才添加，避免重复。
  Future<void> _appendImportedDirMounts() async {
    try {
      final entries = await VaultImportStore.load();
      if (entries.isEmpty) return;
      final added = <CryptMountPoint>[];
      for (final e in entries) {
        // 只处理已加密条目；未加密（历史遗留）条目不该让父目录变成加密目录
        if (!e.encrypted) continue;
        // 磁盘上已不存在的陈旧条目跳过，避免造出无效挂载点
        if (FileSystemEntity.typeSync(e.path) ==
            FileSystemEntityType.notFound) {
          continue;
        }
        final dir = p.dirname(e.path);
        if (dir.isEmpty || _isStorageRootMount(dir)) continue;
        final covered =
            _cryptMountPoints.any(
              (m) => !m.isSandboxMode && m.containsPath(dir),
            ) ||
            added.any((m) => m.containsPath(dir));
        if (covered) continue;
        // 按该目录解析配置：它可能绑定了非默认档案
        final config = await _cryptConfigFor(dir);
        if (config == null) continue;
        added.add(
          CryptMountPoint(
            physicalPath: dir,
            config: config,
            name: p.basename(dir),
          ),
        );
      }
      if (added.isNotEmpty) {
        _cryptMountPoints = [..._cryptMountPoints, ...added];
      }
    } catch (_) {}
  }

  /// 为「执行过原地加密」的目录（登记表 [CryptMountService.loadEncryptedDirs]）
  /// 按需构造挂载点。
  ///
  /// 与持久化挂载点的区别：登记表**允许存储根目录**。根目录不能作为持久化挂载点
  /// （`containsPath` 命中全盘 → 整个存储被当成加密目录），但一旦排除它，
  /// 根目录下的密文就完全没有挂载点可用 —— 而浏览页拿到的是**虚拟路径**
  /// （磁盘上不存在），连「读文件头比对 RCLONE magic」这条兜底也走不通。
  /// 表现为：浏览页显示密文名、点进文件夹空白、音频视频图片统统打不开。
  /// 登记表是「用户确实在这里加密过」的确定性记录，据此挂载既精确又安全。
  Future<void> _appendRecordedDirMounts() async {
    try {
      final dirs = await CryptMountService.loadEncryptedDirs();
      if (dirs.isEmpty) return;
      final added = <CryptMountPoint>[];
      for (final dir in dirs) {
        if (dir.isEmpty) continue;
        if (!await Directory(dir).exists()) continue; // 陈旧记录（目录已删除）
        if (_cryptMountPoints.any(
          (m) => !m.isSandboxMode && m.physicalPath == dir,
        )) {
          continue;
        }
        // 按目录解析配置：加密时已把「目录 → 档案」写进绑定表，
        // 这里能 O(1) 拿到当初那一份密钥（无需逐个档案试解）。
        final config = await _cryptConfigFor(dir);
        if (config == null) continue;
        final mount = await _buildMountForDir(dir, config);
        if (mount != null) added.add(mount);
      }
      if (added.isNotEmpty) {
        _cryptMountPoints = [..._cryptMountPoints, ...added];
      }
    } catch (_) {}
  }

  /// 为「关联的远程加密目录」登记表里的每条记录构造**远程**挂载点。
  ///
  /// 远程挂载点没有磁盘物理路径：密文存放在后端（SFTP/WebDAV/SMB/FTP），
  /// 由客户端按块拉取后本地解密（见 [RemoteCryptFile]）。密码按记录的档案 id
  /// 取回（缺省用当前默认档案 / 主密码）。构建后同步注册到 [CryptStreamServer]，
  /// 供流式播放解密时定位到对应远程后端。
  Future<void> _appendRemoteDirMounts() async {
    try {
      final records = await CryptMountService.loadRemoteEncryptedDirs();
      if (records.isEmpty) return;
      final added = <CryptMountPoint>[];
      for (final r in records) {
        RcloneCryptConfig? config;
        final profileId = r.profileId;
        if (profileId != null && profileId.isNotEmpty) {
          final profile = await CryptProfileService.instance.byId(profileId);
          config = profile?.toConfig();
        }
        config ??= await VaultCryptService.instance.getMasterConfig();
        if (config == null) continue;
        added.add(
          CryptMountPoint.remote(
            connId: r.connId,
            basePath: r.serverPath,
            config: config,
            profileId: r.profileId,
            name: r.name,
          ),
        );
      }
      if (added.isEmpty) return;
      _cryptMountPoints = [..._cryptMountPoints, ...added];
      try {
        await CryptStreamServer.instance.ensureInitialized();
        CryptStreamServer.instance.registerRemoteMounts(added);
      } catch (_) {}
    } catch (_) {}
  }

  /// 枚举**远程加密目录**（客户端解密文件名），供远程加密浏览器与保险箱列表使用。
  ///
  /// [virtualPath] 形如 `cryptremote://{connId}|{serverEncryptedPath}`。
  /// 会按需构造并注册远程挂载点，逐次建立/断开远程连接（v1 只读，不常驻连接）。
  Future<List<CryptFileEntry>> listRemoteCryptDir(
    String virtualPath, {
    bool onlyEncrypted = false,
    bool showHidden = false,
  }) async {
    await _ensureCryptMountsLoaded();
    var resolved = CryptStreamServer.instance.findRemoteMount(virtualPath);
    resolved ??= await _buildRemoteMountForPath(virtualPath);
    final mount = resolved;
    if (mount == null) throw StateError('未找到远程加密挂载点: $virtualPath');
    if (CryptStreamServer.instance.findRemoteMount(virtualPath) == null) {
      CryptStreamServer.instance.registerRemoteMount(mount);
    }
    NetworkConnectionModel? conn;
    for (final c in NetworkConnectionsService.getConnections()) {
      if (c.id == mount.remoteConnId) {
        conn = c;
        break;
      }
    }
    if (conn == null) throw StateError('远程连接不存在: ${mount.remoteConnId}');
    final client = NetworkConnectionsService.buildRemoteClient(conn);
    await client.connect();
    try {
      return await RemoteCryptDirectoryLister(mount, client).listDirectory(
        virtualPath,
        showHidden: showHidden,
        onlyEncrypted: onlyEncrypted,
      );
    } finally {
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  /// 「自动关联远程加密文件」：用**已经拉取到的**远程目录列表判定密文，命中即
  /// 登记为「关联远程加密目录」，之后该目录会出现在保险箱「原地加密」的远程
  /// 区域，可以明文名打开与解密（与手动「关联远程加密目录」完全等价）。
  ///
  /// ⚠️ 只做**名字级往返校验**（[CryptOperations.isCipherFileName] /
  /// [CryptOperations.isCipherDirName]）：既不额外发网络请求，也不读文件内容，
  /// 开销可忽略。代价是 obfuscate 模式（文件名几乎保持明文）识别不出来 ——
  /// 已在设置页说明文案里讲明，且该模式下 [CryptOperations.isCipherFileName]
  /// 天然返回 false，不会误判。
  ///
  /// 命中门槛（≥2 项命中，**不看占比**）：混合目录（密文 + 普通文件共存）同样
  /// 关联 —— 名字级往返校验对明文名巧合命中的概率约 1e-5，2 个命中即可定罪，
  /// 与占比无关。
  /// [connId] 当前远程连接 id；[serverDir] 服务器上的目录路径；
  /// [items] 刚列出的条目。返回是否为**新**登记了一个目录。
  /// 「自动关联远程加密文件」：浏览远程目录时，用**已拉取到的列表**就地判定
  /// 本目录是否为加密目录；命中即登记进「关联远程加密目录」。
  ///
  /// ⚠️ 候选配置必须**遍历**：加密上传（[encryptUploadToRemoteDir]）允许指定
  /// profileId，用户设备上完全可能「用 B 档案加密、当前默认是 A 档案」。只拿
  /// [VaultCryptService.getMasterConfig]（默认档案）做往返校验会整体失配，
  /// 表现为「开关开了却什么都不发生」（2026-10-24 用户报障）。因此默认配置 +
  /// 全部档案都试一遍（按凭据去重），任一命中即用它登记，并把命中档案的 id
  /// 一并落下 —— 与 [_buildRemoteMountForPath] 取配置的链路保持一致，
  /// 之后保险箱里打开该目录才解得出名字。
  Future<bool> _maybeAutoAssociateRemoteDir(
    String connId,
    String serverDir,
    List<RemoteFileItem> items,
  ) async {
    if (!CryptAutoEncryptService.instance.autoAssociateRemote) return false;
    if (connId.isEmpty || serverDir.isEmpty || items.isEmpty) return false;
    try {
      final normalized = CryptMountService.normalizePosix(serverDir);
      final existing = await CryptMountService.loadRemoteEncryptedDirs();
      if (existing.any(
        (r) => r.connId == connId && r.serverPath == normalized,
      )) {
        return false;
      }
      // 候选配置（顺序即优先级）：默认档案/legacy 优先，其余档案兜底。
      final candidates = <CryptCandidate>[];
      final master = await VaultCryptService.instance.getMasterConfig();
      if (master != null && master.password.isNotEmpty) {
        candidates.add(CryptCandidate(null, master));
      }
      for (final profile in await CryptProfileService.instance.loadProfiles()) {
        final cfg = profile.toConfig();
        if (cfg.password.isEmpty) continue;
        final key = CryptCandidate(profile.id, cfg).configKey;
        if (candidates.any((c) => c.configKey == key)) continue;
        candidates.add(CryptCandidate(profile.id, cfg));
      }
      if (candidates.isEmpty) {
        debugPrint('[ZenFile][autoAssocRemote] 无可用加密配置，跳过: $normalized');
        return false;
      }
      final idx = RemoteCryptAutoAssoc.matchConfigIndex(
        items,
        serverDir: normalized,
        configs: candidates.map((c) => c.config).toList(),
      );
      if (idx == null) {
        debugPrint(
          '[ZenFile][autoAssocRemote] 未命中: $normalized'
          '（候选 ${candidates.length} 个配置）',
        );
        return false;
      }
      final hit = candidates[idx];
      await CryptMountService.addRemoteEncryptedDir(
        connId,
        normalized,
        profileId: hit.profileId,
        source: 'auto',
      );
      await refreshCryptMountPoints();
      debugPrint(
        '[ZenFile][autoAssocRemote] 命中并登记: $normalized'
        '（profile=${hit.profileId ?? 'master'}）',
      );
      return true;
    } catch (e) {
      debugPrint('[ZenFile][autoAssocRemote] 判定异常: $e');
      return false;
    }
  }

  /// 枚举所有「关联的远程加密目录」的**直接子项**（保险箱「原地加密」区域）。
  ///
  /// 单个关联失败不应拖垮整体：逐条 try/catch 并继续。
  Future<List<CryptFileEntry>> listAllRemoteCryptDirs({
    bool onlyEncrypted = true,
  }) async {
    await _ensureCryptMountsLoaded();
    final records = await CryptMountService.loadRemoteEncryptedDirs();
    final out = <CryptFileEntry>[];
    for (final r in records) {
      final root = 'cryptremote://${r.connId}|${r.serverPath}';
      try {
        out.addAll(
          await listRemoteCryptDir(root, onlyEncrypted: onlyEncrypted),
        );
      } catch (e) {
        debugPrint('[ZenFile] 枚举远程加密目录失败 $root: $e');
      }
    }
    return out;
  }

  /// 刷新加密挂载点并重新枚举所有已打开的本地标签页目录，
  /// 让「导入 / 原地加解密」后浏览页即时显示解密后的文件（无需重启应用）。
  Future<void> refreshAllBrowserTabs() async {
    await refreshCryptMountPoints();
    final count = _tabs.length;
    for (int i = 0; i < count; i++) {
      final tab = _tabs[i];
      if (tab.isRemote || tab.remoteClient != null) continue;
      if (tab.currentPath.isEmpty) continue;
      await loadDirectoryForTab(
        i,
        tab.currentPath,
        showLoading: false,
        clearCache: true,
      );
    }
  }

  /// 刷新加密挂载点缓存（在加密设置页面修改后调用）
  Future<void> refreshCryptMountPoints() async {
    _cryptMountsLoaded = false;
    // 加/解密会改变目录内容（密文出现或消失），临时挂载点的判定依据随之失效，
    // 必须清空并允许下一次浏览重新探测，否则会出现「解密后仍按加密目录显示」。
    _ephemeralCryptMounts.clear();
    // 档案/绑定可能已被修改，配置缓存一并失效
    _cryptConfigCache.clear();
    await _ensureCryptMountsLoaded();
    notifyListeners();
    // 通知订阅者（保险箱原地加密列表等）挂载点已变化，触发自动重扫。
    cryptMountRevision.value = cryptMountRevision.value + 1;
  }

  /// 判断给定物理路径是否为「整机根目录」级别的挂载点。
  /// 这类挂载点（如 /storage/emulated/0）会把整个存储当成加密目录，
  /// 导致浏览页所有文件夹上锁、进入后内容为空。属于错误配置，应被忽略。
  bool _isStorageRootMount(String physicalPath) =>
      CryptMountService.isStorageRootPath(physicalPath);

  /// 查找包含给定路径的加密挂载点（最长匹配）。
  ///
  /// 用于「打开/解密文件」：包含沙盒挂载点（保险箱沙盒文件需要它）。
  ///
  /// ⚠️ 这里**不再**排除存储根目录级别的挂载点：[_cryptMountPoints] 里的
  /// 根挂载点只可能来自「原地加密目录登记表」（用户确实在根目录加密过），
  /// 而 `loadMountPoints()` 已在读取侧过滤掉历史遗留的错误根挂载点。
  /// 早期版本在此处一律排除根目录，导致根目录下的密文拿不到挂载点 ——
  /// 显示密文名、点进文件夹空白、音频视频图片全部打不开。
  CryptMountPoint? _findCryptMountForPath(String path) {
    CryptMountPoint? best;
    for (final mount in _cryptMountPoints) {
      if (mount.containsPath(path)) {
        if (best == null ||
            mount.physicalPath.length > best.physicalPath.length) {
          best = mount;
        }
      }
    }
    return best;
  }

  /// 查找用于「浏览页路由 + 🔐图徽」的加密挂载点（最长匹配）。
  ///
  /// 与 [_findCryptMountForPath] 不同：额外排除沙盒模式挂载点
  /// （沙盒保险箱目录由保险箱页自身处理，不应在浏览页被当成 CryptVFS
  /// 目录解密；此约定与 vault_crypt_service 的 `!mount.isSandboxMode` 一致）。
  CryptMountPoint? _findCryptMountForBrowse(String path) {
    CryptMountPoint? best;
    for (final mount in _cryptMountPoints) {
      if (mount.isSandboxMode) continue;
      if (mount.containsPath(path)) {
        if (best == null ||
            mount.physicalPath.length > best.physicalPath.length) {
          best = mount;
        }
      }
    }
    return best;
  }

  /// 沿 [path] 的祖先逐级向上，找第一个「目录内确实存在密文」的挂载点。
  ///
  /// 必要性：加密目录在磁盘上的名字是密文，浏览页用的是**虚拟（解密后）路径**。
  /// 例如根目录挂载时，`/storage/emulated/0/MyFolder` 在磁盘上并不存在
  /// （真实名字是 `<密文>`），直接对该路径探测必然失败 → 找不到挂载点 →
  /// 进入文件夹后一片空白、其中的文件也打不开。逐级上溯到存在的祖先目录
  /// 再探测，才能拿到正确的挂载点，进而由 `virtualToPhysical` 还原真实路径。
  Future<CryptMountPoint?> _ancestorCryptMountFor(String path) async {
    var dir = p.dirname(path);
    for (var i = 0; i < 12; i++) {
      if (dir.isEmpty || dir == '/' || dir == '.') return null;
      if (await Directory(dir).exists()) {
        final mount = await _ephemeralMountForDir(dir);
        if (mount != null) return mount;
      }
      final parent = p.dirname(dir);
      if (parent == dir) return null;
      dir = parent;
    }
    return null;
  }

  /// 为「目录内确实存在密文、但该目录不允许建持久化挂载点」的目录构造临时挂载点。
  ///
  /// 触发场景：原地加密发生在存储根目录（`/storage/emulated/0`）等位置。
  /// 这类路径的持久化挂载点会命中全盘所有路径（见 [_ephemeralCryptMounts] 注释），
  /// 因此被浏览层/解密层明确排除；但排除后其中的密文只能显示成密文名。
  /// 这里用「按需探测 + 内存挂载」兼顾两者：只有目录里**真的**存在 crypt 密文
  /// 时才临时挂载，普通目录（含普通文件）一律探测失败、零挂载。
  Future<CryptMountPoint?> _ephemeralMountForDir(String dirPath) async {
    final cached = _ephemeralCryptMounts[dirPath];
    if (cached != null) return cached;
    try {
      // 按目录解析配置（绑定优先），不要用默认档案去探测别的档案的密文
      final config = await _cryptConfigFor(dirPath);
      if (config == null) return null;
      if (!await CryptOperations.dirContainsCiphertext(
        dirPath,
        config: config,
      )) {
        return null;
      }
      // 「自动关联本地加密文件」：确认目录里确有密文 ⇒ 登记进「原地加密目录
      // 登记表」。此后浏览/解密都有确定性依据（清应用数据后也能自动恢复），
      // 且该目录会出现在保险箱「原地加密」列表里。判定用的是**已经列出来的**
      // 目录内容，零额外 IO。
      //
      // 同时在本服务的「自动关联账本」里记一笔：开关关闭时要回收这些登记
      // （否则「关了开关还照样当加密目录」）。加密操作本身登记的目录不在这本
      // 账里，不受开关关闭影响。
      if (CryptAutoEncryptService.instance.autoAssociateLocal) {
        await CryptMountService.addEncryptedDir(dirPath);
        await CryptMountService.addAutoAssocLocalDir(dirPath);
      }
      return await _buildMountForDir(dirPath, config);
    } catch (_) {
      return null;
    }
  }

  /// 按普通（非加密）目录枚举，返回已做「隐藏/类型过滤 + 排序」的条目列表。
  ///
  /// 用于两处：① 非加密目录的正常枚举；② 加密目录枚举失败时的兜底
  /// （最差显示密文名，也绝不返回空列表——空列表会让用户以为文件丢失）。
  Future<List<FileItemModel>> _listPlainDirectory(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) return [];

    final entities = await dir.list().toList();
    // 分批 stat（每批 200，批间让出事件循环）：与 MediaProvider._preloadStats
    // 同款修复——此前 Future.wait 对数千文件一次性并发 stat，IO 回调瞬间
    // 淹没事件循环，大目录进入时 UI 直接卡住。
    final items = <FileItemModel>[];
    const batch = 200;
    for (var i = 0; i < entities.length; i += batch) {
      final chunk = entities.skip(i).take(batch);
      items.addAll(
        await Future.wait(chunk.map((e) => FileItemModel.fromEntityAsync(e))),
      );
      if (i + batch < entities.length) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    final folders = <FileItemModel>[];
    final files = <FileItemModel>[];
    for (final item in items) {
      if (!_showHiddenFiles && item.isHidden) continue;
      if (item.isDirectory) {
        folders.add(item);
      } else {
        files.add(item);
      }
    }

    final filteredFiles = _filterType == FileFilterType.all
        ? files
        : files.where((e) => _matchesFilter(e.path)).toList();
    final filteredFolders =
        (_filterType != FileFilterType.all && _hideFoldersInFilter)
        ? <FileItemModel>[]
        : folders;

    _sortList(filteredFolders, path);
    _sortList(filteredFiles, path);
    _maybeWarmFolderSizesForSort(filteredFolders, path);

    return [...filteredFolders, ...filteredFiles];
  }

  /// 用 root / Shizuku shell 直接列**文件系统根目录 `/`**，返回已做
  /// 「隐藏/类型过滤 + 排序」的条目；root 与 Shizuku 都不可用时返回 null。
  ///
  /// 只在 [loadDirectory] 的「Dart IO 列不出 `/`」兜底分支里调用。与 Android/data
  /// 走 shell 同理：app 进程身份读不到的系统目录，交给 shell 身份去读。
  /// 注意 [RootShizukuService.listFiles] 对根目录传的是空前缀，命令侧由
  /// `shellListDirArg` 还原成 `/`（否则 `find ""` 报错 → 列表恒为空）。
  Future<List<FileItemModel>?> _listSystemRootViaShell() async {
    try {
      final status = await RootShizukuService.checkStatus();
      final shizukuOk =
          status.isShizukuAvailable && status.shizukuPermissionGranted;
      if (!shizukuOk && !status.isRootAvailable) return null;
      // 与受限目录分支一致的优先级：Shizuku 已授权优先，其次 root。
      final useRoot = !shizukuOk;
      activeTab.isRootAvailable = status.isRootAvailable;

      final items = await RootShizukuService.listFiles(
        '/',
        useRoot: useRoot,
        showHiddenFiles: _showHiddenFiles,
      );
      if (items.isEmpty) return null;

      final folders = items.where((e) => e.isDirectory).toList();
      final files = items.where((e) => !e.isDirectory).toList();
      final filteredFiles = _filterType == FileFilterType.all
          ? files
          : files.where((e) => _matchesFilter(e.path)).toList();
      final filteredFolders =
          (_filterType != FileFilterType.all && _hideFoldersInFilter)
          ? <FileItemModel>[]
          : folders;
      _sortList(filteredFolders, '/');
      _sortList(filteredFiles, '/');
      return [...filteredFolders, ...filteredFiles];
    } catch (e) {
      debugPrint('[ZenFile] system root shell listing failed: $e');
      return null;
    }
  }

  /// 「密文物理路径」→ 面包屑等 UI 的**显示**路径（逐段解密，失败段原样保留）。
  ///
  /// 冲突场景（密文目录与相机重建的同名明文目录并存）下，plainNameClash 条目
  /// 直达物理路径（如 `/DCIM/jX0p4…`），面包屑若按原样分段会显示一串密文。
  /// 这里按挂载点把挂载根之后的段逐段 `decryptDirName` 回明文名（能往返校验
  /// 通过才解密，普通明文段原样保留），结构（段数）不变。
  ///
  /// ⚠️ **只用于显示**：导航/操作必须继续用物理路径 —— 虚拟路径会被
  /// `resolvePhysicalPath` 的「明文已存在」短路解析到明文目录上。
  String cryptDisplayPath(String path) {
    if (path.isEmpty || !path.startsWith('/') || !_cryptMountsLoaded) {
      return path;
    }
    for (final mount in _cryptMountPoints) {
      if (mount.isSandboxMode || mount.isRemote) continue;
      if (!mount.containsPath(path)) continue;
      final base = p.normalize(mount.physicalPath);
      final rel = p.normalize(path) == base
          ? ''
          : p.normalize(path).substring(base.length);
      final segs = rel.split('/').where((s) => s.isNotEmpty).toList();
      final displaySegs = <String>[];
      for (final seg in segs) {
        var name = seg;
        try {
          if (CryptOperations.isCipherDirName(seg, mount)) {
            name = mount.crypt.decryptDirName(seg);
          }
        } catch (_) {}
        displaySegs.add(name);
      }
      return base == '/'
          ? '/${displaySegs.join('/')}'
          : '$base/${displaySegs.join('/')}';
    }
    return path;
  }

  /// 将 CryptFileEntry 转换为 FileItemModel
  FileItemModel _cryptEntryToFileItem(CryptFileEntry entry) {
    final entity = entry.isDirectory
        ? Directory(entry.physicalPath)
        : File(entry.physicalPath);
    return FileItemModel(
      entity: entity,
      name: entry.name,
      // ⚠️ 明文同名冲突（如相机在密文目录旁重建同名明文目录）时，虚拟路径
      // 与明文条目的真实路径重合，且 resolvePhysicalPath 的「明文已存在」
      // 短路会让两个条目都打开明文目录（用户看到「点哪个都是新照片、已加密
      // 内容消失」）。此时直达 physicalPath：物理路径必在挂载点内，浏览层
      // 会按密文目录枚举，已加密内容不再被同名明文目录"遮住"。
      path: entry.plainNameClash ? entry.physicalPath : entry.virtualPath,
      isDirectory: entry.isDirectory,
      size: entry.size,
      modified: entry.modified,
      isEncrypted: entry.isEncrypted,
    );
  }

  /// 把远程加密目录枚举条目（[CryptFileEntry]）映射为浏览页可用的 [FileItemModel]。
  ///
  /// [path] 用解密后的虚拟路径（`cryptremote://{connId}|{serverEncryptedPath}`），
  /// [remoteSource] 存**后端密文全路径**（供写操作直接 rename/delete），[isEncrypted]
  /// 标记为真以复用浏览页的🔐角标与加解密上下文菜单路由。
  FileItemModel _cryptRemoteEntryToFileItem(
    CryptFileEntry entry,
    CryptMountPoint mount,
  ) {
    final serverPath = mount.virtualToRemoteServerPath(entry.physicalPath);
    final remote = RemoteFileItem(
      name: p.basename(serverPath),
      path: serverPath,
      isDirectory: entry.isDirectory,
      size: entry.size,
      modified: entry.modified,
    );
    final stub = entry.isDirectory
        ? Directory(entry.physicalPath)
        : File(entry.physicalPath);
    return FileItemModel(
      entity: stub,
      name: entry.name,
      path: entry.physicalPath,
      isDirectory: entry.isDirectory,
      size: entry.size,
      modified: entry.modified,
      remoteSource: remote,
      // ⚠️ 不能恒为 true：远程加密目录里可能有**已经不是密文**的条目
      // （原地解密后回写的明文、或用户手工丢进目录的普通文件）。恒为 true 会让
      // 这些条目也显示 🔒 并只提供「解密」——点了必然解密失败，也没法再加密。
      // 以枚举时的解密结果为准（[RemoteCryptDirectoryLister] 已按名字做过往返校验）。
      isEncrypted: entry.isEncrypted,
    );
  }

  /// 加密文件临时解密目录
  static const String _cryptTempDirName = 'crypt_temp';

  /// 判断文件是否为视频或音频
  bool _isVideoOrAudio(String path) {
    final lower = path.toLowerCase();
    const videoExts = [
      '.mp4',
      '.mkv',
      '.avi',
      '.mov',
      '.flv',
      '.wmv',
      '.webm',
      '.m4v',
      '.ts',
      '.mpg',
      '.mpeg',
    ];
    const audioExts = [
      '.mp3',
      '.aac',
      '.wav',
      '.flac',
      '.ogg',
      '.m4a',
      '.wma',
      '.opus',
      '.ape',
      '.aiff',
    ];
    for (final ext in videoExts) {
      if (lower.endsWith(ext)) return true;
    }
    for (final ext in audioExts) {
      if (lower.endsWith(ext)) return true;
    }
    return false;
  }

  /// 把 [paths] 中等于 [currentPath] 的那一项替换成 [currentDisplayPath]。
  ///
  /// 兄弟列表里存的是**原始路径**，而查看器拿到的 imagePath 已是被解密链路改写
  /// 过的流地址 ⇒ 不替换就会 `indexOf` 失配、当前页错定到第 0 张。
  static List<String> _withCurrentReplaced(
    List<String> paths,
    String currentPath,
    String currentDisplayPath,
  ) {
    final out = List<String>.of(paths);
    final i = out.indexOf(currentPath);
    if (i != -1) out[i] = currentDisplayPath;
    return out;
  }

  /// 判断文件是否为图片（用于「加密图片走流式解密 URL」分支）
  bool _isImage(String path) {
    final lower = path.toLowerCase();
    const imageExts = [
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.bmp',
      '.webp',
      '.heic',
      '.heif',
      '.avif',
      '.jxl',
      '.svg',
      '.tiff',
      '.tif',
    ];
    for (final ext in imageExts) {
      if (lower.endsWith(ext)) return true;
    }
    return false;
  }

  /// 收集「当前标签页目录」里的图片绝对路径，作为 ImageViewerScreen 的兄弟列表，
  /// 让查看器一进来就拿到完整列表（可左右滑动），不必自己扫目录。
  ///
  /// 与视频分支的 `folderVideoItems` 同源（都用 `activeTab.currentFiles`）。
  /// 返回 null 表示**无法可靠构造**，由查看器回退到自己的目录扫描：
  /// - 远程标签页（`f.path` 是远程相对路径，与本地 `currentPath` 对不上）
  /// - 列表里没有当前文件（从「最近 / 收藏 / 搜索结果」等非目录入口打开）
  /// - 存在加密条目但流服务器尚未就绪（getStreamUrl 会退化成密文路径）
  ///
  /// [currentPath] 必须是**未被解密改写的原始路径**，用于在列表里定位当前项；
  /// [currentDisplayPath] 是最终交给查看器的可渲染地址，定位成功后会替换进去。
  CryptImageSiblings? _siblingImagePathsInCurrentTab(
    String currentPath, {
    String? currentDisplayPath,
  }) {
    if (activeTab.isRemote) return null;
    final paths = <String>[];
    final names = <String>[];
    var found = false;
    for (final f in activeTab.currentFiles) {
      if (f.isDirectory) continue;
      // 类型判断用 displayPath（cryptremote 条目的 path 是密文名，扩展名不可用）。
      if (!_isImage(f.displayPath)) continue;
      // ⚠️ 加密条目（含 `cryptremote://` 虚拟路径）**必须留下**并转成流式
      // 解密 URL：旧的「含 :// 一律跳过」会把加密图片整个滤掉 ⇒ 退化成
      //「1 of 1」、不能左右滑；而不转 URL 又会让查看器拿着密文路径解码失败。
      final isCrypt = f.isEncrypted || f.path.startsWith('cryptremote://');
      // 其余虚拟路径（remote:// / content:// …）要先下载才能渲染 ⇒ 跳过。
      if (!isCrypt && f.path.contains('://')) continue;
      if (isCrypt) {
        // ⚠️ 只在流服务器就绪时才收：端口为空时 getStreamUrl 会原样返回密文
        //    路径，列表里混进无法渲染的项反而更糟 —— 宁可不收，退回单张。
        if (!CryptStreamServer.instance.isRunning) continue;
        paths.add(CryptStreamServer.instance.getStreamUrl(f.path));
      } else {
        paths.add(f.path);
      }
      names.add(f.name);
      if (f.path == currentPath) found = true;
    }
    if (!found) return null;
    // 当前项换成已知的**可渲染地址**，否则查看器 `indexOf(imagePath)` 失配、
    // 当前页错定到第 0 张（原因见 [_withCurrentReplaced]）。
    return CryptImageSiblings(
      currentDisplayPath == null
          ? paths
          : _withCurrentReplaced(paths, currentPath, currentDisplayPath),
      names,
    );
  }

  /// 获取加密文件临时解密目录路径
  ///
  /// 测试注入点 [cryptTempRootOverride] 非 null 时改用它下面的同名子目录，
  /// 让回归测试不必依赖 `path_provider` 的平台通道。
  Future<String> _getCryptTempDir() async {
    final override = cryptTempRootOverride;
    final String basePath;
    if (override != null) {
      basePath = override;
    } else {
      basePath = (await getTemporaryDirectory()).path;
    }
    final cryptTempDir = Directory(p.join(basePath, _cryptTempDirName));
    if (!await cryptTempDir.exists()) {
      await cryptTempDir.create(recursive: true);
    }
    return cryptTempDir.path;
  }

  /// 已登记的「延迟清理」临时解密文件。
  ///
  /// 临时解密出的明文副本**不能立即删除**：`打开` 只是把文件交给系统安装器 /
  /// 外部应用，对方何时读完不可知，立即删会出现「安装包解析失败 / 外部应用空白」。
  /// 但也**不能留着**：明文副本长期躺在缓存里等于加密白做了。
  /// 折中是「打开后延迟 [Duration] 删除」+ 应用启动时整目录清扫双保险。
  final Map<String, Timer> _cryptTempCleanupTimers = {};

  /// 登记一个临时解密文件，稍后自动删除。
  void _scheduleCryptTempCleanup(String tempPath, {Duration? delay}) {
    final effectiveDelay =
        delay ?? cryptTempCleanupDelayOverride ?? const Duration(minutes: 5);
    _cryptTempCleanupTimers.remove(tempPath)?.cancel();
    _cryptTempCleanupTimers[tempPath] = Timer(effectiveDelay, () async {
      _cryptTempCleanupTimers.remove(tempPath);
      try {
        final f = File(tempPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    });
  }

  /// 把**完整解密** [physicalPath]（磁盘上的密文实体）写到 `crypt_temp/` 下，
  /// 返回临时文件路径（文件名用解密后的真实名，保证扩展名正确）；失败返回 null。
  ///
  /// 抽出来供两处复用：内置播放器/查看器链路（[_decryptCryptFileIfNeeded]）
  /// 与「交给系统安装器 / 外部应用」链路（[_materializeLocalCryptFile]）。
  ///
  /// [onProgress] 供「打开前的等待」链路显示进度（大文件可达数秒，静默等待会被
  /// 用户当成没点中）；[onError] 供调用方区分「解不开」与「已解开但文件不存在」。
  Future<String?> _decryptToCryptTemp(
    CryptMountPoint mount,
    String physicalPath,
    String realName, {
    void Function(int bytes, int total)? onProgress,
    void Function(Object error)? onError,
  }) async {
    try {
      final physicalFile = File(physicalPath);
      if (!await physicalFile.exists()) {
        debugPrint('[ZenFile] Crypt file not found: $physicalPath');
        // 传明文名而不是密文名：这个字符串会出现在用户可见的失败提示里
        onError?.call(realName);
        return null;
      }

      // 解密到临时目录
      final tempDirPath = await _getCryptTempDir();
      // 使用解密后的真实文件名作为临时文件名（保证扩展名正确，便于播放器识别）
      final tempFilePath = p.join(
        tempDirPath,
        '${DateTime.now().millisecondsSinceEpoch}_$realName',
      );

      final cryptFile = await CryptFile.open(
        physicalPath,
        mount.crypt,
        mode: CryptFileMode.read,
      );
      final tempFile = File(tempFilePath);
      final raf = await tempFile.open(mode: FileMode.write);
      try {
        // 流式分块解密写入临时文件，避免大文件一次性读入内存 OOM
        const chunkSize = 256 * 1024; // 256KB
        var offset = 0;
        final decryptedSize = cryptFile.length;
        onProgress?.call(0, decryptedSize);
        while (offset < decryptedSize) {
          final toRead = (offset + chunkSize > decryptedSize)
              ? decryptedSize - offset
              : chunkSize;
          final data = await cryptFile.read(offset, toRead);
          await raf.writeFrom(data);
          offset += data.length;
          onProgress?.call(offset, decryptedSize);
        }
      } finally {
        await raf.close();
        await cryptFile.close();
      }

      debugPrint('[ZenFile] Decrypted crypt file to temp: $tempFilePath');
      return tempFilePath;
    } catch (e) {
      debugPrint('[ZenFile] Failed to decrypt crypt file: $e');
      onError?.call(e);
      return null;
    }
  }

  /// 清理加密文件临时解密目录（应用启动时调用）
  Future<void> clearCryptTempFiles() async {
    try {
      final tempDirPath = await _getCryptTempDir();
      final tempDir = Directory(tempDirPath);
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list()) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// 如果文件在加密挂载点内，解密到临时目录并返回临时文件路径；否则返回原路径
  ///
  /// 用于在打开加密文件时，先解密到临时文件，再用内置查看器/播放器打开。
  /// 对于视频和音频文件，返回流式播放 URL，实现边解密边播放。
  Future<String> _decryptCryptFileIfNeeded(String path) async {
    // 快捷路径：**磁盘上真实存在**且不带 RCLONE magic 头 → 就是普通文件。
    // 绝大多数打开操作都走这里，避免为每个无关文件去解析挂载点 / 扫描目录
    // （根目录挂载点会覆盖全盘，这条短路同时是性能与正确性的护栏）。
    if (await File(path).exists() && !await _isEncryptedPhysicalFile(path)) {
      return path;
    }

    await _ensureCryptMountsLoaded();
    var mount = _findCryptMountForPath(path);

    // 兜底一：path 是**虚拟（解密后）路径**，磁盘上并不存在，所以不能用 magic 判定。
    // 若它所在目录确实存在密文（典型：原地加密发生在存储根目录，而该目录不允许
    // 建持久化挂载点），就临时挂载该目录；否则这些文件永远打不开/播不了。
    mount ??= await _ephemeralMountForDir(p.dirname(path));
    // 兜底一 b：父目录本身也可能不存在（它自己就是加密目录，磁盘上是密文名），
    // 逐级上溯祖先目录探测。
    mount ??= await _ancestorCryptMountFor(path);

    // 兜底二：文件本身就是密文实体（带 RCLONE magic 头），只是所在目录尚未建立
    // 挂载点（例如刚把 OpenList 加密文件导入到一个全新目录）。
    // 用「加密设置」里配置的主密码构造临时挂载点尝试解密，
    // 避免把密文直接丢给播放器/查看器。
    if (mount == null && await _isEncryptedPhysicalFile(path)) {
      mount = await _buildMasterMountFor(p.dirname(path));
    }
    if (mount == null) return path;

    // 解析真实物理路径。
    // ⚠️ 不能只用 virtualToPhysical：当挂载点的「文件名编码 / 加密后缀」配置
    // 与文件当初被加密时不一致时（OpenList 空后缀 vs 本地 .bin，或反之），
    // 重新加密得到的名字在磁盘上不存在，导致后续打开/播放全部失败。
    // resolvePhysicalPath 内含目录扫描兜底，与 CryptDirectoryLister 互为逆运算。
    final physicalPath = await mount.resolvePhysicalPath(path);

    // ⚠️ 只有真实加密文件（带 RCLONE magic 头）才走解密/流式播放。
    // 已解密的普通文件若仍位于加密挂载点目录内，此前会被误判为加密文件：
    // 图片分支因 CryptFile.open 抛错而回退原路径（所以图片一直正常），
    // 但音视频分支会直接返回流式 URL，服务端再对已解密文件做解密 →
    // 数据错乱/404 → 内置播放器无法播放（第三方直接读文件所以正常）。
    final encryptedPhysical = await _isEncryptedPhysicalFile(physicalPath);
    debugPrint(
      '[ZenFile] crypt open: virtual=$path physical=$physicalPath encrypted=$encryptedPhysical',
    );
    if (!encryptedPhysical) {
      // 未加密：优先返回磁盘上真实存在的那个路径，绝不返回不存在的虚拟路径
      // （否则图片查看器/播放器拿到空路径 → 黑屏/无法播放）。
      if (await File(path).exists()) return path;
      if (await File(physicalPath).exists()) return physicalPath;
      return path;
    }

    // 解出真实文件名。密文名可能完全没有扩展名（如 OpenList 空后缀加密），
    // 后续的类型判断与临时文件名都必须基于真实文件名，否则会误判为「未知格式」。
    String realName;
    try {
      realName = mount.crypt.decryptFileName(p.basename(physicalPath));
    } catch (_) {
      realName = p.basename(path);
    }

    // 对于视频、音频、图片，统一使用流式解密 URL（与音视频同一套已验证可用的管线）。
    // 这样加密图片也走「边解密边吐字节」的 HTTP 流，避免「全量解密到临时文件」
    // 在某些设备/格式下拿到空路径或错误临时文件导致渲染黑屏。
    // ⚠️ 流式服务器未启动时会退化成「原样返回虚拟路径」（磁盘上不存在），
    // 播放器/查看器必然失败，所以这里必须确保 isRunning，否则走完整解密兜底。
    if ((_isVideoOrAudio(realName) || _isImage(realName)) &&
        CryptStreamServer.instance.isRunning) {
      try {
        final streamUrl = CryptStreamServer.instance.getStreamUrl(path);
        debugPrint('[ZenFile] Using stream URL for crypt media: $streamUrl');
        return streamUrl;
      } catch (e) {
        debugPrint(
          '[ZenFile] Failed to get stream URL, falling back to full decrypt: $e',
        );
      }
    }

    final tempFilePath = await _decryptToCryptTemp(
      mount,
      physicalPath,
      realName,
    );
    if (tempFilePath == null) return path;
    // 内置查看器（文本 / 文档 / 压缩包…）会直接读取这个临时文件，所以这里只登记
    // **延迟清理**，绝不立即删除；应用启动时另有整目录清扫兜底。
    _scheduleCryptTempCleanup(tempFilePath);
    return tempFilePath;
  }

  /// 把**本地加密文件**落地成磁盘上真实存在的文件路径，供「交给系统安装器 /
  /// 外部应用 / 内置查看器」的链路使用。
  ///
  /// 与 [_decryptCryptFileIfNeeded] 的分工：
  /// - [_decryptCryptFileIfNeeded] 面向**内置播放器 / 查看器**：音视频与图片返回
  ///   流式解密 URL（边解密边播），其余类型完整解密到临时文件；
  /// - 本方法面向 [openFile] 里那些**按扩展名判定的早退分支**（APK 安装、外部
  ///   打开、内置查看器）。这些分支必须先拿到真实文件：crypt 视图给的
  ///   `path` 是**只存在于视图里的虚拟明文路径**（磁盘上是密文名），直接交给
  ///   安装器/外部应用就是「文件不存在」——典型症状是**原地加密的 apk 点了
  ///   不弹安装器**。
  ///
  /// ⚠️ 音视频 / 图片一律**原样返回**：它们已有专用流式链路，转成实体反而丢掉
  /// 边解边播能力，还白等一次全量解密。
  ///
  /// 三个可选回调（都只为「让等待可见」，不改变任何行为）：
  /// - [onSlowPath]：确认**不是**磁盘上已有的普通文件（即可能要挂载点解析 / scrypt /
  ///   全量解密）时立即回调一次 —— 调用方据此**延迟**弹出进度提示；
  /// - [onProgress]：解密到临时文件的字节进度；
  /// - [onDecryptFailed]：确实需要解密、但解密失败（密码/盐不符、密文缺失、IO 错误）。
  Future<String> _materializeLocalCryptFile(
    String path, {
    VoidCallback? onSlowPath,
    void Function(int bytes, int total)? onProgress,
    void Function(Object error)? onDecryptFailed,
  }) async {
    // 快捷路径：磁盘上真实存在且不带 RCLONE magic 头 → 普通文件，零额外开销
    if (await File(path).exists() && !await _isEncryptedPhysicalFile(path)) {
      return path;
    }

    await _ensureCryptMountsLoaded();
    var mount = _findCryptMountForPath(path);
    mount ??= await _ephemeralMountForDir(p.dirname(path));
    mount ??= await _ancestorCryptMountFor(path);
    if (mount == null && await _isEncryptedPhysicalFile(path)) {
      mount = await _buildMasterMountFor(p.dirname(path));
    }
    if (mount == null) return path;

    final physicalPath = await mount.resolvePhysicalPath(path);
    if (!await _isEncryptedPhysicalFile(physicalPath)) {
      // 未加密：优先返回磁盘上真实存在的那个路径，绝不返回不存在的虚拟路径
      if (await File(path).exists()) return path;
      if (await File(physicalPath).exists()) return physicalPath;
      return path;
    }

    String realName;
    try {
      realName = mount.crypt.decryptFileName(p.basename(physicalPath));
    } catch (_) {
      realName = p.basename(path);
    }
    // 音视频 / 图片：交给 [_decryptCryptFileIfNeeded] 的流式链路
    if (_isVideoOrAudio(realName) || _isImage(realName)) return path;

    // 确认要**全量解密**了（大文件可达数秒）—— 从这里开始才谈得上「让用户看到进度」。
    // 刻意放在音视频/图片放行之后：那两类走流式、没有这段等待，不该为它们弹提示。
    onSlowPath?.call();

    final tempFilePath = await _decryptToCryptTemp(
      mount,
      physicalPath,
      realName,
      onProgress: onProgress,
      onError: onDecryptFailed,
    );
    if (tempFilePath == null) return path;
    _scheduleCryptTempCleanup(tempFilePath);
    return tempFilePath;
  }

  /// 打开加密文件的进度提示**延迟出现**阈值：比它更快完成的解密不值得打扰用户。
  static const Duration kCryptOpenFeedbackDelay = Duration(milliseconds: 260);

  /// 进度提示**最短可见时长**：一旦露过脸就至少停留这么久。
  ///
  /// 没有这条会出现「出现 40ms 又消失」的闪烁 —— 那比不提示更像故障。
  static const Duration kCryptOpenFeedbackMinVisible = Duration(
    milliseconds: 450,
  );

  /// [openFile] 专用：把「静默解密等待」变成**用户看得见**的等待。
  ///
  /// 背景：落地阶段此前完全静默（scrypt 派生 + 全量解密，大文件可达数秒）。用户点了
  /// 保险箱里的 apk，屏幕上什么都没发生，以为没点中，就退出页面去做别的事了 ——
  /// 等安装器弹出来时已经找不到人。
  ///
  /// 三条不变式（改这里时不要破坏）：
  /// 1. **延迟出现**（[kCryptOpenFeedbackDelay]）：普通文件 / 小文件瞬间完成，
  ///    不该闪一个遮罩；
  /// 2. **一旦出现就至少停留** [kCryptOpenFeedbackMinVisible]；
  /// 3. **失败返回 `null`**：调用方**必须中止**后续动作 —— 绝不把一个不存在的路径
  ///    丢给安装器 / 外部应用（那会变成「安装包解析失败」，让人误以为是包坏了）。
  ///
  /// 拿不到 localizations（少见的非 UI 调用）时**退化为静默但功能正常**，
  /// 绝不因为「想加个提示」而把打开本身弄挂。
  Future<String?> _materializeLocalCryptFileWithFeedback(
    BuildContext context,
    String path,
  ) async {
    String? resolved;
    try {
      resolved = L10n.of(context).vault_decrypt_open_progress;
    } catch (_) {
      resolved = null;
    }
    if (resolved == null) {
      var failed = false;
      final landed = await _materializeLocalCryptFile(
        path,
        onDecryptFailed: (_) => failed = true,
      );
      return failed ? null : landed;
    }
    // 提升成不可空的 final，供下面闭包安全捕获（闭包内不能再依赖流分析提升）
    final message = resolved;

    NavigatorState? navigator;
    try {
      navigator = Navigator.of(context, rootNavigator: true);
    } catch (_) {
      navigator = null;
    }

    final progress = ValueNotifier<double?>(null);
    var armed = false; // 已确认要全量解密
    var shown = false; // 遮罩真的显示过
    DateTime? shownAt;
    Timer? armTimer;
    Object? failure;
    // 弹出层「彻底退场」的 future：释放 notifier 前要等它，否则退场动画期间
    // 若发生重建就会用到已释放的 notifier（debug 断言 / 白屏）。
    Future<void>? dialogClosed;

    void arm() {
      armed = true;
      if (shown || navigator == null) return;
      armTimer ??= Timer(kCryptOpenFeedbackDelay, () {
        if (shown || navigator == null || !navigator.mounted) return;
        if (!context.mounted) return;
        shown = true;
        shownAt = DateTime.now();
        dialogClosed = showDialog<int>(
          context: context,
          barrierDismissible: false,
          builder: (_) => PopScope(
            canPop: false, // 系统返回键也不能把「正在解密」的遮罩掀掉
            child: ValueListenableBuilder<double?>(
              valueListenable: progress,
              builder: (_, value, _) =>
                  ProgressOverlay(message: message, value: value),
            ),
          ),
        ).then((_) {});
      });
    }

    String? landed;
    try {
      landed = await _materializeLocalCryptFile(
        path,
        onSlowPath: arm,
        onDecryptFailed: (error) => failure = error,
        onProgress: (bytes, total) {
          if (!armed) return;
          progress.value = total > 0 ? (bytes / total).clamp(0.0, 1.0) : null;
        },
      );
    } finally {
      armTimer?.cancel();
      if (shown && navigator != null && navigator.mounted) {
        // 已经露过脸 → 保证一个最短可读时间，避免「出现几十毫秒又消失」
        final elapsed = DateTime.now().difference(shownAt!);
        if (elapsed < kCryptOpenFeedbackMinVisible) {
          await Future<void>.delayed(kCryptOpenFeedbackMinVisible - elapsed);
        }
        shown = false;
        if (navigator.mounted) navigator.pop();
        final closed = dialogClosed;
        if (closed != null) await closed;
      }
      progress.dispose();
    }

    if (failure != null) {
      // 失败提示放在遮罩收起之后：否则会被对话框的 barrier 压住，用户根本看不到
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(context).vault_decrypt_open_failed('$failure'),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }
    return landed;
  }

  /// 测试注入点：把「延迟清理」的等待时长压到毫秒级，便于断言清理真的发生。
  @visibleForTesting
  static Duration? cryptTempCleanupDelayOverride;

  /// 测试注入点：[openFile] 内「本地加密文件落地」这一步的公开入口。
  ///
  /// 该步骤在 [openFile] 里依赖 `BuildContext`（要 push 查看器 / 弹「打开方式」），
  /// 单测无法驱动那些 UI 分支，因此把落地本身单独暴露，用于验证
  /// 「crypt 视图的虚拟明文路径 → 磁盘上真实存在的文件」这条不变式。
  ///
  /// 三个回调与 [_materializeLocalCryptFile] 一一对应，用于钉住「打开前的等待
  /// 必须可观测」：普通文件**不得**触发 [onSlowPath]（否则会平白弹提示），
  /// 加密文件必须触发且进度单调递增到 100%，失败必须回调 [onDecryptFailed]。
  @visibleForTesting
  Future<String> materializeLocalCryptFileForTest(
    String path, {
    VoidCallback? onSlowPath,
    void Function(int bytes, int total)? onProgress,
    void Function(Object error)? onDecryptFailed,
  }) => _materializeLocalCryptFile(
    path,
    onSlowPath: onSlowPath,
    onProgress: onProgress,
    onDecryptFailed: onDecryptFailed,
  );

  /// 判断物理文件是否为真实的 rclone/OpenList 加密文件（文件头带 RCLONE magic）
  Future<bool> _isEncryptedPhysicalFile(String physicalPath) =>
      CryptOperations.isEncryptedFile(physicalPath);

  /// 用「加密设置」里配置的主密码，为 [dir] 构造一个临时（不持久化）挂载点。
  ///
  /// 仅用于「目录内确实存在加密内容、但目录不该建持久化挂载点」的场景：
  /// 例如文件被原地加密在存储根目录，或把 OpenList 加密文件导入到一个全新目录。
  /// 结果按目录缓存（[_ephemeralCryptMounts]），避免每次打开都重跑 scrypt。
  Future<CryptMountPoint?> _buildMasterMountFor(String dir) async {
    try {
      final config = await _cryptConfigFor(dir);
      if (config == null) return null;
      return await _buildMountForDir(dir, config);
    } catch (_) {
      return null;
    }
  }

  /// 用给定配置为 [dir] 构造（或复用缓存的）挂载点，并注册到流式解密服务器。
  Future<CryptMountPoint?> _buildMountForDir(
    String dir,
    RcloneCryptConfig config,
  ) async {
    final cached = _ephemeralCryptMounts[dir];
    if (cached != null) return cached;
    try {
      final mount = CryptMountPoint(
        physicalPath: dir,
        config: config,
        name: p.basename(dir),
      );
      // 同步注册到流式解密服务器，否则音视频拿到 stream URL 后服务端找不到
      // 挂载点会直接 404。
      try {
        await CryptStreamServer.instance.ensureInitialized();
        CryptStreamServer.instance.registerMount(mount);
      } catch (_) {}
      // 缓存复用：CryptMountPoint 构造已经跑过一次 scrypt 派生，丢掉就白费了
      _ephemeralCryptMounts[dir] = mount;
      return mount;
    } catch (_) {
      return null;
    }
  }

  /// 解析远程加密文件的播放 URL：`cryptremote://...` → 本地流式解密 URL。
  ///
  /// 若远程挂载点尚未注册（例如刚关联、尚未 refresh），按登记表即时构造并注册。
  Future<String?> _resolveRemoteCryptStreamUrl(String virtualPath) async {
    try {
      await CryptStreamServer.instance.ensureInitialized();
      // 服务器没拿到端口时 getStreamUrl 会原样返回 cryptremote://…，播放器拿到
      // 非 http 地址会静默失败（进得了播放页但完全不下载）。这里显式判空并报错。
      if (CryptStreamServer.instance.port == null) {
        debugPrint('[ZenFile] 解析远程加密流 URL 失败：流式服务器未启动');
        return null;
      }
      var mount = CryptStreamServer.instance.findRemoteMount(virtualPath);
      if (mount == null) {
        mount = await _buildRemoteMountForPath(virtualPath);
        if (mount == null) return null;
        CryptStreamServer.instance.registerRemoteMount(mount);
      }
      final url = CryptStreamServer.instance.getStreamUrl(virtualPath);
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        debugPrint('[ZenFile] 解析远程加密流 URL 失败：URL 非法 $url');
        return null;
      }
      return url;
    } catch (e) {
      debugPrint('[ZenFile] 解析远程加密流 URL 失败: $e');
      return null;
    }
  }

  /// 判断后端真实路径 [serverPath] 是否落在某个「已关联的远程加密目录」内
  ///（相等或为其子目录）。
  ///
  /// 用于远程浏览页自动把密文目录切换成客户端解密视图。
  ///
  /// [includeAuto] 是否把「自动关联」产生的记录算进来：
  /// - 浏览页改写视图时按「自动关联远程加密文件」开关传 —— 开关关闭时这些
  ///   登记已被回收（见 [CryptAutoEncryptService.setAutoAssociateRemote]），
  ///   即使有残留也不该再当加密目录显示；
  /// - 手动关联是用户的显式动作，与开关无关，始终算数。
  Future<bool> _isUnderRemoteCryptDir(
    String connId,
    String serverPath, {
    bool includeAuto = true,
  }) async {
    final record = await _remoteCryptRecordFor(connId, serverPath);
    if (record == null) return false;
    return includeAuto || !record.isAuto;
  }

  /// 返回 [serverPath] 所属的「关联远程加密目录」记录（自身即根，或在其子目录
  /// 内）；未命中返回 null。
  Future<RemoteCryptDirRecord?> _remoteCryptRecordFor(
    String connId,
    String serverPath,
  ) async {
    if (connId.isEmpty || serverPath.isEmpty) return null;
    if (serverPath.startsWith('remote://') ||
        serverPath.startsWith('cryptremote://')) {
      return null;
    }
    try {
      final records = await CryptMountService.loadRemoteEncryptedDirs();
      final normalized = CryptMountService.normalizePosix(serverPath);
      for (final r in records) {
        if (r.connId != connId) continue;
        if (normalized == r.serverPath ||
            normalized.startsWith('${r.serverPath}/')) {
          return r;
        }
      }
    } catch (_) {}
    return null;
  }

  /// 按虚拟路径（`cryptremote://{connId}|{serverEncryptedPath}`）解析/构造
  /// 远程加密挂载点。密码按登记表记录的档案 id 取回，缺省用当前默认主密码。
  Future<CryptMountPoint?> _buildRemoteMountForPath(String virtualPath) async {
    try {
      if (!virtualPath.startsWith('cryptremote://')) return null;
      final rest = virtualPath.substring('cryptremote://'.length);
      final barIdx = rest.indexOf('|');
      if (barIdx < 0) return null;
      final connId = rest.substring(0, barIdx);
      final serverPath = rest.substring(barIdx + 1);
      if (connId.isEmpty || serverPath.isEmpty) return null;

      final records = await CryptMountService.loadRemoteEncryptedDirs();
      final normalized = CryptMountService.normalizePosix(serverPath);
      RemoteCryptDirRecord? match;
      for (final r in records) {
        if (r.connId == connId &&
            (normalized == r.serverPath ||
                normalized.startsWith('${r.serverPath}/'))) {
          match = r;
          break;
        }
      }

      RcloneCryptConfig? config;
      final profileId = match?.profileId;
      if (profileId != null && profileId.isNotEmpty) {
        final profile = await CryptProfileService.instance.byId(profileId);
        config = profile?.toConfig();
      }
      config ??= await VaultCryptService.instance.getMasterConfig();
      if (config == null) return null;

      return CryptMountPoint.remote(
        connId: connId,
        basePath: match?.serverPath ?? serverPath,
        config: config,
        profileId: match?.profileId,
        name: match?.name,
      );
    } catch (e) {
      debugPrint('[ZenFile] 构造远程加密挂载点失败: $e');
      return null;
    }
  }

  /// 打开远程加密文件：按解密后的真实文件名判断类型，路由到内置查看器/播放器。
  Future<void> _openRemoteCryptFile(
    BuildContext context,
    String virtualPath, {
    List<String>? siblingPaths,
    List<String>? siblingNames,
  }) async {
    final streamUrl = await _resolveRemoteCryptStreamUrl(virtualPath);
    if (streamUrl == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_remote_crypt_open_failed),
          ),
        );
      }
      return;
    }
    final realName = _remoteCryptRealName(virtualPath);
    final mime = lookupMimeType(realName) ?? '';
    if (!context.mounted) return;

    if (mime.startsWith('image/')) {
      // 兄弟列表：优先用调用方传进来的（加密目录浏览器知道自己的条目）；
      // 没传就回到「当前标签页目录」兜底 —— 浏览页直接打开远程加密文件时走这里。
      final siblings = (siblingPaths != null && siblingPaths.isNotEmpty)
          ? CryptImageSiblings(
              _withCurrentReplaced(siblingPaths, virtualPath, streamUrl),
              siblingNames ?? const [],
            )
          : _siblingImagePathsInCurrentTab(
              virtualPath,
              currentDisplayPath: streamUrl,
            );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImageViewerScreen(
            imagePath: streamUrl,
            streamUrl: streamUrl,
            siblingPaths: siblings?.paths,
            siblingNames: siblings?.names,
          ),
        ),
      );
      return;
    }
    if (mime.startsWith('video/')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              VideoPlayerScreen(videoPath: streamUrl, isRemote: true),
        ),
      );
      return;
    }
    if (mime.startsWith('audio/')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AudioPlayerScreen(
            audioPath: streamUrl,
            title: p.basenameWithoutExtension(realName),
            isRemote: true,
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(L10n.of(context).vault_remote_crypt_unsupported)),
    );
  }

  /// 解密远程加密文件的真实文件名（用于判断类型）
  String _remoteCryptRealName(String virtualPath) {
    final sep = virtualPath.indexOf('|');
    final serverPath = sep < 0 ? virtualPath : virtualPath.substring(sep + 1);
    final base = p.basename(serverPath);
    try {
      final mount = CryptStreamServer.instance.findRemoteMount(virtualPath);
      if (mount != null) {
        return mount.crypt.decryptFileName(base);
      }
    } catch (_) {}
    return base;
  }

  /// `cryptremote://{connId}|{serverPath}` 的条目**是否真的是密文**。
  ///
  /// 判定用「名字能否按挂载点配置往返解密」（与枚举层
  /// [RemoteCryptDirectoryLister] 同一套信号，零网络开销）：能往返 ⇒ 密文；
  /// 不能 ⇒ 它是加密目录里的一份**普通文件**（原地解密回写的明文、或用户手工
  /// 放进来的文件），应当按普通远程文件打开，而不是硬走密文流式解密。
  ///
  /// 挂载点尚未注册时保守返回 true：沿用原有密文链路，失败也有明确报错。
  bool _remoteCryptPathIsCiphertext(String virtualPath) {
    try {
      final mount = CryptStreamServer.instance.findRemoteMount(virtualPath);
      if (mount == null) return true;
      final serverPath = mount.virtualToRemoteServerPath(virtualPath);
      final base = p.posix.basename(serverPath);
      if (base.isEmpty) return true;
      return CryptOperations.isCipherFileName(base, mount) ||
          CryptOperations.isCipherDirName(base, mount);
    } catch (_) {
      return true;
    }
  }

  /// `cryptremote://{connId}|{serverPath}` → `remote://{connId}|{serverPath}`。
  static String _asPlainRemotePath(String virtualPath) =>
      'remote://${virtualPath.substring('cryptremote://'.length)}';

  /// 测试注入点：加解密临时目录根。非 null 时用它（用例给系统临时目录），
  /// 真机默认走存储根下的 `ZenFile/.crypt_tmp/<毫秒>`。
  static String? cryptTempRootOverride;

  /// 远程加密临时目录（加密上传时本地落盘密文用）
  Future<Directory> _cryptTmpDir() async {
    final dir = Directory(
      cryptTempRootOverride ??
          '/storage/emulated/0/ZenFile/.crypt_tmp/${DateTime.now().millisecondsSinceEpoch}',
    );
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// 远程解密的默认本地落盘目录。
  /// - [replaceRemote]=false（纯下载留存本地）：落在共享根 `RemoteDecrypted`，保持旧行为、文件保留。
  /// - [replaceRemote]=true（解密 + 回写替换服务端原密文）：本地明文只是**中转**，
  ///   用 per-op 子目录，便于整目录清理（见 `decryptRemoteInPlace` 的 finally）。
  /// 测试注入点 [cryptTempRootOverride] 会把根重定向到临时目录。
  String _remoteDecryptDefaultTarget(bool replaceRemote) {
    final base = cryptTempRootOverride != null
        ? p.join(cryptTempRootOverride!, 'RemoteDecrypted')
        : '/storage/emulated/0/ZenFile/RemoteDecrypted';
    if (!replaceRemote) return base;
    return p.join(base, '${DateTime.now().millisecondsSinceEpoch}');
  }

  /// 当前远程加密标签页对应的挂载点（按需构造）。
  Future<CryptMountPoint?> _activeCryptRemoteMount() async {
    if (!activeTab.isCryptRemote) return null;
    return CryptStreamServer.instance.findRemoteMount(activeTab.currentPath) ??
        await _buildRemoteMountForPath(activeTab.currentPath);
  }

  /// 加密上传：把本地明文文件/目录加密后上传到当前远程加密目录（cryptremote://）。
  ///
  /// 文件名按密码加密为密文，内容经 rclone crypt 加密后流式上传，服务端只存密文。
  Future<void> encryptUploadToRemoteCrypt(
    List<String> localPaths, {
    BuildContext? context,
    void Function(String name, double progress)? onProgress,
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    if (!activeTab.isCryptRemote || activeTab.remoteClient == null) return;
    final mount = await _activeCryptRemoteMount();
    if (mount == null) return;
    final client = activeTab.remoteClient!;
    final serverParent = mount.virtualToRemoteServerPath(activeTab.currentPath);
    final tmp = await _cryptTmpDir();
    try {
      // 条目级进度折算成整体进度：第 i 条占 [i/n, (i+1)/n]（与本地批量加解密一致）
      final n = localPaths.length;
      for (var i = 0; i < n; i++) {
        await _encryptUploadEntry(
          localPaths[i],
          client,
          mount,
          serverParent,
          tmp.path,
          onProgress == null
              ? null
              : (name, prog) => onProgress(name, (i + prog) / n),
          onFileProgress: onFileProgress,
        );
      }
      await loadDirectory(
        activeTab.currentPath,
        showLoading: false,
        clearCache: true,
      );
    } finally {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// 加密上传到**指定**远程目录（不依赖当前浏览标签页）：先选远程目录，再把本地
  /// 明文加密后上传。供保险箱「+ → 远程 → 加密上传到远程」使用。
  Future<void> encryptUploadToRemoteDir(
    List<String> localPaths,
    String connId,
    String serverPath, {
    String? profileId,
    BuildContext? context,
    void Function(String name, double progress)? onProgress,
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    RcloneCryptConfig? config = profileId != null
        ? (await CryptProfileService.instance.byId(profileId))?.toConfig()
        : null;
    config ??= await VaultCryptService.instance.getMasterConfig();
    if (config == null) return;
    NetworkConnectionModel? conn;
    for (final c in NetworkConnectionsService.getConnections()) {
      if (c.id == connId) {
        conn = c;
        break;
      }
    }
    if (conn == null) return;
    final mount = CryptMountPoint.remote(
      connId: connId,
      basePath: serverPath,
      config: config,
      profileId: profileId,
    );
    final client = NetworkConnectionsService.buildRemoteClient(conn);
    await client.connect();
    try {
      final tmp = await _cryptTmpDir();
      try {
        final serverParent = mount.virtualToRemoteServerPath(
          'cryptremote://$connId|$serverPath',
        );
        final n = localPaths.length;
        for (var i = 0; i < n; i++) {
          await _encryptUploadEntry(
            localPaths[i],
            client,
            mount,
            serverParent,
            tmp.path,
            onProgress == null
                ? null
                : (name, prog) => onProgress(name, (i + prog) / n),
            onFileProgress: onFileProgress,
          );
        }
      } finally {
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      }
    } finally {
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  /// 远程目录路径拼接（POSIX 风格，容忍父路径尾部多余的 `/`）。
  static String _joinRemotePath(String parent, String name) =>
      parent.endsWith('/') ? '$parent$name' : '$parent/$name';

  /// 本地条目写进远程加密目录时，「服务端名」用哪个真实名。
  ///
  /// 磁盘名本身已是本挂载点配置下的**密文名**时（从原地加密目录 / 之前下载的
  /// 密文里复制出来），先解密回真实名 —— 之后统一 `encryptXxxName(真实名)`，
  /// 结果与原密文名**逐字节相同**（[CryptOperations.isCipherFileName] 已做往返
  /// 校验）。这样重名判定、重命名、目录递归全都发生在**真实名空间**里，
  /// 不会拼出「带 ` (1)` 后缀的密文名」那种再也解不开的名字。
  String _plainNameForCryptUpload(
    String diskName,
    CryptMountPoint mount, {
    required bool isDirectory,
  }) {
    final isCipher = isDirectory
        ? CryptOperations.isCipherDirName(diskName, mount)
        : CryptOperations.isCipherFileName(diskName, mount);
    if (!isCipher) return diskName;
    final plain = _decryptNameSafe(mount, diskName, isDir: isDirectory);
    return (plain.isEmpty || plain == diskName) ? diskName : plain;
  }

  /// 加密上传单个本地条目（目录递归）。
  ///
  /// **已加密直传（不二次加密）**：源文件若本身就是「当前挂载点能直接读取的
  /// 密文」——内容带 rclone magic 头，且磁盘名能按当前配置往返解密——则内容
  /// 按原字节直接上传（连临时密文都不落盘）。典型来源：从本地原地加密目录、
  /// 或从远程密文目录下载下来的密文文件。判定失败（含别的密码产生的密文）
  /// 会退回「加密后上传」，这对任意字节流都是无损的：读出来仍是用户原来那份文件。
  ///
  /// [plainNameOverride] 供重名冲突「保留两者 / 重命名」传入最终真实名。
  /// [onFileProgress] 为当前文件的**字节级**进度（已, 总量）：加密与上传各占一半，
  /// 分母是「加密前明文字节 × 2」，保证单调不回退（供双层圆环进度弹窗的内圈）。
  ///
  /// [encryptPlain] 为 false 时（**粘贴**进远程加密目录），普通明文条目
  /// **原样上传、不自动加密**（2026-10-24 用户要求）：加密目录里完全可以
  /// 密文与普通文件共存，用户把普通文件复制进来时应当保持普通。密文条目的
  /// 直传语义不受影响。显式的「加密上传」菜单走默认值 true，行为不变。
  Future<void> _encryptUploadEntry(
    String localPath,
    RemoteClient client,
    CryptMountPoint mount,
    String serverParent,
    String tempDir,
    void Function(String name, double progress)? onProgress, {
    String? plainNameOverride,
    void Function(int bytes, int total)? onFileProgress,
    bool encryptPlain = true,
  }) async {
    final isDir = await Directory(localPath).exists();
    final base = p.basename(localPath);
    final detectedPlain = _plainNameForCryptUpload(
      base,
      mount,
      isDirectory: isDir,
    );
    final hasOverride =
        plainNameOverride != null && plainNameOverride.trim().isNotEmpty;
    final plainName = hasOverride ? plainNameOverride.trim() : detectedPlain;
    // 本条目按当前挂载点配置是否为密文（名字级往返校验）。
    final entryIsCipher = isDir
        ? CryptOperations.isCipherDirName(base, mount)
        : CryptOperations.isCipherFileName(base, mount);

    if (isDir) {
      // 目录名：密文目录保留密文名（原样搬运 —— round-trip 下 encryptDirName
      // (解密名) 与原密文名逐字节相同）；encryptPlain=false 时的普通目录用
      // 明文名落盘。
      final encName = entryIsCipher || encryptPlain
          ? mount.crypt.encryptDirName(plainName)
          : plainName;
      final serverDir = _joinRemotePath(serverParent, encName);
      await client.createDirectory(serverDir);
      final entries = Directory(localPath).listSync();
      for (final e in entries) {
        await _encryptUploadEntry(
          e.path,
          client,
          mount,
          serverDir,
          tempDir,
          onProgress,
          onFileProgress: onFileProgress,
          encryptPlain: encryptPlain,
        );
      }
      onProgress?.call(plainName, 1.0);
      return;
    }

    final encName = mount.crypt.encryptFileName(plainName);
    final serverDest = _joinRemotePath(serverParent, encName);
    int plainSize = 0;
    try {
      plainSize = await File(localPath).length();
    } catch (_) {}

    // ① 已加密直传：内容已是真密文 → 原文件直接上传，不做任何再加密。
    // ⚠️ 这里**不要求**「名字未被人为改名」：rclone crypt 里重命名就是「换个
    // 真实名再加密」，密文内容原样保留才对。旧写法带 nameMatchesDisk 守卫，
    // 「改名 + 密文源」组合会把密文内容二次加密，用户拿到的是损坏文件。
    if (entryIsCipher && await _isEncryptedPhysicalFile(localPath)) {
      debugPrint('[ZenFile] 密文直传（不二次加密）：$base → $serverDest');
      await client.uploadFile(localPath, serverDest, (prog) {
        onProgress?.call(plainName, prog);
        if (plainSize > 0) {
          onFileProgress?.call((prog * plainSize).round(), plainSize * 2);
        }
      });
      if (plainSize > 0) onFileProgress?.call(plainSize * 2, plainSize * 2);
      return;
    }

    // ②-a 粘贴路径的普通明文：**原样上传**（明文名 + 明文字节），不加密。
    if (!encryptPlain) {
      final plainDest = _joinRemotePath(serverParent, plainName);
      debugPrint('[ZenFile] 明文直传（不自动加密）：$base → $plainDest');
      await client.uploadFile(localPath, plainDest, (prog) {
        onProgress?.call(plainName, prog);
        if (plainSize > 0) {
          onFileProgress?.call((prog * plainSize).round(), plainSize);
        }
      });
      if (plainSize > 0) onFileProgress?.call(plainSize, plainSize);
      return;
    }

    // ②-b 普通明文（显式加密上传）：加密到临时文件后上传（本地不留残）。
    // 加密走 CryptOperations.encryptFileTo（流式，不把整文件读进内存），
    // 大文件下比原先的 readAsBytes + CryptFile.write 安全得多。
    final tmp = File('$tempDir/$encName');
    final denom = plainSize > 0 ? plainSize * 2 : 0;
    await CryptOperations(mount).encryptFileTo(
      localPath,
      tmp.path,
      onFileProgress: denom > 0
          ? (bytes, _) => onFileProgress?.call(bytes, denom)
          : null,
    );
    if (denom > 0) onFileProgress?.call(plainSize, denom);
    await client.uploadFile(tmp.path, serverDest, (prog) {
      onProgress?.call(plainName, prog);
      if (denom > 0) {
        onFileProgress?.call(plainSize + (prog * plainSize).round(), denom);
      }
    });
    if (denom > 0) onFileProgress?.call(denom, denom);
    try {
      await tmp.delete();
    } catch (_) {}
  }

  /// 解密下载：把远程加密目录下的密文条目解密后**只**保存到本地（不回写远程）。
  ///
  /// 保留给「只想取一份明文副本、不动服务端」的场景；浏览页菜单里的「解密」
  /// 走 [decryptRemoteInPlace]（本地留副本 + 服务端原地换明文）。
  Future<void> decryptDownloadFromRemoteCrypt(
    List<String> virtualPaths, {
    BuildContext? context,
    String? destDir,
    void Function(String name, double progress)? onProgress,
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    await decryptRemoteInPlace(
      virtualPaths,
      context: context,
      destDir: destDir,
      replaceRemote: false,
      onProgress: onProgress,
      onFileProgress: onFileProgress,
    );
  }

  Future<void> _decryptDownloadEntry(
    String virtualPath,
    RemoteClient client,
    CryptMountPoint mount,
    String localParent,
    String localDest,
    void Function(String name, double progress)? onProgress, {

    /// 当前文件的**明文**字节进度（已解密字节, 该文件解密后总字节）。
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    final serverPath = mount.virtualToRemoteServerPath(virtualPath);
    final plainName = _decryptNameSafe(mount, serverPath, isDir: false);
    final isDir = await _remoteCryptIsDir(mount, virtualPath);
    if (isDir) {
      await Directory(localDest).create(recursive: true);
      final lister = RemoteCryptDirectoryLister(mount, client);
      final entries = await lister.listDirectory(
        virtualPath,
        showHidden: true,
        onlyEncrypted: false,
      );
      for (final e in entries) {
        final childLocal = p.join(localDest, e.name);
        await _decryptDownloadEntry(
          e.physicalPath,
          client,
          mount,
          localDest,
          childLocal,
          onProgress,
          onFileProgress: onFileProgress,
        );
      }
      return;
    }
    final rc = await RemoteCryptFile.open(serverPath, mount.crypt, client);
    final decryptedSize = rc.length;
    final raf = await File(localDest).open(mode: FileMode.write);
    const chunk = 256 * 1024;
    var pos = 0;
    while (pos < decryptedSize) {
      final len = (pos + chunk < decryptedSize) ? chunk : decryptedSize - pos;
      final data = await rc.read(pos, len);
      if (data.isEmpty) break;
      await raf.writeFrom(data);
      pos += data.length;
      onProgress?.call(
        plainName,
        decryptedSize > 0 ? pos / decryptedSize : 1.0,
      );
      onFileProgress?.call(pos, decryptedSize);
    }
    await raf.close();
    await rc.close();
  }

  // ── 远程原地加密 / 解密（与本地「原地加密 / 原地解密」语义对齐）──────────
  //
  // 远程没有本地磁盘可以直接改写，因此实现为：
  //   **下载 → 本地加/解密 → 回写覆盖原位置 → 删除原件**。
  //
  // 安全约定（必须保持）：**先上传（回写）成功，才删除原件**。中途失败只会
  // 留下「新文件 + 原件」并存的中间态，绝不会出现两边都没有的空窗。

  /// 把浏览页条目路径解析成远程后端**真实路径**。
  ///
  /// 兼容三种形态：`remote://{connId}|{path}`、`cryptremote://{connId}|{path}`
  /// 与裸后端路径（普通远程标签页里 `FileItemModel.path` 就是后端路径）。
  static String _serverPathFromBrowserPath(String path) {
    var s = path;
    if (s.startsWith('remote://')) {
      s = s.substring('remote://'.length);
    } else if (s.startsWith('cryptremote://')) {
      s = s.substring('cryptremote://'.length);
    }
    final bar = s.indexOf('|');
    if (bar >= 0) s = s.substring(bar + 1);
    return s;
  }

  /// 解析/构造条目所属的远程加密挂载点。
  ///
  /// - [rawPath] 是 `cryptremote://…`（远程加密标签页内）→ 复用已注册挂载点，
  ///   否则按登记表即时构造（与浏览层 `loadDirectory` 同一套解析）；
  /// - 是普通后端路径（普通远程目录）→ 以**条目所在目录**为密文根构造临时挂载点，
  ///   即「原地加密后该目录成为加密根」，与本地原地加密的语义一致。
  Future<CryptMountPoint?> _resolveRemoteMountForInPlace(
    String rawPath, {
    required String connId,
    required RcloneCryptConfig config,
    String? profileId,
  }) async {
    if (rawPath.startsWith('cryptremote://')) {
      final existing = CryptStreamServer.instance.findRemoteMount(rawPath);
      if (existing != null) return existing;
      return _buildRemoteMountForPath(rawPath);
    }
    final serverPath = _serverPathFromBrowserPath(rawPath);
    if (serverPath.isEmpty) return null;
    return CryptMountPoint.remote(
      connId: connId,
      basePath: p.posix.dirname(serverPath),
      config: config,
      profileId: profileId,
    );
  }

  /// LIST 远程目录并建立「名字 → 条目」索引（用于判型/取大小）。
  ///
  /// ⚠️ 强制真实 LIST（`forceRefresh: true`）：原地加解密会立刻改变服务端条目，
  /// 页面缓存里的旧类型/旧大小会让流程走错分支。
  Future<Map<String, RemoteFileItem>> _listRemoteIndex(
    RemoteClient client,
    String serverDir,
  ) async {
    try {
      final items = await client.listDirectory(serverDir, forceRefresh: true);
      return {for (final it in items) it.name: it};
    } catch (e) {
      debugPrint('[ZenFile] LIST 远程目录失败 $serverDir: $e');
      return <String, RemoteFileItem>{};
    }
  }

  /// 在远程目录索引里按名字找条目：先按原始名，再按「解密后的明文名」别名匹配。
  ///
  /// cryptremote 虚拟路径给的是**明文名**，而服务端真实名可能是密文名（原地加密
  /// 过的条目）；只按原始名查表会 miss → 上游静默跳过，用户看到「点了没反应」。
  RemoteFileItem? _lookupRemoteEntry(
    Map<String, RemoteFileItem> index,
    String name,
    CryptMountPoint mount,
  ) {
    final direct = index[name];
    if (direct != null) return direct;
    for (final it in index.values) {
      try {
        final plain = it.isDirectory
            ? mount.crypt.decryptDirName(it.name)
            : mount.crypt.decryptFileName(it.name);
        if (plain.isNotEmpty && plain == name) return it;
      } catch (_) {}
    }
    return null;
  }

  /// 递归删除远程条目（部分协议 `delete(path, isDir)` 只删空目录，这里自底向上兜底）。
  Future<void> _deleteRemoteTree(
    RemoteClient client,
    String serverPath,
    bool isDir,
  ) async {
    if (!isDir) {
      await client.delete(serverPath, false);
      return;
    }
    List<RemoteFileItem> children;
    try {
      children = await client.listDirectory(serverPath, forceRefresh: true);
    } catch (_) {
      children = const [];
    }
    for (final child in children) {
      await _deleteRemoteTree(
        client,
        _joinRemotePath(serverPath, child.name),
        child.isDirectory,
      );
    }
    await client.delete(serverPath, true);
  }

  /// 把本地明文目录树按**明文名**上传到远程目录（原地解密的回写阶段用）。
  Future<void> _uploadPlainTree(
    Directory dir,
    RemoteClient client,
    String serverDir,
  ) async {
    await client.createDirectory(serverDir);
    for (final entity in dir.listSync()) {
      final name = p.basename(entity.path);
      final dest = _joinRemotePath(serverDir, name);
      if (entity is Directory) {
        await _uploadPlainTree(entity, client, dest);
      } else if (entity is File) {
        await client.uploadFile(entity.path, dest, (_) {});
      }
    }
  }

  /// 远程原地加密：把远程明文条目加密后写回**同一远程目录**。
  ///
  /// [paths] 兼容 `cryptremote://{connId}|{serverPath}` 虚拟路径（加密标签页里
  /// 混入的明文条目）与普通远程目录里的后端真实路径。
  ///
  /// 单条目流程：下载到本地临时目录 → 按挂载点配置加密**文件名 + 内容** →
  /// 上传回原父目录 → 成功后删除原明文（目录递归）。
  ///
  /// ⚠️ 加密后服务端文件名变成密文名，普通远程列表会显示成一串乱码名；因此这里
  /// **同时把该目录登记为「关联远程加密目录」**（与本地原地加密登记父目录同理），
  /// 之后浏览该目录会自动切换成客户端解密视图（明文名 + 🔒 角标）。
  ///
  /// [onProgress] 为**条目级**进度（0~1，已折算成多条目总进度），
  /// [onFileProgress] 为当前条目的**字节级**进度（下载 + 上传两段合计）。
  Future<void> encryptRemoteInPlace(
    List<String> paths, {
    BuildContext? context,
    void Function(String name, double progress)? onProgress,
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    if (paths.isEmpty) return;
    final conn = activeTab.remoteConnection;
    final client = activeTab.remoteClient;
    if (conn == null || client == null) throw StateError('远程连接不可用');
    final config = await VaultCryptService.instance.getMasterConfig();
    if (config == null) throw StateError('未配置加密主密码');
    final activeProfile = await CryptProfileService.instance.activeProfile();

    final total = paths.length;
    final tmpDir = await _cryptTmpDir();
    // 待登记为「关联远程加密目录」的目录（原地加密后它们即密文根）。
    // 已被登记表覆盖的目录（含子目录）不重复登记——加密目录内部再加密一个条目时，
    // 父目录已经是一个密文子目录，把它当成新的密文根会把整个加密视图搞乱。
    final registeredDirs = <String>{};
    // 处理失败的条目（服务端查不到 / 挂载点解析不到），用于结束后给出可见反馈，
    // 避免「点了加密但什么都没发生」（历史 bug：查不到就静默 continue）。
    final skipped = <String>[];
    var processed = 0;
    List<RemoteCryptDirRecord> knownRemoteDirs = const [];
    try {
      knownRemoteDirs = await CryptMountService.loadRemoteEncryptedDirs();
    } catch (_) {}
    try {
      for (var i = 0; i < total; i++) {
        if (_isOperationCancelled) throw Exception('Cancelled');
        final raw = paths[i];
        final serverPath = _serverPathFromBrowserPath(raw);
        if (serverPath.isEmpty) continue;
        final parentServer = p.posix.dirname(serverPath);
        final baseName = p.posix.basename(serverPath);
        final mount = await _resolveRemoteMountForInPlace(
          raw,
          connId: conn.id,
          config: config,
          profileId: activeProfile?.id,
        );
        if (mount == null) {
          skipped.add(baseName);
          continue;
        }

        final index = await _listRemoteIndex(client, parentServer);
        // 命中可能来自两种路径形态：
        //  · 普通远程目录 → baseName 就是服务端真名，直接命中；
        //  · cryptremote 虚拟路径 → baseName 是**明文名**，而服务端真名可能是密文名
        //    （原地加密过的条目）→ 需要按「解密后的明文名」建别名再匹配。
        //    旧实现只按原始名查表，miss 后**静默 continue**，于是「解密后再次原地
        //    加密」看起来什么都没发生（用户反馈：文件夹不会被加密、名字还是明文）。
        final info = _lookupRemoteEntry(index, baseName, mount);
        if (info == null) {
          skipped.add(baseName);
          continue; // 服务端已无此条目（外部删除 / 名字对不上）
        }
        // 一律用 LIST 到的**真实服务端路径**做下载/删除，而不是把虚拟明文路径直接
        // 当服务端路径用（对密文条目会指向一个不存在的名字）。
        final realServerPath = info.path.isNotEmpty
            ? info.path
            : _joinRemotePath(parentServer, info.name);
        final realBaseName = p.posix.basename(realServerPath);
        final isDir = info.isDirectory;
        final itemBytes = isDir ? 0 : info.size.clamp(0, 1 << 62);

        // 进度：条目 i 占 [i, i+1]，条目内「下载」占前半段、「加密上传」占后半段。
        void emitOverall(double fileFrac) => onProgress?.call(
          realBaseName,
          ((i + fileFrac.clamp(0.0, 1.0)) / total),
        );
        // 字节进度：下载 d∈[0,size] + 上传 u∈[0,size]，分母 2*size，保证单调不回退。
        void emitBytes(int downloaded, int uploaded) {
          if (itemBytes <= 0) {
            onFileProgress?.call(0, 0);
            return;
          }
          onFileProgress?.call(downloaded + uploaded, itemBytes * 2);
        }

        emitOverall(0);
        emitBytes(0, 0);

        final localTmp = p.join(tmpDir.path, realBaseName);
        if (isDir) {
          await _downloadRemoteDirectory(client, realServerPath, localTmp);
          emitOverall(0.5);
        } else {
          await client.downloadFile(
            realServerPath,
            localTmp,
            (prog) {
              emitOverall(0.5 * prog);
              emitBytes((prog * itemBytes).round(), 0);
            },
            expectedSize: itemBytes > 0 ? itemBytes : null,
          );
          emitOverall(0.5);
          emitBytes(itemBytes, 0);
        }

        // 加密文件名 + 内容后上传回原父目录（复用与「加密上传」完全相同的入口）
        await _encryptUploadEntry(
          localTmp,
          client,
          mount,
          parentServer,
          tmpDir.path,
          (name, prog) {
            emitOverall(0.5 + 0.5 * prog);
            if (itemBytes > 0) emitBytes(itemBytes, (prog * itemBytes).round());
          },
          // 加密阶段本身也报字节（大文件加密是纯 CPU 耗时段，没有它内圈会卡住）
          onFileProgress: (bytes, tot) {
            if (itemBytes <= 0 || tot <= 0) return;
            emitBytes(itemBytes, ((bytes / tot) * itemBytes).round());
          },
        );

        // 上传成功后才删除原件
        await _deleteRemoteTree(client, realServerPath, isDir);
        processed++;
        try {
          if (isDir && Directory(localTmp).existsSync()) {
            Directory(localTmp).deleteSync(recursive: true);
          } else if (File(localTmp).existsSync()) {
            File(localTmp).deleteSync();
          }
        } catch (_) {}

        emitOverall(1.0);
        emitBytes(itemBytes, itemBytes);

        // 「原地加密后该目录即密文根」：登记后浏览层自动切到客户端解密视图
        // （明文名 + 🔒），否则用户只能看到一串乱码密文名。
        final alreadyCovered = knownRemoteDirs.any(
          (r) =>
              r.connId == conn.id &&
              (parentServer == r.serverPath ||
                  parentServer.startsWith('${r.serverPath}/')),
        );
        if (!alreadyCovered) registeredDirs.add(parentServer);
      }
      if (skipped.isNotEmpty) {
        debugPrint(
          '[ZenFile] encryptRemoteInPlace 跳过 ${skipped.length} 个条目: '
          '${skipped.join(', ')}',
        );
      }
      // 一个都没处理成（全被跳过）时给出可见错误，而不是「什么都不发生」。
      if (processed == 0 && skipped.isNotEmpty && !_isOperationCancelled) {
        throw StateError('未找到可原地加密的远程条目：${skipped.join('、')}');
      }
      for (final dir in registeredDirs) {
        await CryptMountService.addRemoteEncryptedDir(
          conn.id,
          dir,
          profileId: activeProfile?.id,
          name: p.posix.basename(dir),
        );
      }
      await refreshCryptMountPoints();
      await loadDirectory(
        activeTab.currentPath,
        showLoading: false,
        clearCache: true,
      );
    } finally {
      try {
        tmpDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// 远程原地解密：把远程密文条目解密后**保存到本地**，并把明文回写到远程原目录
  /// 替换掉原密文（回写成功后删除原密文，目录递归）。
  ///
  /// 与旧的「仅解密下载到本地」相比，用户的诉求是「解密＝真的把这份文件从加密
  /// 状态里取出来」：本地留一份明文副本，服务端原目录里也换成明文（同名）。
  ///
  /// [virtualPaths] 为 `cryptremote://{connId}|{serverEncryptedPath}` 虚拟路径。
  /// [destDir] 为本地明文副本目录，缺省 `/storage/emulated/0/ZenFile/RemoteDecrypted`。
  /// [replaceRemote] 为 true（默认）时把明文回写替换掉服务端原密文；为 false 时
  /// 只取本地副本（等价于旧的「解密下载」，服务端保持密文不动）。
  Future<void> decryptRemoteInPlace(
    List<String> virtualPaths, {
    BuildContext? context,
    String? destDir,
    bool replaceRemote = true,
    void Function(String name, double progress)? onProgress,
    void Function(int bytes, int total)? onFileProgress,
  }) async {
    if (virtualPaths.isEmpty) return;
    if (!await _ensureVaultSession(context)) return;
    final client = activeTab.remoteClient;
    if (client == null) throw StateError('远程连接不可用');
    final target = destDir ?? _remoteDecryptDefaultTarget(replaceRemote);
    await Directory(target).create(recursive: true);
    // 默认落盘目录（未显式指定 [destDir]）且是「解密 + 回写替换」时，本地明文只是
    // **中转**——整个操作完成后必须自动清理，否则 `RemoteDecrypted` 越积越多
    // （用户反馈：远程解密后该目录的临时文件没被清理）。
    // 显式指定 [destDir] 视为用户要保留的落盘位置，不清理；纯下载（replaceRemote=false）
    // 落盘即最终产物，也不清理。
    final bool cleanupStaging = destDir == null && replaceRemote;

    final total = virtualPaths.length;
    final touchedDirs = <String, CryptMountPoint>{};
    try {
      for (var i = 0; i < total; i++) {
        if (_isOperationCancelled) throw Exception('Cancelled');
        final virtualPath = virtualPaths[i];
        var mount = CryptStreamServer.instance.findRemoteMount(virtualPath);
        mount ??= await _buildRemoteMountForPath(virtualPath);
        if (mount == null) continue;
        final serverPath = mount.virtualToRemoteServerPath(virtualPath);
        final parentServer = p.posix.dirname(serverPath);
        final index = await _listRemoteIndex(client, parentServer);
        final info = index[p.posix.basename(serverPath)];
        final isDir = info?.isDirectory ?? false;
        final plainName = _decryptNameSafe(mount, serverPath, isDir: isDir);
        final itemBytes = (!isDir && info != null)
            ? info.size.clamp(0, 1 << 62)
            : 0;

        // 「解密 + 回写」是两段各占该条目一半；只下载时整段都归解密阶段。
        final firstSpan = replaceRemote ? 0.5 : 1.0;
        void emitOverall(double fileFrac) => onProgress?.call(
          plainName,
          ((i + fileFrac.clamp(0.0, 1.0)) / total),
        );

        emitOverall(0);
        onFileProgress?.call(0, 0);

        final localDest = p.join(target, plainName);
        if (isDir) await Directory(localDest).create(recursive: true);

        // ① 解密到本地（目录递归）。字节进度按「解密 + 回写」两段折算，
        //    分母取解密后大小 ×2，保证内圈单调不回退。
        final byteDenom = itemBytes > 0 ? itemBytes * 2 : 0;
        await _decryptDownloadEntry(
          virtualPath,
          client,
          mount,
          target,
          localDest,
          (name, prog) => emitOverall(firstSpan * prog),
          // 0..size 的解密字节映射到「两段分母」的前半段
          onFileProgress: byteDenom > 0
              ? (bytes, _) => onFileProgress?.call(bytes, byteDenom)
              : onFileProgress,
        );
        emitOverall(firstSpan);

        if (replaceRemote) {
          // ② 明文回写到远程原目录（同名替换）
          final remoteDir = _joinRemotePath(parentServer, plainName);
          if (isDir) {
            await _uploadPlainTree(Directory(localDest), client, remoteDir);
          } else {
            final size = await File(localDest).length();
            await client.uploadFile(localDest, remoteDir, (prog) {
              emitOverall(firstSpan + (1 - firstSpan) * prog);
              if (size > 0) {
                onFileProgress?.call(size + (prog * size).round(), size * 2);
              }
            });
          }
          // ③ 回写成功后才删除原密文
          await _deleteRemoteTree(client, serverPath, isDir);
        }

        emitOverall(1.0);
        if (byteDenom > 0) onFileProgress?.call(byteDenom, byteDenom);
        touchedDirs[parentServer] = mount;
      }

      // 目录里已无密文 → 注销「关联远程加密目录」登记（与本地原地解密同理）。
      // 仍留有密文时保留登记，否则同目录其它密文会又变回乱码名。
      if (replaceRemote) {
        await _dropRemoteCryptDirIfEmpty(client, touchedDirs);
      }
      await refreshCryptMountPoints();
      await loadDirectory(
        activeTab.currentPath,
        showLoading: false,
        clearCache: true,
      );
    } finally {
      if (cleanupStaging) {
        try {
          final dir = Directory(target);
          if (dir.existsSync()) dir.deleteSync(recursive: true);
          // 中转父目录（RemoteDecrypted）若已空则一并移除，避免留下空壳目录。
          final parent = Directory(p.dirname(target));
          if (parent.existsSync()) {
            try {
              if (parent.listSync().isEmpty) parent.deleteSync(recursive: true);
            } catch (_) {}
          }
        } catch (_) {}
      }
    }
  }

  /// 目录内已无密文时注销远程加密目录登记（按登记表的**根目录**判定）。
  Future<void> _dropRemoteCryptDirIfEmpty(
    RemoteClient client,
    Map<String, CryptMountPoint> touchedDirs,
  ) async {
    if (touchedDirs.isEmpty) return;
    try {
      final records = await CryptMountService.loadRemoteEncryptedDirs();
      for (final r in records) {
        final hit = touchedDirs.entries.any(
          (e) =>
              e.value.remoteConnId == r.connId &&
              (e.key == r.serverPath || e.key.startsWith('${r.serverPath}/')),
        );
        if (!hit) continue;
        // 用**登记记录自己的**密码/盐判定残留（该目录可能绑定的是非默认档案）
        final virtualRoot = 'cryptremote://${r.connId}|${r.serverPath}';
        var mount = CryptStreamServer.instance.findRemoteMount(virtualRoot);
        mount ??= await _buildRemoteMountForPath(virtualRoot);
        if (mount == null) continue;
        if (await _remoteDirHasCiphertext(client, mount, r.serverPath))
          continue;
        await CryptMountService.removeRemoteEncryptedDir(
          r.connId,
          r.serverPath,
        );
      }
    } catch (e) {
      debugPrint('[ZenFile] 注销远程加密目录失败: $e');
    }
  }

  /// 远程目录内是否仍存在**能按 [mount] 解密**的密文条目。
  Future<bool> _remoteDirHasCiphertext(
    RemoteClient client,
    CryptMountPoint mount,
    String serverDir,
  ) async {
    try {
      final items = await client.listDirectory(serverDir, forceRefresh: true);
      for (final it in items) {
        final isCipher = it.isDirectory
            ? CryptOperations.isCipherDirName(it.name, mount)
            : CryptOperations.isCipherFileName(it.name, mount);
        if (isCipher) return true;
      }
    } catch (e) {
      debugPrint('[ZenFile] 检查远程密文残留失败 $serverDir: $e');
      return true; // 查不到就当作还有密文，宁可保留登记
    }
    return false;
  }

  /// 远程加密内部复制/移动：把源密文条目复制或移动到目标远程加密目录。
  ///
  /// 同一挂载点内的移动用服务端 rename（零流量）；复制则下载密文原文再以上传
  /// （内容保真，文件名按密码重新加密）。目录递归处理。
  Future<void> cryptRemoteCopyOrMove(
    List<String> sourceVirtualPaths,
    String destVirtualParent, {
    required bool isCut,
    BuildContext? context,

    /// 与 [sourceVirtualPaths] 一一对应的「是否为目录」标记。
    /// 跨目录粘贴时源已不在 currentFiles 中，必须靠它判断目录，
    /// 否则目录会被误判成文件（只拷出一个空文件）。
    List<bool>? sourceIsDir,
    void Function(String name, double progress)? onProgress,
  }) async {
    if (!activeTab.isCryptRemote || activeTab.remoteClient == null) return;
    // 加密区内复制/移动是纯密文操作（内容不出现明文），不需会话闸门。
    final mount =
        CryptStreamServer.instance.findRemoteMount(destVirtualParent) ??
        await _buildRemoteMountForPath(destVirtualParent);
    if (mount == null) return;
    final client = activeTab.remoteClient!;
    final destServerParent = mount.virtualToRemoteServerPath(destVirtualParent);
    for (var i = 0; i < sourceVirtualPaths.length; i++) {
      final srcVirtual = sourceVirtualPaths[i];
      final serverOld = mount.virtualToRemoteServerPath(srcVirtual);
      final srcFile = currentFiles
          .where((f) => f.path == srcVirtual)
          .firstOrNull;
      final isDir = (sourceIsDir != null && i < sourceIsDir.length)
          ? sourceIsDir[i]
          : (srcFile?.isDirectory ?? false);
      // 混合目录里与密文共存的**普通条目**：名字往返校验不过 ⇒ 保持明文名
      // 原样搬运。旧写法无条件 encryptFileName(明文名) 会给它套一个密文名，
      // 结果「名字解得出、内容却是明文」——打开即乱码（2026-10-24 用户要求
      // 「只关联加密文件，不自动加密普通文件」）。
      final serverBase = p.basename(serverOld);
      final srcIsCipher = isDir
          ? CryptOperations.isCipherDirName(serverBase, mount)
          : CryptOperations.isCipherFileName(serverBase, mount);
      final String destName;
      if (srcIsCipher) {
        final plainBase = _decryptNameSafe(mount, serverOld, isDir: isDir);
        destName = isDir
            ? mount.crypt.encryptDirName(plainBase)
            : mount.crypt.encryptFileName(plainBase);
      } else {
        destName = serverBase;
      }
      final destServer = destServerParent.endsWith('/')
          ? '$destServerParent$destName'
          : '$destServerParent/$destName';
      if (isCut) {
        await client.rename(serverOld, destServer);
      } else {
        await _cryptRemoteCopyEntry(
          serverOld,
          destServer,
          isDir,
          client,
          mount,
          onProgress,
        );
      }
      onProgress?.call(
        srcIsCipher
            ? _decryptNameSafe(mount, serverOld, isDir: isDir)
            : serverBase,
        1.0,
      );
    }
    await loadDirectory(
      activeTab.currentPath,
      showLoading: false,
      clearCache: true,
    );
  }

  Future<void> _cryptRemoteCopyEntry(
    String serverOld,
    String destServer,
    bool isDir,
    RemoteClient client,
    CryptMountPoint mount,
    void Function(String name, double progress)? onProgress,
  ) async {
    if (isDir) {
      await client.createDirectory(destServer);
      // 列出源目录子项（用临时挂载枚举），逐个递归复制。
      final tmpMount = CryptMountPoint.remote(
        connId: mount.remoteConnId!,
        basePath: mount.remoteBasePath!,
        config: mount.config,
        profileId: mount.remoteProfileId,
        name: mount.name,
      );
      // 用源目录的虚拟路径构造一个临时 client 枚举器
      final virtualDir = 'cryptremote://${mount.remoteConnId}|$serverOld';
      final lister = RemoteCryptDirectoryLister(tmpMount, client);
      final entries = await lister.listDirectory(
        virtualDir,
        showHidden: true,
        onlyEncrypted: false,
      );
      for (final e in entries) {
        final childServerOld = mount.virtualToRemoteServerPath(e.physicalPath);
        final childIsDir = e.isDirectory;
        // 混合目录里的普通条目（[RemoteCryptDirectoryLister] 已按名字做过往返
        // 校验，isEncrypted=false）保持明文名原样搬运，不套密文名。
        final childDestName = e.isEncrypted
            ? (childIsDir
                  ? mount.crypt.encryptDirName(e.name)
                  : mount.crypt.encryptFileName(e.name))
            : e.name;
        final childDest = destServer.endsWith('/')
            ? '$destServer$childDestName'
            : '$destServer/$childDestName';
        await _cryptRemoteCopyEntry(
          childServerOld,
          childDest,
          childIsDir,
          client,
          mount,
          onProgress,
        );
      }
      return;
    }
    final tmp = File(
      '${(await _cryptTmpDir()).path}/${p.basename(destServer)}',
    );
    await client.downloadFile(serverOld, tmp.path, (_) {});
    await client.uploadFile(tmp.path, destServer, (_) {});
    try {
      await tmp.delete();
    } catch (_) {}
  }

  /// 安全解密名称（失败回退原名）
  String _decryptNameSafe(
    CryptMountPoint mount,
    String serverPath, {
    required bool isDir,
  }) {
    try {
      final base = p.basename(serverPath);
      return isDir
          ? mount.crypt.decryptDirName(base)
          : mount.crypt.decryptFileName(base);
    } catch (_) {
      return p.basename(serverPath);
    }
  }

  /// 判断远程加密虚拟路径是否为目录（结合当前列表与挂载点信息）
  Future<bool> _remoteCryptIsDir(
    CryptMountPoint mount,
    String virtualPath,
  ) async {
    final item = currentFiles.where((f) => f.path == virtualPath).firstOrNull;
    if (item != null) return item.isDirectory;
    return false;
  }

  /// 解密出加密文件的真实文件名；文件不属于加密挂载点或未加密时返回 null
  Future<String?> _realNameOfEncryptedFile(String path) async {
    try {
      await _ensureCryptMountsLoaded();
      var mount = _findCryptMountForPath(path);
      // 与 _decryptCryptFileIfNeeded 一致：虚拟路径无法用 magic 判定，
      // 先按目录探测临时挂载（覆盖「原地加密在存储根目录」的场景）
      mount ??= await _ephemeralMountForDir(p.dirname(path));
      // 父目录本身也可能是加密目录（磁盘上是密文名）→ 逐级上溯
      mount ??= await _ancestorCryptMountFor(path);
      if (mount == null && await _isEncryptedPhysicalFile(path)) {
        mount = await _buildMasterMountFor(p.dirname(path));
      }
      if (mount == null) return null;
      final physicalPath = await mount.resolvePhysicalPath(path);
      if (!await _isEncryptedPhysicalFile(physicalPath)) return null;
      return mount.crypt.decryptFileName(p.basename(physicalPath));
    } catch (_) {
      return null;
    }
  }

  List<FolderTab> get tabs => _tabs;
  int get activeTabIndex => _activeTabIndex;

  FolderTab get activeTab {
    if (_tabs.isEmpty) {
      _tabs = [
        FolderTab(
          id: 'default',
          currentPath: _rootPath.isNotEmpty ? _rootPath : '/',
        ),
      ];
    }
    return _tabs[_activeTabIndex];
  }

  void addTab(String path) {
    final newTab = FolderTab(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      currentPath: path,
    );
    if (isSplitMultiTabActive) {
      // 双窗口多标签：追加标签页，交给**未聚焦**的 pane 显示。
      // 已激活的标签页保持其窗口位置不变，被顶替的是未激活那一侧窗口。
      _tabs.add(newTab);
      _placeTabInInactivePane(_tabs.length - 1);
    } else if (enableSplitScreen && _tabs.length >= 2) {
      // 双窗口未启用多标签：保持原行为，替换未激活的 tab
      final inactiveIndex = _activeTabIndex == 0 ? 1 : 0;
      _tabs[inactiveIndex] = newTab;
      _activeTabIndex = inactiveIndex;
    } else {
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
    }
    _persistTabs();
    notifyListeners();
    loadDirectory(path);
  }

  /// Open a remote connection in a new (or existing) tab, reusing the
  /// DirectoryScreen UI instead of the old RemoteExplorerScreen.
  Future<void> openRemoteTab(
    RemoteClient client,
    NetworkConnectionModel connection,
  ) async {
    final newTab = FolderTab(
      id: 'remote_${connection.name}_${DateTime.now().millisecondsSinceEpoch}',
      currentPath: connection.rootPath,
      isRemote: true,
      remoteClient: client,
      remoteConnection: connection,
    );

    if (isSplitMultiTabActive) {
      // 双窗口多标签：每个远程连接独立成一个标签页，追加后交给**未聚焦**的 pane，
      // 不再覆盖已打开的远程连接；已激活标签保持窗口位置不变。
      _tabs.add(newTab);
      _placeTabInInactivePane(_tabs.length - 1);
    } else if (enableSplitScreen) {
      // 双窗口未启用多标签：保持原行为——先移除所有已有远程 tab，再替换未激活的 tab。
      // 双窗口只有两个 pane，远程连接始终占用其中一个 pane，覆盖是预期行为。
      _tabs.removeWhere((t) => t.isRemote);
      if (_tabs.length >= 2) {
        final inactiveIndex = _activeTabIndex == 0 ? 1 : 0;
        _tabs[inactiveIndex] = newTab;
        _activeTabIndex = inactiveIndex;
      } else {
        _tabs.add(newTab);
        _activeTabIndex = _tabs.length - 1;
      }
    } else {
      // 单窗口模式：每个远程客户端都新建独立标签页，不再移除已打开的远程 tab，
      // 避免后打开的远程连接覆盖先打开的远程连接。
      _tabs.add(newTab);
      _activeTabIndex = _tabs.length - 1;
    }
    _persistTabs();
    notifyListeners();

    // For SMB with generic root path, keep "/" to list all shared directories.
    await loadDirectory(newTab.currentPath);
    // 标记「刚打开远程 tab」：调用方随后的 onNavigateTab(1) 里，_switchTab
    // 据此跳过「activeTab 是远程 → 强切回本地 tab」的逻辑，让用户落在
    // 刚打开的远程目录上（1.5s 窗口自动失效，不影响底栏手动切换）。
    markRemoteTabJustOpened();
  }

  /// Returns true if [type] represents an SMB/LAN connection.
  /// The SMB label is localized (e.g. '局域网/SMB' in Chinese, 'LAN/SMB' in
  /// English), so we cannot compare against a single hardcoded string.
  /// Instead we check if the type contains 'smb' (case-insensitive), which
  /// matches all current locale variants.
  static bool isSmbType(String type) {
    // 统一走包含匹配（含历史值 Samba / CIFS），见 NetworkConnectionsService。
    return NetworkConnectionsService.isSmbType(type);
  }

  static const Set<String> _ignoredSmbShareNames = {
    'ipc\$',
    'print\$',
    'admin\$',
    'c\$',
    'd\$',
    'e\$',
    'f\$',
  };

  static const List<String> _defaultSmbShareNames = [
    'Public',
    'Shared',
    'share',
    'Shares',
    'files',
    'Files',
    'data',
    'Data',
    'Documents',
    'Docs',
    'Home',
    'home',
    'homes',
    'Media',
    'media',
    'NAS',
    'nas',
    'Videos',
    'Movies',
    'Music',
    'Download',
    'Downloads',
    'backup',
    'Backup',
    'Multimedia',
    'video',
    'photo',
    'music',
    'Recordings',
    'storage',
    'Storage',
    'archive',
    'Archive',
    'workspace',
    'Workspace',
    'sync',
    'Sync',
    'Software',
    'Games',
    'work',
    'server',
    'fileshare',
    'project',
    'projects',
    'tmp',
    'Temp',
    'temp',
    'share1',
    'share2',
    'data1',
    'data2',
    'files1',
    'files2',
    'Photos',
    'Pictures',
    'Images',
    'TV',
    'Movie',
    'Anime',
    'anime',
    'Cartoons',
    'cartoons',
    'Documentaries',
    'documentaries',
    'Sports',
    'sports',
    'Users',
    'users',
    'Profile',
    'disk',
    'Disk',
    'cloud',
    'Cloud',
    'Volume1',
    'volume1',
    'Volume',
    'volume',
    'Volume2',
    'volume2',
    'Volume3',
    'volume3',
    'everyone',
    'guest',
    'nobody',
    'root',
    'usb',
    'USB',
    'usb1',
    'USB1',
    'external',
    'External',
    'external1',
    'External1',
    'backups',
    'film',
    'films',
    'audio',
    'picture',
    'image',
    'Web',
    'TimeMachineBackup',
    'SmartWare',
    'terramaster',
    'TerraMaster',
    'asustor',
    'Asustor',
    'buffalo',
    'Buffalo',
    'gongxiang',
    'gonggong',
    'xiazai',
    'yingyin',
    'yinyue',
    'tupian',
    'wenjian',
    'ziyuan',
    'shuju',
    'beifen',
    'yingshi',
    'boke',
    'ruanjian',
    'yingpan',
    'cangku',
    'jiankang',
    'shexiang',
    'shebei',
    'shequ',
    'bangong',
    'bangongwenjian',
    'xuexi',
    'xuexiziliao',
    'youxi',
    'youxianzhuang',
    'xiaoshuo',
    'xiaoshuowenjian',
    'admin',
    'Admin',
    'administrator',
    'Administrator',
    'Sharing',
    'sharing',
  ];

  static String? _pickBrowsableSmbSharePath(List<RemoteFileItem> items) {
    for (final item in items) {
      if (!item.isDirectory) continue;
      final lowerName = item.name.toLowerCase();
      if (_ignoredSmbShareNames.contains(lowerName)) continue;
      if (lowerName.endsWith(r'$')) continue;
      return '/${item.name}';
    }
    return null;
  }

  static Iterable<String> _tokenizeSmbGuessSource(String raw) sync* {
    for (final part in raw.split(RegExp(r'[\\/\s._-]+'))) {
      final token = part.trim();
      if (token.length >= 2) {
        yield token;
      }
    }
  }

  static List<String> _buildSmbShareGuessNames(
    NetworkConnectionModel? connection,
  ) {
    final ordered = <String>[];
    final seen = <String>{};

    void addCandidate(String? value) {
      final candidate = value?.trim();
      if (candidate == null || candidate.isEmpty) return;
      final normalized = candidate.replaceAll('\\', '/').trim();
      if (normalized.isEmpty || normalized == '/') return;
      if (normalized.contains('/')) {
        final firstSegment = normalized
            .split('/')
            .firstWhere((segment) => segment.isNotEmpty, orElse: () => '');
        addCandidate(firstSegment);
        return;
      }
      final lower = normalized.toLowerCase();
      if (_ignoredSmbShareNames.contains(lower)) return;
      if (seen.add(lower)) {
        ordered.add(normalized);
      }
    }

    for (final name in _defaultSmbShareNames) {
      addCandidate(name);
    }

    if (connection != null) {
      addCandidate(connection.rootPath);
      addCandidate(connection.username);

      final host = connection.host.trim();
      if (host.isNotEmpty) {
        addCandidate(host);
        addCandidate(host.split(':').first);
        addCandidate(host.split('.').first);
        for (final token in _tokenizeSmbGuessSource(host)) {
          addCandidate(token);
        }
      }

      final connectionName = connection.name.trim();
      if (connectionName.isNotEmpty) {
        addCandidate(connectionName);
        for (final token in _tokenizeSmbGuessSource(connectionName)) {
          addCandidate(token);
        }
      }
    }

    return ordered;
  }

  static Future<String?> detectSmbShare(
    RemoteClient client, {
    NetworkConnectionModel? connection,
    bool forceRefresh = false,
  }) async {
    try {
      final rootItems = await client.listDirectory(
        '/',
        forceRefresh: forceRefresh,
      );
      final detectedFromRoot = _pickBrowsableSmbSharePath(rootItems);
      if (detectedFromRoot != null) {
        return detectedFromRoot;
      }
    } catch (e) {
      debugPrint('SMB root share list failed: $e');
    }

    for (final guess in _buildSmbShareGuessNames(connection)) {
      try {
        await client.listDirectory('/$guess');
        return '/$guess';
      } catch (_) {
        // continue to next guess
      }
    }

    return null;
  }

  /// 列出 SMB 服务器上可浏览的共享名路径（如 `/Public`）。
  /// 复用 [_ignoredSmbShareNames] 与 `$` 结尾过滤，与 [detectSmbShare] 保持一致。
  /// 供 SMB 添加向导「扫描共享名」按钮调用：连接后列出根目录共享，供用户点选填入。
  static Future<List<String>> listSmbShares(RemoteClient client) async {
    final items = await client.listDirectory('/');
    final shares = <String>[];
    for (final item in items) {
      if (!item.isDirectory) continue;
      final lower = item.name.toLowerCase();
      if (_ignoredSmbShareNames.contains(lower)) continue;
      if (lower.endsWith(r'$')) continue;
      shares.add('/${item.name}');
    }
    return shares;
  }

  /// 扫描局域网内的 SMB 共享设备（无需预先填写 IP 地址）。
  /// 先用 [LanClient.scanSubnet] 探测开放 445 端口的设备（含 NetBIOS 主机名
  /// 解析），再逐台尝试列出根共享名（复用 [listSmbShares] 的过滤逻辑）。
  /// 返回设备列表；能发现但无法列出共享（如需要认证）的 shares 为空列表。
  static Future<List<SmbDiscoveredDevice>> discoverSmbDevices({
    String username = '',
    String password = '',
    Function(double)? onProgress,
  }) async {
    final discovered = await LanClient.scanSubnet(
      onProgress: onProgress ?? (double _) {},
      // SMB 向导只关心 445：扫 5 个端口会让每台不可达主机白等 ~1.2s
      ports: const {445: 'SMB'},
    );
    final smbDevices = discovered.where((d) => d.type == 'SMB').toList();
    // 多台设备并行探测共享名：旧版逐台串行，每台最坏 4 组凭据 × 6s 超时，
    // 设备一多总等待线性累加。每台内部仍按候选链顺序串行（顺序有意义：
    // 用户凭据优先，且避免对同一服务器并发发起多次认证）。
    final result = await Future.wait(
      smbDevices.map((d) async {
        // 候选顺序与正式连接保持一致（见 kSmbAnonymousUsernames）：先按用户填写的
        // 凭据（用户名为空即标准匿名），再依次兜底其余匿名身份 —— 不同固件的
        // Samba 匿名账号名不同，只试 guest 会在部分 OpenWrt 固件上扫不出共享。
        final attempts = <List<String>>[
          <String>[username, password],
          for (final candidate in kSmbAnonymousUsernames)
            if (candidate != username) <String>[candidate, ''],
        ];
        List<String>? shares;
        Object? lastErr;
        for (final cred in attempts) {
          final client = LanClient(
            host: d.host,
            port: d.port,
            username: cred[0],
            password: cred[1],
          );
          try {
            await client.connect().timeout(const Duration(seconds: 6));
            final list = await listSmbShares(client);
            shares = list
                .map((s) => s.startsWith('/') ? s.substring(1) : s)
                .toList();
            break;
          } catch (e) {
            lastErr = e;
          } finally {
            try {
              await client.disconnect();
            } catch (_) {
              // 忽略断开异常
            }
          }
        }
        if (shares == null && lastErr != null && username.isEmpty) {
          debugPrint(
            '[ZenFile] discoverSmbDevices: ${d.host} share list failed: $lastErr',
          );
        }
        // 无论共享是否可列，只要 445 端口开放就展示该主机（不可列时为空列表）
        return SmbDiscoveredDevice(
          host: d.host,
          hostName: d.hostName,
          shares: shares ?? const <String>[],
        );
      }),
    );
    // 有主机名的排在前面，其余按 IP 末段排序，列表更稳定可读
    result.sort((a, b) {
      if (a.hasHostName != b.hasHostName) return a.hasHostName ? -1 : 1;
      final ai = int.tryParse(a.host.split('.').last) ?? 0;
      final bi = int.tryParse(b.host.split('.').last) ?? 0;
      return ai.compareTo(bi);
    });
    return result;
  }

  /// 扫描局域网内的 FTP / SFTP / WebDAV 服务（无需预先填写 IP 地址）。
  ///
  /// - FTP/SFTP：服务端可能跑在非标准端口（如 OpenList 默认 FTP 5221 /
  ///   SFTP 5222，备用常用 2121/2222），因此对全部候选端口做 TCP 探测后，
  ///   再按 [LanClient.classifyTcpService] 读取服务横幅重新判定协议
  ///   （SSH- 开头 = SFTP，220 开头 = FTP），只保留与请求类型一致的结果；
  /// - WebDAV：协议无标准端口，先探测常见端口（80/8080/5000/5005/5244），
  ///   再逐台用 [LanClient.isWebdavServer] 确认 `DAV` 头，排除路由器管理页、
  ///   打印机后台等普通 HTTP 服务，避免「扫描到但连不上」的无效结果。
  ///
  /// 返回 [LanDiscoveredServer] 列表（含 NetBIOS 解析的主机名，若有）。
  static Future<List<LanDiscoveredServer>> discoverLanFileServers({
    required String type, // 'FTP' | 'SFTP' | 'WebDav'
    Function(double)? onProgress,
  }) async {
    final ports = switch (type) {
      'FTP' || 'SFTP' => const {
        21: 'FTP',
        22: 'SFTP',
        2121: 'FTP',
        2222: 'SFTP',
        5221: 'FTP',
        5222: 'SFTP',
      },
      _ => const {
        80: 'WebDav',
        8080: 'WebDav',
        5000: 'WebDav',
        5005: 'WebDav',
        5244: 'WebDav',
      },
    };
    var discovered = await LanClient.scanSubnet(
      onProgress: onProgress ?? (double _) {},
      ports: ports,
    );
    if (type == 'FTP' || type == 'SFTP') {
      // 端口开放 ≠ 就是预设的协议（5221 上跑 SFTP 也完全合法）：
      // 逐台读横幅重新分类，只保留真实协议匹配的结果
      final confirmed = <LanDiscoveredServer>[];
      for (final d in discovered) {
        final real = await LanClient.classifyTcpService(d.host, d.port);
        if (real == type) {
          confirmed.add(
            LanDiscoveredServer(
              host: d.host,
              port: d.port,
              type: type,
              name: d.name,
              hostName: d.hostName,
            ),
          );
        }
      }
      discovered = confirmed;
    } else if (type == 'WebDav') {
      // 逐台确认 DAV 能力：探测本身秒级超时，已响应主机通常 < 10 台
      final confirmed = <LanDiscoveredServer>[];
      for (final d in discovered) {
        if (await LanClient.isWebdavServer(d.host, d.port)) {
          confirmed.add(d);
        }
      }
      discovered = confirmed;
    }
    // 有主机名的排在前面，其余按 IP 末段排序，与 discoverSmbDevices 一致
    discovered.sort((a, b) {
      final aNamed = a.hostName != null && a.hostName!.isNotEmpty;
      final bNamed = b.hostName != null && b.hostName!.isNotEmpty;
      if (aNamed != bNamed) return aNamed ? -1 : 1;
      final ai = int.tryParse(a.host.split('.').last) ?? 0;
      final bi = int.tryParse(b.host.split('.').last) ?? 0;
      return ai.compareTo(bi);
    });
    return discovered;
  }

  /// Factory: create the correct RemoteClient subclass for a connection model.
  ///
  /// 实现委托给 [NetworkConnectionsService.buildRemoteClient]：两处曾是重复代码，
  /// 类型判定（type 可能是本地化标签）修一处漏一处就会分叉。
  static RemoteClient createRemoteClient(NetworkConnectionModel conn) {
    return NetworkConnectionsService.buildRemoteClient(conn);
  }

  /// 将 `remote://{connectionId}|{remotePath}` 文件下载到本地缓存并返回本地路径。
  /// 供图片查看器等需要本地 File 的场景调用（远程图片无法直接 File() 读取）。
  /// 已缓存则直接返回。失败返回 null。
  static Future<String?> downloadRemoteFileToCache(String remotePathStr) async {
    try {
      if (!remotePathStr.startsWith('remote://')) return null;
      final uriPart = remotePathStr.substring('remote://'.length);
      final sep = uriPart.indexOf('|');
      if (sep < 0) return null;
      final connectionId = uriPart.substring(0, sep);
      final remotePath = uriPart.substring(sep + 1);
      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == connectionId)
          .firstOrNull;
      if (conn == null) return null;
      final client = createRemoteClient(conn);
      await client.connect();
      try {
        final cacheDir = Directory('/storage/emulated/0/ZenFile/.remote_cache');
        if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
        final baseName = p.basename(remotePath);
        final cacheName = '${remotePathStr.hashCode}_$baseName';
        final cachePath = p.join(cacheDir.path, cacheName);
        if (!File(cachePath).existsSync()) {
          await client.downloadFile(remotePath, cachePath, (_) {});
        }
        return cachePath;
      } finally {
        await client.disconnect();
      }
    } catch (e) {
      debugPrint('[ZenFile] downloadRemoteFileToCache error: $e');
      return null;
    }
  }

  /// 解析 `remote://{connId}|{serverPath}`，返回 (connectionId, serverPath) 或 null。
  static List<String>? parseRemotePathParts(String remotePathStr) {
    if (!remotePathStr.startsWith('remote://')) return null;
    final uriPart = remotePathStr.substring('remote://'.length);
    final sep = uriPart.indexOf('|');
    if (sep < 0) return null;
    return [uriPart.substring(0, sep), uriPart.substring(sep + 1)];
  }

  /// 根据 remote:// 路径取对应连接。
  static NetworkConnectionModel? connectionForRemotePath(String remotePathStr) {
    final parts = parseRemotePathParts(remotePathStr);
    if (parts == null) return null;
    return NetworkConnectionsService.getConnections()
        .where((c) => c.id == parts[0])
        .firstOrNull;
  }

  /// 删除 remote:// 远程文件（分类页远程文件菜单用）。
  static Future<bool> deleteRemotePath(String remotePathStr) async {
    try {
      final parts = parseRemotePathParts(remotePathStr);
      if (parts == null) return false;
      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == parts[0])
          .firstOrNull;
      if (conn == null) return false;
      final client = createRemoteClient(conn);
      await client.connect();
      try {
        await client.delete(parts[1], false);
        return true;
      } finally {
        await client.disconnect();
      }
    } catch (e) {
      debugPrint('[ZenFile] deleteRemotePath error: $e');
      return false;
    }
  }

  /// 重命名 remote:// 远程文件（仅改文件名）。
  static Future<bool> renameRemotePath(
    String remotePathStr,
    String newName,
  ) async {
    try {
      final parts = parseRemotePathParts(remotePathStr);
      if (parts == null) return false;
      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == parts[0])
          .firstOrNull;
      if (conn == null) return false;
      final client = createRemoteClient(conn);
      await client.connect();
      try {
        final parent = _remoteDirname(parts[1]);
        final newPath = parent.endsWith('/')
            ? '$parent$newName'
            : '$parent/$newName';
        await client.rename(parts[1], newPath);
        return true;
      } finally {
        await client.disconnect();
      }
    } catch (e) {
      debugPrint('[ZenFile] renameRemotePath error: $e');
      return false;
    }
  }

  /// 将 remote:// 文件加入远程剪贴板（供远程浏览页粘贴）。
  void copyRemotePathToClipboard(String remotePathStr, {required bool isCut}) {
    final parts = parseRemotePathParts(remotePathStr);
    if (parts == null) return;
    final conn = NetworkConnectionsService.getConnections()
        .where((c) => c.id == parts[0])
        .firstOrNull;
    if (conn == null) return;
    final item = RemoteFileItem(
      name: _remoteBasename(parts[1]),
      path: parts[1],
      isDirectory: false,
      size: 0,
      modified: DateTime.now(),
    );
    setRemoteClipboard([item], isCut: isCut, connection: conn);
  }

  /// 批量删除多个 remote:// 文件，返回成功删除的数量。
  static Future<int> deleteRemotePaths(List<String> remotePaths) async {
    int deleted = 0;
    // 按 connectionId 分组，减少重复建连。
    final byConn = <String, List<String>>{};
    for (final rp in remotePaths) {
      final parts = parseRemotePathParts(rp);
      if (parts == null) continue;
      (byConn[parts[0]] ??= []).add(parts[1]);
    }
    for (final entry in byConn.entries) {
      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == entry.key)
          .firstOrNull;
      if (conn == null) continue;
      final client = createRemoteClient(conn);
      try {
        await client.connect();
        for (final serverPath in entry.value) {
          try {
            await client.delete(serverPath, false);
            deleted++;
          } catch (e) {
            debugPrint('[ZenFile] deleteRemotePaths item error: $e');
          }
        }
      } catch (_) {
      } finally {
        try {
          await client.disconnect();
        } catch (_) {}
      }
    }
    return deleted;
  }

  /// 批量重命名多个 remote:// 文件（同一新名时自动加序号）。
  /// 返回成功重命名数量。
  static Future<int> renameRemotePaths(
    List<String> remotePaths,
    String baseName,
  ) async {
    int renamed = 0;
    // 按 connectionId+parentDir 分组，避免同名。
    final groups = <String, List<String>>{};
    for (final rp in remotePaths) {
      final parts = parseRemotePathParts(rp);
      if (parts == null) continue;
      final parent = _remoteDirname(parts[1]);
      final key = '${parts[0]}|$parent';
      (groups[key] ??= []).add(rp);
    }
    for (final entry in groups.entries) {
      final sep = entry.key.indexOf('|');
      final connId = entry.key.substring(0, sep);
      final parent = entry.key.substring(sep + 1);
      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == connId)
          .firstOrNull;
      if (conn == null) continue;
      final client = createRemoteClient(conn);
      try {
        await client.connect();
        final ext = pathExtension(baseName);
        final nameNoExt = ext.isEmpty
            ? baseName
            : baseName.substring(0, baseName.length - ext.length);
        for (int i = 0; i < entry.value.length; i++) {
          final rp = entry.value[i];
          final parts = parseRemotePathParts(rp);
          if (parts == null) continue;
          final newName = entry.value.length == 1
              ? baseName
              : '$nameNoExt (${i + 1})$ext';
          final newPath = parent.endsWith('/')
              ? '$parent$newName'
              : '$parent/$newName';
          try {
            await client.rename(parts[1], newPath);
            renamed++;
          } catch (e) {
            debugPrint('[ZenFile] renameRemotePaths item error: $e');
          }
        }
      } catch (_) {
      } finally {
        try {
          await client.disconnect();
        } catch (_) {}
      }
    }
    return renamed;
  }

  /// 取扩展名（含点，小写）。
  static String pathExtension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0) return '';
    return name.substring(dot).toLowerCase();
  }

  void closeTab(int index) {
    if (_tabs.length <= 1) return;
    if (index < 0 || index >= _tabs.length) return;
    final removed = _tabs[index];
    // 双窗口多标签：两个 pane 各需要一个标签页。只剩 2 个时也允许关闭，
    // 但会即时新建一个标签页顶替被关闭的位置，保证两个 pane 始终有内容可显示
    // （此前是直接 return，导致最后两个标签一个都关不掉）。
    final bool refill = isSplitMultiTabActive && _tabs.length <= 2;
    if (removed.isRemote) {
      removed.remoteClient?.disconnect();
    }
    if (refill) {
      // 原地替换：标签索引不变，因此 pane → 标签页映射无需重排。
      // - 关闭的是未激活标签 → 焦点保持在另一侧不变；
      // - 关闭的是激活标签 → 新标签自然接管焦点（索引与原激活索引相同）。
      _tabs[index] = FolderTab(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        currentPath: _rootPath.isNotEmpty ? _rootPath : '/',
      );
      _persistTabs();
      notifyListeners();
      loadDirectoryForTab(index, _tabs[index].currentPath, showLoading: false);
      return;
    }
    _tabs.removeAt(index);
    if (isSplitMultiTabActive) {
      _remapPaneIndexesAfterRemove(index);
    } else if (_activeTabIndex >= _tabs.length) {
      _activeTabIndex = _tabs.length - 1;
    } else if (_activeTabIndex == index) {
      if (_activeTabIndex >= _tabs.length) {
        _activeTabIndex = _tabs.length - 1;
      }
    } else if (_activeTabIndex > index) {
      _activeTabIndex--;
    }
    _persistTabs();
    notifyListeners();
  }

  void closeOtherTabs() {
    if (_tabs.length <= 1) return;
    // 双窗口下两个 pane 各需要一个标签页，不能收敛到 1 个
    if (_enableSplitScreen) {
      _collapseTabsTo(2);
      notifyListeners();
      return;
    }
    final active = activeTab;
    _tabs = [active];
    _activeTabIndex = 0;
    _persistTabs();
    notifyListeners();
  }

  /// 关闭所有标签页：
  /// - 单窗口模式：仅保留 1 个本地根目录标签页（关闭后自动新建一个）。
  /// - 双窗口模式：关闭全部并新建 2 个本地根目录标签页（左右窗口各一）。
  /// 远程标签页在关闭时断开其连接。
  void closeAllTabs() {
    for (final t in _tabs) {
      if (t.isRemote) {
        t.remoteClient?.disconnect();
      }
    }
    final root = _rootPath.isNotEmpty ? _rootPath : '/';
    if (_enableSplitScreen) {
      // 双窗口：关闭所有标签并新建两个标签页（左、右各一）
      _tabs = [
        FolderTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          currentPath: root,
        ),
        FolderTab(
          id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
          currentPath: root,
        ),
      ];
      _activeTabIndex = 0;
      _activePaneIndex = 0;
      _paneTabIndexes[0] = 0;
      _paneTabIndexes[1] = 1;
      _persistTabs();
      notifyListeners();
      loadDirectoryForTab(0, _tabs[0].currentPath, showLoading: false);
      loadDirectoryForTab(1, _tabs[1].currentPath, showLoading: false);
    } else {
      // 单窗口：仅保留一个标签页（已新建）
      _tabs = [
        FolderTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          currentPath: root,
        ),
      ];
      _activeTabIndex = 0;
      _activePaneIndex = 0;
      _paneTabIndexes[0] = 0;
      _paneTabIndexes[1] = 0;
      _persistTabs();
      notifyListeners();
      loadDirectoryForTab(0, _tabs[0].currentPath, showLoading: false);
    }
  }

  void duplicateActiveTab() {
    if (_tabs.isEmpty) return;
    final active = activeTab;
    final dup = FolderTab(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      currentPath: active.currentPath,
      currentFiles: List.from(active.currentFiles),
      isRestrictedMode: active.isRestrictedMode,
      needsPermission: active.needsPermission,
      useRootMode: active.useRootMode,
      useShizukuMode: active.useShizukuMode,
      isRootAvailable: active.isRootAvailable,
      scrollPositions: Map.from(active.scrollPositions),
      // 复制的标签页不继承 pinned 状态，否则用户无法通过双击关闭它
      isPinned: false,
      isRemote: active.isRemote,
      remoteClient: active.remoteClient,
      remoteConnection: active.remoteConnection,
      pathHistory: List<String>.from(active.pathHistory),
      historyIndex: active.historyIndex,
    );
    if (isSplitMultiTabActive) {
      // 双窗口多标签：复制为独立标签页，交给**未聚焦**的 pane 显示，
      // 已激活标签保持窗口位置不变。
      _tabs.add(dup);
      _placeTabInInactivePane(_tabs.length - 1);
    } else if (enableSplitScreen && _tabs.length >= 2) {
      // 双窗口未启用多标签：复制激活 tab 到未激活的 pane（索引 0 或 1），
      // 而不是新增 tab（否则 tabs 数量 > 2，PaneBrowser 看不到新增的 tab）
      final inactiveIndex = _activeTabIndex == 0 ? 1 : 0;
      // 如果未激活 pane 是被钉住的，不覆盖
      if (_tabs[inactiveIndex].isPinned) {
        _tabs.add(dup);
        _activeTabIndex = _tabs.length - 1;
      } else {
        _tabs[inactiveIndex] = dup;
        _activeTabIndex = inactiveIndex;
      }
    } else {
      _tabs.add(dup);
      _activeTabIndex = _tabs.length - 1;
    }
    _persistTabs();
    notifyListeners();
  }

  void togglePinTab(int index) {
    if (index >= 0 && index < _tabs.length) {
      _tabs[index].isPinned = !_tabs[index].isPinned;
      _persistTabs();
      notifyListeners();
    }
  }

  void duplicateTab(int index) {
    if (index >= 0 && index < _tabs.length) {
      final tab = _tabs[index];
      final dup = FolderTab(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        currentPath: tab.currentPath,
        currentFiles: List.from(tab.currentFiles),
        isRestrictedMode: tab.isRestrictedMode,
        needsPermission: tab.needsPermission,
        useRootMode: tab.useRootMode,
        useShizukuMode: tab.useShizukuMode,
        isRootAvailable: tab.isRootAvailable,
        scrollPositions: Map.from(tab.scrollPositions),
        isPinned: tab.isPinned,
        pathHistory: List<String>.from(tab.pathHistory),
        historyIndex: tab.historyIndex,
      );
      _tabs.insert(index + 1, dup);
      _activeTabIndex = index + 1;
      _persistTabs();
      notifyListeners();
    }
  }

  void setActiveTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    if (isSplitMultiTabActive) {
      // 双窗口多标签：统一遵循「已激活标签保持窗口位置不变，未激活一侧窗口被顶替」。
      // 1) 点击的标签已在聚焦 pane 显示（即它就是当前激活标签）→ 无需变动；
      // 2) 点击的标签正显示在未聚焦的 pane → 只把焦点移过去，两侧窗口内容原位不动；
      // 3) 点击的标签未被任何 pane 显示 → 交给未聚焦的 pane 顶替显示，并把焦点切过去。
      final otherPane = _activePaneIndex == 0 ? 1 : 0;
      if (index == _paneTabIndexes[_activePaneIndex]) {
        // 情形 1：已是当前激活标签，保持原状
        _activeTabIndex = index;
      } else if (index == _paneTabIndexes[otherPane]) {
        // 情形 2：显示在另一侧窗口，仅转移焦点，两侧内容都保持原位
        if (index != _activeTabIndex) clearSelection();
        _activePaneIndex = otherPane;
        _activeTabIndex = index;
      } else {
        // 情形 3：当前未显示，交给未聚焦的 pane 顶替（已激活标签位置不变）
        clearSelection();
        _placeTabInInactivePane(index);
      }
      _persistTabs();
      notifyListeners();
      // 切过去的标签页可能是恢复出来的（从未列举过内容），补一次列举，
      // 否则双窗口下该窗口是一片空白。
      ensureTabContentLoaded(_activeTabIndex);
      return;
    }
    if (index != _activeTabIndex) {
      clearSelection();
    }
    _activeTabIndex = index;
    _persistTabs();
    notifyListeners();
    // 恢复出来的标签页（记住上次打开文件夹）只有第一个在 init 里列举过，
    // 其余切过去时补列举，避免「不显示内容、要手动下拉刷新」。
    ensureTabContentLoaded(_activeTabIndex);
  }

  /// 关闭标签页后修正 pane → 标签页的映射：
  /// 索引整体前移，并为失去内容的 pane 重新分配一个未被占用的标签页。
  void _remapPaneIndexesAfterRemove(int removedIndex) {
    if (_tabs.isEmpty) {
      _activeTabIndex = 0;
      _paneTabIndexes[0] = 0;
      _paneTabIndexes[1] = 0;
      return;
    }
    final maxIndex = _tabs.length - 1;
    for (int i = 0; i < _paneTabIndexes.length; i++) {
      final v = _paneTabIndexes[i];
      if (v == removedIndex) {
        _paneTabIndexes[i] = _findFreeTabIndex(i);
      } else if (v > removedIndex) {
        _paneTabIndexes[i] = v - 1;
      }
    }
    // 两个 pane 不允许指向同一个标签页
    if (_paneTabIndexes[0] == _paneTabIndexes[1] && maxIndex > 0) {
      _paneTabIndexes[1] = _findFreeTabIndex(1);
    }
    for (int i = 0; i < _paneTabIndexes.length; i++) {
      _paneTabIndexes[i] = _paneTabIndexes[i].clamp(0, maxIndex);
    }
    _activeTabIndex = _paneTabIndexes[_activePaneIndex].clamp(0, maxIndex);
  }

  /// 为 [forPane] 找一个未被另一个 pane 占用的标签页索引。
  int _findFreeTabIndex(int forPane) {
    final other = forPane == 0 ? 1 : 0;
    final used = (other >= 0 && other < _paneTabIndexes.length)
        ? _paneTabIndexes[other]
        : -1;
    if (_tabs.isEmpty) return 0;
    for (int i = 0; i < _tabs.length; i++) {
      if (i != used) return i;
    }
    return 0;
  }

  /// 双窗口多标签：把 [index] 交给当前**未聚焦**的 pane 显示（顶替该 pane 原有
  /// 的标签页），并把焦点切到该 pane；原本已激活（聚焦）的标签页则保持其窗口
  /// 位置不变。
  ///
  /// 这是「新建标签页 / 切换到当前未显示的标签页」的统一行为：新标签顶替的是
  /// **未激活**那一侧窗口，已激活一侧原地不动。
  void _placeTabInInactivePane(int index) {
    if (index < 0 || index >= _tabs.length) return;
    final inactivePane = _activePaneIndex == 0 ? 1 : 0;
    _paneTabIndexes[inactivePane] = index;
    _activePaneIndex = inactivePane;
    _activeTabIndex = index;
  }

  /// 标签页持久化防抖：快速连续导航（前进/后退/切目录）时每次导航都会触发
  /// _persistTabs，jsonEncode + SharedPreferences 写盘成串冗余。这里合并
  /// 500ms 内的连续调用为一次写入；应用被杀时的损失仅为最近 500ms 的
  /// 导航位置，可接受。
  Timer? _persistTabsDebounce;

  void _persistTabs() {
    _persistTabsDebounce?.cancel();
    _persistTabsDebounce = Timer(const Duration(milliseconds: 500), () {
      _persistTabsNow();
    });
  }

  void _persistTabsNow() {
    final list = _tabs
        .map(
          (t) => {
            'id': t.id,
            'currentPath': t.currentPath,
            'isPinned': t.isPinned,
            'isActive': _tabs.isNotEmpty && t.id == activeTab.id,
            'paneIndex': _enableSplitScreen ? (_tabs.indexOf(t) == paneTabIndex(0) ? 0 : (_tabs.indexOf(t) == paneTabIndex(1) ? 1 : -1)) : -1,
            if (t.remoteConnection != null) 'remoteConnectionId': t.remoteConnection!.id,
            // 持久化每个标签页的导航历史，避免重启后「后退/前进」全部变灰
            // （v1.1.41 只存了 currentPath，恢复后历史栈为空）。
            'pathHistory': t.pathHistory.take(60).toList(),
            'historyIndex': t.historyIndex,
          },
        )
        .toList();
    PreferencesService.saveSavedTabs(list);
  }

  // --- Active Tab Delegations ---
  // currentFiles 过滤结果缓存：一次 build 里 directory_screen 会调用该 getter
  // 多次，过滤模式下每次全表 where().toList() 复制是 O(n)。以「源列表引用 +
  // 过滤版本号」为失效条件（currentFiles 总是整体替换，无原地修改）。
  List<FileItemModel>? _filteredFilesCacheSource;
  int? _filteredFilesCacheVersion;
  List<FileItemModel>? _filteredFilesCacheResult;

  List<FileItemModel> get currentFiles {
    final items = activeTab.currentFiles;
    if (_categoryFilter.isEmpty) return items;
    final version = _categoryFilterVersion;
    if (identical(_filteredFilesCacheSource, items) &&
        _filteredFilesCacheVersion == version &&
        _filteredFilesCacheResult != null) {
      return _filteredFilesCacheResult!;
    }
    final result = items
        .where((f) => matchesAnyCategory(_categoryFilter, f) != false)
        .toList();
    _filteredFilesCacheSource = items;
    _filteredFilesCacheVersion = version;
    _filteredFilesCacheResult = result;
    return result;
  }

  /// 返回某标签在界面上应展示的文件列表：在原始列表基础上套用「按类别过滤」。
  /// 文件夹始终保留以便继续导航，仅对文件按已选类别集合筛选。单/双窗口共用
  /// 同一全局 [_categoryFilter]，因此两个面板都会同步过滤，无需重新加载目录。
  /// 过滤结果按「源列表引用 + 过滤版本号」缓存（与 currentFiles getter 同款）：
  /// pane_browser 每次 build 都调用，数千文件 × 高频 notify 下无缓存的
  /// where().toList() 是 O(n) 扫描 + 整表分配。
  final Map<String, (List<FileItemModel>, int, List<FileItemModel>)>
  _displayFilesCache = {};

  List<FileItemModel> getDisplayFilesForTab(FolderTab tab) {
    final items = tab.currentFiles;
    if (_categoryFilter.isEmpty) return items;
    final version = _categoryFilterVersion;
    final cached = _displayFilesCache[tab.id];
    if (cached != null && identical(cached.$1, items) && cached.$2 == version) {
      return cached.$3;
    }
    final result = items
        .where((f) => matchesAnyCategory(_categoryFilter, f) != false)
        .toList();
    _displayFilesCache[tab.id] = (items, version, result);
    return result;
  }

  String get currentPath => activeTab.currentPath;
  bool get isLoading => activeTab.isLoading;
  bool get isRestrictedMode => activeTab.isRestrictedMode;
  bool get needsPermission => activeTab.needsPermission;
  bool get useRootMode => activeTab.useRootMode;
  bool get useShizukuMode => activeTab.useShizukuMode;
  bool get isRootAvailable => activeTab.isRootAvailable;
  Set<String> get selectedPaths => activeTab.selectedPaths;
  bool get isSelectionMode => selectedPaths.isNotEmpty;

  // 路径栏手动编辑态（跨组件共享，供 home_screen 返回键判断是否停留在浏览页）
  bool _isPathEditing = false;
  bool get isPathEditing => _isPathEditing;
  void setPathEditing(bool value) => _isPathEditing = value;
  void exitPathEditing() => _isPathEditing = false;

  // --- Global Clipboard (multi-task) ---
  // 每次复制/剪切 = 一个任务（ClipboardTask），追加进 _clipboardTasks（上限 20，
  // 超出自动移除最旧）。面板按任务分组展示、任务间用分割线区分；粘贴时可指定
  // 某个任务单独粘贴（issue #36：多次复制/剪切累计存放，到目标处选择任务粘贴）。
  //
  // 粘贴链路（_pasteFileToTab 及其下游）仍读取「活动剪贴板」字段
  // （_clipboardPaths/_isCut/_isRemoteClipboard/_remoteClipboardItems/...），
  // 该字段始终等于最新任务；指定任务粘贴时先把目标任务载入活动字段再粘贴。
  static const int _maxClipboardTasks = 20;
  final List<ClipboardTask> _clipboardTasks = [];

  final List<String> _clipboardPaths = [];
  bool _isCut = false;
  String? _sourceArchiveForCut;
  List<String>? _internalSourcePathsForCut;

  // Remote Clipboard support（活动字段）
  bool _isRemoteClipboard = false;
  final List<RemoteFileItem> _remoteClipboardItems = [];
  NetworkConnectionModel? _remoteClipboardConnection;

  List<ClipboardTask> get clipboardTasks => List.unmodifiable(_clipboardTasks);
  bool get hasClipboard => _clipboardTasks.isNotEmpty;
  List<String> get clipboardPaths => _clipboardPaths;
  bool get isCut => _isCut;
  bool get isRemoteClipboard => _isRemoteClipboard;
  List<RemoteFileItem> get remoteClipboardItems => _remoteClipboardItems;
  NetworkConnectionModel? get remoteClipboardConnection =>
      _remoteClipboardConnection;

  /// 把任务载入「活动剪贴板」字段（粘贴链路读取这些字段）。
  void _loadTaskIntoActive(ClipboardTask task) {
    _clipboardPaths
      ..clear()
      ..addAll(task.paths);
    _isRemoteClipboard = task.isRemote;
    _remoteClipboardItems.clear();
    if (task.isRemote) {
      _remoteClipboardItems.addAll(task.remoteItems ?? const []);
    }
    _remoteClipboardConnection = task.remoteConnection;
    _isCut = task.isCut;
    _sourceArchiveForCut = task.sourceArchive;
    _internalSourcePathsForCut = task.internalSourcePaths;
  }

  /// 只清「活动剪贴板」字段，不动任务列表（粘贴链路内部清理用；
  /// 任务移除由 pasteClipboardTask / pasteFile 包装层统一处理）。
  void _clearActiveClipboard() {
    _clipboardPaths.clear();
    _isRemoteClipboard = false;
    _remoteClipboardItems.clear();
    _remoteClipboardConnection = null;
    _isCut = false;
    _sourceArchiveForCut = null;
    _internalSourcePathsForCut = null;
  }

  void _appendTask(ClipboardTask task) {
    _clipboardTasks.add(task);
    if (_clipboardTasks.length > _maxClipboardTasks) {
      _clipboardTasks.removeAt(0);
    }
    _loadTaskIntoActive(task);
    notifyListeners();
  }

  void setClipboard(
    List<String> paths, {
    required bool isCut,
    String? sourceArchive,
    List<String>? internalSourcePaths,
  }) {
    _appendTask(
      ClipboardTask(
        paths: List.of(paths),
        isCut: isCut,
        sourceArchive: sourceArchive,
        internalSourcePaths: internalSourcePaths,
        isRemote: false,
      ),
    );
  }

  void setRemoteClipboard(
    List<RemoteFileItem> items, {
    required bool isCut,
    required NetworkConnectionModel connection,
  }) {
    _appendTask(
      ClipboardTask(
        paths: const [],
        isCut: isCut,
        isRemote: true,
        remoteItems: List.of(items),
        remoteConnection: connection,
      ),
    );
  }

  /// 移除指定任务；若移除的是活动任务，活动字段回退到最新任务。
  void removeClipboardTask(int index) {
    if (index < 0 || index >= _clipboardTasks.length) return;
    _clipboardTasks.removeAt(index);
    if (_clipboardTasks.isNotEmpty) {
      _loadTaskIntoActive(_clipboardTasks.last);
    } else {
      _clearActiveClipboard();
    }
    notifyListeners();
  }

  void clearClipboard() {
    _clipboardTasks.clear();
    _clearActiveClipboard();
    notifyListeners();
  }

  /// 剪切本地文件到远程后，刷新来源本地目录。
  /// 精确匹配 currentPath == 源目录 的本地 tab 并重新加载，使被移动的
  /// 原文件立即从来源浏览器消失（无需手动刷新）。
  Future<void> refreshLocalSourceAfterCut(List<String> sourcePaths) async {
    if (sourcePaths.isEmpty) return;
    // 剪切完成后即时裁剪媒体列表，防止分类页残留已移走的文件
    MediaProvider.instance?.pruneDeletedMediaPaths(sourcePaths);
    final sourceDir = p.dirname(sourcePaths.first);
    for (int i = 0; i < _tabs.length; i++) {
      if (!_tabs[i].isRemote && _tabs[i].currentPath == sourceDir) {
        try {
          await loadDirectoryForTab(
            i,
            sourceDir,
            showLoading: false,
            clearCache: true,
          );
        } catch (e) {
          debugPrint('Failed to refresh local source tab: $e');
        }
        break;
      }
    }
  }

  final Set<String> _highlightedPaths = {};
  Set<String> get highlightedPaths => _highlightedPaths;

  final Set<String> _forceHighlightedPaths = {};
  Set<String> get forceHighlightedPaths => _forceHighlightedPaths;

  bool _shouldScrollToHighlight = false;
  bool get shouldScrollToHighlight => _shouldScrollToHighlight;

  void resetScrollToHighlight() {
    _shouldScrollToHighlight = false;
  }

  void setHighlightedPaths(List<String> paths) {
    _highlightedPaths.clear();
    _highlightedPaths.addAll(paths);
    _forceHighlightedPaths.clear();
    _forceHighlightedPaths.addAll(paths);
    _shouldScrollToHighlight = true;
  }

  Future<void> showFileInLocation(String filePath) async {
    final parentPath = p.dirname(filePath);
    await loadDirectory(parentPath);
    _highlightedPaths.clear();
    _highlightedPaths.add(filePath);
    _forceHighlightedPaths.clear();
    _forceHighlightedPaths.add(filePath);
    _shouldScrollToHighlight = true;
    notifyListeners();
    // 持久高亮：不再用 2s Timer 自动清除。清除时机：
    //   1) 用户加载其它目录（_highlightedPaths.clear() 已在 loadDirectory 路径变化处触发）
    //   2) 用户打开/操作其它文件（openFile 处 _highlightedPaths.clear()）
    //   3) 再次调用 setHighlightedPaths / showFileInLocation 时覆盖
  }

  /// 打开 remote:// 文件所在连接的远程标签页，并定位到其父目录（分类页「查看文件所在位置」用）。
  Future<void> showRemoteFileInLocation(String remotePathStr) async {
    final parts = parseRemotePathParts(remotePathStr);
    if (parts == null) return;
    final conn = NetworkConnectionsService.getConnections()
        .where((c) => c.id == parts[0])
        .firstOrNull;
    if (conn == null) return;
    final client = createRemoteClient(conn);
    try {
      await client.connect();
    } catch (e) {
      debugPrint('[ZenFile] showRemoteFileInLocation connect error: $e');
      return;
    }
    await openRemoteTab(client, conn);
    final parent = _remoteDirname(parts[1]);
    if (parent.isNotEmpty && parent != parts[1]) {
      try {
        await loadDirectory(parent);
      } catch (_) {}
    }
    _highlightedPaths.clear();
    _highlightedPaths.add(remotePathStr);
    _forceHighlightedPaths.clear();
    _forceHighlightedPaths.add(remotePathStr);
    _shouldScrollToHighlight = true;
    notifyListeners();
    // 持久高亮（直到下次加载目录 / / 打开其它文件自动清除，逻辑同 showFileInLocation）
  }

  String _rootPath = '';
  String get rootPath => _rootPath;

  // 路径历史栈已迁移到 FolderTab，双窗口模式下每个 pane 拥有独立的历史，
  // 避免左/右窗口路径混在一起导致“在远程窗口按返回跳到本地路径”的问题。

  /// 是否可“后退”。与 [goBack] 的真实能力保持一致：
  /// - 历史栈中还有上一个位置时（historyIndex > 0）肯定可后退；
  /// - 历史栈已耗尽但当前不在根目录时，[goBack] 会退到父目录，因此也算可后退。
  ///
  /// v1.1.41 只判断 historyIndex > 0，导致「标签页恢复后深层目录下按钮全灰、但
  /// 系统返回键照样能返回」的矛盾表现。
  bool get canGoBack {
    final tab = activeTab;
    if (tab.historyIndex > 0) return true;
    if (tab.isRemote) return true;
    return tab.currentPath.isNotEmpty && tab.currentPath != _rootPath;
  }

  /// 是否可“向上”。基于当前路径：只要不在存储根目录就可导航到父目录。
  /// 参考 Windows 资源管理器：向上 = 进入当前目录的父目录，并记录到历史栈。
  bool get canGoUp {
    final tab = activeTab;
    if (tab.isRemote) return true;
    return tab.currentPath.isNotEmpty && tab.currentPath != _rootPath;
  }

  bool get canGoForward {
    final tab = activeTab;
    return tab.historyIndex >= 0 &&
        tab.historyIndex < tab.pathHistory.length - 1;
  }

  /// 返回 [path] 的父目录（不改变原对象）。'/' 与空串保持自身；本地路径不会
  /// 越过存储根目录。
  String _parentOf(String path) {
    if (path.isEmpty || path == '/') return path;
    // zip:// 虚拟路径：zip 内部逐级向上；压缩包根的上一级就是 zip 文件所在的
    // 真实目录 —— 与「返回/向上」的用户预期一致（goBack 历史栈耗尽、goUp
    // 都经此处）。
    if (path.startsWith('zip://')) {
      final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(path);
      if (internalDir.isEmpty) return p.dirname(zipPath);
      final segs = internalDir.substring(0, internalDir.length - 1).split('/')
        ..removeLast();
      return FileUtils.buildZipVirtualPath(zipPath, segs.join('/'));
    }
    // 远程/远程加密目录：父目录需在「连接根」之上截止，且始终落到合法的
    // `remote://{connId}|{serverPath}`（即便从 cryptremote:// 向上也退回普通远程
    // 视图，避免构造出空服务端路径导致挂载点解析失败 / WebDAV 列目录挂起）。
    if (path.startsWith('remote://') || path.startsWith('cryptremote://')) {
      final remoteParent = _remoteParentPath(path);
      return remoteParent ?? path; // 已到连接根：返回自身（上层据此切到本地 tab）
    }
    final parent = p.dirname(path);
    var resolved = parent.isEmpty ? '/' : parent;
    // Windows：盘符根（如 'D:\'）的上一级是虚拟「此电脑」根 '/'。
    // p（windows 风格上下文）对盘符根的 dirname 是其自身，不拦截会卡死在盘符根。
    if (Platform.isWindows && RegExp(r'^[A-Za-z]:[\\/]?$').hasMatch(resolved)) {
      return '/';
    }
    // 本地路径越过根目录（如 /storage/emulated/0 → /storage/emulated）时回到自身
    if (!activeTab.isRemote && resolved.length < _rootPath.length) return path;
    return resolved;
  }

  /// 计算远程/远程加密虚拟路径的「父目录可导航路径」。
  ///
  /// 规则：截掉 `|` 后的服务端路径求 dirname；若已到连接根（dirname 为 `/` 或空），
  /// 返回普通远程根 `remote://{connId}|/`（绝不返回空服务端路径的 cryptremote://，
  /// 否则 `_buildRemoteMountForPath` 会返回 null、列目录抛错）。
  /// 从 `cryptremote://` 向上一律落到普通 `remote://`，让浏览层自动识别视图接管。
  ///
  /// 返回 null 仅当路径不含 `|`（非远程路径），调用方应自行兜底。
  static String? _remoteParentPath(String path) {
    final barIdx = path.indexOf('|');
    if (barIdx < 0) return null;
    final schemePart = path.substring(
      0,
      barIdx,
    ); // 'remote://connId' / 'cryptremote://connId'
    final at = schemePart.indexOf('://');
    if (at < 0) return null;
    final connId = schemePart.substring(at + 3);
    final serverPath = path.substring(barIdx + 1);
    final parentServer = p.posix.dirname(serverPath.isEmpty ? '/' : serverPath);
    if (parentServer == '/' || parentServer.isEmpty) {
      return 'remote://$connId|/';
    }
    return 'remote://$connId|$parentServer';
  }

  /// 测试访问器：暴露 [_remoteParentPath] 的路径计算，供导航回归测试使用
  /// （远程加解密后「向上/返回」需落在合法 `remote://` 路径，否则会冻结）。
  @visibleForTesting
  static String? remoteParentPathForTest(String path) =>
      _remoteParentPath(path);

  /// 公开访问器：[path] 的「父级可导航路径」，zip:// 感知（内部委托 [_parentOf]）。
  ///
  /// 供浏览页 `...` 返回父目录项、双窗格向上按钮等**自行用 p.dirname 计算父目录**
  /// 的 UI 使用：对 zip:// 虚拟路径 p.dirname 会切坏虚拟路径（丢 `|` 后的内部
  /// 目录或破坏尾斜杠），必须走这里。
  String navigationParentPath(String path) => _parentOf(path);

  /// 返回当前 tab 的“根路径”：远程取连接自身的 rootPath（如 SMB/WebDAV 共享
  /// 根可能非 '/'），兜底为 '/'；本地为存储根目录。
  String get _activeTabRoot {
    final tab = activeTab;
    if (!tab.isRemote) return _rootPath;
    final rp = tab.remoteConnection?.rootPath;
    return (rp != null && rp.isNotEmpty) ? rp : '/';
  }

  /// 公开访问器：当前 tab 的「根路径」。
  ///
  /// 远程连接的根**可能不是 `/`**（例如 WebDAV 连接把 `192.168.100.1:5244/dav`
  /// 里的 `/dav` 存成 `rootPath`）。UI（面包屑等）若一律把根当成 `/`，点根段就会
  /// 请求到连接范围之外（`http://host/` 而不是 `http://host/dav/`）→ 回不去
  /// （用户反馈：WebDAV「点面包屑 dav 无法返回网盘列表」）。
  String get activeRootPath => _activeTabRoot;

  /// 面包屑「标签 + 目标路径」计算（纯函数：UI 与回归测试共用）。
  ///
  /// [remoteRoot] 为当前标签页的根：远程＝连接的 rootPath（**可能非 `/`**，例如
  /// WebDAV 把 `192.168.100.1:5244/dav` 的 `/dav` 存成 rootPath），本地＝`/`。
  /// 远程时一律以连接根为起点逐段累加，**绝不生成 `/` 目标**——否则点根段会请求到
  /// 连接范围之外（`http://host/` 而非 `http://host/dav/`）→ 回不去
  ///（用户反馈：WebDAV「点面包屑 dav 无法返回网盘列表」）。
  ///
  /// 公开而非 `@visibleForTesting`：UI（`directory_screen`）与回归测试都要用它，
  /// 标注 `@visibleForTesting` 会让生产代码的调用被判成
  /// `invalid_use_of_visible_for_testing_member`（analyze 里的 warning，只允许测试用）。
  static ({List<String> labels, List<String> targets}) breadcrumbPaths({
    required String currentPath,
    required bool isRemoteTab,
    required String remoteRoot,
    String connName = '',
    String rootLabel = 'Root',

    /// 仅用于本地分支 **labels** 的显示路径。
    ///
    /// 冲突场景（密文目录与重建的同名明文目录并存）下 currentPath 会是
    /// **密文物理路径**（如 `/DCIM/jX0p4…`，plainNameClash 条目直达），面包屑
    /// 直接分段会显示一串密文。传入其解密后的虚拟路径（与 currentPath **段数
    /// 一致**，只是逐段换名）即可让 labels 显示明文名。targets 始终由
    /// [currentPath] 计算 —— 导航必须继续走物理路径：虚拟路径会被
    /// `resolvePhysicalPath` 的「明文已存在」短路劫持到明文目录上。
    String? displayPath,
  }) {
    final bool isRemotePath =
        currentPath.startsWith('remote://') ||
        currentPath.startsWith('cryptremote://');

    // zip:// 虚拟路径：面包屑 = 压缩包文件名 + 各级内部目录，目标统一为合法
    // 的 zip:// 虚拟路径。若按 '/' 直接切分 currentPath 会得到 'zip:'、
    // '/a/b.zip|sub' 这类垃圾段（点进去被 zip 分支之外的逻辑吞掉或报错）。
    if (currentPath.startsWith('zip://')) {
      final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(currentPath);
      final zipName = p.basename(zipPath);
      final segs = internalDir.split('/').where((n) => n.isNotEmpty).toList();
      return (
        labels: [zipName, ...segs],
        targets: [
          FileUtils.buildZipVirtualPath(zipPath, ''),
          for (int k = 0; k < segs.length; k++)
            FileUtils.buildZipVirtualPath(
              zipPath,
              segs.sublist(0, k + 1).join('/'),
            ),
        ],
      );
    }

    var root = '/';
    if (isRemoteTab) {
      root = remoteRoot;
      if (root.isEmpty) root = '/';
      if (!root.startsWith('/')) root = '/$root';
      if (root.length > 1 && root.endsWith('/')) {
        root = root.substring(0, root.length - 1);
      }
    }
    final String suffix = root == '/' ? '' : root;

    String rel(String abs) {
      if (suffix.isEmpty) return abs;
      if (abs == suffix) return '';
      if (abs.startsWith('$suffix/')) return abs.substring(suffix.length);
      return abs;
    }

    if (isRemoteTab && isRemotePath) {
      final barIdx = currentPath.indexOf('|');
      final prefix = currentPath.substring(0, barIdx + 1);
      final serverPath = currentPath.substring(barIdx + 1);
      final segs = rel(
        serverPath,
      ).split('/').where((n) => n.isNotEmpty).toList();
      return (
        labels: [
          if (connName.isNotEmpty)
            connName
          else
            currentPath.substring(0, barIdx),
          ...segs,
        ],
        targets: [
          '$prefix${suffix.isEmpty ? '/' : suffix}',
          for (int k = 0; k < segs.length; k++)
            '$prefix${suffix.isEmpty ? '' : suffix}/${segs.sublist(0, k + 1).join('/')}',
        ],
      );
    }
    if (isRemoteTab && !isRemotePath) {
      final segs = rel(
        currentPath,
      ).split('/').where((n) => n.isNotEmpty).toList();
      return (
        labels: [
          if (connName.isNotEmpty)
            connName
          else if (suffix.isEmpty)
            rootLabel
          else
            suffix.split('/').last,
          ...segs,
        ],
        targets: [
          root,
          for (int k = 0; k < segs.length; k++)
            '${suffix.isEmpty ? '' : suffix}/${segs.sublist(0, k + 1).join('/')}',
        ],
      );
    }
    // Windows 本地路径：根是虚拟「此电脑」（'/'），盘符是第一段。
    // 不能走下方 POSIX 切分 —— 'D:\admin\Documents' 按 '/' 切是一整段，
    // 且目标会拼出 '/D:\...' 的污染路径（前导斜杠导致 exists 失败坠入受限模式）。
    // 这里按 [\\/]+ 分段，目标逐级用 p.windows.join 生成真实可导航路径。
    if (!isRemoteTab && RegExp(r'^[A-Za-z]:').hasMatch(currentPath)) {
      final segs = currentPath
          .split(RegExp(r'[\\/]+'))
          .where((n) => n.isNotEmpty)
          .toList();
      if (segs.isEmpty) {
        return (labels: [rootLabel], targets: ['/']);
      }
      var acc = '${segs.first}\\';
      final targets = <String>['/', acc];
      for (int k = 1; k < segs.length; k++) {
        acc = p.windows.join(acc, segs[k]);
        targets.add(acc);
      }
      return (labels: [rootLabel, ...segs], targets: targets);
    }
    // 本地路径：以 `/` 为根逐段累加。
    //
    // ⚠️ 标签与目标**必须一一对应**：UI 用 `List.generate(labels.length)` 并按同一
    // 下标取 `targets[index]`。历史上这里 labels 比 targets 少一项（`/` 那一段没配
    // 标签），于是**每个标签都错位指向上一层**路径 —— 用户反馈的
    // 「打开 /storage/emulated/0 的子目录时，点面包屑 `0` 跳到 /storage/emulated」
    // 就是这么来的（`0` 取到了「/storage/emulated」那格目标）。
    // displayPath 与 currentPath 段数一致（逐段解密不改结构），labels/targets
    // 仍一一对应。
    final segs = (displayPath ?? currentPath)
        .split('/')
        .where((n) => n.isNotEmpty)
        .toList();
    return (
      labels: [rootLabel, ...segs],
      targets: [
        '/',
        for (int k = 0; k < segs.length; k++)
          '/${segs.sublist(0, k + 1).join('/')}',
      ],
    );
  }

  /// 高亮刚刚离开的目录，2 秒后自动取消高亮（返回/导航时的视觉反馈）。
  void _highlightExited(String exited) {
    if (exited.isEmpty) return;
    _highlightedPaths.add(exited);
    notifyListeners();
    Timer(const Duration(milliseconds: 2000), () {
      if (_highlightedPaths.remove(exited)) notifyListeners();
    });
  }

  void _pushPathToHistory(String path) {
    final tab = activeTab;
    if (path.isEmpty) return;
    // 原地刷新 / 重复加载当前所在位置：历史栈完全不动。
    // v1.1.41 会先截断前进历史再判断「是否与末项相同」，导致后退之后随便刷新
    // 一下（下拉、自动重载、排序变更）前进历史就被静默清空，前进按钮莫名变灰。
    if (tab.historyIndex >= 0 &&
        tab.historyIndex < tab.pathHistory.length &&
        tab.pathHistory[tab.historyIndex] == path) {
      return;
    }
    // 如果当前不是历史栈的最后一个，截断后面的历史（用户从中间位置导航到新路径）
    if (tab.historyIndex < tab.pathHistory.length - 1) {
      tab.pathHistory.removeRange(tab.historyIndex + 1, tab.pathHistory.length);
    }
    // 如果路径与当前最后一个不同，才添加
    if (tab.pathHistory.isEmpty || tab.pathHistory.last != path) {
      tab.pathHistory.add(path);
    }
    tab.historyIndex = tab.pathHistory.length - 1;
    // 限制历史长度，避免长时间使用无上限增长（同时持久化体积也受控）
    const int maxHistory = 60;
    if (tab.pathHistory.length > maxHistory) {
      final removeCount = tab.pathHistory.length - maxHistory;
      tab.pathHistory.removeRange(0, removeCount);
      tab.historyIndex = (tab.historyIndex - removeCount)
          .clamp(0, tab.pathHistory.length - 1)
          .toInt();
    }
  }

  /// 历史栈耗尽时的「后退到父目录」：把父目录插到当前位置**之前**，而不是追加到
  /// 末尾。这样继续后退会一直向上，且「前进」能回到刚才的子目录，符合资源管理器
  /// 的往返语义。v1.1.41 用 recordHistory:true 直接加载父目录，等于追加一条新历史
  /// 并截断前进栈，会退化成「后退到父目录后再后退又回到子目录」的乒乓现象。
  void _pushParentBeforeCurrent(String parent) {
    final tab = activeTab;
    if (tab.pathHistory.isEmpty) {
      if (tab.currentPath.isNotEmpty) tab.pathHistory.add(tab.currentPath);
      tab.historyIndex = 0;
    }
    if (tab.historyIndex < 0) tab.historyIndex = 0;
    if (tab.historyIndex >= tab.pathHistory.length) {
      tab.pathHistory.add(parent);
      tab.historyIndex = tab.pathHistory.length - 1;
      return;
    }
    // 历史栈当前位置与真实当前路径不一致（如标签页恢复后）时，先补齐当前路径
    if (tab.pathHistory[tab.historyIndex] != tab.currentPath) {
      tab.pathHistory.insert(tab.historyIndex + 1, tab.currentPath);
    }
    tab.pathHistory.insert(tab.historyIndex, parent);
    // historyIndex 不变，插入后即指向父目录
  }

  /// 后退：回到导航历史栈中的上一个位置（参考 Windows 资源管理器）。
  ///
  /// 与「向上」不同：后退是基于浏览历史的时间线回退，不一定是父目录。
  /// 例如：从 /A 进入 /A/B/C，后退 → /A/B；再后退 → /A。
  ///
  /// 历史栈为空时回退到旧行为（导航到父目录），保证边界情况下仍可用。
  ///
  /// 返回值：true 表示已执行一次导航；false 表示已无可后退位置。
  Future<bool> goBack() async {
    final tab = activeTab;
    // 优先走历史栈后退
    if (tab.historyIndex > 0) {
      tab.historyIndex--;
      final prevPath = tab.pathHistory[tab.historyIndex];
      final exited = tab.currentPath;
      await loadDirectory(prevPath, showLoading: false, recordHistory: false);
      _highlightExited(exited);
      notifyListeners();
      return true;
    }
    // 历史栈为空时回退到旧行为：导航到父目录
    if (tab.isRemote) {
      if (tab.currentPath == _activeTabRoot) {
        return _switchToLocalTabOrRoot();
      }
      final parent = _parentOf(tab.currentPath);
      if (parent != tab.currentPath) {
        final exited = tab.currentPath;
        _pushParentBeforeCurrent(parent);
        await loadDirectory(parent, showLoading: false, recordHistory: false);
        _highlightExited(exited);
        return true;
      }
      return _switchToLocalTabOrRoot();
    } else {
      if (tab.currentPath.isEmpty || tab.currentPath == _rootPath) {
        return false;
      }
      final parent = _parentOf(tab.currentPath);
      if (parent == tab.currentPath) return false;
      final exited = tab.currentPath;
      _pushParentBeforeCurrent(parent);
      await loadDirectory(parent, showLoading: false, recordHistory: false);
      _highlightExited(exited);
      return true;
    }
  }

  /// 向上：导航到当前目录的父目录，并记录到历史栈（参考 Windows 资源管理器）。
  ///
  /// 与「后退」不同：向上总是进入父目录， regardless of 浏览历史。
  /// 向上操作会将父目录加入历史栈，因此之后可以用「后退」回到当前目录。
  ///
  /// 返回值：true 表示已执行一次导航；false 表示已在根目录无法向上。
  Future<bool> goUp() async {
    final tab = activeTab;
    if (tab.isRemote) {
      if (tab.currentPath == _activeTabRoot) {
        return _switchToLocalTabOrRoot();
      }
      final parent = _parentOf(tab.currentPath);
      if (parent != tab.currentPath) {
        final exited = tab.currentPath;
        await loadDirectory(parent, showLoading: false, recordHistory: true);
        _highlightExited(exited);
        return true;
      }
      return _switchToLocalTabOrRoot();
    } else {
      if (tab.currentPath.isEmpty || tab.currentPath == _rootPath) {
        return false;
      }
      final parent = _parentOf(tab.currentPath);
      if (parent == tab.currentPath) return false;
      final exited = tab.currentPath;
      await loadDirectory(parent, showLoading: false, recordHistory: true);
      _highlightExited(exited);
      return true;
    }
  }

  /// 在远程根目录按返回时，切换到本地浏览 tab（定位到其当前目录），实现
  /// “远程根目录返回 → 本地根目录”的导航体验。若没有本地 tab 则返回 false
  /// （交由上层按原逻辑处理，例如切换到分类页）。
  Future<bool> _switchToLocalTabOrRoot() async {
    for (int i = 0; i < _tabs.length; i++) {
      if (!_tabs[i].isRemote) {
        _activeTabIndex = i;
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  Future<bool> goForward() async {
    if (!canGoForward) return false;
    final tab = activeTab;
    // 前进历史索引
    tab.historyIndex++;
    final nextPath = tab.pathHistory[tab.historyIndex];
    await loadDirectory(nextPath, showLoading: false, recordHistory: false);
    notifyListeners();
    return true;
  }

  void saveScrollOffset(String path, double offset) {
    if (path.isNotEmpty) {
      activeTab.scrollPositions[path] = offset;
    }
  }

  double getSavedScrollOffset(String path) {
    return activeTab.scrollPositions[path] ?? 0.0;
  }

  List<StorageVolume> _storageVolumes = [];
  List<StorageVolume> get storageVolumes => _storageVolumes;

  int _totalStorageBytes = 0;
  int _usedStorageBytes = 0;
  int _rawTotalStorageBytes = 0;
  int _rawUsedStorageBytes = 0;

  int get totalStorageBytes => _totalStorageBytes;
  int get usedStorageBytes => _usedStorageBytes;
  int get rawTotalStorageBytes => _rawTotalStorageBytes;
  int get rawUsedStorageBytes => _rawUsedStorageBytes;
  double get storageUsedPercentage =>
      _totalStorageBytes == 0 ? 0.0 : (_usedStorageBytes / _totalStorageBytes);
  double get rawStorageUsedPercentage => _rawTotalStorageBytes == 0
      ? 0.0
      : (_rawUsedStorageBytes / _rawTotalStorageBytes);

  Future<void> updateStorageSpace() async {
    final space = await RootShizukuService.getStorageSpace();
    if (space != null) {
      final rawTotal = space['totalBytes'] ?? 0;
      final rawUsed = space['usedBytes'] ?? 0;

      _rawTotalStorageBytes = rawTotal;
      _rawUsedStorageBytes = rawUsed;

      if (rawTotal > 0) {
        final double rawTotalGb = rawTotal / (1024 * 1024 * 1024);
        double marketingGb = rawTotalGb;

        if (rawTotalGb <= 8) {
          marketingGb = 8.0;
        } else if (rawTotalGb <= 16) {
          marketingGb = 16.0;
        } else if (rawTotalGb <= 32) {
          marketingGb = 32.0;
        } else if (rawTotalGb <= 64) {
          marketingGb = 64.0;
        } else if (rawTotalGb <= 128) {
          marketingGb = 128.0;
        } else if (rawTotalGb <= 256) {
          marketingGb = 256.0;
        } else if (rawTotalGb <= 512) {
          marketingGb = 512.0;
        } else if (rawTotalGb <= 1024) {
          marketingGb = 1024.0;
        } else if (rawTotalGb <= 2048) {
          marketingGb = 2048.0;
        } else {
          marketingGb = rawTotalGb.roundToDouble();
        }

        final int marketingTotalBytes = (marketingGb * 1024 * 1024 * 1024)
            .toInt();
        final int systemReservedBytes = marketingTotalBytes - rawTotal;
        final int adjustedUsedBytes = rawUsed + systemReservedBytes;

        _totalStorageBytes = marketingTotalBytes;
        _usedStorageBytes = adjustedUsedBytes;
        PreferencesService.saveCachedTotalStorage(marketingTotalBytes);
        PreferencesService.saveCachedUsedStorage(adjustedUsedBytes);
      } else {
        _totalStorageBytes = 0;
        _usedStorageBytes = 0;
      }

      // Query/calculate space for all volumes
      for (var vol in _storageVolumes) {
        if (vol.isInternal) {
          vol.totalBytes = _rawTotalStorageBytes;
          vol.usedBytes = _rawUsedStorageBytes;
        } else {
          final volSpace = await RootShizukuService.getStorageSpace(
            path: vol.path,
          );
          if (volSpace != null) {
            vol.totalBytes = volSpace['totalBytes'] ?? 0;
            vol.usedBytes = volSpace['usedBytes'] ?? 0;
          }
        }
      }

      notifyListeners();
    }
  }

  void setRootPath(String path) {
    // 选择本地根目录即意味着退出远程浏览模式，避免本地路径被误路由到远程客户端
    // （曾导致“返回根目录显示空目录，重启才恢复”的问题）。
    if (_tabs.isNotEmpty) exitRemoteMode();
    _rootPath = path;
    if (_tabs.isNotEmpty) {
      activeTab.currentPath = path;
    }
    notifyListeners();
  }

  /// 获取当前激活 pane 的首页目录路径；null 表示未设置
  String? get homeDirectory {
    return _enableSplitScreen
        ? PreferencesService.getHomeDirectoryRight()
        : PreferencesService.getHomeDirectoryLeft();
  }

  /// 获取指定 pane 的首页目录路径
  String? getHomeDirectoryForPane(int tabIndex) {
    return tabIndex == 0
        ? PreferencesService.getHomeDirectoryLeft()
        : PreferencesService.getHomeDirectoryRight();
  }

  /// 将当前激活 pane 当前目录设为首页
  Future<void> setCurrentAsHome() async {
    final path = currentPath;
    if (_activeTabIndex == 0) {
      await PreferencesService.saveHomeDirectoryLeft(path);
    } else {
      await PreferencesService.saveHomeDirectoryRight(path);
    }
    notifyListeners();
  }

  /// 将指定路径设为当前激活 pane 的首页
  /// 如果传入的是文件路径，则使用其父目录
  Future<void> setAsHomeDirectory(String path) async {
    String dirPath = path;
    try {
      if (File(path).existsSync()) {
        dirPath = p.dirname(path);
      }
    } catch (_) {}
    if (_activeTabIndex == 0) {
      await PreferencesService.saveHomeDirectoryLeft(dirPath);
    } else {
      await PreferencesService.saveHomeDirectoryRight(dirPath);
    }
    notifyListeners();
  }

  /// 取消当前激活 pane 的首页设置
  Future<void> clearHomeDirectory() async {
    // 必须传 null（删除 key），存 '' 会被 getHomeDirectory* 读回空串而非 null，
    // 导致「未设置」判定失效（goToHome 等以 != null 判断）。
    if (_activeTabIndex == 0) {
      await PreferencesService.saveHomeDirectoryLeft(null);
    } else {
      await PreferencesService.saveHomeDirectoryRight(null);
    }
    notifyListeners();
  }

  /// 跳转到当前激活 pane 的首页目录
  Future<void> goToHome() async {
    final home = homeDirectory;
    if (home != null) {
      await loadDirectory(home);
    }
  }

  /// 检测所有存储卷（内部存储 + SD 卡 + U 盘/OTG，支持 NTFS/exFAT 等非原生文件系统）。
  /// 优化点：
  /// 1. 反射 API 中 path 为空时从 id 推断路径（如 XXXX-XXXX → /storage/XXXX-XXXX）
  /// 2. 检查 isMounted 状态，只添加已挂载的卷
  /// 3. 即使反射 API 有结果，也继续走回退逻辑合并检测到的卷（修复 U 盘被跳过的问题）
  /// 4. 增强回退逻辑，枚举 /mnt/media_rw/ 目录（部分 ROM U 盘挂载点）
  /// 5. 解析 /proc/mounts（最可靠方式，可检测 NTFS/exFAT/ext4 等非原生文件系统的 U 盘）
  /// 6. 枚举更多常见 U 盘挂载路径（不同 ROM 挂载点不同，如 /mnt/usb_storage、/mnt/udisk 等）
  Future<void> _detectStorageVolumes() async {
    debugPrint(
      '[ZenFile] _detectStorageVolumes: enter (isAndroid=${Platform.isAndroid})',
    );
    final volumes = <StorageVolume>[];
    final seenPaths = <String>{};

    // 华为 EMUI 等 ROM 上 /mnt/sdcard 是内部存储的别名，listSync() 会直接列出
    // Android / Pictures / .config 等普通子目录。若把它当成 U 盘挂载点展开，
    // 每个子目录都会被误报成「USB Drive (xxx)」（2026-11-30 用户实测）。
    // 这里统一拦截已知的内部存储别名及其子路径。
    const internalStorageAliases = <String>[
      '/storage/emulated/0',
      '/storage/emulated',
      '/mnt/sdcard',
      '/sdcard',
      '/storage/sdcard0',
      '/mnt/user/0/primary',
      '/data/media/0',
    ];

    bool isInternalStoragePath(String path) {
      final normalized = p.normalize(path);
      for (final alias in internalStorageAliases) {
        if (normalized == alias || normalized.startsWith('$alias/'))
          return true;
      }
      return false;
    }

    void addVolume(String name, String path, bool isInternal) {
      if (path.isEmpty || seenPaths.contains(path)) return;
      // 非内部卷若落在内部存储路径下，一律拒绝（防止把普通目录误报为 U 盘）
      if (!isInternal && isInternalStoragePath(path)) return;
      try {
        final dir = Directory(path);
        if (!dir.existsSync()) return;
      } catch (_) {
        return;
      }
      seenPaths.add(path);
      volumes.add(
        StorageVolume(name: name, path: path, isInternal: isInternal),
      );
    }

    // ── 第一阶段：通过 StorageManager 反射 API 获取存储卷 ──
    try {
      final rawVolumes = await RootShizukuService.getStorageVolumes();
      if (rawVolumes.isNotEmpty) {
        for (final vol in rawVolumes) {
          final isMounted = vol['isMounted'] as bool? ?? true;
          if (!isMounted) continue;

          var path = vol['path'] as String?;
          final isEmulated = vol['isEmulated'] as bool? ?? false;
          final description = vol['description'] as String?;
          final id = vol['id'] as String?;

          // 修复：反射 API 中 U 盘/OTG 的 getDirectory() 常返回 null，
          // 从 id 推断路径（如 id=XXXX-XXXX → /storage/XXXX-XXXX）
          if ((path == null || path.isEmpty) && id != null && id.isNotEmpty) {
            if (id.contains('-') && id.length <= 9) {
              path = '/storage/$id';
            } else if (id == 'primary') {
              path = '/storage/emulated/0';
            }
          }

          // 修复：内部存储卷强制使用 /storage/emulated/0，
          // 避免反射 API 返回底层路径（如 /data/media/0）导致与回退逻辑重复
          if (isEmulated) {
            path = '/storage/emulated/0';
          }

          if (path == null || path.isEmpty) continue;

          String name;
          if (description != null && description.isNotEmpty) {
            name = description;
          } else if (path == '/storage/emulated/0') {
            name = 'Internal Storage';
          } else if (id != null && id.contains('-')) {
            name = 'USB Drive ($id)';
          } else {
            name = 'SD Card / USB';
          }

          addVolume(name, path, isEmulated);
        }
      }
    } catch (e) {
      debugPrint('[ZenFile] _detectStorageVolumes reflection failed: $e');
    }

    // ── 第二阶段：回退逻辑（即使反射 API 有结果也继续执行，合并 U 盘等被跳过的卷）──
    if (Platform.isAndroid) {
      addVolume('Internal Storage', '/storage/emulated/0', true);

      // 2.1 通过 getExternalStorageDirectories 检测外置存储
      try {
        final extDirs = await getExternalStorageDirectories();
        if (extDirs != null) {
          for (final dir in extDirs) {
            final path = dir.path;
            if (path.contains('/Android/')) {
              final root = path.substring(0, path.indexOf('/Android/'));
              if (root != '/storage/emulated/0' &&
                  root != '/storage/emulated') {
                final baseName = p.basename(root);
                final name = baseName.contains('-')
                    ? 'USB Drive ($baseName)'
                    : 'SD Card / USB';
                addVolume(name, root, false);
              }
            }
          }
        }
      } catch (_) {}

      // 2.2 枚举 /storage 目录（SD 卡和大部分 U 盘挂载在这里）
      try {
        final storageDir = Directory('/storage');
        if (storageDir.existsSync()) {
          final list = storageDir.listSync();
          for (final entity in list) {
            if (entity is Directory) {
              final base = p.basename(entity.path);
              if (base != 'emulated' &&
                  base != 'self' &&
                  base != 'enterprise' &&
                  base != 'runtime') {
                final name = base.contains('-')
                    ? 'USB Drive ($base)'
                    : 'SD Card / USB ($base)';
                addVolume(name, entity.path, false);
              }
            }
          }
        }
      } catch (_) {}

      // 2.3 枚举 /mnt/media_rw 目录（部分 ROM 的 U 盘/SD 卡挂载点）
      // 只添加包含 - 的目录（SD 卡/U 盘典型格式 XXXX-XXXX），排除系统目录
      try {
        final mediaRwDir = Directory('/mnt/media_rw');
        if (mediaRwDir.existsSync()) {
          final list = mediaRwDir.listSync();
          for (final entity in list) {
            if (entity is Directory) {
              final base = p.basename(entity.path);
              // SD 卡/U 盘的目录名通常是 XXXX-XXXX 格式（包含连字符）
              if (base.contains('-') && base.length <= 9) {
                final storagePath = '/storage/$base';
                final name = 'USB Drive ($base)';
                if (Directory(storagePath).existsSync()) {
                  addVolume(name, storagePath, false);
                } else {
                  addVolume(name, entity.path, false);
                }
              }
            }
          }
        }
      } catch (_) {}

      // 2.4 解析 /proc/mounts（最可靠的方式，可检测 NTFS/exFAT 等非原生文件系统的 U 盘）
      // /proc/mounts 格式：device mount_point filesystem_type options dump pass
      try {
        final mountsFile = File('/proc/mounts');
        if (mountsFile.existsSync()) {
          final lines = mountsFile.readAsLinesSync();
          // 可移动存储常见的文件系统类型
          const removableFsTypes = {
            'vfat',
            'fat',
            'fat32',
            'ntfs',
            'exfat',
            'ext4',
            'ext3',
            'ext2',
            'f2fs',
            'fuseblk',
            'fuse.ntfs',
            'fuse.exfat',
            'sdcardfs',
            'esdfs',
          };
          // 可移动存储常见的挂载点前缀
          const removablePrefixes = [
            '/storage/',
            '/mnt/media_rw/',
            '/mnt/usb',
            '/mnt/udisk',
            '/mnt/usb_storage',
            '/mnt/usbhost',
            '/storage/usbdisk',
            '/storage/usb',
            '/mnt/sdcard',
            '/mnt/extSdCard',
          ];
          // 内部存储挂载点（排除）
          const internalMounts = {
            '/storage/emulated',
            '/storage/emulated/0',
            '/storage/self',
            '/mnt/runtime',
            '/mnt/user',
            '/data',
            '/system',
            '/vendor',
            '/product',
            '/metadata',
            '/misc',
            '/cache',
            '/dev',
            '/proc',
            '/sys',
            '/apex',
            '/linkerconfig',
            '/odm',
            '/oem',
            '/persist',
          };

          for (final line in lines) {
            final parts = line.split(RegExp(r'\s+'));
            if (parts.length < 3) continue;
            final mountPoint = parts[1];
            final fsType = parts[2];

            // 跳过内部存储和系统挂载点
            if (internalMounts.any(
              (m) => mountPoint == m || mountPoint.startsWith('$m/'),
            ))
              continue;
            // 只关注可移动存储的挂载点前缀
            if (!removablePrefixes.any((p) => mountPoint.startsWith(p)))
              continue;
            // 只关注常见的可移动存储文件系统
            if (!removableFsTypes.contains(fsType)) continue;
            // 跳过 /storage/emulated 下的子目录
            if (mountPoint.startsWith('/storage/emulated/')) continue;

            final baseName = p.basename(mountPoint);
            if (baseName.isEmpty ||
                baseName == 'emulated' ||
                baseName == 'self')
              continue;

            // 根据文件系统类型和挂载点生成名称
            String name;
            if (fsType == 'ntfs' ||
                fsType == 'fuse.ntfs' ||
                fsType == 'fuseblk') {
              name = 'USB Drive (NTFS)';
            } else if (fsType == 'exfat' || fsType == 'fuse.exfat') {
              name = 'USB Drive (exFAT)';
            } else if (baseName.contains('-')) {
              name = 'USB Drive ($baseName)';
            } else {
              name = 'USB Drive / SD Card';
            }

            addVolume(name, mountPoint, false);
          }
        }
      } catch (e) {
        debugPrint(
          '[ZenFile] _detectStorageVolumes /proc/mounts parse failed: $e',
        );
      }

      // 2.5 枚举更多常见 U 盘挂载路径（不同 ROM 挂载点不同）
      // 注意：'/mnt/sdcard' 是内部存储别名（华为 EMUI 上可直接 listSync 出
      // Android / Pictures / .config 等子目录），绝不能列在这里，否则 2.5 的
      // 子目录展开会把它们全部误报成「USB Drive (xxx)」。内部存储由前面单独添加。
      const extraMountPaths = [
        '/mnt/usb_storage',
        '/mnt/udisk',
        '/mnt/usb0',
        '/mnt/usb1',
        '/mnt/usbhost',
        '/storage/usbdisk',
        '/storage/usb0',
        '/storage/usb1',
        '/mnt/extSdCard',
        '/mnt/extern_sd',
        '/mnt/usb_storage/USB_DISK0',
      ];
      for (final path in extraMountPaths) {
        try {
          final dir = Directory(path);
          if (dir.existsSync()) {
            // 检查是否有子目录（部分 ROM 会在 U 盘挂载点下再建子目录）
            final subDirs = dir.listSync().whereType<Directory>().toList();
            if (subDirs.isNotEmpty) {
              for (final subDir in subDirs) {
                final subBase = p.basename(subDir.path);
                if (subBase != 'emulated' &&
                    subBase != 'self' &&
                    subBase.isNotEmpty) {
                  addVolume('USB Drive ($subBase)', subDir.path, false);
                }
              }
            } else {
              final baseName = p.basename(path);
              addVolume('USB Drive / SD Card ($baseName)', path, false);
            }
          }
        } catch (_) {}
      }
    } else {
      // Windows：枚举盘符（A/B 是历史软驱保留，从 C 扫到 Z），
      // 让桌面端首页卷列表能看到所有本地磁盘 / U 盘 / 移动硬盘。
      if (Platform.isWindows) {
        for (var code = 0x43; code <= 0x5A; code++) {
          final letter = String.fromCharCode(code);
          try {
            final drive = Directory('$letter:\\');
            if (!drive.existsSync()) continue;
            addVolume('本地磁盘 ($letter:)', '$letter:\\', code == 0x43);
          } catch (_) {
            // 无权限或设备未就绪（如空光驱）→ 跳过该盘符
          }
        }
      }
      final dir = await getApplicationDocumentsDirectory();
      addVolume('文档', dir.path, true);
    }

    _storageVolumes = volumes;
    await updateStorageSpace();
    debugPrint(
      '[ZenFile] _detectStorageVolumes: found ${volumes.length} volumes: ${volumes.map((v) => "${v.name}(${v.path})").join(", ")}',
    );
  }

  /// 公开方法：重新检测存储卷（用于 U 盘/SD 卡热插拔后刷新）
  Future<void> refreshStorageVolumes() async {
    await _detectStorageVolumes();
    notifyListeners();
  }

  /// 列出 Windows 所有可用盘符（虚拟「此电脑」视图的数据源）。
  /// A/B 是历史软驱保留盘符，从 C 扫到 Z；无权限或设备未就绪（空光驱等）
  /// 的盘符自动跳过。条目用真实 [Directory] 实体（图标/类型判断可复用），
  /// 路径为标准盘符根（如 `C:\`），点击即进入普通本地浏览。
  Future<List<FileItemModel>> _listWindowsDrives() async {
    final drives = <FileItemModel>[];
    for (var code = 0x43; code <= 0x5A; code++) {
      final letter = String.fromCharCode(code);
      final root = '$letter:\\';
      try {
        final dir = Directory(root);
        if (!dir.existsSync()) continue;
        final stat = dir.statSync();
        drives.add(
          FileItemModel(
            entity: dir,
            name: '本地磁盘 ($letter:)',
            path: root,
            isDirectory: true,
            size: 0,
            modified: stat.modified,
          ),
        );
      } catch (_) {
        // 无权限或设备未就绪 → 跳过该盘符
      }
    }
    return drives;
  }

  /// 存储卷变化事件通道（U 盘/SD 卡热插拔）
  static const MethodChannel _storageChannel = MethodChannel(
    'com.sequl.zenfile/storage',
  );
  bool _storageListenerRegistered = false;
  Timer? _storageVolumesDebounce;

  /// 注册存储卷热插拔监听
  void _registerStorageListener() {
    if (_storageListenerRegistered || !Platform.isAndroid) return;
    _storageListenerRegistered = true;
    _storageChannel.setMethodCallHandler((call) async {
      if (call.method == 'onStorageVolumesChanged') {
        debugPrint('[ZenFile] Storage volumes changed, refreshing...');
        // issue #131：MEDIA_MOUNTED / UNMOUNTED 等广播在插拔存储或系统扫描时会
        // 连续多次触发，而 refreshStorageVolumes 内部 _detectStorageVolumes 有
        // 多处同步 listSync/existsSync + /proc/mounts 读取，I/O 饱和时在主 isolate
        // 反复全量扫描会拖住主线程引发 Input dispatching timed out ANR（崩溃报告
        // 的 Debug Store 正记录到 MEDIA_MOUNTED 广播）。加 600ms 防抖合并突发广播。
        _storageVolumesDebounce?.cancel();
        _storageVolumesDebounce = Timer(const Duration(milliseconds: 600), () {
          unawaited(refreshStorageVolumes());
        });
      }
    });
  }

  // ⚠️ 必须在构造时就创建（不能用 nullable + 「未 init 时立即完成」的写法）：
  // 冷启动时 intent 的 postFrame 先于 init 的 postFrame 执行，而 init 还要
  // 等 StartupGate（IME 收起等）才真正被调用——若 completer 为 null 时
  // initDone 直接返回已完成 Future，intent 的等待就落空，导航先于 init 的
  // loadDirectory(恢复路径) 落地，仍会被刷回根目录。
  Completer<void> _initCompleter = Completer<void>();

  /// init() 完成信号：冷启动时外部分享 intent 的定位导航必须等 init 结束
  /// （恢复标签页 + 载入上次目录）再发起，否则 init 末尾的
  /// loadDirectory(恢复路径) 会在定位导航之后完成，把浏览页瞬间刷回
  /// /storage/emulated/0（表现为「冷启动跳到目标目录后立刻弹回」）。
  Future<void> get initDone => _initCompleter.future;

  /// 包装层：仅负责把 [_initInternal] 的完成转成 [initDone] 信号。
  /// 主体保持独立方法，内部原有的 try/catch 保护语义不变。
  Future<void> init() {
    // 重复 init（HomeScreen 因应用锁/权限闸门重建等场景）：上一个信号已
    // 完成，换新的，让后续 await initDone 等到最新这次 init。
    if (_initCompleter.isCompleted) _initCompleter = Completer<void>();
    final completer = _initCompleter;
    _initInternal().whenComplete(() {
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  Future<void> _initInternal() async {
    debugPrint('[ZenFile] FileManagerProvider.init: enter');
    // 注册存储卷热插拔监听（U 盘/SD 卡插入/拔出时自动刷新）
    _registerStorageListener();

    // 清除应用数据后权限状态可能不一致：若缺少“所有文件管理”权限，
    // 主动请求一次（与首次安装行为一致），避免后续 loadDirectory 因无权限访问而失败。
    if (Platform.isAndroid) {
      try {
        if (!await Permission.manageExternalStorage.isGranted) {
          final status = await Permission.manageExternalStorage.request();
          if (!status.isGranted) {
            debugPrint('[ZenFile] init: 存储权限未授予，目录加载可能受限');
          }
        }
      } catch (e) {
        debugPrint('[ZenFile] init 请求存储权限失败: $e');
      }
    }

    String initialPath = '/';
    if (Platform.isAndroid) {
      initialPath = '/storage/emulated/0';
      if (!Directory(initialPath).existsSync()) {
        final dir = await getExternalStorageDirectory();
        initialPath = dir?.path ?? '/';
      }
      _rootPath = initialPath;
    } else if (Platform.isWindows) {
      // Windows：浏览页根 = 虚拟「此电脑」（哨兵 '/'），打开即列出所有盘符，
      // 点盘符进入真实路径浏览 —— 与资源管理器一致。'/' 绝不能落进
      // Directory('/').list()：那会列出当前工作盘的根并给出 '/xxx' 伪路径。
      // 真实列表由 loadDirectory 的 Windows 根分支经 _listWindowsDrives 提供。
      initialPath = '/';
      _rootPath = initialPath;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      debugPrint('[ZenFile] init: non-Android initialPath=${dir.path}');
      initialPath = dir.path;
      _rootPath = initialPath;
    }

    try {
      var homeLeft = PreferencesService.getHomeDirectoryLeft();
      var homeRight = PreferencesService.getHomeDirectoryRight();

      // Windows 一次性迁移：旧构建的默认初始路径是「文档目录」，持久化标签/
      // 主目录偏好里可能还存着它（或被 POSIX 假设污染成 '/D:\...' 形态）。
      // 只迁移「旧版默认值」，用户主动浏览过的其他路径一律不动，
      // 让升级后第一次打开浏览页就看到虚拟「此电脑」（所有盘符）。
      String? legacyWindowsDocs;
      if (Platform.isWindows) {
        try {
          legacyWindowsDocs = (await getApplicationDocumentsDirectory()).path;
        } catch (_) {}
      }
      String migrateWindowsLegacyPath(String path) {
        final docs = legacyWindowsDocs;
        if (docs == null || docs.isEmpty) return path;
        if (path == docs || path == '/$docs') return '/';
        return path;
      }

      if (homeLeft != null) homeLeft = migrateWindowsLegacyPath(homeLeft);
      if (homeRight != null) homeRight = migrateWindowsLegacyPath(homeRight);

      NetworkConnectionsService.onAbortedUploadCleaned = () {
        unawaited(() async {
          if (activeTab.isRemote) {
            try {
              await loadDirectory(
                activeTab.currentPath,
                showLoading: false,
                recordHistory: false,
                forceRefresh: true,
              );
            } catch (_) {}
          }
          _abortedUploadCleanupDone = true;
          _dismissCancelSnackBar?.call();
        }());
      };
      // 「正在取消操作…」SnackBar 已移除（2026-12-15 用户确认）：本回调只剩
      // 收尾职责——中止上传的后台清理完成后刷新当前远程目录。

      NetworkConnectionsService.onConnectionUpdated = (updatedConn) {
        if (_remoteClipboardConnection?.id == updatedConn.id) {
          _remoteClipboardConnection = updatedConn;
        }
        for (final t in _tabs) {
          if (t.remoteConnection?.id == updatedConn.id) {
            t.remoteConnection = updatedConn;
            final old = t.remoteClient;
            t.remoteClient = NetworkConnectionsService.buildRemoteClient(updatedConn);
            if (old != null) {
              unawaited(old.disconnect().catchError((_) {}));
            }
          }
        }
        notifyListeners();
      };

      final savedTabsData = PreferencesService.getSavedTabs();
      if (savedTabsData.isNotEmpty) {
        final availableConns = NetworkConnectionsService.getConnections();
        final allTabs = <FolderTab>[];
        for (final data in savedTabsData) {
          final remoteConnId = data['remoteConnectionId']?.toString();
          final rawPath = data['currentPath']?.toString() ?? initialPath;
          NetworkConnectionModel? matchedConn;
          if (remoteConnId != null && remoteConnId.isNotEmpty) {
            for (final c in availableConns) {
              if (c.id == remoteConnId) { matchedConn = c; break; }
            }
            if (matchedConn == null) continue;
          } else if (rawPath.startsWith('cryptremote://')) {
            continue;
          }
          final hist =
              (data['pathHistory'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .where((e) => e.isNotEmpty)
                  .toList() ??
              <String>[];
          final rawIdx = data['historyIndex'];
          final idx = rawIdx is int ? rawIdx : -1;
          final maxIdx = hist.isEmpty ? -1 : hist.length - 1;
          allTabs.add(FolderTab(
            id: data['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
            currentPath: rawPath,
            isPinned: data['isPinned'] ?? false,
            isRemote: matchedConn != null,
            remoteConnection: matchedConn,
            remoteClient: matchedConn != null ? NetworkConnectionsService.buildRemoteClient(matchedConn) : null,
            pathHistory: hist,
            historyIndex: idx.clamp(-1, maxIdx).toInt(),
          ));
        }

        if (_rememberLastFolder) {
          _tabs = allTabs;
        } else {
          _tabs = allTabs.where((t) => t.isPinned).toList();
        }
        // Windows 迁移同样作用于恢复出的标签页路径。
        for (final t in _tabs) {
          if (t.isRemote) continue;
          t.currentPath = migrateWindowsLegacyPath(t.currentPath);
          for (int i = 0; i < t.pathHistory.length; i++) {
            t.pathHistory[i] = migrateWindowsLegacyPath(t.pathHistory[i]);
          }
        }

        if (_tabs.isEmpty) {
          _tabs = [
            FolderTab(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              currentPath: initialPath,
            ),
          ];
        }

        if (homeLeft != null && homeLeft.isNotEmpty) {
          if (_tabs.isNotEmpty) {
            _tabs[0] = FolderTab(
              id: _tabs[0].id,
              currentPath: homeLeft,
              isPinned: _tabs[0].isPinned,
            );
          } else {
            _tabs = [
              FolderTab(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                currentPath: homeLeft,
              ),
            ];
          }
        }

        if (_enableSplitScreen) {
          if (_tabs.length < 2) {
            final rightPath = (homeRight != null && homeRight.isNotEmpty)
                ? homeRight
                : initialPath;
            _tabs.add(
              FolderTab(
                id: (DateTime.now().millisecondsSinceEpoch + _tabs.length)
                    .toString(),
                currentPath: rightPath,
              ),
            );
          } else if (homeRight != null && homeRight.isNotEmpty) {
            _tabs[1] = FolderTab(
              id: _tabs[1].id,
              currentPath: homeRight,
              isPinned: _tabs[1].isPinned,
            );
          }
        }
        _activeTabIndex = 0;
      } else {
        final leftPath = (homeLeft != null && homeLeft.isNotEmpty)
            ? homeLeft
            : initialPath;
        _tabs = [
          FolderTab(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            currentPath: leftPath,
          ),
        ];
        if (_enableSplitScreen) {
          final rightPath = (homeRight != null && homeRight.isNotEmpty)
              ? homeRight
              : initialPath;
          _tabs.add(
            FolderTab(
              id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
              currentPath: rightPath,
            ),
          );
        }
        _activeTabIndex = 0;
      }

      // 恢复标签页后重置 pane 映射，保证双窗口下左右 pane 各指向一个存在的标签页
      int restoredActiveIdx = 0;
      int initPane0 = 0;
      int initPane1 = _tabs.length > 1 ? 1 : 0;
      if (_rememberLastFolder && savedTabsData.isNotEmpty) {
        for (final data in savedTabsData) {
          final id = data['id']?.toString();
          if (id == null) continue;
          final idx = _tabs.indexWhere((t) => t.id == id);
          if (idx == -1) continue;
          if (data['isActive'] == true) restoredActiveIdx = idx;
          if (data['paneIndex'] == 0) initPane0 = idx;
          if (data['paneIndex'] == 1) initPane1 = idx;
        }
      }
      _activeTabIndex = restoredActiveIdx;
      if (!isSplitMultiTabActive && _enableSplitScreen && _tabs.length >= 2 && initPane0 == 1 && initPane1 == 0) {
        final activeIdBeforeSwap = activeTab.id;
        final tmpTab = _tabs[0];
        _tabs[0] = _tabs[1];
        _tabs[1] = tmpTab;
        initPane0 = 0;
        initPane1 = 1;
        final newActiveIdx = _tabs.indexWhere((t) => t.id == activeIdBeforeSwap);
        if (newActiveIdx != -1) _activeTabIndex = newActiveIdx;
      }
      _paneTabIndexes[0] = initPane0;
      _paneTabIndexes[1] = initPane1;
      _activePaneIndex = (_activeTabIndex == initPane1) ? 1 : 0;

      await _detectStorageVolumes();
      final path0 = _tabs.isNotEmpty
          ? activeTab.currentPath
          : (homeLeft ?? initialPath);
      // 清除应用数据后权限状态可能不一致（系统显示已授权但实际被拒），
      // 直接 loadDirectory 会抛异常导致闪退。这里做保护：加载失败仅记录，不崩溃。
      try {
        await loadDirectory(path0, showLoading: false);
      } catch (e) {
        debugPrint('[ZenFile] init loadDirectory 失败 (path=$path0): $e');
      }
      if (_enableSplitScreen) {
        final otherIdx = _activeTabIndex == 0 ? 1 : 0;
        final path1 = _tabs.length > otherIdx
            ? _tabs[otherIdx].currentPath
            : (homeRight ?? initialPath);
        try {
          await loadDirectoryForTab(otherIdx, path1, showLoading: false);
        } catch (e) {
          debugPrint('[ZenFile] init loadDirectoryForTab 失败 (path=$path1): $e');
        }
      }
    } catch (e) {
      // 清除应用数据后各类偏好/存储状态可能不一致，任何异常都绝不让启动闪退：
      // 退化为单个本地 tab，由 loadDirectory 的逐次保护保证后续可用。
      debugPrint('[ZenFile] init 恢复 tab 异常，使用默认本地 tab: $e');
      _tabs = [
        FolderTab(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          currentPath: initialPath,
        ),
      ];
      _activeTabIndex = 0;
      _activePaneIndex = 0;
      _paneTabIndexes[0] = 0;
      _paneTabIndexes[1] = 0;
    }
    debugPrint(
      '[ZenFile] FileManagerProvider.init: done (tabs=${_tabs.length}, volumes=${_storageVolumes.length})',
    );
  }

  bool isRestrictedPath(String path) {
    // 先剥离「绕过变体」标记（零宽字符 / '/./' 组件）再判定。
    // 变体路径在界面上不可见（零宽字符不渲染），直接做子串匹配会漏判
    // （`/Android/` + ZWSP + `data` 把 '/android/data' 断开 ⇒ 返回 false），
    // 受限路径被当成普通路径交给 Dart IO，app 进程的 stat 被 FUSE 拒绝后
    // 抛 `PathAccessException: Exists failed (errno 13)`（真机反馈）。
    path = stripRestrictedVariantMarkers(path);
    // Collapse double slashes to prevent bypasses, e.g. //data -> /data
    String normalized = path.replaceAll(RegExp(r'/+'), '/');
    if (path.startsWith('/') && !normalized.startsWith('/')) {
      normalized = '/$normalized';
    }

    // Normalize /sdcard and /mnt/sdcard to /storage/emulated/0
    if (normalized.startsWith('/sdcard')) {
      normalized = normalized.replaceFirst('/sdcard', '/storage/emulated/0');
    } else if (normalized.startsWith('/mnt/sdcard')) {
      normalized = normalized.replaceFirst(
        '/mnt/sdcard',
        '/storage/emulated/0',
      );
    }

    // App's own private directories are always readable/writable by the app itself.
    // Do not treat them as restricted: using shell `cp` on /data/user/0/<pkg>/cache
    // fails on Android 10+ because the shell process lacks permission to read the
    // app's private data. Dart IO can read these files directly.
    // ⚠️ 必须与 android/app/build.gradle.kts 的 applicationId 一致（v2.0.0 起为 zenfile2）。
    const packageName = 'com.sequl.zenfile2';
    final ownPrivateRoots = [
      '/data/data/$packageName',
      '/data/user/0/$packageName',
    ];
    for (final root in ownPrivateRoots) {
      if (normalized == root || normalized.startsWith('$root/')) {
        return false;
      }
    }

    final lower = normalized.toLowerCase();
    if (lower.contains('/android/data') || lower.contains('/android/obb')) {
      return true;
    }
    // Only /data (excluding /data/media and app's own private tree) is strictly restricted by default
    if (normalized == '/data' ||
        (normalized.startsWith('/data/') &&
            !normalized.startsWith('/data/media'))) {
      return true;
    }
    return false;
  }

  /// 删除受限路径（其它应用的 Android/{data,obb}）条目。
  ///
  /// 通道依次尝试：
  ///   ① shell `rm -rf`（root / Shizuku）—— 权限最全，与直访与否无关；
  ///   ② 标准路径 Dart IO **直删**——**不做任何 stat 前置**。部分 ROM 的 FUSE
  ///      只拦 stat（`Exists failed`）却放行 unlink/opendir，这类设备上标准
  ///      路径反而可用；先 File 后 Directory（前者对目录会以 EISDIR 失败，
  ///      不会误删）；
  ///   ③ 零宽变体路径 Dart IO 删除 —— 「无需授权直访」模式下唯一可用通道：
  ///      变体路径被内核 case-fold 折叠回真实路径、绕过 FUSE 的路径串匹配。
  /// 全部失败时**抛错**（不静默返回），由上层提示用户。
  Future<void> _deleteRestrictedItem(String path) async {
    try {
      await RootShizukuService.deleteItem(path, useRoot: useRootMode);
      return;
    } catch (e) {
      debugPrint('[ZenFile] 受限路径 shell 删除失败，试标准路径直删: $e');
    }
    try {
      await File(path).delete();
      return;
    } catch (e) {
      debugPrint('[ZenFile] 受限路径标准 File.delete 失败: $e');
    }
    try {
      await Directory(path).delete(recursive: true);
      return;
    } catch (e) {
      debugPrint('[ZenFile] 受限路径标准 Directory.delete 失败，试变体通道: $e');
    }
    if (await tryDeleteViaRestrictedVariants(path)) return;
    throw Exception('Delete failed (restricted path): $path');
  }

  /// 枚举受限目录（其它应用的 Android/{data,obb}）的子项，供全局搜索等
  /// 「只读遍历」链路使用（不改动任何 tab 状态）。
  ///
  /// 通道与浏览层 [loadDirectory] 的多级策略一致：
  ///   ① shell（root / Shizuku）—— 权限最全；
  ///   ② 标准路径 Dart IO —— 部分 ROM 只拦 stat 却放行 opendir；
  ///   ③ '/./' 变体路径 —— vivo 等按路径串做拦截的 ROM；
  ///   ④ 零宽字符变体路径 —— 「无需授权直访」通道；
  ///   ⑤ Kotlin Java File API 的底层路径（/data/media/0）。
  /// 全部不可用时返回空列表（调用方按空目录处理）。
  /// ⚠️ 返回条目路径已归一化回标准路径，可直接用于后续打开/操作。
  Future<List<FileItemModel>> listRestrictedChildItems(
    String dirPath, {
    bool? showHidden,
  }) async {
    final hidden = showHidden ?? _showHiddenFiles;
    // ① shell
    try {
      final status = await RootShizukuService.checkStatus();
      final rootOk = status.isRootAvailable;
      final shizukuOk =
          status.isShizukuAvailable && status.shizukuPermissionGranted;
      if (rootOk || shizukuOk) {
        final items = await RootShizukuService.listFiles(
          dirPath,
          useRoot: rootOk,
          showHiddenFiles: hidden,
        );
        if (items.isNotEmpty) return items;
      }
    } catch (e) {
      debugPrint('[ZenFile] 枚举受限目录 shell 失败: $e');
    }
    // ② 标准路径
    final std = await _listViaDartIo(dirPath, hidden);
    if (std != null) return std;
    // ③ '/./' 变体
    final dotVariant = _androidDotVariantPath(dirPath);
    if (dotVariant != null) {
      final items = await _listViaDartIo(dotVariant, hidden);
      if (items != null) {
        return items
            .map(
              (it) => FileItemModel.fromCustom(
                path: it.path.replaceAll('/Android/./', '/Android/'),
                isDirectory: it.isDirectory,
                size: it.size,
                modified: it.modified,
              ),
            )
            .toList();
      }
    }
    // ④ 零宽字符变体
    for (final variant in androidRestrictedVariants(dirPath)) {
      final items = await _listViaDartIo(variant, hidden);
      if (items == null) continue;
      return items
          .map(
            (it) => FileItemModel.fromCustom(
              path: normalizeVariantChildPath(it.path, variant, dirPath),
              isDirectory: it.isDirectory,
              size: it.size,
              modified: it.modified,
            ),
          )
          .toList();
    }
    // ⑤ 底层路径
    try {
      final raw = await RootShizukuService.listRawPath(
        dirPath,
        showHiddenFiles: hidden,
      );
      if (raw != null) return raw;
    } catch (e) {
      debugPrint('[ZenFile] 枚举受限目录底层路径失败: $e');
    }
    return const [];
  }

  /// 用 Dart IO 直列目录并转成条目；返回 null 表示**该通道不可用**，
  /// 返回空列表表示**目录确实为空**（两者语义必须区分，否则空目录会被
  /// 误当成「读不到」而继续回退到更弱的通道）。
  /// 受限条目 stat 会失败（FUSE 拒绝），此时 size/modified 退化为默认值，
  /// 不影响按名称搜索与递归遍历。
  Future<List<FileItemModel>?> _listViaDartIo(
    String target,
    bool showHidden,
  ) async {
    try {
      final entities = await Directory(
        target,
      ).list(followLinks: false).toList();
      final items = <FileItemModel>[];
      for (final e in entities) {
        final name = p.basename(e.path);
        if (!showHidden && name.startsWith('.')) continue;
        final isDir = e is Directory;
        var size = 0;
        var modified = DateTime.fromMillisecondsSinceEpoch(0);
        try {
          final st = await e.stat();
          size = st.size;
          modified = st.modified;
        } catch (_) {
          // 受限条目拿不到元数据：保留默认值，不阻断遍历
        }
        items.add(
          FileItemModel.fromCustom(
            path: e.path,
            isDirectory: isDir,
            size: size,
            modified: modified,
          ),
        );
      }
      return items;
    } catch (e) {
      return null;
    }
  }

  Future<void> enableRootMode() async {
    activeTab.useRootMode = true;
    activeTab.useShizukuMode = false;
    activeTab.needsPermission = false;
    notifyListeners();
    await loadDirectory(currentPath, showLoading: true);
  }

  Future<void> enableShizukuMode() async {
    final granted = await RootShizukuService.requestShizukuPermission();
    if (granted) {
      activeTab.useShizukuMode = true;
      activeTab.useRootMode = false;
      activeTab.needsPermission = false;
      notifyListeners();
      await loadDirectory(currentPath, showLoading: true);
    }
  }

  // ── 远程会话自愈（2026-09-20） ────────────────────────────────────────────
  //
  // 背景：应用切到后台、网络切换或服务器空闲回收之后，底层 socket / 原生会话
  // 其实已经死了，但 Dart 侧只持有自己的「已连接」标记（假连接）→ 用户下一次
  // 操作必然失败，只能退出连接重进（论坛反馈「必须重新登录」）。
  // 这里给所有「用户主动发起的远程操作」补上自愈：识别连接类错误 → 重建客户端
  // → 重试一次。判定与重试流程抽在 remote_session_recovery.dart（可单测）。

  /// 每个连接最近一次自动重建的时间，用于重连冷却
  /// （服务器真的不可达时，避免每次操作都白等一遍握手）。
  final Map<String, DateTime> _remoteReconnectAt = {};
  static const Duration _remoteReconnectCooldown = Duration(seconds: 3);

  /// openRemoteTab 最近一次完成的时间戳。
  ///
  /// 程序化流程（网络分类页/抽屉/向导/快捷方式）在打开远程连接后会调
  /// `onNavigateTab(1)` 跳浏览页；home_screen 的 _switchTab 对「activeTab 是远程」
  /// 有一个「切回本地 tab」的逻辑（#83：点浏览 nav 应显示本地）。
  /// 该逻辑对**底栏点击**是对的，但会把刚打开的远程目录直接切走（表现：
  /// 点连接却落在本地根目录、远程 tab 因竞态没加载而恒为空）。用这个
  /// 时间戳做 1.5s 窗口豁免：窗口内 _switchTab 不强切本地，让用户落在
  /// 刚打开的远程目录上。
  DateTime? _remoteTabOpenedAt;

  /// 是否处于「刚打开远程 tab」的豁免窗口内（1.5 秒）。
  bool get isRemoteTabJustOpened {
    final t = _remoteTabOpenedAt;
    return t != null &&
        DateTime.now().difference(t) < const Duration(milliseconds: 1500);
  }

  /// 标记「刚打开/复用了远程 tab」。
  void markRemoteTabJustOpened() => _remoteTabOpenedAt = DateTime.now();

  /// 重建某个 tab 的远程客户端（原会话已失效时调用）。
  ///
  /// - 命中冷却窗口 → 返回 false（调用方抛原始错误，避免连环重连）；
  /// - 成功 → 新客户端已连上并替换 `tab.remoteClient`，返回 true；
  /// - cryptremote 不在此处理：其会话由 `CryptStreamServer` 管理（自带
  ///   「丢弃缓存客户端后重试」逻辑），这里重建会与它抢连接。
  Future<bool> _rebuildRemoteClient(FolderTab tab) async {
    if (tab.isCryptRemote) return false;
    var conn = tab.remoteConnection;
    if (conn != null) {
      for (final latest in NetworkConnectionsService.getConnections()) {
        if (latest.id == conn?.id) { conn = latest; tab.remoteConnection = latest; break; }
      }
    }
    if (conn == null) return false;
    final now = DateTime.now();
    final last = _remoteReconnectAt[conn.id];
    if (last != null && now.difference(last) < _remoteReconnectCooldown) {
      debugPrint('[ZenFile] 远程重连冷却中，跳过重建: ${conn.name}');
      WebdavDebugLog.log(
        '[smb] rebuild SKIP (cooldown ${now.difference(last).inMilliseconds}ms) conn=${conn.name}',
      );
      return false;
    }
    _remoteReconnectAt[conn.id] = now;
    final old = tab.remoteClient;
    WebdavDebugLog.log(
      '[smb] rebuild START conn=${conn.name} host=${conn.host}',
    );
    try {
      final fresh = NetworkConnectionsService.buildRemoteClient(conn);
      await fresh.connect();
      tab.remoteClient = fresh;
      if (old != null) {
        // 旧客户端显式断开，避免原生会话占着 socket 泄漏。
        unawaited(old.disconnect().catchError((_) {}));
      }
      debugPrint(
        '[ZenFile] 远程连接已自动重建: ${conn.name}(${conn.id}) path=${tab.currentPath}',
      );
      WebdavDebugLog.log('[smb] rebuild OK conn=${conn.name}');
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[ZenFile] 远程连接自动重建失败: ${conn.name} → $e');
      WebdavDebugLog.log('[smb] rebuild FAIL conn=${conn.name} err=$e');
      return false;
    }
  }

  /// 执行一次远程操作；遇到「连接已失效」类错误时自动重建连接并重试一次。
  ///
  /// 所有用户主动发起的远程写操作（删除/重命名/新建文件夹/新建文件）都应走
  /// 这里：它把「切后台回来第一次操作必失败」变成对用户透明。
  Future<T> _withRemoteRetry<T>(
    FolderTab tab,
    Future<T> Function(RemoteClient client) operation, {
    required String tag,
  }) async {
    final initial = tab.remoteClient;
    if (initial == null) {
      throw StateError('远程客户端未就绪: $tag');
    }
    return retryWithRemoteReconnect<T>(
      // 重试时必须用**重建后**的客户端（tab.remoteClient 已被替换）。
      attempt: () => operation(tab.remoteClient ?? initial),
      reconnect: () => _rebuildRemoteClient(tab),
      onError: (e, willRetry) {
        debugPrint(
          '[ZenFile] 远程操作失败($tag): $e${willRetry ? ' → 已重建连接，重试一次' : ''}',
        );
      },
    );
  }

  /// 应用回到前台时的远程会话体检：活跃 tab 的连接若已失效则静默重建。
  ///
  /// 由 UI 的 `didChangeAppLifecycleState(resumed)` 以 fire-and-forget 方式调用
  /// （内部有 8s 超时，不阻塞 UI）。这样用户回到应用后的第一个操作就不会撞墙。
  Future<void> checkActiveRemoteSession() async {
    final tab = activeTab;
    if (!tab.isRemote || tab.isCryptRemote) return;
    final client = tab.remoteClient;
    if (client == null) return;
    bool alive;
    try {
      alive = await client.checkAlive().timeout(const Duration(seconds: 8));
    } catch (e) {
      WebdavDebugLog.log('[smb] resume checkAlive threw: $e');
      alive = false;
    }
    WebdavDebugLog.log(
      '[smb] resume checkAlive result=$alive conn=${tab.remoteConnection?.name}',
    );
    if (alive) return;
    debugPrint('[ZenFile] 回前台体检：远程会话已失效，重建连接 ${tab.remoteConnection?.name}');
    final ok = await _rebuildRemoteClient(tab);
    if (ok) {
      // 重建后目录列表可能已过期，静默刷新一次（不打断用户）。
      unawaited(
        loadDirectory(tab.currentPath, showLoading: false, clearCache: true),
      );
    }
  }

  /// 退出当前激活 tab 的远程浏览模式，复位为本地浏览。
  /// 当显式选择本地存储卷/根目录时调用，避免本地路径被误路由到远程客户端，
  /// 导致 loadDirectory 进入远程分支返回空列表（即“返回根目录显示空目录”问题）。
  void exitRemoteMode() {
    final tab = activeTab;
    if (!tab.isRemote) return;
    try {
      tab.remoteClient?.disconnect();
    } catch (_) {}
    tab.remoteClient = null;
    tab.remoteConnection = null;
    tab.isRemote = false;
    notifyListeners();
  }

  /// 判断给定路径是否属于本地存储卷（而非远程路径）。
  /// 用于在远程 tab 中导航到本地路径时自动退出远程模式。
  bool _isPathOnLocalStorage(String path) {
    final normalized = path.replaceAll(RegExp(r'/+'), '/');
    if (normalized == '/storage/emulated/0' ||
        normalized.startsWith('/storage/emulated/0/'))
      return true;
    for (final volume in _storageVolumes) {
      final volPath = volume.path.replaceAll(RegExp(r'/+'), '/');
      if (normalized == volPath || normalized.startsWith('$volPath/'))
        return true;
    }
    return false;
  }

  // ── 压缩包内浏览（zip:// 虚拟路径，只读）─────────────────────────────
  //
  // 压缩包不再跳独立查看页，而是在当前浏览 tab 内像子目录一样浏览：
  // 虚拟路径 `zip://{zip绝对路径}|{internalDir}` 复用 FolderTab 的
  // currentPath/currentFiles/pathHistory，浏览/返回/前进与普通目录无异。

  /// 已解析压缩包的 LRU 缓存（key = zip 绝对路径，容量 3）。
  ///
  /// 缓存的是 [ArchiveIndex] 纯数据，**不是** package:archive 的 Archive 对象图：
  /// 旧实现每次 compute 回传完整 Archive，主线程深拷贝大对象图会连续扩容堆、
  /// 打满 CPU，正是打开大型 RAR 时 Input dispatching timed out 的根因。
  /// 现在解析与目录折叠都在隔离区做完，各级子目录导航按
  /// [ArchiveIndex.children] O(1) 命中，不必重解包也不必全表扫描。
  /// Map 按插入序迭代：命中时先删后插即等价 LRU 触碰，超容量淘汰最旧（首 key）。
  final Map<String, ArchiveIndex> _zipArchiveCache = {};
  static const int _zipArchiveCacheCapacity = 3;

  /// 获取（并缓存）压缩包索引；zip 不存在 / 为空 / 解析失败返回 null。
  Future<ArchiveIndex?> _getZipArchiveCached(String zipPath) async {
    if (_zipArchiveCache.containsKey(zipPath)) {
      final hit = _zipArchiveCache.remove(zipPath)!;
      _zipArchiveCache[zipPath] = hit; // 触碰：移到最新
      return hit;
    }
    try {
      final f = File(zipPath);
      if (!f.existsSync() || f.lengthSync() == 0) return null;
      final index = await ArchiveService.readArchiveIndex(zipPath);
      _zipArchiveCache.remove(zipPath);
      _zipArchiveCache[zipPath] = index;
      while (_zipArchiveCache.length > _zipArchiveCacheCapacity) {
        _zipArchiveCache.remove(_zipArchiveCache.keys.first);
      }
      return index;
    } catch (e) {
      debugPrint('[ZenFile] 解析压缩包失败: $zipPath, $e');
      return null;
    }
  }

  /// 加密预检：命中索引缓存时直接复用隔离区算好的标志，避免在主线程同步
  /// 跑一次 ZipDecoder.decodeBuffer（大 ZIP 的中央目录解析同样会卡 UI）。
  bool _zipPasswordRequired(String zipPath) {
    final cached = _zipArchiveCache[zipPath];
    if (cached != null) return cached.hasEncryptedEntries;
    return ArchiveService.zipNeedsPassword(zipPath);
  }

  /// 由压缩包条目构造浏览页列表项。
  ///
  /// path 用 zip:// 虚拟路径（目录以 `/` 结尾），entity 只是与真实 IO 无关的
  /// 占位 stub（图标/判型走 name 与 displayPath）；修改时间取条目 lastModTime，
  /// 无该信息（如折叠目录）时给 now。
  FileItemModel _zipEntryToFileItem({
    required String zipPath,
    required String fullInternalPath,
    required String name,
    required bool isDirectory,
    required int size,
    int? lastModTime,
  }) {
    return FileItemModel(
      entity: isDirectory
          ? Directory('zip://$zipPath|$fullInternalPath')
          : File('zip://$zipPath|$fullInternalPath'),
      name: name,
      // ⚠️ 目录用 buildZipVirtualPath（补尾斜杠，写链路靠尾斜杠识别目录树）；
      // 文件必须原样拼接**不带**尾斜杠 —— buildZipVirtualPath 会给任意非 `/` 结尾
      // 的 internalDir 补 `/`，文件路径带上尾斜杠后，写链路（删除/解压/粘贴/
      // 重命名）的 `path.endsWith('/')` 会把文件误判成目录：解压/粘贴收集子树为
      // 空静默失败、重命名产出 `新名/` 目录条目。
      path: isDirectory
          ? FileUtils.buildZipVirtualPath(zipPath, fullInternalPath)
          : 'zip://$zipPath|$fullInternalPath',
      isDirectory: isDirectory,
      size: size,
      modified: (lastModTime != null && lastModTime > 0)
          ? DateTime.fromMillisecondsSinceEpoch(lastModTime * 1000)
          : DateTime.now(),
    );
  }

  /// 按当前 internalDir 生成 zip 内条目列表。
  ///
  /// 目录折叠 / 去重 / 自然排序已在隔离区构建 [ArchiveIndex] 时完成，这里只按
  /// [ArchiveIndex.childrenOf] 取当前目录的直接子项并套用「显示隐藏文件」开关，
  /// 复杂度 O(当前目录项数)，不再随整包条目数增长。
  /// 隐藏文件过滤与本地目录分支一致（受「显示隐藏文件」开关控制）。
  List<FileItemModel> _buildZipEntries(
    ArchiveIndex index,
    String zipPath,
    String internalDir,
  ) {
    final items = <FileItemModel>[];
    for (final item in index.childrenOf(internalDir)) {
      if (!_showHiddenFiles && item.name.startsWith('.')) continue;
      items.add(
        _zipEntryToFileItem(
          zipPath: zipPath,
          fullInternalPath: item.fullPath,
          name: item.name,
          isDirectory: item.isDirectory,
          size: item.size,
          lastModTime: item.lastModTime,
        ),
      );
    }
    return items;
  }

  /// zip:// 流程的轻量提示（无 BuildContext 的 provider 内 SnackBar，
  /// 与远程分支的提示通道一致）。
  void _showZipToast(String message) {
    final ctx = _gateContext(null);
    if (ctx != null && ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  /// v1 加密压缩包提示：暂不支持在浏览页内输入密码，复用「请输入密码」文案。
  /// （独立查看页 ArchiveViewerScreen 仍有完整密码流程，浏览页 v1 不做。）
  void _showZipPasswordRequiredToast() {
    try {
      final ctx = _gateContext(null);
      if (ctx != null && ctx.mounted) {
        _showZipToast(L10n.of(ctx).crypt_error_password_required);
      }
    } catch (_) {}
  }

  /// zip 打不开（文件被删/为空/损坏）的提示，复用「无法打开: 原因」文案。
  void _showZipOpenFailedToast(String zipPath) {
    try {
      final ctx = _gateContext(null);
      if (ctx != null && ctx.mounted) {
        _showZipToast(L10n.of(ctx).archive_open_failed_with_reason(zipPath));
      }
    } catch (_) {}
  }

  /// zip:// 加载失败（需密码/文件不存在/解析失败）时回退到 zip 所在真实父目录。
  ///
  /// 刚 push 进历史栈的 zip:// 路径会被**替换**为父目录而不是再 push 一条：
  /// 否则用户按返回会重新进入打不开的 zip → 再次失败回退，形成循环体验。
  Future<void> _fallbackZipToParent(
    FolderTab tab,
    String zipPath, {
    bool showLoading = true,
    bool recordHistory = true,
  }) async {
    final parent = p.dirname(zipPath);
    if (recordHistory &&
        tab.pathHistory.isNotEmpty &&
        tab.historyIndex >= 0 &&
        tab.historyIndex < tab.pathHistory.length &&
        tab.pathHistory[tab.historyIndex].startsWith('zip://')) {
      tab.pathHistory[tab.historyIndex] = parent;
    }
    tab.isLoading = false;
    await loadDirectory(parent, showLoading: showLoading);
  }

  /// 加载 zip:// 虚拟目录（loadDirectory 的 zip 分支实现）。
  ///
  /// 收尾严格仿照本地/远程分支：写 currentPath/currentFiles、恢复加载态、
  /// 持久化 + notifyListeners。zip 解析失败（文件被删/损坏/需密码）时提示并
  /// 回退到 zip 所在真实父目录，绝不把 tab 留在一个打不开的虚拟路径上。
  Future<void> _loadZipDirectory(
    String virtualPath, {
    bool showLoading = true,
    bool recordHistory = true,
  }) async {
    final tab = activeTab;
    if (showLoading) {
      tab.isLoading = true;
      notifyListeners();
    }
    // 历史栈走通用机制 push：进入 zip 与 zip 内进子目录都记录历史，
    // 返回键/手势按栈回退天然工作（zip 根的上一条就是 zip 所在真实目录）。
    if (recordHistory && virtualPath.isNotEmpty) {
      _pushPathToHistory(virtualPath);
    }
    final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(virtualPath);

    // v1 不支持加密 zip 密码流程。加密标志由隔离区解析索引时顺带算出，
    // 不再在主线程同步跑一次 ZipDecoder.decodeBuffer（大 ZIP 会卡 UI）。
    try {
      final index = await _getZipArchiveCached(zipPath);
      if (index == null) {
        // zip 文件不存在/为空/解析失败：提示后回退到真实父目录。
        _showZipOpenFailedToast(zipPath);
        await _fallbackZipToParent(
          tab,
          zipPath,
          showLoading: showLoading,
          recordHistory: recordHistory,
        );
        return;
      }
      if (index.hasEncryptedEntries) {
        _showZipPasswordRequiredToast();
        await _fallbackZipToParent(
          tab,
          zipPath,
          showLoading: showLoading,
          recordHistory: recordHistory,
        );
        return;
      }
      tab.currentPath = virtualPath;
      tab.currentFiles = _buildZipEntries(index, zipPath, internalDir);
    } catch (e) {
      debugPrint('[ZenFile] 压缩包目录加载失败: $e');
      // 与远程分支同策略：失败不清空旧列表（用户不至于看到内容凭空消失），
      // 但路径必须回滚，避免面包屑与内容错位。
      tab.currentPath = virtualPath;
    }
    tab.isLoading = false;
    _persistTabs();
    notifyListeners();
  }

  /// 打开 zip:// 虚拟路径指向的压缩包内条目（浏览页文件点击的分流入口，
  /// 由 [openFile] 调用）。
  ///
  /// 条目先经隔离区解压到临时目录（zip_preview，写入前整体清空 —— 预览残留
  /// 没有复用价值，按会话覆盖可防目录无限膨胀），再走 [openFileNatively]
  /// 按扩展名分发内置查看器。图片收集 zip 内同目录全部图片一次性解压后交给
  /// ImageViewerScreen，支持左右滑动（迁移自查看器的图片批量预览）。
  Future<void> openZipEntry(BuildContext context, String virtualPath) async {
    final (zipPath, internalPath) = FileUtils.parseZipVirtualPath(virtualPath);
    final entryPath = internalPath.replaceAll(RegExp(r'/+$'), '');
    if (entryPath.isEmpty) return;
    final entryName = p.basename(entryPath);
    try {
      if (_zipPasswordRequired(zipPath)) {
        _showZipPasswordRequiredToast();
        return;
      }
      final isImage = FileUtils.isImage(entryName);
      // 图片：同目录图片列表取当前 tab 的 zip 视图条目（openFile 分流发生时
      // tab 必停在 zip 视图）；拿不到则退化为仅打开当前图片。
      List<String> entries;
      if (isImage) {
        final siblingEntries = activeTab.currentFiles
            .where(
              (f) =>
                  !f.isDirectory &&
                  FileUtils.isImage(f.name) &&
                  f.path.startsWith('zip://$zipPath|'),
            )
            .map(
              (f) => FileUtils.parseZipVirtualPath(
                f.path,
              ).$2.replaceAll(RegExp(r'/+$'), ''),
            )
            .where((e) => e.isNotEmpty)
            .toList();
        if (!siblingEntries.contains(entryPath)) siblingEntries.add(entryPath);
        entries = siblingEntries;
      } else {
        entries = <String>[entryPath];
      }

      final map = await ArchiveService.extractEntriesToBytes(zipPath, entries);
      final tempDir = await _prepareZipPreviewTempDir();
      final validEntries = <String>[];
      final tempPaths = <String, String>{};
      for (final entry in entries) {
        final bytes = map[entry];
        if (bytes == null || bytes.isEmpty) continue;
        final tempFile = File(p.join(tempDir.path, p.basename(entry)));
        await tempFile.writeAsBytes(bytes);
        validEntries.add(entry);
        tempPaths[entry] = tempFile.path;
      }
      if (validEntries.isEmpty) {
        throw Exception(L10n.of(context).archive_unsupported_format);
      }
      if (!context.mounted) return;

      if (isImage) {
        final initialIdx = validEntries.indexOf(entryPath);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ImageViewerScreen(
              imagePath:
                  tempPaths[validEntries[initialIdx >= 0 ? initialIdx : 0]]!,
              siblingPaths: validEntries.map((e) => tempPaths[e]!).toList(),
            ),
          ),
        );
      } else {
        await openFileNatively(
          context,
          tempPaths[entryPath] ?? tempPaths[validEntries.first]!,
        );
      }
    } catch (e) {
      debugPrint('[ZenFile] 打开压缩包内条目失败: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(context).archive_open_failed_with_reason(e.toString()),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// 准备 zip 条目预览临时目录：写入前整体清空重建（按会话覆盖策略）。
  Future<Directory> _prepareZipPreviewTempDir() async {
    final base = await getTemporaryDirectory();
    final dir = Directory(p.join(base.path, 'zip_preview'));
    if (dir.existsSync()) {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    }
    dir.createSync(recursive: true);
    return dir;
  }

  /// 「解压到当前位置」：把 zip:// 条目（文件或目录树）解压到压缩包所在的真实
  /// 父目录（迁移自 ArchiveViewerScreen._extractItemOut），完成后刷新该目录。
  /// 目录条目会收集其子树内全部文件条目批量解压（隔离区一次完成，规避跨隔离区
  /// 文件流失效）。返回是否成功。
  Future<bool> extractZipEntriesToParent(List<String> virtualPaths) async {
    if (virtualPaths.isEmpty) return false;
    final (zipPath, _) = FileUtils.parseZipVirtualPath(virtualPaths.first);
    final destDir = p.dirname(zipPath);
    final extracted = await _extractZipEntriesToDir(virtualPaths, destDir);
    if (extracted != null && extracted.isNotEmpty) {
      // v2：不再自动 loadDirectory(destDir) 把用户从 zip 内视图拽走——v1 表现
      // 为「解压完直接被退出压缩包」，且没有任何完成提示（分类页进入压缩包
      // 解压后尤为明显）。改为与浏览页普通解压（BackgroundArchiveService）
      // 一致的收尾：留在原地 + 弹「解压成功，是否打开所在位置？」，点确定
      // 经 pending 导航跳到结果目录并高亮解压产物。
      _offerOpenExtractLocation(destDir, extracted);
      return true;
    }
    return false;
  }

  /// zip:// 条目解压完成后的统一收尾：弹「是否打开所在位置」（与后台解压链路
  /// 同文案同交互）。点「确定」经 pending 导航跳到结果目录并高亮解压产物；
  /// 点「取消」/超时自动消失则停留在当前（zip 内）视图。
  void _offerOpenExtractLocation(String destDir, List<String> extractedPaths) {
    try {
      final ctx = _gateContext(null);
      if (ctx == null || !ctx.mounted) return;
      final l10n = L10n.of(ctx);
      final messenger = ScaffoldMessenger.of(ctx);
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Expanded(child: Text(l10n.msgc18fb099)),
              TextButton(
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  // 与「打开所在位置」惯例一致：pending 导航内部包含
                  // setNavigateToBrowseTab(true)，由 HomeScreen 消费后
                  // loadDirectory(destDir) 并高亮解压出的文件。
                  setPendingBrowseNavigation(destDir, extractedPaths);
                },
                child: Text(
                  l10n.ui_confirm,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              TextButton(
                onPressed: () => messenger.hideCurrentSnackBar(),
                child: Text(
                  l10n.ui_cancel,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 8),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {}
  }

  /// 把 zip:// 条目（文件或目录树）解压到**指定**真实目录的共享实现。
  /// 只负责写盘不刷新视图（粘贴到真实目录 / 解压到父目录各自决定收尾）。
  ///
  /// 返回解压写盘的**真实文件路径列表**（供「打开所在位置」高亮解压产物）；
  /// 失败（含失败 toast 已弹）返回 null。
  Future<List<String>?> _extractZipEntriesToDir(
    List<String> virtualPaths,
    String destDir,
  ) async {
    if (virtualPaths.isEmpty) return null;
    final (zipPath, _) = FileUtils.parseZipVirtualPath(virtualPaths.first);
    try {
      if (_zipPasswordRequired(zipPath)) {
        _showZipPasswordRequiredToast();
        return null;
      }
      final index = await _getZipArchiveCached(zipPath);
      if (index == null) {
        _showZipOpenFailedToast(zipPath);
        return null;
      }
      // 展开选中项：文件直接收集；目录条目收集其子树内全部文件条目，
      // 并记录「内部根 → 目标目录名」映射用于还原目录结构。
      final fileEntries = <String>[];
      final dirRoots = <String, String>{};
      for (final vp in virtualPaths) {
        final (zp, ip) = FileUtils.parseZipVirtualPath(vp);
        // 跨压缩包的批量选择 v1 不支持，静默跳过（浏览页选择集按 tab 隔离，正常到不了这里）
        if (zp != zipPath) continue;
        final entry = ip.replaceAll(RegExp(r'/+$'), '');
        if (entry.isEmpty) continue;
        if (vp.endsWith('/')) {
          dirRoots[entry] = p.basename(entry);
          fileEntries.addAll(index.fileNamesUnder(entry));
        } else {
          fileEntries.add(entry);
        }
      }
      if (fileEntries.isEmpty) {
        // 正常不会到这（路径格式修复后文件/目录判定准确）；留日志便于诊断。
        debugPrint('[ZenFile] 解压 zip 条目：未收集到可解压的文件条目 $virtualPaths');
        return null;
      }

      final map = await ArchiveService.extractEntriesToBytes(
        zipPath,
        fileEntries,
      );
      final extractedPaths = <String>[];
      for (final entry in map.entries) {
        final bytes = entry.value;
        if (bytes == null || bytes.isEmpty) continue;
        String? destPath;
        for (final root in dirRoots.keys) {
          if (entry.key.startsWith('$root/')) {
            destPath = p.join(
              destDir,
              dirRoots[root]!,
              entry.key.substring(root.length + 1),
            );
            break;
          }
        }
        destPath ??= p.join(destDir, p.basename(entry.key));
        final destFile = File(destPath);
        await destFile.create(recursive: true);
        await destFile.writeAsBytes(bytes);
        extractedPaths.add(destPath);
      }
      // 解压产物写盘完成：主动触发系统媒体扫描，否则相册不显示新图片/视频。
      unawaited(MediaScannerService.scanPaths(extractedPaths));
      return extractedPaths;
    } catch (e) {
      debugPrint('[ZenFile] 解压 zip 条目失败: $e');
      final ctx = _gateContext(null);
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(ctx).archive_extract_failed_with_reason(e.toString()),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }
  }

  // ── zip:// 写操作（v2：仅 .zip 支持重写；tar/7z/rar 等保持只读）──────────
  //
  // 全部走「读原包 → 修改条目集 → 编码 → 临时文件 → 原子替换」的重写链路
  // （ArchiveService.rewriteZipArchive），失败时原 zip 完好，缓存失效后刷新视图。

  /// 按上下文取 l10n 文案并弹 zip 轻量提示（无 BuildContext 的 provider 内 SnackBar）。
  void _showZipL10nToast(String Function(L10n l10n) text) {
    try {
      final ctx = _gateContext(null);
      if (ctx != null && ctx.mounted) {
        _showZipToast(text(L10n.of(ctx)));
      }
    } catch (_) {}
  }

  /// 对 [zipPath] 执行一次重写（删除/改名/追加的组合），成功后原子替换原文件、
  /// 失效解析缓存。返回是否成功；失败已 toast，原 zip 不受影响。
  ///
  /// 临时文件与原 zip 同目录同分区（rename 才可能原子），失败时清理。
  Future<bool> _rewriteZipFile(
    String zipPath, {
    List<String> deletePaths = const <String>[],
    Map<String, String> renamePaths = const <String, String>{},
    Map<String, Uint8List?> addEntries = const <String, Uint8List?>{},
  }) async {
    // 格式边界：zip 才有通用重写能力（tar/7z/rar 无法重写）
    if (!zipPath.toLowerCase().endsWith('.zip')) {
      _showZipL10nToast((l10n) => l10n.archive_unsupported_format);
      return false;
    }
    if (_zipPasswordRequired(zipPath)) {
      _showZipPasswordRequiredToast();
      return false;
    }
    final tempPath = p.join(
      p.dirname(zipPath),
      '.${p.basename(zipPath)}.zftmp',
    );
    final tempFile = File(tempPath);
    bool ok = false;
    Object? err;
    try {
      ok = await ArchiveService.rewriteZipArchive(
        archivePath: zipPath,
        tempOutputPath: tempPath,
        deletePaths: deletePaths,
        renamePaths: renamePaths,
        addEntries: addEntries,
      );
    } catch (e) {
      err = e;
    }
    if (!ok) {
      if (tempFile.existsSync()) {
        try {
          tempFile.deleteSync();
        } catch (_) {}
      }
      _showZipL10nToast(
        (l10n) =>
            '${l10n.msg5fa802be}: ${err ?? l10n.archive_unsupported_format}',
      );
      return false;
    }
    // 原子替换：POSIX 直接 rename 覆盖；Windows/部分 FS 对已存在目标会失败，
    // 先删原文件再 rename，rename 失败时把临时文件拷回原路径兜底恢复。
    try {
      try {
        if (tempFile.existsSync()) {
          // 规避「目标已存在导致 rename 失败」：同分区 rename 失败极快，先试一次
          tempFile.renameSync(zipPath);
        }
      } catch (_) {
        if (File(zipPath).existsSync()) {
          try {
            File(zipPath).deleteSync();
          } catch (_) {}
        }
        tempFile.renameSync(zipPath);
      }
    } catch (e) {
      debugPrint('[ZenFile] zip 原子替换失败: $e');
      if (!File(zipPath).existsSync() && tempFile.existsSync()) {
        // 兜底恢复：原包已被删而替换失败，把重写结果拷回原路径
        try {
          tempFile.copySync(zipPath);
        } catch (_) {}
      }
      if (tempFile.existsSync()) {
        try {
          tempFile.deleteSync();
        } catch (_) {}
      }
      _showZipL10nToast((l10n) => '${l10n.msg5fa802be}: ${e.toString()}');
      return false;
    }
    // 重写后内存里的解析结果已过期，必须失效（浏览/后续写操作都会重新解析）
    _zipArchiveCache.remove(zipPath);
    clearFolderItemCountsCache();
    return true;
  }

  /// 重写后刷新当前视图：活动 tab 停在该 zip 视图内时按当前虚拟路径重载列表。
  Future<void> _refreshAfterZipRewrite(String zipPath) async {
    if (activeTab.currentPath.startsWith('zip://$zipPath|')) {
      await loadDirectory(activeTab.currentPath, showLoading: false);
    }
  }

  /// 收集 zip 内目录条目的子树文件清单（索引里的条目名已归一化）。
  List<String> _collectZipSubtreeFiles(ArchiveIndex index, String dirEntry) {
    return index.fileNamesUnder(dirEntry);
  }

  /// 收集真实文件系统源到「追加进 zip」的条目集：文件读 bytes；目录递归收集
  /// 全部文件 + 空目录。同名旧条目按覆盖语义先记入 [deletePaths]。
  Future<void> _collectRealEntriesForZip(
    String srcPath,
    String destInternalPrefix,
    Map<String, Uint8List?> addEntries,
    Set<String> deletePaths,
  ) async {
    String destKey(String name) => destInternalPrefix + name;

    final type = FileSystemEntity.typeSync(srcPath);
    if (type == FileSystemEntityType.file) {
      final f = File(srcPath);
      final bytes = await f.readAsBytes();
      final key = destKey(p.basename(srcPath));
      addEntries[key] = bytes;
      deletePaths.add(key);
      return;
    }
    if (type != FileSystemEntityType.directory) return;
    final dir = Directory(srcPath);
    if (!dir.existsSync()) return;
    final baseName = p.basename(srcPath);
    final rootPrefix = '$destInternalPrefix$baseName/';
    bool hasChildren = false;
    // 整树枚举移到 isolate：与粘贴路径同一 ANR 根因（issue #62）；
    // 文件内容仍走异步 readAsBytes（每次 await 让出主线程）。
    // followLinks 保持与原 listSync(recursive: true) 相同的默认语义。
    final List<List<Object?>> entries;
    try {
      entries = await Isolate.run(
        () => _enumerateDirSubtreeIsolate(srcPath, true),
      );
    } catch (_) {
      return;
    }
    for (final entry in entries) {
      final entityPath = entry[0] as String;
      final isDir = entry[1] as bool;
      hasChildren = true;
      final rel = p.relative(entityPath, from: srcPath).replaceAll('\\', '/');
      if (isDir) {
        final key = '$rootPrefix$rel/';
        // 空目录以 null 条目追加；非空目录条目可省略（文件路径隐式建目录）
        if (!addEntries.containsKey(key)) {
          addEntries[key] = null;
        }
      } else {
        final key = '$rootPrefix$rel';
        try {
          addEntries[key] = await File(entityPath).readAsBytes();
          deletePaths.add(key);
        } catch (_) {}
      }
    }
    if (!hasChildren) {
      // 完全空的目录：只追加目录条目本身
      addEntries[rootPrefix] = null;
      deletePaths.add(rootPrefix);
    }
  }

  /// zip:// 条目删除（单项/多选共用）：从所属 zip 移除条目并刷新视图。
  Future<void> deleteZipEntries(List<String> virtualPaths) async {
    if (virtualPaths.isEmpty) return;
    final (zipPath, _) = FileUtils.parseZipVirtualPath(virtualPaths.first);
    final deletePaths = <String>[];
    for (final vp in virtualPaths) {
      final (zp, ip) = FileUtils.parseZipVirtualPath(vp);
      if (zp != zipPath) continue; // 跨包批量选择不属于本次删除范围
      final entry = ip.replaceAll(RegExp(r'/+$'), '');
      if (entry.isEmpty) continue;
      deletePaths.add(vp.endsWith('/') ? '$entry/' : entry);
    }
    if (deletePaths.isEmpty) return;
    final ok = await _rewriteZipFile(zipPath, deletePaths: deletePaths);
    if (ok) await _refreshAfterZipRewrite(zipPath);
  }

  /// zip:// 条目重命名：文件改末段名；目录按子树前缀整树改名。
  /// 沿用真实路径重命名的同一套名称校验（[validateFileName]）。
  Future<void> renameZipEntry(
    String oldVirtualPath,
    String newName, [
    BuildContext? context,
  ]) async {
    final nameProblem = validateFileName(newName);
    if (nameProblem != null) {
      debugPrint('[ZenFile] zip 内重命名被拒绝（$nameProblem）：$newName');
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(fileNameProblemText(L10n.of(context), nameProblem)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    final (zipPath, internalPath) = FileUtils.parseZipVirtualPath(
      oldVirtualPath,
    );
    final isDir = oldVirtualPath.endsWith('/');
    final entry = internalPath.replaceAll(RegExp(r'/+$'), '');
    if (entry.isEmpty) return; // zip 根没有「名字」可改
    final slash = entry.lastIndexOf('/');
    final parent = slash >= 0 ? entry.substring(0, slash) : '';
    final newEntry = parent.isEmpty ? newName : '$parent/$newName';
    final newKey = isDir ? '$newEntry/' : newEntry;
    final oldKey = isDir ? '$entry/' : entry;

    // 同名冲突：zip 内已有同名条目（文件/显式目录）时拒绝，避免静默混淆
    final index = await _getZipArchiveCached(zipPath);
    if (index == null) {
      _showZipOpenFailedToast(zipPath);
      return;
    }
    for (final e in index.entries) {
      if (e.name == newEntry || e.name == newKey) {
        _showZipL10nToast((l10n) => l10n.msg_file_exists);
        return;
      }
    }

    final ok = await _rewriteZipFile(zipPath, renamePaths: {oldKey: newKey});
    if (ok) await _refreshAfterZipRewrite(zipPath);
  }

  /// 粘贴到 zip 内目录：把剪贴板条目追加进目标 zip。
  ///
  /// 源三种形态：
  /// - 同包 zip:// 剪切 = 移动，直接改条目子树前缀（renamePaths，零多余读字节）；
  /// - 复制（同包/跨包）或跨包剪切 = 源条目解压 bytes 追加（跨包剪切再改写源包删除）；
  /// - 真实文件/目录 = 读 bytes 递归追加（目录保留相对结构、空目录建条目）。
  /// 同名覆盖：追加前把目标已有同名条目记入 deletePaths 一次完成。
  Future<void> _pasteIntoZipView({required bool clearAfterPaste}) async {
    if (_clipboardPaths.isEmpty) return;
    final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(
      activeTab.currentPath,
    );
    final targetDir = internalDir.endsWith('/') ? internalDir : '$internalDir/';
    final isCut = _isCut;

    final addEntries = <String, Uint8List?>{};
    final deletePaths = <String>{};
    final renamePaths = <String, String>{};
    final realCutPaths = <String>[];
    final crossZipCut = <String, List<String>>{};

    for (final src in List<String>.from(_clipboardPaths)) {
      if (src.startsWith('zip://')) {
        final (srcZip, srcInternal) = FileUtils.parseZipVirtualPath(src);
        final srcEntry = srcInternal.replaceAll(RegExp(r'/+$'), '');
        if (srcEntry.isEmpty) continue;
        final srcIsDir = src.endsWith('/');
        final name = srcEntry.split('/').last;
        if (name.isEmpty) continue;
        final destKey = '$targetDir$name';
        if (srcZip == zipPath && isCut) {
          // 同包剪切 = 移动：整棵子树前缀改名
          renamePaths[srcIsDir ? '$srcEntry/' : srcEntry] = srcIsDir
              ? '$destKey/'
              : destKey;
        } else {
          // 复制（同/跨包）或跨包剪切：解压 bytes 追加
          final index = await _getZipArchiveCached(srcZip);
          if (index == null) {
            _showZipOpenFailedToast(srcZip);
            continue;
          }
          final files = srcIsDir
              ? _collectZipSubtreeFiles(index, srcEntry)
              : <String>[srcEntry];
          if (files.isEmpty && !srcIsDir) continue;
          final map = await ArchiveService.extractEntriesToBytes(srcZip, files);
          for (final e in map.entries) {
            if (e.value == null) continue;
            final rel = srcIsDir ? e.key.substring(srcEntry.length + 1) : name;
            final key = srcIsDir ? '$destKey/$rel' : destKey;
            addEntries[key] = e.value;
            deletePaths.add(key);
          }
          if (isCut && srcZip != zipPath) {
            crossZipCut
                .putIfAbsent(srcZip, () => [])
                .add(srcIsDir ? '$srcEntry/' : srcEntry);
          }
        }
      } else {
        // 真实文件/目录源：读 bytes 递归追加
        await _collectRealEntriesForZip(
          src,
          targetDir,
          addEntries,
          deletePaths,
        );
        if (isCut) realCutPaths.add(src);
      }
    }
    if (addEntries.isEmpty && renamePaths.isEmpty) return;

    activeTab.isLoading = true;
    notifyListeners();
    final bool ok;
    try {
      ok = await _rewriteZipFile(
        zipPath,
        deletePaths: deletePaths.toList(),
        renamePaths: renamePaths,
        addEntries: addEntries,
      );
      if (ok) {
        // 剪切收尾：真实源删除（走 deleteFile：回收站/受限路径语义一致），
        // 跨包源在源包内重写删除。
        for (final rp in realCutPaths) {
          try {
            await deleteFile(rp);
          } catch (e) {
            debugPrint('[ZenFile] zip 内粘贴删除真实源失败: $e');
          }
        }
        for (final e in crossZipCut.entries) {
          await _rewriteZipFile(e.key, deletePaths: e.value);
        }
        await _refreshAfterZipRewrite(zipPath);
      }
    } finally {
      activeTab.isLoading = false;
      notifyListeners();
    }
    if (isCut || clearAfterPaste) _clearActiveClipboard();
  }

  /// zip:// 剪贴板条目粘贴到真实目录：解压写入（剪切成功后从源包删除条目）。
  /// 返回 true 表示剪贴板全部为 zip:// 条目（处理完毕）；混合源返回 false，
  /// 由 [_pasteFileToTab] 剔除 zip:// 后继续普通链路。
  Future<bool> _pasteZipClipboardEntriesToRealDir({
    required bool clearAfterPaste,
  }) async {
    final zipSrc = _clipboardPaths
        .where((sp) => sp.startsWith('zip://'))
        .toList();
    if (zipSrc.isEmpty) return false;
    // 远程/加密目标目录不支持 zip 条目写入（上传链路未接 zip:// 源）
    if (activeTab.isRemote || activeTab.isCryptRemote) {
      _showZipL10nToast((l10n) => l10n.archive_unsupported_format);
      if (_clipboardPaths.every((sp) => sp.startsWith('zip://'))) {
        if (_isCut || clearAfterPaste) _clearActiveClipboard();
        return true;
      }
      return false;
    }
    final destDir = activeTab.currentPath;
    activeTab.isLoading = true;
    notifyListeners();
    List<String>? extracted;
    try {
      extracted = await _extractZipEntriesToDir(zipSrc, destDir);
      if (extracted != null && _isCut) {
        // 剪切：成功后逐源包删除对应条目
        final byZip = <String, List<String>>{};
        for (final vp in zipSrc) {
          final (zp, ip) = FileUtils.parseZipVirtualPath(vp);
          final entry = ip.replaceAll(RegExp(r'/+$'), '');
          if (entry.isEmpty) continue;
          byZip
              .putIfAbsent(zp, () => [])
              .add(vp.endsWith('/') ? '$entry/' : entry);
        }
        for (final e in byZip.entries) {
          await _rewriteZipFile(e.key, deletePaths: e.value);
        }
      }
    } finally {
      activeTab.isLoading = false;
      notifyListeners();
    }
    // 粘贴场景 destDir 就是当前目录，刷新让粘贴结果立刻可见（与解压到父目录
    // 的「留在原地 + 弹窗」收尾不同：粘贴本来就是发生在当前目录的操作）。
    final ok = extracted != null;
    if (ok) await loadDirectory(destDir, showLoading: false);
    if (ok && (_isCut || clearAfterPaste)) _clearActiveClipboard();
    return _clipboardPaths.every((sp) => sp.startsWith('zip://'));
  }

  Future<void> loadDirectory(
    String path, {
    bool showLoading = true,
    bool clearCache = false,
    bool recordHistory = true,
    bool forceRefresh = false,
  }) async {
    // 标记「本标签页已尝试列举过」。恢复出来的标签页（开启「记住上次打开文件夹」
    // 后从 SharedPreferences 还原）currentFiles 是空常量列表，但目录从未被列举 ——
    // 这与「这本来就是个空目录」必须区分开：前者要补一次列举，后者不必。
    // 放在方法最前面：无论走哪个分支、成功与否，都视为已尝试过，
    // 避免每次切换都对一个打不开的目录自动重试。详见
    // [FolderTab.hasLoaded] 与 [ensureTabContentLoaded]。
    activeTab.hasLoaded = true;

    // ── 压缩包内浏览分支（zip://，只读）──
    // 放在所有分支最前：zip:// 不是真实文件系统路径，绝不能落到下方
    // 远程翻转 / 本地列目录逻辑上。远程/加密 tab 中进入 zip 视图时保留
    // isRemote 标志不动（返回历史栈里的 remote:// 路径时远程分支仍可接管）。
    //
    // 双窗口语义：点击统一经由 _openFolder → 先 setActivePane 激活发生点击的
    // 窗格，再走 loadDirectoryForTab（临时把 activeTabIndex 切到目标 tab）。
    // 因此本分支写入 activeTab 的就是「发生点击的那个窗口」的 tab，另一窗口
    // 的路径/内容不受影响 —— 与进入普通子目录完全同一套机制。
    if (path.startsWith('zip://')) {
      await _loadZipDirectory(
        path,
        showLoading: showLoading,
        recordHistory: recordHistory,
      );
      return;
    }

    // ── Remote → Local transition guard ──
    // 当当前 tab 处于远程模式，但请求的路径明显是本地存储路径时（例如从共
    // 享的历史栈退回到本地根目录），自动退出远程模式，避免远程客户端用本地
    // 路径请求返回空列表。
    if (activeTab.isRemote &&
        activeTab.remoteClient != null &&
        _isPathOnLocalStorage(path)) {
      // 传输（含取消后）过程中的重载不应把远程 Tab 翻转为本地，否则会出现
      // “正在浏览远程服务器却莫名变成本地浏览页”的现象。传输结束后再允许翻转。
      if (_isPasting) {
        debugPrint('[ZenFile] loadDirectory 跳过远程→本地翻转（传输中）: $path');
        notifyListeners();
        return;
      }
      final client = activeTab.remoteClient;
      activeTab.remoteClient = null;
      activeTab.remoteConnection = null;
      activeTab.isRemote = false;
      if (client != null) {
        unawaited(client.disconnect().catchError((_) {}));
      }
      notifyListeners();
      // 继续走下方本地分支
    }

    // ── 远程目录「自动识别已关联的远程加密目录」──────────────────────────
    //
    // 用户可能不从保险箱进入，而是直接在远程连接里浏览到那个密文目录。
    // 此时路径是后端真实路径（不是 cryptremote://），旧实现会掉进下方普通远程
    // 分支直接把 base32 密文名列出来 —— 表现为「同一个目录，从保险箱进是明文，
    // 从远程客户端进却是一堆密文」。命中登记表时改写为加密视图。
    if (!path.startsWith('cryptremote://') &&
        !path.startsWith('remote://') &&
        activeTab.isRemote &&
        activeTab.remoteConnection != null) {
      // 仅对「真正的服务端路径」做自动识别：以 '/' 开头、且不含 scheme 冒号或 `|`
      // 分隔符。否则面包屑等入口产生的畸形路径（如 '/cryptremote:'）会被误判命中
      // 登记表，进而被强制路由进 cryptremote 分支、用垃圾服务端路径列目录——
      // WebDAV 无超时一直挂起（页面冻结，重进远程目录才恢复）。详见 WORKLOG。
      if (path.startsWith('/') && !path.contains(':') && !path.contains('|')) {
        final connId = activeTab.remoteConnection!.id;
        if (await _isUnderRemoteCryptDir(
          connId,
          path,
          includeAuto: CryptAutoEncryptService.instance.autoAssociateRemote,
        )) {
          await loadDirectory(
            'cryptremote://$connId|$path',
            showLoading: showLoading,
            clearCache: clearCache,
            recordHistory: recordHistory,
            forceRefresh: forceRefresh,
          );
          return;
        }
      }
    }

    // ── 远程加密目录分支（cryptremote://，客户端解密，支持读写）──
    // 密文在原始后端，客户端按块拉取并解密显示；复用主浏览页全部能力。
    //
    // ⚠️ isCryptRemote 此前**只在下方置真、从不复位**，标签页复用/切换目录后会残留：
    // 浏览页多处（粘贴分流、菜单、FAB、directory_screen）都按它判断，残留会导致
    // 非加密远程目录被当成加密远程处理。这里统一按路径复位。
    if (!path.startsWith('cryptremote://') && activeTab.isCryptRemote) {
      activeTab.isCryptRemote = false;
    }
    if (path.startsWith('cryptremote://')) {
      if (showLoading) {
        activeTab.isLoading = true;
        notifyListeners();
      }
      if (recordHistory && path.isNotEmpty) {
        _pushPathToHistory(path);
      }
      try {
        await _ensureCryptMountsLoaded();
        var mount = CryptStreamServer.instance.findRemoteMount(path);
        mount ??= await _buildRemoteMountForPath(path);
        if (mount == null) throw StateError('未找到远程加密挂载点: $path');
        if (CryptStreamServer.instance.findRemoteMount(path) == null) {
          CryptStreamServer.instance.registerRemoteMount(mount);
        }
        NetworkConnectionModel? conn;
        for (final c in NetworkConnectionsService.getConnections()) {
          if (c.id == mount.remoteConnId) {
            conn = c;
            break;
          }
        }
        if (conn == null) throw StateError('远程连接不存在: ${mount.remoteConnId}');
        // 复用长连接：浏览页期间保持连接，离开/关闭标签页时由 closeTab 断开。
        final client = NetworkConnectionsService.buildRemoteClient(conn);
        await client.connect();
        // 从普通远程目录「自动识别」切换过来时，旧连接必须显式断开，否则泄漏。
        final prevClient = activeTab.remoteClient;
        if (prevClient != null) {
          unawaited(prevClient.disconnect().catchError((_) {}));
        }
        activeTab.remoteClient = client;
        activeTab.remoteConnection = conn;
        activeTab.isRemote = true;
        activeTab.isCryptRemote = true;
        activeTab.currentPath = path;
        final lister = RemoteCryptDirectoryLister(mount, client);
        final entries = await lister.listDirectory(
          path,
          showHidden: _showHiddenFiles,
        );
        final folders = <FileItemModel>[];
        final files = <FileItemModel>[];
        for (final e in entries) {
          final item = _cryptRemoteEntryToFileItem(e, mount);
          if (e.isDirectory) {
            folders.add(item);
          } else {
            files.add(item);
          }
        }
        _sortList(folders, path);
        _sortList(files, path);
        activeTab.currentFiles = [...folders, ...files];
        debugPrint(
          '[ZenFile] 远程加密目录加载成功: $path，目录 ${folders.length} / 文件 ${files.length}'
          '${files.isNotEmpty ? '，首项 ${files.first.name}' : ''}',
        );
      } catch (e) {
        debugPrint('[ZenFile] 远程加密目录加载失败: $e');
        // 枚举失败绝不置空（用户会误以为文件丢失），保留上次列表或给空列表。
        activeTab.currentFiles = activeTab.currentFiles;
      }
      activeTab.isLoading = false;
      _persistTabs();
      notifyListeners();
      return;
    }

    // ── Remote branch ──
    if (activeTab.isRemote && activeTab.remoteClient != null) {
      // 若当前 tab/path 正处于上传后最终化等待中，抑制可见目录刷新。
      // 这样即使手动下拉刷新 / 页面重入等入口调用 loadDirectory，也不会把 openlist
      // 本机储存的 staging 中间态暴露给用户。最终化完成后 scheduleRemoteRefreshAfterUpload
      // 会主动揭示一次。
      if (_pendingFinalizePaths[_activeTabIndex]?.contains(path) == true) {
        debugPrint(
          '[ZenFile] loadDirectory suppressed for pending finalize: tab=$_activeTabIndex path=$path',
        );
        return;
      }
      if (showLoading) {
        activeTab.isLoading = true;
        notifyListeners();
      }
      // 记录新路径到历史栈（用于前进/后退导航）
      if (recordHistory && path.isNotEmpty) {
        _pushPathToHistory(path);
      }
      // 记住进入前的路径：列目录失败时要回滚（见下方 catch），否则面包屑会
      // 停在目标路径而内容仍是上一层（用户反馈的「路径多一级、下面没变化」）。
      final String previousPath = activeTab.currentPath;
      try {
        activeTab.currentPath = path;
        List<RemoteFileItem> remoteItems;
        try {
          if (activeTab.remoteClient == null && activeTab.remoteConnection != null) { await _rebuildRemoteClient(activeTab); }
          remoteItems = await activeTab.remoteClient!.listDirectory(
            path,
            forceRefresh: forceRefresh,
          );
        } catch (e) {
          // 会话被系统/服务器回收时（切后台、网络切换）自动重建连接并重试一次。
          // 否则用户回到应用看到的目录会一直加载失败，且只能退出连接重进。
          final lost =
              !activeTab.isCryptRemote && isRemoteConnectionLostError(e);
          WebdavDebugLog.log('[smb] load FAIL path=$path lost=$lost err=$e');
          if (!activeTab.isCryptRemote && lost) {
            final reconnected = await _rebuildRemoteClient(activeTab);
            if (!reconnected) rethrow;
            debugPrint('[ZenFile] 列目录失败已重建连接并重试: $path');
            remoteItems = await activeTab.remoteClient!.listDirectory(
              path,
              forceRefresh: true,
            );
            WebdavDebugLog.log(
              '[smb] load RETRY OK after rebuild path=$path items=${remoteItems.length}',
            );
          } else {
            rethrow;
          }
        }
        // ⚠️ 这里**不要**再排一次序：下方 `_sortList` 会按用户设置的排序规则
        // （名称/时间/大小/类型）完整重排，而 `[...remoteFolders, ...remoteFiles]`
        // 已经保证「目录在前」。此前这里还有一次 `remoteItems.sort`（按 name
        // toLowerCase 比较），对同一份列表等于白排一遍 —— 大目录（数千条）时
        // 纯属白白增加一次 O(n log n) 比较开销，徒增进入目录的延迟。
        // 「自动关联远程加密文件」：用刚拉取到的列表就地判定（零额外请求），
        // 命中即登记为「关联远程加密目录」。用 unawaited —— 判定失败/未命中
        // 都不该影响目录显示，更不能拖慢进入目录的速度。
        // 「自动关联远程加密文件」：用刚拉取到的列表就地判定（零额外请求），
        // 命中即登记为「关联远程加密目录」。
        //
        // ⚠️ 这里是 **await**（不是 unawaited）：登记成功后必须立刻按加密视图
        // 重新列一次目录，用户当场就看到明文名。早先是 fire-and-forget，本次
        // 列表照旧输出密文名，而用户通常不会主动再进一次目录 —— 表现为
        // 「开关开了却什么都没发生」。
        //
        // 判据只读内存里已有的列表，最多 200 次纯 CPU 的往返校验；未命中时
        // 也只是两次 SharedPreferences / 安全存储读，相对列目录本身的网络
        // 往返可以忽略。
        final assocConnId = activeTab.remoteConnection?.id;
        if (assocConnId != null && assocConnId.isNotEmpty) {
          final serverDir = _serverPathFromBrowserPath(path);
          if (serverDir.startsWith('/')) {
            final newlyAssociated = await _maybeAutoAssociateRemoteDir(
              assocConnId,
              serverDir,
              remoteItems,
            );
            if (newlyAssociated) {
              await loadDirectory(
                'cryptremote://$assocConnId|$serverDir',
                showLoading: showLoading,
                clearCache: clearCache,
                recordHistory: recordHistory,
                forceRefresh: forceRefresh,
              );
              return;
            }
          }
        }
        activeTab.currentFiles = remoteItems
            .map((r) => FileItemModel.fromRemoteFileItem(r))
            .toList();
        // 应用置顶逻辑（与本地目录一致）
        final remoteFolders = activeTab.currentFiles
            .where((e) => e.isDirectory)
            .toList();
        final remoteFiles = activeTab.currentFiles
            .where((e) => !e.isDirectory)
            .toList();
        _sortList(remoteFolders, path);
        _sortList(remoteFiles, path);
        activeTab.currentFiles = [...remoteFolders, ...remoteFiles];
      } catch (e) {
        debugPrint('Error loading remote directory: $e');
        WebdavDebugLog.log(
          '[smb] load FINAL FAIL (keep-old-list + rollback path) path=$path err=$e',
        );
        // 修复A（问题1）：取消/网络抖动/服务端临时错误不应清空已显示的远程目录，
        // 保留上次成功的列表，避免目录瞬间变空（用户可下拉重试）。isLoading 已在
        // 下方统一置 false 并 notifyListeners()，这里不再 currentFiles = []。
        //
        // ⚠️ 但 currentPath 必须一并回滚：它在上面已被改成目标路径，若只保留旧列表
        // 而不回滚路径，就会出现「面包屑已进入 Music、内容仍是上层共享列表」的错位
        // 状态（用户反馈：点共享名后目录多一级、下面没变化），且后续的新建/上传会
        // 拿这个打不开的路径当目标。回滚后 UI 保持「留在原地」的一致状态。
        activeTab.currentPath = previousPath;
        // 失败必须让用户看见：否则点共享名后「没反应」，用户无法区分是没点中还是
        // 列目录失败。同时把真实异常带出来 —— release 包已关闭 WebdavDebugLog，
        // 用户截图这条提示就是唯一的现场证据。
        final ctx = _gateContext(null);
        if (ctx != null && ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              // 经 localizeRemoteError 映射为友好文案（用户反馈：SMB
              // STATUS_ACCESS_DENIED 直接弹英文原始异常）。原始英文仍在
              // 上方 WebdavDebugLog.log 与 debugPrint 里保留供排查。
              content: Text(L10n.of(ctx).ui_remote_load_failed(
                  localizeRemoteError(e, L10n.of(ctx)))),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      activeTab.isLoading = false;
      _persistTabs();
      notifyListeners();
      return;
    }

    // Normalize legacy sdcard paths to canonical /storage/emulated/0
    String resolvedPath = path.replaceAll(RegExp(r'/+'), '/');
    if (resolvedPath.startsWith('/sdcard')) {
      resolvedPath = resolvedPath.replaceFirst(
        '/sdcard',
        '/storage/emulated/0',
      );
    } else if (resolvedPath.startsWith('/mnt/sdcard')) {
      resolvedPath = resolvedPath.replaceFirst(
        '/mnt/sdcard',
        '/storage/emulated/0',
      );
    }
    // Windows 本地路径去污染：持久化标签页可能带着 POSIX 假设拼接出的
    // 前导 `/`（如 `/D:\Users\...`），Directory.exists 必然失败并坠入受限模式。
    // 桌面端剥掉盘符前的斜杠即可恢复浏览（对正常路径零影响）。
    if (Platform.isWindows &&
        !resolvedPath.contains('://') &&
        RegExp(r'^/[A-Za-z]:[\\/]').hasMatch(resolvedPath)) {
      resolvedPath = resolvedPath.substring(1);
    }
    path = resolvedPath;

    if (clearCache) {
      clearFolderItemCountsCache();
    }
    if (currentPath != path) {
      _highlightedPaths.clear();
    }
    // 记录新路径到历史栈（用于前进/后退导航）
    if (recordHistory && path.isNotEmpty) {
      _pushPathToHistory(path);
    }
    if (_storageVolumes.isEmpty) {
      _detectStorageVolumes();
    }

    if (showLoading) {
      activeTab.isLoading = true;
      notifyListeners();
    }

    activeTab.isRestrictedMode = isRestrictedPath(path);

    // 「通道可用但枚举为空」标记：用于区分「目录真的是空的」与「读不到」。
    // 旧实现把「list 成功但返回 0 项」与「list 抛异常」一律当失败，于是空目录会
    // 一路掉到下方权限分支、被误报成「需要授权」——用户在受限目录里删掉最后一个
    // 条目后必然撞上。这里留一个旁证：只要某个通道的 opendir 被放行（哪怕 0 项），
    // 就说明目录真实存在。声明在此处是为了让后面的受限权限分支也能读到。
    var emptyButUsable = false;

    // ── Android/data 路径的特殊处理（问题：部分 ROM 的 FUSE 层拦截 Shizuku shell
    // 但允许标准 Java File API 访问）─────────────────────────────────────────────
    // 策略：先尝试标准 Directory.list()（不走受限模式），成功则直接返回；
    // 失败或返回空时再走 Shizuku/root 受限模式。
    // 这样即便 Shizuku 被 FUSE 拦截，标准 API 仍可正常工作（部分 ROM 行为）。
    if (activeTab.isRestrictedMode && _isRestrictedAndroidPath(path)) {
      // ── Android/data 多级 fallback 策略 ──────────────────────────────────
      // 1a. 标准 API（/storage/...）：不以 exists() 为门槛——部分 ROM 的 FUSE
      //     层拦截 stat 但放行 opendir，直接 list() 更宽容。
      // 1b. '/./' 变体路径（/storage/emulated/0/Android/./data）：vivo 等定制
      //     ROM 对 /Android/{data,obb} 的拦截基于路径串匹配，插入 '/./'
      //     组件可绕过（用户经收藏夹自定义路径验证该机制可行）。成功后把
      //     条目路径归一化回标准路径。
      // 2. 原始路径（/data/media/0/...）：Kotlin Java File API（app 进程内）。
      // 3. Shizuku/root shell：底层路径与 FUSE 直达路径双跳（见 listFiles）。
      // 4. SAF 系统授权兜底。
      debugPrint('[ZenFile] Trying Android/data access for: $path');

      // 1a 探测：opendir 被放行但返回 0 项时置 emptyButUsable（见上方声明处注释），
      // 供受限权限分支区分「目录真空」与「读不到」。
      Future<List<FileItemModel>?> tryStandardApi(String target) async {
        try {
          final entities = await Directory(target).list().toList();
          debugPrint(
            '[ZenFile] Standard API ($target) returned ${entities.length} items',
          );
          if (entities.isEmpty) {
            emptyButUsable = true; // opendir 被放行 ⇒ 目录存在且为空
            return null;
          }
          // 分批 stat，避免大目录一次性并发 stat 淹没事件循环（同 _listPlainDirectory）。
          final items = <FileItemModel>[];
          const batch = 200;
          for (var i = 0; i < entities.length; i += batch) {
            final chunk = entities.skip(i).take(batch);
            items.addAll(
              await Future.wait(
                chunk.map((e) => FileItemModel.fromEntityAsync(e)),
              ),
            );
            if (i + batch < entities.length) {
              await Future<void>.delayed(Duration.zero);
            }
          }
          final folders = <FileItemModel>[];
          final files = <FileItemModel>[];
          for (var item in items) {
            if (!_showHiddenFiles && item.isHidden) continue;
            if (item.isDirectory) {
              folders.add(item);
            } else {
              files.add(item);
            }
          }
          return [...folders, ...files];
        } catch (e) {
          debugPrint('[ZenFile] Standard API exception for $target: $e');
          return null;
        }
      }

      // 1a. 标准 API
      var stdItems = await tryStandardApi(path);
      // 1b. '/./' 变体路径（仅标准路径失败时尝试）
      final dotVariant = _androidDotVariantPath(path);
      if (stdItems == null && dotVariant != null) {
        stdItems = await tryStandardApi(dotVariant);
        if (stdItems != null) {
          debugPrint('[ZenFile] Dot variant path worked: $dotVariant');
          stdItems = stdItems
              .map(
                (it) => FileItemModel.fromCustom(
                  path: it.path.replaceAll('/Android/./', '/Android/'),
                  isDirectory: it.isDirectory,
                  size: it.size,
                  modified: it.modified,
                ),
              )
              .toList();
        }
      }
      // 1c. 零宽字符变体路径：向 /Android/{data,obb} 组件注入零宽字符
      //     （U+200B）。内核 case-fold 未修补的设备上，访问控制的串匹配
      //     失配而解析仍折叠回真实目录，标准 API 可直接列目录。多种注入
      //     位置依次尝试；成功后将条目路径归一化回标准路径。
      if (stdItems == null) {
        for (final variant in androidRestrictedVariants(path)) {
          final variantItems = await tryStandardApi(variant);
          if (variantItems == null) continue;
          debugPrint('[ZenFile] Zero-width variant path worked: $variant');
          stdItems = variantItems
              .map(
                (it) => FileItemModel.fromCustom(
                  path: normalizeVariantChildPath(it.path, variant, path),
                  isDirectory: it.isDirectory,
                  size: it.size,
                  modified: it.modified,
                ),
              )
              .toList();
          break;
        }
      }
      if (stdItems != null) {
        final folders = stdItems.where((e) => e.isDirectory).toList();
        final files = stdItems.where((e) => !e.isDirectory).toList();
        final filteredFiles = _filterType == FileFilterType.all
            ? files
            : files.where((e) => _matchesFilter(e.path)).toList();
        final filteredFolders =
            (_filterType != FileFilterType.all && _hideFoldersInFilter)
            ? <FileItemModel>[]
            : folders;
        _sortList(filteredFolders, path);
        _sortList(filteredFiles, path);
        _maybeWarmFolderSizesForSort(filteredFolders, path);
        activeTab.currentPath = path;
        activeTab.currentFiles = [...filteredFolders, ...filteredFiles];
        activeTab.isLoading = false;
        activeTab.needsPermission = false;
        activeTab.useRootMode = false;
        activeTab.useShizukuMode = false;
        _persistTabs();
        notifyListeners();
        return;
      }

      // 2. 原始路径（/data/media/0/...）绕开 FUSE — Java File API（app 进程内）
      final rawItems = await RootShizukuService.listRawPath(
        path,
        showHiddenFiles: _showHiddenFiles,
      );
      debugPrint(
        '[ZenFile] Raw path (Kotlin) returned ${rawItems?.length ?? 'null'} items for $path',
      );
      if (rawItems != null && rawItems.isNotEmpty) {
        activeTab.currentPath = path;
        activeTab.currentFiles = rawItems;
        activeTab.isLoading = false;
        activeTab.needsPermission = false;
        activeTab.useRootMode = false;
        activeTab.useShizukuMode = false;
        _persistTabs();
        notifyListeners();
        return;
      }

      // 3. Shizuku/root shell（双路径），4. SAF — 继续走下方受限模式分支
    }

    if (activeTab.isRestrictedMode) {
      final status = await RootShizukuService.checkStatus();
      activeTab.isRootAvailable = status.isRootAvailable;
      // Shizuku 已授权时优先于 Root：Shizuku 授权是用户明确行为，比 root 检测可靠。
      // 修复 useRootMode 粘性 Bug：原逻辑 BRANCH A 条件为
      // isRootAvailable && (useRootMode || !isShizukuAvailable)，首次进入受限路径时
      // 若 Shizuku 未运行 + root 误判 → useRootMode=true → su 失败 → 空。之后即使
      // Shizuku 已授权，useRootMode 卡 true 永远走 root 失败，需导航到非受限路径才能
      // 重置。调换优先级后，Shizuku 已授权即走 Shizuku，不受 useRootMode 粘性影响。
      if (status.isShizukuAvailable && status.shizukuPermissionGranted) {
        activeTab.useShizukuMode = true;
        activeTab.useRootMode = false;
        activeTab.needsPermission = false;
      } else if (status.isRootAvailable) {
        activeTab.useRootMode = true;
        activeTab.useShizukuMode = false;
        activeTab.needsPermission = false;
      } else {
        // Shizuku 和 root 均不可用 → 尝试 SAF 授权访问
        // SAF 是 Android 11+ 官方推荐的访问 Android/data 的方式，
        // 无需 Shizuku 或 root，通过系统文件选择器授权。
        if (_isRestrictedAndroidPath(path)) {
          final safItems = await _trySafAccess(path);
          if (safItems != null) {
            activeTab.currentPath = path;
            activeTab.currentFiles = safItems;
            activeTab.isLoading = false;
            activeTab.needsPermission = false;
            activeTab.useRootMode = false;
            activeTab.useShizukuMode = false;
            _persistTabs();
            notifyListeners();
            return;
          }
        }
        // ⚠️ 判定「读不到」之前先排除「目录真的是空的」：若 1a/1b/1c 中任一
        // 通道的 opendir 被放行（只是 0 项），说明目录存在且为空，直接按空目录
        // 展示，不要弹「需要授权」——否则用户在受限目录里删掉最后一个条目后，
        // 刷新会把空目录误报成权限问题，看着像「删除把目录搞坏了」。
        // 例外：Android/{data,obb} 根层几乎不可能为空（至少含各应用包名目录），
        // 那里的「空」是 ROM 拦截的假象，仍按权限处理（保留原有根治逻辑）。
        if (emptyButUsable && !_isAndroidDataObbRoot(path)) {
          debugPrint(
            '[ZenFile] Restricted dir confirmed empty (opendir ok): $path',
          );
          activeTab.currentPath = path;
          activeTab.currentFiles = [];
          activeTab.isLoading = false;
          activeTab.needsPermission = false;
          activeTab.useRootMode = false;
          activeTab.useShizukuMode = false;
          _persistTabs();
          notifyListeners();
          return;
        }
        activeTab.needsPermission = true;
        activeTab.currentPath = path;
        activeTab.currentFiles = [];
        activeTab.isLoading = false;
        notifyListeners();
        return;
      }

      try {
        activeTab.currentPath = path;
        final items = await RootShizukuService.listFiles(
          path,
          useRoot: activeTab.useRootMode,
          showHiddenFiles: _showHiddenFiles,
        );
        // Shizuku shell 双路径均返回空时（部分 ROM 如 vivo FUSE/SELinux 拦截
        // shell），尝试 SAF 授权访问作为最终兜底。
        if (items.isEmpty && _isRestrictedAndroidPath(path)) {
          debugPrint('[ZenFile] Shizuku returned empty for $path, trying SAF');
          final safItems = await _trySafAccess(path);
          if (safItems != null) {
            activeTab.currentFiles = safItems;
            activeTab.isLoading = false;
            _persistTabs();
            notifyListeners();
            return;
          }
          // Android/{data,obb} 根层几乎不可能为空（至少包含各应用包名目录）。
          // 标准 API/变体路径/原始路径/shell 双路径/SAF 全部失败时，判定为
          // ROM 拦截：展示受限提示页（含系统授权按钮）而非静默空目录，
          // 避免用户误以为目录为空（vivo 授权 Shizuku 后空目录问题的根治）。
          if (_isAndroidDataObbRoot(path)) {
            debugPrint(
              '[ZenFile] All access methods blocked for $path, showing restricted banner',
            );
            activeTab.currentFiles = [];
            activeTab.isLoading = false;
            activeTab.needsPermission = true;
            _persistTabs();
            notifyListeners();
            return;
          }
        }
        final folders = items.where((e) => e.isDirectory).toList();
        final files = items.where((e) => !e.isDirectory).toList();

        final filteredFiles = _filterType == FileFilterType.all
            ? files
            : files.where((e) => _matchesFilter(e.path)).toList();
        final filteredFolders =
            (_filterType != FileFilterType.all && _hideFoldersInFilter)
            ? <FileItemModel>[]
            : folders;

        _sortList(filteredFolders, path);
        _sortList(filteredFiles, path);
        activeTab.currentFiles = [...filteredFolders, ...filteredFiles];
      } catch (e) {
        debugPrint('Error loading restricted directory: $e');
        // Shizuku 异常时也尝试 SAF
        if (_isRestrictedAndroidPath(path)) {
          final safItems = await _trySafAccess(path);
          if (safItems != null) {
            activeTab.currentFiles = safItems;
            activeTab.isLoading = false;
            _persistTabs();
            notifyListeners();
            return;
          }
        }
        if (_isAndroidDataObbRoot(path)) {
          activeTab.currentFiles = [];
          activeTab.isLoading = false;
          activeTab.needsPermission = true;
          _persistTabs();
          notifyListeners();
          return;
        }
        activeTab.currentFiles = [];
      }
      activeTab.isLoading = false;
      notifyListeners();
      return;
    }

    activeTab.needsPermission = false;
    activeTab.useRootMode = false;
    activeTab.useShizukuMode = false;

    try {
      // ── 加密挂载点（CryptVFS）：如果路径在加密挂载点内，使用 CryptVFS 枚举 ──
      await _ensureCryptMountsLoaded();
      // 优先用持久化挂载点；若没有，则探测「该目录内是否确实存在密文」，
      // 有则临时挂载它 —— 覆盖「原地加密发生在存储根目录」这类
      // 严禁建持久化挂载点、但其中密文又必须显示为原格式的位置。
      // 「自动关联本地加密文件」开关是浏览页是否把密文当加密目录处理的**总闸**
      // （2026-10-24 用户拍板）：关闭时浏览页按普通文件系统展示 —— 加密目录
      // 显示为密文名，与「尚未识别」的密文一模一样；只有打开开关，浏览时才会
      // 自动识别并显示明文名。
      //
      // ⚠️ 这里只 gate「显示」：`_analyzeCryptSource` / `_needsLocalCryptAccess`
      // 等操作链路仍照常查挂载点，因此密文文件照样能打开、解密、搬运。
      final assocLocalOn = CryptAutoEncryptService.instance.autoAssociateLocal;
      var cryptMount = assocLocalOn ? _findCryptMountForBrowse(path) : null;
      // 虚拟路径（如加密后的子文件夹）在磁盘上并不存在，需逐级上溯祖先目录探测，
      // 否则进入加密文件夹会一片空白。
      if (assocLocalOn) {
        cryptMount ??= await _ephemeralMountForDir(path);
        cryptMount ??= await _ancestorCryptMountFor(path);
      }
      final dir = Directory(path);
      final pathExists = await dir.exists();
      // 开关关闭后的兜底：路径只在加密视图里存在（磁盘上没有）—— 典型是
      // 「开着开关浏览进加密目录 → 关掉开关 → 重启应用恢复了那个标签页」。
      // 此时按普通目录枚举只会得到空列表（用户以为文件丢了），仍按加密目录枚举。
      if (cryptMount == null && !pathExists) {
        cryptMount =
            _findCryptMountForBrowse(path) ??
            await _ancestorCryptMountFor(path);
      }
      if (cryptMount != null) {
        debugPrint('[ZenFile] Loading encrypted directory via CryptVFS: $path');
        activeTab.currentPath = path;
        try {
          final lister = CryptDirectoryLister(cryptMount);
          final cryptEntries = await lister.listDirectory(
            path,
            showHidden: _showHiddenFiles,
          );

          final cryptFolders = <FileItemModel>[];
          final cryptFiles = <FileItemModel>[];

          for (final entry in cryptEntries) {
            final item = _cryptEntryToFileItem(entry);
            if (entry.isDirectory) {
              cryptFolders.add(item);
            } else {
              cryptFiles.add(item);
            }
          }

          final filteredCryptFiles = _filterType == FileFilterType.all
              ? cryptFiles
              : cryptFiles.where((e) => _matchesFilter(e.path)).toList();
          final filteredCryptFolders =
              (_filterType != FileFilterType.all && _hideFoldersInFilter)
              ? <FileItemModel>[]
              : cryptFolders;

          _sortList(filteredCryptFolders, path);
          _sortList(filteredCryptFiles, path);

          activeTab.currentFiles = [
            ...filteredCryptFolders,
            ...filteredCryptFiles,
          ];
        } catch (cryptErr) {
          debugPrint('[ZenFile] CryptVFS directory load failed: $cryptErr');
          // 兜底：按普通目录枚举（最差也只是显示密文名）。
          // 绝不可直接置空——那会让用户以为文件被删了（「加密后文件夹消失」）。
          try {
            activeTab.currentFiles = await _listPlainDirectory(path);
          } catch (_) {
            activeTab.currentFiles = [];
          }
        }
        activeTab.isLoading = false;
        _persistTabs();
        notifyListeners();
        return;
      }

      var plainLoaded = false;
      if (Platform.isWindows && (path == '/' || path == '\\')) {
        // Windows 虚拟「此电脑」根：列出所有盘符，不落到 Directory('/')。
        activeTab.currentPath = '/';
        activeTab.currentFiles = await _listWindowsDrives();
        plainLoaded = true;
      } else if (pathExists) {
        activeTab.currentPath = path;
        activeTab.currentFiles = await _listPlainDirectory(path);
        plainLoaded = true;
      }
      // ── 文件系统根目录 `/` 的兜底 ──────────────────────────────────────
      // 多数 ROM 的 SELinux 不允许 app 进程 readdir('/')（Dart IO 抛异常），
      // 部分 ROM 还会静默给出空列表，表现为「打开『系统根目录』一片空白」。
      // 这与 Android/data 属同一类问题：app 身份读不到，就交给 shell 身份去读。
      // 仅在真正的根目录、且 Dart IO 没给出任何条目时启用，普通目录不受影响。
      if (path == '/' && (!plainLoaded || activeTab.currentFiles.isEmpty)) {
        final shellItems = await _listSystemRootViaShell();
        if (shellItems != null && shellItems.isNotEmpty) {
          debugPrint(
            '[ZenFile] system root listed via shell: ${shellItems.length} items',
          );
          activeTab.currentPath = path;
          activeTab.currentFiles = shellItems;
        }
      }
    } catch (e) {
      debugPrint('Error loading directory: $e. Fallback to restricted mode.');
      // Auto fallback to restricted mode
      activeTab.isRestrictedMode = true;
      final status = await RootShizukuService.checkStatus();
      activeTab.isRootAvailable = status.isRootAvailable;
      // 同主分支：Shizuku 已授权优先于 Root，避免 useRootMode 粘性 Bug。
      if (status.isShizukuAvailable && status.shizukuPermissionGranted) {
        activeTab.useShizukuMode = true;
        activeTab.useRootMode = false;
        activeTab.needsPermission = false;
      } else if (status.isRootAvailable) {
        activeTab.useRootMode = true;
        activeTab.useShizukuMode = false;
        activeTab.needsPermission = false;
      } else {
        activeTab.needsPermission = true;
        activeTab.currentPath = path;
        activeTab.currentFiles = [];
        activeTab.isLoading = false;
        notifyListeners();
        return;
      }

      try {
        activeTab.currentPath = path;
        final items = await RootShizukuService.listFiles(
          path,
          useRoot: activeTab.useRootMode,
          showHiddenFiles: _showHiddenFiles,
        );
        final folders = items.where((e) => e.isDirectory).toList();
        final files = items.where((e) => !e.isDirectory).toList();

        final filteredFiles = _filterType == FileFilterType.all
            ? files
            : files.where((e) => _matchesFilter(e.path)).toList();
        final filteredFolders =
            (_filterType != FileFilterType.all && _hideFoldersInFilter)
            ? <FileItemModel>[]
            : folders;

        _sortList(filteredFolders, path);
        _sortList(filteredFiles, path);
        activeTab.currentFiles = [...filteredFolders, ...filteredFiles];
      } catch (err) {
        debugPrint('Error loading restricted directory fallback: $err');
        activeTab.currentFiles = [];
      }
    }

    activeTab.isLoading = false;
    _persistTabs();
    notifyListeners();
  }

  void toggleSelection(String path) {
    if (selectedPaths.contains(path)) {
      selectedPaths.remove(path);
    } else {
      selectedPaths.add(path);
    }
    notifyListeners();
  }

  /// 上次范围滑动的条目路径（仅用于取消勾选时清理；范围填充已改为就近已选条目）。
  String? _rangeAnchorPath;

  /// 长按选择（就近范围填充版）：
  /// - 已选中项：再次左右滑 / 调用本方法 → 取消该项选中；
  /// - 非多选状态：选中该项并记录为锚点（与 toggleSelection 单选行为一致）；
  /// - 多选状态：以**当前列表中距本项最近的已选中项**为锚点，仅填充它与本项
  ///   之间的条目（含两端），不会跨过中间未选空隙把早前独立的选区一并卷入。
  ///   例：已选 1、2、3 与 7，从 9 横滑 → 锚点为 7，只补 8、9（123 保持不变，
  ///   共 6 项），而不是把 1..9 全部选中；等距时取靠前一侧，保证连续向右扩展
  ///   始终沿着已有选区末段推进。
  /// 单击（toggleSelection）不触发填充，只做普通勾选/取消勾选。
  void longPressSelect(String path) {
    final list = currentFiles;
    final idx = list.indexWhere((f) => f.path == path);
    if (idx < 0) {
      // 不在当前可见列表（理论上不会发生）：退化为普通单选
      _rangeAnchorPath = path;
      toggleSelection(path);
      return;
    }
    // 已勾选条目再次左右滑：取消该项勾选（轻点勾选开关的补充入口）。
    if (selectedPaths.contains(path)) {
      selectedPaths.remove(path);
      if (selectedPaths.isEmpty || _rangeAnchorPath == path) {
        _rangeAnchorPath = null;
      }
      notifyListeners();
      return;
    }
    if (selectedPaths.isEmpty) {
      selectedPaths.add(path);
      _rangeAnchorPath = path;
      notifyListeners();
      return;
    }
    // 就近锚点：只与距当前项最近的一段已选区相连，避免跨空隙合并早前选区。
    int anchorIdx = -1;
    int bestDist = 1 << 30;
    for (int i = 0; i < list.length; i++) {
      if (!selectedPaths.contains(list[i].path)) continue;
      final dist = (i - idx).abs();
      // 索引递增遍历，等距时保留先遇到的靠前一侧，不更新
      if (dist < bestDist) {
        bestDist = dist;
        anchorIdx = i;
      }
    }
    if (anchorIdx < 0) {
      // 已选中项都不在当前列表：退化为普通单选
      _rangeAnchorPath = path;
      toggleSelection(path);
      return;
    }
    final lo = anchorIdx < idx ? anchorIdx : idx;
    final hi = anchorIdx < idx ? idx : anchorIdx;
    for (int i = lo; i <= hi; i++) {
      selectedPaths.add(list[i].path);
    }
    // 锚点前移到本次长按项（连续长按可以继续扩展范围）
    _rangeAnchorPath = path;
    notifyListeners();
  }

  void selectAll() {
    selectedPaths.clear();
    selectedPaths.addAll(currentFiles.map((f) => f.path));
    notifyListeners();
  }

  void clearSelection() {
    selectedPaths.clear();
    _rangeAnchorPath = null;
    notifyListeners();
  }

  /// 反选：以当前目录列表为准，选中未选项、取消已选项。
  /// 不在当前列表中的历史选中项一并丢弃，结果与当前目录展示一致。
  void invertSelection() {
    final all = currentFiles.map((f) => f.path).toSet();
    final next = all.difference(selectedPaths.toSet());
    selectedPaths
      ..clear()
      ..addAll(next);
    _rangeAnchorPath = null;
    notifyListeners();
  }

  Future<void> togglePinPath(String path) async {
    await PinService.togglePin(path);
    // ⚠️ 必须用 activeTab.currentFiles（原始列表），不能用 currentFiles getter
    // ——后者在分类过滤模式下返回过滤后的副本，排序写回会把被过滤掉的文件
    // 从 tab 状态里永久丢掉（直到重新 loadDirectory）。
    final raw = activeTab.currentFiles;
    final folders = raw.where((e) => e.isDirectory).toList();
    final files = raw.where((e) => !e.isDirectory).toList();
    _sortList(folders, currentPath);
    _sortList(files, currentPath);
    activeTab.currentFiles = [...folders, ...files];
    notifyListeners();
  }

  void refreshDirectoryView() {
    final raw = activeTab.currentFiles;
    final folders = raw.where((e) => e.isDirectory).toList();
    final files = raw.where((e) => !e.isDirectory).toList();
    _sortList(folders, currentPath);
    _sortList(files, currentPath);
    activeTab.currentFiles = [...folders, ...files];
    notifyListeners();
  }

  /// 上传完成后后台等待服务端“最终化”（临时文件→目标文件），**期间不刷新可见
  /// 目录**，最终化完成后再一次性揭示目录。
  ///
  /// **核心修复（问题2 / 问题3）**：旧逻辑每 2s 调用 [loadDirectoryForTab] 刷新**可见
  /// 目录**，会把 openlist 本机储存的 staging 状态（临时文件 + 目标文件 0KB 逐步增长）
  /// 暴露给用户；对 FTP 而言每次刷新都是同一 `_ftpConnect` 单连接的 CWD+LIST，与用户
  /// 手动刷新并发时会竞争同一连接导致 CWD 错乱甚至闪退。
  ///
  /// 新逻辑：轮询 `client.finalizeUpload()`（后台 LIST，不碰可见目录）判断服务端是否
  /// 已最终化；**只有**最终化完成时才做一次 [loadDirectoryForTab] 揭示。这样用户在整个
  /// 上传→落盘期间看到的始终是「旧目录」（或干脆完成后的最终目录），绝不会看到中间态，
  /// 也消除了 FTP 单连接高频 LIST 的并发竞争。
  void scheduleRemoteRefreshAfterUpload(
    String dir,
    int? targetTabIndex, {
    String targetName = '',
    int expectedSize = 0,
  }) {
    debugPrint(
      'scheduleRemoteRefreshAfterUpload: start for $dir target=$targetTabIndex expectedSize=$expectedSize',
    );
    unawaited(
      Future(() async {
        const maxAttempts = 120;
        const interval = Duration(milliseconds: 2000);
        int? idx;
        RemoteClient? client;

        void markPending(bool pending) {
          if (idx == null) return;
          if (pending) {
            (_pendingFinalizePaths[idx] ??= {}).add(dir);
          } else {
            _pendingFinalizePaths[idx]?.remove(dir);
            if (_pendingFinalizePaths[idx]?.isEmpty == true) {
              _pendingFinalizePaths.remove(idx);
            }
          }
        }

        try {
          for (int i = 0; i < maxAttempts; i++) {
            // 正在新粘贴 / 操作已取消 → 停止轮询，避免与新的上传/加载相互干扰
            if (_isPasting || _isOperationCancelled) {
              debugPrint(
                'scheduleRemoteRefreshAfterUpload: stop (pasting=$_isPasting, cancelled=$_isOperationCancelled)',
              );
              return;
            }
            // 定位目标远程 tab：优先使用上传目标 tabIndex，否则按 currentPath 匹配
            idx =
                (targetTabIndex != null &&
                    targetTabIndex >= 0 &&
                    targetTabIndex < _tabs.length &&
                    _tabs[targetTabIndex].isRemote)
                ? targetTabIndex
                : null;
            if (idx == null) {
              for (int t = 0; t < _tabs.length; t++) {
                if (_tabs[t].isRemote && _tabs[t].currentPath == dir) {
                  idx = t;
                  break;
                }
              }
            }
            if (idx == null) {
              debugPrint(
                'scheduleRemoteRefreshAfterUpload: no remote tab for $dir, stop',
              );
              return;
            }
            final tab = _tabs[idx];
            client = tab.remoteClient;
            if (client == null) {
              debugPrint(
                'scheduleRemoteRefreshAfterUpload: no client for tab$idx, stop',
              );
              return;
            }
            // 标记该 tab/path 正在最终化，抑制同路径的可见目录刷新（补充防御）。
            markPending(true);

            // 首轮立即检测（不延迟），让 WebDAV/SMB/网盘等原子上传立刻完成最终化，
            // 避免额外的揭示延迟；FTP/SFTP 在 openlist 上一般尚未最终化，会进入等待。
            if (i > 0) {
              await Future.delayed(interval);
            }
            try {
              // 只问服务端“是否已最终化”，**不刷新可见目录**（关键修复点）。
              final ok = await client.finalizeUpload(
                dir,
                targetName,
                expectedSize,
              );
              if (ok) {
                // 最终化完成：先取消 pending 标记，再一次性刷新可见目录（否则
                // loadDirectory 的 pending 防御会把这次必要的揭示也跳过）。
                markPending(false);
                try {
                  await loadDirectoryForTab(
                    idx,
                    dir,
                    showLoading: false,
                    clearCache: true,
                    forceRefresh: true,
                  );
                } catch (e) {
                  debugPrint(
                    'scheduleRemoteRefreshAfterUpload: final refresh error $e',
                  );
                }
                notifyListeners();
                debugPrint(
                  'scheduleRemoteRefreshAfterUpload: finalized after $i attempts, stop',
                );
                return;
              }
              debugPrint(
                'scheduleRemoteRefreshAfterUpload: attempt $i not finalized yet',
              );
            } catch (e) {
              // finalizeUpload 内部 LIST 失败（网络抖动/服务器忙）属正常，继续下一轮
              debugPrint(
                'scheduleRemoteRefreshAfterUpload: finalizeUpload error $e',
              );
            }
          }
          // 达到最大轮询次数仍未最终化：做一次尽力刷新，避免 UI 停留在旧状态。
          // 刷新前取消 pending 标记，否则会被 loadDirectory 的防御跳过。
          markPending(false);
          if (idx != null && client != null) {
            try {
              await loadDirectoryForTab(
                idx,
                dir,
                showLoading: false,
                clearCache: true,
                forceRefresh: true,
              );
              notifyListeners();
            } catch (_) {}
          }
          debugPrint('scheduleRemoteRefreshAfterUpload: maxAttempts reached');
        } finally {
          markPending(false);
        }
      }),
    );
  }

  void copyFile(String path) {
    // zip:// 条目允许进剪贴板（v2）：粘贴时由 _pasteFileToTab 分流 —— 进 zip 内
    // 追加 / 解压写入真实目录。
    if (path.startsWith('zip://')) {
      setClipboard([path], isCut: false);
      return;
    }
    if (currIsRemote) {
      if (currentFiles.isEmpty) {
        setClipboard([path], isCut: false);
        return;
      }
      final item = currentFiles.firstWhere(
        (f) => f.path == path,
        orElse: () => currentFiles.first,
      );
      if (item.remoteSource != null && activeTab.remoteConnection != null) {
        setRemoteClipboard(
          [item.remoteSource!],
          isCut: false,
          connection: activeTab.remoteConnection!,
        );
        return;
      }
    }
    setClipboard([path], isCut: false);
  }

  void cutFile(String path) {
    // zip:// 条目允许剪切（v2）：虚拟路径进剪贴板，粘贴成功后从源 zip 删除。
    if (path.startsWith('zip://')) {
      setClipboard([path], isCut: true);
      return;
    }
    if (currIsRemote) {
      if (currentFiles.isEmpty) {
        setClipboard([path], isCut: true);
        return;
      }
      final item = currentFiles.firstWhere(
        (f) => f.path == path,
        orElse: () => currentFiles.first,
      );
      if (item.remoteSource != null && activeTab.remoteConnection != null) {
        setRemoteClipboard(
          [item.remoteSource!],
          isCut: true,
          connection: activeTab.remoteConnection!,
        );
        return;
      }
    }
    setClipboard([path], isCut: true);
  }

  void copySelected() {
    if (selectedPaths.isEmpty) return;
    // zip:// 虚拟路径可进剪贴板（v2）：zip 视图内多选复制，粘贴时按源分流。
    if (selectedPaths.any((p) => p.startsWith('zip://'))) {
      setClipboard(selectedPaths.toList(), isCut: false);
      selectedPaths.clear();
      notifyListeners();
      return;
    }
    if (currIsRemote) {
      final items = currentFiles
          .where((f) => selectedPaths.contains(f.path))
          .where((f) => f.remoteSource != null)
          .map((f) => f.remoteSource!)
          .toList();
      if (items.isNotEmpty && activeTab.remoteConnection != null) {
        setRemoteClipboard(
          items,
          isCut: false,
          connection: activeTab.remoteConnection!,
        );
        selectedPaths.clear();
        notifyListeners();
        return;
      }
    }
    setClipboard(selectedPaths.toList(), isCut: false);
    selectedPaths.clear();
    notifyListeners();
  }

  void cutSelected() {
    if (selectedPaths.isEmpty) return;
    // zip:// 虚拟路径可剪切（v2）：粘贴成功后从源 zip 删除对应条目。
    if (selectedPaths.any((p) => p.startsWith('zip://'))) {
      setClipboard(selectedPaths.toList(), isCut: true);
      selectedPaths.clear();
      notifyListeners();
      return;
    }
    if (currIsRemote) {
      final items = currentFiles
          .where((f) => selectedPaths.contains(f.path))
          .where((f) => f.remoteSource != null)
          .map((f) => f.remoteSource!)
          .toList();
      if (items.isNotEmpty && activeTab.remoteConnection != null) {
        setRemoteClipboard(
          items,
          isCut: true,
          connection: activeTab.remoteConnection!,
        );
        selectedPaths.clear();
        notifyListeners();
        return;
      }
    }
    setClipboard(selectedPaths.toList(), isCut: true);
    selectedPaths.clear();
    notifyListeners();
  }

  /// [toTrash] 为 null（删除确认弹窗被跳过）时沿用回收站设置的既有默认
  /// 行为；非 null 时以本次弹窗勾选状态为准（勾选=进回收站，不勾=直接删除）。
  Future<void> deleteSelected({bool? toTrash}) async {
    if (selectedPaths.isEmpty) return;
    // zip:// 条目（zip 视图内多选）：走 zip 重写删除（v2）。
    if (selectedPaths.any((p) => p.startsWith('zip://'))) {
      final zipPaths = selectedPaths
          .where((p) => p.startsWith('zip://'))
          .toList();
      selectedPaths.clear();
      notifyListeners();
      await deleteZipEntries(zipPaths);
      return;
    }
    // 快照待删路径：finally 中会清空 selectedPaths，需提前保留用于媒体列表裁剪。
    final deletedPaths = List<String>.from(selectedPaths);

    activeTab.isLoading = true;
    notifyListeners();

    try {
      if (activeTab.isRemote && activeTab.remoteClient != null) {
        final client = activeTab.remoteClient!;
        for (final path in selectedPaths) {
          final file = currentFiles.cast<FileItemModel?>().firstWhere(
            (f) => f?.path == path,
            orElse: () => null,
          );
          if (file == null) {
            debugPrint('Cannot delete $path: file not found in current list');
            continue;
          }
          final remotePath = file.remoteSource?.path ?? file.path;
          await client.delete(remotePath, file.isDirectory);
        }
      } else if (toTrash ?? RecycleBinService.isEnabled()) {
        for (final path in selectedPaths) {
          await RecycleBinService.moveToTrash(path, useRoot: useRootMode);
        }
      } else {
        for (final path in selectedPaths) {
          if (isRestrictedPath(path)) {
            await _deleteRestrictedItem(path);
          } else {
            final type = FileSystemEntity.typeSync(path);
            if (type == FileSystemEntityType.directory) {
              await Directory(path).delete(recursive: true);
            } else {
              await File(path).delete();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting selected files: $e');
      rethrow;
    } finally {
      // 确保删除失败时也清理 loading 状态，避免 UI 卡死
      selectedPaths.clear();
      activeTab.isLoading = false;
      notifyListeners();
    }

    await loadDirectory(currentPath, showLoading: false, clearCache: true);
    // 本地多选删除后即时通知媒体列表裁剪，避免分类页残留空白图标。
    if (!activeTab.isRemote && activeTab.remoteClient == null) {
      MediaProvider.instance?.pruneDeletedMediaPaths(deletedPaths);
    }
  }

  /// 分类页多选删除的本地分支（2026-12-19）：与 [deleteSelected] / [deleteFile]
  /// 共用同一套本地删除机制——受限路径（Android/{data,obb} 等）走
  /// [_deleteRestrictedItem] 多通道兜底、回收站移动带 [useRootMode]、
  /// 目录递归删除；与旧 MediaProvider.deleteMediaItems 的裸 File.delete
  /// （异常静默吞掉、无受限路径处理）不同，这里逐条收集失败路径返回给
  /// 调用方做「删除失败」反馈。
  ///
  /// 返回删除失败的路径列表；全部成功时为空列表。成功删除的路径已通过
  /// [MediaProvider.pruneDeletedMediaPaths] 通知媒体列表裁剪。
  Future<List<String>> deleteLocalPaths(
    List<String> paths, {
    bool? toTrash,
  }) async {
    final failed = <String>[];
    final deleted = <String>[];
    for (final path in paths) {
      try {
        if (toTrash ?? RecycleBinService.isEnabled()) {
          await RecycleBinService.moveToTrash(path, useRoot: useRootMode);
        } else if (isRestrictedPath(path)) {
          await _deleteRestrictedItem(path);
        } else {
          final type = FileSystemEntity.typeSync(path);
          if (type == FileSystemEntityType.directory) {
            await Directory(path).delete(recursive: true);
          } else {
            await File(path).delete();
          }
        }
        deleted.add(path);
      } catch (e) {
        debugPrint('[ZenFile] deleteLocalPaths failed: $path, $e');
        failed.add(path);
      }
    }
    if (deleted.isNotEmpty) {
      MediaProvider.instance?.pruneDeletedMediaPaths(deleted);
    }
    return failed;
  }

  /// 粘贴「活动剪贴板」（最新任务）。粘贴完成后按语义移除该任务：
  /// 剪切任务始终移除；复制任务仅 clearAfterPaste=true 时移除。
  Future<void> pasteFile(
    BuildContext context, {
    bool clearAfterPaste = true,
  }) async {
    await _runPasteWithTaskRemoval(
      context,
      _activeTabIndex,
      clearAfterPaste: clearAfterPaste,
    );
  }

  Future<void> pasteFileToTab(
    BuildContext context,
    int targetTabIndex, {
    bool clearAfterPaste = true,
  }) async {
    await _runPasteWithTaskRemoval(
      context,
      targetTabIndex,
      clearAfterPaste: clearAfterPaste,
    );
  }

  /// 粘贴指定任务（多任务剪贴板：面板中每个任务独立粘贴）。
  /// [targetTabIndex] 缺省粘贴到当前活动 tab。
  Future<void> pasteClipboardTask(
    BuildContext context, {
    required int taskIndex,
    bool clearAfterPaste = true,
    int? targetTabIndex,
  }) async {
    if (taskIndex < 0 || taskIndex >= _clipboardTasks.length) return;
    // zip:// 目标/源的粘贴分流在 _pasteFileToTab 内处理（v2：支持写入压缩包）。
    final task = _clipboardTasks[taskIndex];
    // 载入活动字段（粘贴链路读取活动字段）
    _loadTaskIntoActive(task);
    await _runPasteWithTaskRemoval(
      context,
      targetTabIndex ?? _activeTabIndex,
      clearAfterPaste: task.isCut ? true : clearAfterPaste,
      taskIndex: taskIndex,
    );
  }

  /// 统一粘贴包装：调 _pasteFileToTab 粘贴活动剪贴板，随后按语义移除任务。
  /// [taskIndex] 提供时移除该任务；否则移除最新任务（活动任务）。
  Future<void> _runPasteWithTaskRemoval(
    BuildContext context,
    int targetTabIndex, {
    bool clearAfterPaste = true,
    int? taskIndex,
  }) async {
    final wasCut = _isCut;
    final effectiveClear = wasCut ? true : clearAfterPaste;
    // 粘贴传输（上传/下载/本地复制）期间持有高性能 Wi-Fi 锁，禁用 Wi-Fi
    // 省电模式——否则屏幕熄灭后吞吐下降 20-40%，表现为「前半段跑满、
    // 锁屏后略降」。finally 释放，异常路径不泄漏。
    await WifiLockService.acquire();
    try {
      await _pasteFileToTab(
        context,
        targetTabIndex,
        clearAfterPaste: effectiveClear,
      );
    } finally {
      await WifiLockService.release();
    }
    // 剪切任务始终移除；复制任务按 clearAfterPaste 移除。
    if (wasCut || clearAfterPaste) {
      if (taskIndex != null) {
        removeClipboardTask(taskIndex);
      } else if (_clipboardTasks.isNotEmpty) {
        removeClipboardTask(_clipboardTasks.length - 1);
      }
    }
  }

  /// 显示文件传输进度对话框。设置一个初始 progress 值，避免对话框在首帧因
  /// progressNotifier 为 null 而立即自关闭；传输结束时各 _paste 方法的
  /// finally 会将 progressNotifier 置为 null，对话框随即自动关闭。
  void _showTransferProgressDialog(BuildContext context) {
    progressNotifier.value = FileOperationProgress(
      totalFiles: 1,
      currentFileIndex: 0,
      currentFileName: 'Preparing...',
      percentage: 0.0,
      speedMBs: 0.0,
      eta: Duration.zero,
      totalBytes: 1,
      bytesProcessed: 0,
    );
    unawaited(FileOperationProgressDialog.show(context, this));
  }

  Future<void> _pasteFileToTab(
    BuildContext context,
    int targetTabIndex, {
    bool clearAfterPaste = true,
  }) async {
    if (_clipboardPaths.isEmpty && !_isRemoteClipboard) return;
    if (targetTabIndex < 0 || targetTabIndex >= _tabs.length) return;

    final oldIndex = _activeTabIndex;
    _activeTabIndex = targetTabIndex;

    // —— zip:// 目标（v2）：粘贴进压缩包（追加/移动条目），必须挡在远程/加密
    // 链路之前 —— zip 视图下这些标志可能是残留值，普通链路会把虚拟路径当
    // 真实文件系统/远程路径处理。
    if (activeTab.isZipView) {
      await _pasteIntoZipView(clearAfterPaste: clearAfterPaste);
      return;
    }

    // —— zip:// 源（v2）：压缩包条目粘贴到真实目录 —— 先解压写入目标目录
    // （剪切成功后从源包删除），混合源时剔除 zip:// 后继续走普通链路。
    if (_clipboardPaths.any((sp) => sp.startsWith('zip://'))) {
      final handledAll = await _pasteZipClipboardEntriesToRealDir(
        clearAfterPaste: clearAfterPaste,
      );
      if (handledAll) return;
      _clipboardPaths.removeWhere((sp) => sp.startsWith('zip://'));
      if (_clipboardPaths.isEmpty) return;
    }

    // —— 远程加密目录内部复制/移动 ——
    // 目标 tab 是远程加密目录时，源为后端密文项、目标为当前加密目录，必须走
    // cryptRemoteCopyOrMove（移动=服务端 rename 零流量；复制=密文保真下载再
    // 上传）。不能走下面普通远程粘贴链路：那条链路会把 cryptremote:// 虚拟根
    // 当成普通 remote:// 路径解析，最终写到错误位置。
    if (activeTab.isCryptRemote &&
        activeTab.remoteClient != null &&
        _isRemoteClipboard) {
      final mount =
          CryptStreamServer.instance.findRemoteMount(activeTab.currentPath) ??
          await _buildRemoteMountForPath(activeTab.currentPath);
      if (mount != null) {
        // 剪贴板里存的是后端密文全路径，补回虚拟根前缀还原成 cryptremote:// 虚拟路径
        final sourceVirtual = _remoteClipboardItems
            .map((it) => 'cryptremote://${mount.remoteConnId}|${it.path}')
            .toList();
        await cryptRemoteCopyOrMove(
          sourceVirtual,
          activeTab.currentPath,
          isCut: _isCut,
          context: context,
          // 带上目录标记：源目录已不在目标页的 currentFiles 里
          sourceIsDir: _remoteClipboardItems
              .map((it) => it.isDirectory)
              .toList(),
        );
        if (clearAfterPaste) _clearActiveClipboard();
        return;
      }
    }

    // —— 本地剪贴板 → 远程加密目录：自动加密后上传 ——
    // （已加密源条目会直传、不二次加密；明文条目加密文件名的同时加密内容。）
    // 必须挡在下面普通上传链路之前：那条链路会把明文与明文名直接写进密文目录。
    if (activeTab.isCryptRemote &&
        activeTab.remoteClient != null &&
        !_isRemoteClipboard) {
      await _pasteLocalToRemoteCrypt(context, clearAfterPaste);
      return;
    }

    // 标记本次粘贴的目标 tab 是否为远程，用于最后决定是否恢复 activeTab。
    // 远程上传/粘贴完成后，保持 active 在目标远程 tab，避免双窗口模式下
    // 顶部地址栏显示成源（本地）pane 的路径。
    final bool targetIsRemote = _tabs[targetTabIndex].isRemote;

    // —— 远程加密目录 → 本地：**原样搬运密文，不自动解密** ——
    //
    // 剪贴板里存的是 `FileItemModel.remoteSource`（后端密文全路径 + 密文名），
    // 所以这里直接走下面的普通远程下载分支即可：落盘的是一份「名字与内容都还是
    // 密文」的文件，与服务端上的实体逐字节一致。
    //
    // ⚠️ 曾在此处加过「边下载边解密」，已被否决：复制/剪切只负责**搬运**，
    // 不得改变文件的加密状态。要明文请走菜单里的「解密」
    // （远程 = `decryptRemoteInPlace`：本地留明文副本 + 服务端原地换明文；
    //  本地 = `decryptInPlace`）。本地加密文件复制到普通目录同理，见
    // `_cryptAwareTransferFile` 的「密文 → 明文目标」分支。

    // 在清除剪贴板之前保存源目录路径，用于后续刷新
    final String? savedSourcePath = _isCut && _clipboardPaths.isNotEmpty
        ? _clipboardPaths.first
        : null;

    try {
      if (_isRemoteClipboard) {
        // 远程剪贴板粘贴到远程目录：先下载到本地临时目录，再上传到目标远程
        if (currIsRemote && activeTab.remoteClient != null) {
          _showTransferProgressDialog(context);
          await _pasteRemoteToRemote(context, clearAfterPaste);
        } else {
          _showTransferProgressDialog(context);
          await _pasteFromRemoteToLocal(context, clearAfterPaste);
        }
        return;
      }

      // 本地剪贴板粘贴到远程目录
      if (currIsRemote && activeTab.remoteClient != null) {
        _showTransferProgressDialog(context);
        await _pasteLocalToRemote(context, clearAfterPaste);
        return;
      }

      progressNotifier.backgroundMode = false;
      _isOperationCancelled = false;
      _isPasting = true;
      activeTab.isLoading = true;
      _showTransferProgressDialog(context);
      notifyListeners();

      // 仅当「目标本身受限」或「源是非 Android/data|obb 的系统受限路径（如
      // /data）」时才走整项 shell copy/move 的简单链路。源为 Android/{data,obb}
      // （FUSE 受限）且目标为普通目录时必须落入下方精细链路：这里若提前拦截，
      // 会使用导航到普通目录后已被重置为 false 的 useRootMode（走 Shizuku 读
      // 底层路径无权限，或直接异常），导致「复制到本地其它目录报错」，且下方
      // 的受限复制精细修复（statItem 判型 + 逐文件 cp + 进度）永远执行不到。
      final legacyRestrictedPaste =
          isRestrictedPath(currentPath) ||
          _clipboardPaths.any(
            (sp) => isRestrictedPath(sp) && !_isRestrictedAndroidPath(sp),
          );
      if (legacyRestrictedPaste) {
        // root 优先解析执行模式（不依赖导航后可能被重置的 tab 模式）
        final legacyResolvedRoot = await _resolveBypassMode();
        // ★ 纯 SAF 模式（无 root / 无 Shizuku）且目标为 Android/{data,obb}：shell
        //   （runCommand）没有任何执行通道，原逻辑以 activeTab.useRootMode=false 兜底
        //   执行 mv/cp 必然失败。目标在此类设备上通常已获 SAF 树授权（浏览层同源），
        //   改走 SAF 写入通道（DocumentsContract 建目/写文件）。/data 等系统受限路径
        //   的 SAF 树不可授权，不进此分支、维持原 shell 行为。
        // ★ 无授权变体写入（与「从受限目录复制出来」同源）：无 root/Shizuku
        //   时先用零宽 / '/./' 变体把普通源直写进受限目标，无需任何 SAF 授权。
        //   成功即收尾返回；失败（已修补内核等设备）再走下方 SAF 授权链路。
        if (legacyResolvedRoot == null &&
            _isRestrictedAndroidPath(currentPath)) {
          // 变体链路自行管理 progressNotifier / _isPasting；返回 false 表示
          // 一项都没写进去（已修补内核等情况），继续下方 SAF 授权兜底。
          final variantWritten =
              await _pasteLocalIntoRestrictedViaVariants(context);
          if (variantWritten) {
            if (clearAfterPaste) {
              _clearActiveClipboard();
            }
            activeTab.isLoading = false;
            await loadDirectory(
              currentPath,
              showLoading: false,
              clearCache: true,
            );
            notifyListeners();
            return;
          }
        }
        if (legacyResolvedRoot == null &&
            _isRestrictedAndroidPath(currentPath) &&
            await SafAndroidDataService.ensureTreeForPath(currentPath)) {
          await _pasteLocalIntoRestrictedViaSaf(context);
          if (clearAfterPaste) {
            _clearActiveClipboard();
          }
          activeTab.isLoading = false;
          await loadDirectory(
            currentPath,
            showLoading: false,
            clearCache: true,
          );
          notifyListeners();
          return;
        }
        final legacyUseRoot = legacyResolvedRoot ?? activeTab.useRootMode;
        try {
          for (final srcPath in _clipboardPaths) {
            final name = p.basename(srcPath);
            final destPath = p.join(currentPath, name);
            if (_isCut) {
              await RootShizukuService.moveItem(
                srcPath,
                destPath,
                useRoot: legacyUseRoot,
              );
            } else {
              await RootShizukuService.copyItem(
                srcPath,
                destPath,
                useRoot: legacyUseRoot,
              );
            }
          }

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _isCut
                      ? L10n.of(context).msg05d3c93c
                      : L10n.of(context).msgb7e3a1c2,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } catch (e) {
          debugPrint('Error pasting inside restricted directory: $e');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(L10n.of(context).e1(e)),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } finally {
          // 清理进度对话框和状态
          progressNotifier.value = null;
          _isPasting = false;
        }
        if (clearAfterPaste) {
          _clearActiveClipboard();
        }
        activeTab.isLoading = false;
        await loadDirectory(currentPath, showLoading: false, clearCache: true);
        notifyListeners();
        return;
      }

      // 加密感知粘贴：源或目标任一处于加密目录时，逐条走 crypt 传输。
      // 注意方向语义：**只有「明文写入加密目录」会加密**；「加密文件写入普通目录」
      // 原样搬运密文、不自动解密（见 `_cryptAwareCopyOrMove` 的分支说明）。
      // 两个方向都不产生明文输出（跨配置重加密的临时明文纯内部瞬态、即用即删），
      // 因此不设保险箱会话闸门（闸门只守明文出口）。
      if (!currIsRemote && !activeTab.isRemote && !targetIsRemote) {
        final involvesCrypt = await _pasteInvolvesCrypt();
        if (involvesCrypt) {
          await _pasteCryptAware(context, clearAfterPaste);
          return;
        }
      }

      try {
        // 1. Calculate total size and gather all files
        int totalBytes = 0;
        final List<Map<String, dynamic>> itemsToProcess = [];

        // 受限源（其它应用的 Android/data|obb 文件）Dart IO 不可见，
        // 改走 Root/Shizuku shell（与浏览层一致的 /data/media/0 底层路径绕过）
        bool? bypassUseRoot;
        // 含 Android/{data,obb} 受限源时一律提前解析 bypass 模式：部分 ROM 的
        // FUSE 层对受限文件「元数据可见、内容读取被拦」（typeSync 正常但复制
        // 出 0 字节），_needsBypass 的 notFound 条件识别不到，仍需 shell 兜底。
        if (_clipboardPaths.any(
          (sp) => _needsBypass(sp) || _isRestrictedAndroidPath(sp),
        )) {
          bypassUseRoot = await _resolveBypassMode();
          if (bypassUseRoot == null) {
            // ① 零宽 / '/./' 变体通道（与浏览层「无需授权直访」、删除通道 ④ 同源，
            //    无需 root/Shizuku/SAF 任何授权）：逐源探测可达性，全部可达时整批
            //    走变体直拷。v3.5.8 起受限判定会先剥离变体标记，剪贴板里的受限源
            //    不再「漏判成普通路径」落回 Dart IO —— 那个（意外的）旧行为正是
            //    v3.5.8 之前「无授权也能复制/剪切出来」的原因，这里把该通道显式补回。
            final restrictedSources = _clipboardPaths
                .where(_isRestrictedAndroidPath)
                .toList();
            var variantReady =
                restrictedSources.isNotEmpty &&
                restrictedSources.length == _clipboardPaths.length;
            if (variantReady) {
              for (final sp in restrictedSources) {
                if (await _typeViaNoAuthVariants(
                      stripRestrictedVariantMarkers(sp),
                    ) ==
                    null) {
                  variantReady = false;
                  break;
                }
              }
            }
            if (variantReady) {
              if (context.mounted) {
                await _pasteRestrictedAndroidViaVariants(
                  context,
                  clearAfterPaste: clearAfterPaste,
                );
              }
              return;
            }
            // ② 变体不可达（如已修补内核的设备）：回退 SAF 树授权读取链路。
            //    纯 SAF 模式（无 root / 无 Shizuku）：浏览、删除均可行，读取经
            //    ContentResolver 完成；上方精细链路依赖 shell（statItem/copyItem），
            //    无 Shizuku 时全部不可用。逐源预授权（未授权会弹选择器），全部
            //    就绪后整批走 SAF 读取链路。
            var safReady = true;
            for (final sp in restrictedSources) {
              if (!await SafAndroidDataService.ensureTreeForPath(sp)) {
                safReady = false;
                break;
              }
            }
            // 多选实际同目录，混合「受限+普通」源不会出现；一旦出现（或授权被拒）
            // 维持原报错，不让普通源走错通道。
            if (safReady &&
                restrictedSources.length == _clipboardPaths.length) {
              await _pasteRestrictedAndroidViaSaf(
                context,
                clearAfterPaste: clearAfterPaste,
              );
              return;
            }
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    L10n.of(context).e1(
                      Exception('Restricted source requires ROOT or Shizuku'),
                    ),
                  ),
                  backgroundColor: Colors.redAccent,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
            throw Exception('Restricted source requires ROOT or Shizuku');
          }
          // 纯 Shizuku（无 root）时 shell 两种路径都读不到其它应用 Android/{data,obb}
          // 文件内容（FUSE 只给元数据、底层 0660 无权限），必须经 SAF（ContentResolver）
          // 读取。复制前先确保已授权，避免逐个文件复制时反复弹系统选择器打断流程。
          // 旧实现用 hasAndroidDataAccess()/getAndroidObbTreeUri() 判断「是否已授权」，
          // 隐含假设「存在一个覆盖所有包名的 Android/data 授权」——Android 11+ 上
          // 根层级不可授权、一个 tree 只覆盖自己那个包名目录，该假设不成立。
          // 改为按每个受限源所属的包名目录精确预授权（仅纯 Shizuku 场景，
          // root 模式 shell 可直接读写，不需要 SAF 也不该弹选择器）。
          if (bypassUseRoot == false) {
            for (final sp in _clipboardPaths) {
              if (_isRestrictedAndroidPath(sp)) {
                await SafAndroidDataService.ensureTreeForPath(sp);
              }
            }
          }
        }

        // 冲突处理与高亮目标（提前声明：剪切目录原子 rename 成功路径也需写入高亮）
        ConflictResult? cachedResolution;
        final Set<String> skippedPaths = {};
        final List<String> finalTopLevelDestPaths = [];

        for (final srcPath in _clipboardPaths) {
          var type = FileSystemEntity.typeSync(srcPath);
          final isSameFolder = p.dirname(srcPath) == currentPath;

          if (isSameFolder && _isCut) {
            if (context.mounted) {
              await FileActionDialogs.showWarningDialog(
                context,
                title: L10n.of(context).msga45bac47,
                content: 'Cannot cut and paste a file into the same folder.',
              );
            }
            _clearActiveClipboard();
            activeTab.isLoading = false;
            notifyListeners();
            return;
          }

          // 受限源：typeSync 被 FUSE 拦截返回 notFound，经 shell stat 判定。
          // 注意：某些 ROM 上 FUSE 层"元数据可见、内容读取被拦"——typeSync 返回 file、
          // lengthSync 返回元数据大小，但 openRead 读流为空（复制出 0 字节）。
          // 因此只要是受限 Android 路径且 bypass 可用，一律标记 restricted 走 shell cp，
          // 不经过 Dart IO 流复制，从根本上避免 0 字节静默失败。
          FileItemModel? restrictedStat;
          final bool isRestrictedAndroid =
              bypassUseRoot != null && _isRestrictedAndroidPath(srcPath);
          if (type == FileSystemEntityType.notFound && isRestrictedAndroid) {
            restrictedStat = await RootShizukuService.statItem(
              srcPath,
              useRoot: bypassUseRoot,
            );
            if (restrictedStat == null) continue; // 源已被外部删除
            type = restrictedStat.isDirectory
                ? FileSystemEntityType.directory
                : FileSystemEntityType.file;
          } else if (isRestrictedAndroid &&
              type != FileSystemEntityType.notFound) {
            // 元数据可见但内容可能被拦：用 shell stat 获取真实大小（Dart lengthSync 可能也被拦）
            restrictedStat = await RootShizukuService.statItem(
              srcPath,
              useRoot: bypassUseRoot,
            );
          }

          if (type == FileSystemEntityType.file) {
            final file = File(srcPath);
            final size = restrictedStat?.size ?? file.lengthSync();
            totalBytes += size;

            String destPath = p.join(currentPath, p.basename(srcPath));
            if (isSameFolder && !_isCut) {
              destPath = _getCopyUniquePath(destPath, false);
            }

            itemsToProcess.add({
              'source': file,
              'destPath': destPath,
              'size': size,
              'isDir': false,
              if (isRestrictedAndroid) 'restricted': true,
            });
          } else if (type == FileSystemEntityType.directory) {
            final dir = Directory(srcPath);

            String topDestPath = p.join(currentPath, p.basename(srcPath));
            if (isSameFolder && !_isCut) {
              topDestPath = _getCopyUniquePath(topDestPath, true);
            }

            // 剪切目录优先整目录原子 rename（同卷瞬时完成、数据零风险）：
            // 旧链路「枚举子树→逐文件搬移→删源」在子树枚举失败/不完整时会
            // 静默删源，造成「目标空目录 + 原文件夹被删」的数据丢失；且大
            // 目录枚举+逐文件搬移极慢。目标无同名条目时 rename 必然可行，
            // 跨卷（EXDEV）等失败才回退下方 copy+delete 链路。
            if (_isCut &&
                FileSystemEntity.typeSync(topDestPath) ==
                    FileSystemEntityType.notFound) {
              try {
                await dir.rename(topDestPath);
                finalTopLevelDestPaths.add(topDestPath);
                continue;
              } catch (renameErr) {
                debugPrint(
                  'Dir atomic rename failed, fallback to copy+delete: '
                  '$renameErr',
                );
              }
            }

            itemsToProcess.add({
              'source': dir,
              'destPath': topDestPath,
              'size': 0,
              'isDir': true,
              if (isRestrictedAndroid) 'restricted': true,
            });

            if (isRestrictedAndroid) {
              // 受限目录：listSync 被 FUSE 拦截（或元数据可见内容被拦），经 shell listFiles 递归收集
              await _collectRestrictedDir(
                srcPath,
                topDestPath,
                itemsToProcess,
                bypassUseRoot!,
                () => totalBytes,
                (v) => totalBytes = v,
              );
            } else {
              // 整树枚举 + 逐文件 lengthSync 移到 isolate 执行：大目录下这段
              // 同步代码曾阻塞 UI 线程 5s+ 触发 ANR（issue #62）。
              List<List<Object?>>? entries;
              Object? enumErr;
              try {
                entries = await Isolate.run(
                  () => _enumerateDirSubtreeIsolate(srcPath, false),
                );
                if (_isOperationCancelled) throw Exception('Cancelled');
              } catch (e) {
                enumErr = e;
                entries = null;
              }
              // 剪切防护：枚举失败（isolate 异常）或「枚举结果为空但源目录
              // 实际非空」（walk 内 listSync 被拒返回空列表）时，子树不完整，
              // 继续执行会以「目标空目录 + 删除源目录」收场 = 数据丢失。
              // 直接终止整个粘贴：不搬移、不删源、不清剪贴板，用户可重试。
              final bool subtreeIncomplete =
                  entries == null ||
                  (entries.isEmpty && _dirHasChildrenSync(srcPath));
              if (subtreeIncomplete) {
                debugPrint(
                  'Dir subtree enumerate incomplete '
                  '($srcPath): $enumErr',
                );
                throw Exception(
                  'Directory enumerate failed, cut aborted to protect data',
                );
              }
              for (final entry in entries) {
                final entityPath = entry[0] as String;
                final isDir = entry[1] as bool;
                final size = entry[2] as int;
                final relPath = p.relative(entityPath, from: srcPath);
                final destPath = p.join(topDestPath, relPath);
                itemsToProcess.add({
                  'source': isDir ? Directory(entityPath) : File(entityPath),
                  'destPath': destPath,
                  'size': size,
                  'isDir': isDir,
                });
                if (!isDir) totalBytes += size;
              }
            }
          }
        }

        // 2. Initialize progress tracking variables
        int bytesProcessed = 0;
        final stopwatch = Stopwatch()..start();
        final totalFiles = itemsToProcess.length;

        progressNotifier.value = FileOperationProgress(
          totalFiles: totalFiles,
          currentFileIndex: 1,
          currentFileName: 'Starting...',
          percentage: 0.0,
          speedMBs: 0.0,
          eta: Duration.zero,
          totalBytes: totalBytes > 0 ? totalBytes : 1,
          bytesProcessed: 0,
        );

        // 3. Process items sequentially
        for (int i = 0; i < itemsToProcess.length; i++) {
          if (_isOperationCancelled) {
            throw Exception('Cancelled');
          }

          final item = itemsToProcess[i];
          final source = item['source'];
          String destPath = item['destPath'];
          final int size = item['size'];
          final bool isDir = item['isDir'];

          final fileName = p.basename(source.path);
          // 当前文件已处理字节（内圈进度）：每个文件重置。
          int currentFileBytes = 0;

          // Check if this item is within a skipped directory tree
          bool isSkipped = false;
          for (final skipped in skippedPaths) {
            if (p.isWithin(skipped, destPath) || destPath == skipped) {
              isSkipped = true;
              break;
            }
          }

          if (isSkipped) {
            if (!isDir) {
              totalBytes -= size;
            }
            continue;
          }

          String finalDestPath = destPath;
          bool shouldProcess = true;

          // Check if there is a conflict
          final destType = FileSystemEntity.typeSync(destPath);
          final destExists = destType != FileSystemEntityType.notFound;
          if (destExists &&
              isDir != (destType == FileSystemEntityType.directory)) {
            // 同名但类型不同（文件夹 → 已存在文件，或文件 → 已存在文件夹）：
            // 文件系统里两者共用同一个目录项，真正“同名共存”不可能，但也不该
            // 弹「文件已存在」这种误导性冲突框。直接自动避让成 `名字 (1)`，
            // 与其它文件管理器的静默处理一致；后续同目录条目同步改路径。
            finalDestPath = _getUniquePath(destPath, isDir);
            if (isDir) {
              _updateSubsequentDestPaths(
                itemsToProcess,
                i + 1,
                destPath,
                finalDestPath,
              );
            }
          } else if (destExists) {
            ConflictDialogResponse? response;
            ConflictResult? resolution = cachedResolution;

            if (resolution == null) {
              if (context.mounted) {
                response = await ConflictDialog.show(
                  context,
                  fileName: fileName,
                  sourceFile: File(source.path),
                  destFile: File(destPath),
                );

                if (response != null) {
                  resolution = response.result;
                  if (response.applyToAll &&
                      (resolution == ConflictResult.overwrite ||
                          resolution == ConflictResult.keepBoth ||
                          resolution == ConflictResult.skip)) {
                    cachedResolution = resolution;
                  }
                } else {
                  resolution = ConflictResult.cancel;
                }
              } else {
                resolution = ConflictResult.cancel;
              }
            }

            if (resolution == ConflictResult.cancel) {
              throw Exception('Cancelled');
            } else if (resolution == ConflictResult.skip) {
              shouldProcess = false;
              skippedPaths.add(destPath);
            } else if (resolution == ConflictResult.keepBoth) {
              finalDestPath = _getUniquePath(destPath, isDir);
              if (isDir) {
                _updateSubsequentDestPaths(
                  itemsToProcess,
                  i + 1,
                  destPath,
                  finalDestPath,
                );
              }
            } else if (resolution == ConflictResult.rename) {
              final customName = response?.customName ?? fileName;
              finalDestPath = p.join(p.dirname(destPath), customName);
              finalDestPath = _getUniquePath(finalDestPath, isDir);
              if (isDir) {
                _updateSubsequentDestPaths(
                  itemsToProcess,
                  i + 1,
                  destPath,
                  finalDestPath,
                );
              }
            } else if (resolution == ConflictResult.overwrite) {
              // Overwrite: we do nothing to the path. If it's a file, it will overwrite it.
              // If it's a folder, it will merge it.
            }
          }

          if (!shouldProcess) {
            if (!isDir) {
              totalBytes -= size;
            }
            continue;
          }

          final isTopLevel = _clipboardPaths.contains(source.path);
          if (isTopLevel) {
            finalTopLevelDestPaths.add(finalDestPath);
          }

          double basePercent = totalBytes > 0
              ? (bytesProcessed / totalBytes)
              : (i / totalFiles);
          progressNotifier.value = FileOperationProgress(
            totalFiles: totalFiles,
            currentFileIndex: i + 1,
            currentFileName: fileName,
            percentage: basePercent,
            speedMBs: stopwatch.elapsedMilliseconds > 0
                ? (bytesProcessed / (1024 * 1024)) /
                      (stopwatch.elapsed.inMilliseconds / 1000.0)
                : 0.0,
            eta: Duration.zero,
            totalBytes: totalBytes > 0 ? totalBytes : 1,
            bytesProcessed: bytesProcessed,
            currentFileBytes: 0,
            currentFileTotal: size,
          );

          // 受限源（其它应用的 Android/data|obb）：Dart IO 读写均被 FUSE 拦截，
          // 复制/删除改走 Root/Shizuku shell（cp/mv 一条命令，无逐块进度）。
          // 移动（剪切）优先用原子 mv（同文件系统内其它文件管理器经 FUSE 路径
          // 已验证可行），避免 copy+rm 在 rm 失败时留下副本；mv 失败（跨文件
          // 系统 EXDEV 等）回退 copy + delete。
          if (item['restricted'] == true && bypassUseRoot != null) {
            final srcPath = source.path as String;
            final parentDir = Directory(p.dirname(finalDestPath));
            if (!parentDir.existsSync()) {
              await parentDir.create(recursive: true);
            }
            // 受限源 shell 复制（cp 一条命令）没有逐块进度回调：整个复制期间
            // 内圈会停在 0（与 SMB 下载「内圈消失」同类症状）。轮询目标文件
            // 长度上报内圈进度，结束后由下方 bytesProcessed += size 收尾。
            void emitShellCopyProgress(int currentBytes) {
              if (size <= 0 || currentBytes <= 0) return;
              final current = currentBytes.clamp(0, size);
              final elapsedSeconds =
                  stopwatch.elapsed.inMilliseconds / 1000.0;
              final speed = elapsedSeconds > 0
                  ? ((bytesProcessed + current) / (1024 * 1024)) /
                        elapsedSeconds
                  : 0.0;
              progressNotifier.value = FileOperationProgress(
                totalFiles: totalFiles,
                currentFileIndex: i + 1,
                currentFileName: fileName,
                percentage: totalBytes > 0
                    ? ((bytesProcessed + current) / totalBytes)
                          .clamp(0.0, 1.0)
                    : (i / totalFiles),
                speedMBs: speed,
                eta: Duration.zero,
                totalBytes: totalBytes > 0 ? totalBytes : 1,
                bytesProcessed: bytesProcessed + current,
                currentFileBytes: current,
                currentFileTotal: size,
              );
            }

            // 闭包不参与外层的空值提升：先用一个局部 final 固化非空值。
            final useRoot = bypassUseRoot;
            Future<void> shellCopyWithProgress() async {
              final timer = Timer.periodic(
                const Duration(milliseconds: 200),
                (_) {
                  try {
                    final f = File(finalDestPath);
                    if (f.existsSync()) emitShellCopyProgress(f.lengthSync());
                  } catch (_) {}
                },
              );
              try {
                await RootShizukuService.copyItem(
                  srcPath,
                  finalDestPath,
                  useRoot: useRoot,
                );
              } finally {
                timer.cancel();
              }
            }
            if (_isCut) {
              bool moved = false;
              try {
                await RootShizukuService.moveItem(
                  srcPath,
                  finalDestPath,
                  useRoot: bypassUseRoot,
                );
                moved = true;
              } catch (e) {
                debugPrint(
                  'Restricted moveItem failed, fallback copy+delete: $e',
                );
              }
              if (!moved) {
                if (isDir) {
                  final destDir = Directory(finalDestPath);
                  if (!destDir.existsSync()) {
                    await destDir.create(recursive: true);
                  }
                } else {
                  await shellCopyWithProgress();
                }
                try {
                  await RootShizukuService.deleteItem(
                    srcPath,
                    useRoot: bypassUseRoot,
                  );
                } catch (e) {
                  debugPrint('Restricted source delete failed after cut: $e');
                }
              }
            } else {
              if (isDir) {
                final destDir = Directory(finalDestPath);
                if (!destDir.existsSync()) {
                  await destDir.create(recursive: true);
                }
              } else {
                await shellCopyWithProgress();
              }
            }
            bytesProcessed += size;
            final elapsedSeconds = stopwatch.elapsed.inMilliseconds / 1000.0;
            final speed = elapsedSeconds > 0
                ? (bytesProcessed / (1024 * 1024)) / elapsedSeconds
                : 0.0;
            progressNotifier.value = FileOperationProgress(
              totalFiles: totalFiles,
              currentFileIndex: i + 1,
              currentFileName: fileName,
              percentage: totalBytes > 0
                  ? (bytesProcessed / totalBytes)
                  : (i / totalFiles),
              speedMBs: speed,
              eta: Duration.zero,
              totalBytes: totalBytes > 0 ? totalBytes : 1,
              bytesProcessed: bytesProcessed,
              currentFileBytes: size,
              currentFileTotal: size,
            );
            continue;
          }

          if (isDir) {
            final destDir = Directory(finalDestPath);
            if (!destDir.existsSync()) {
              await destDir.create(recursive: true);
            }
          } else {
            final parentDir = Directory(p.dirname(finalDestPath));
            if (!parentDir.existsSync()) {
              await parentDir.create(recursive: true);
            }

            final srcFile = source as File;
            final destFile = File(finalDestPath);

            if (_isCut) {
              try {
                if (destFile.existsSync()) {
                  await destFile.delete();
                }
                await srcFile.rename(finalDestPath);
                bytesProcessed += size;
              } catch (_) {
                await _copyFileWithProgress(
                  srcFile,
                  destFile,
                  onChunkCopied: (chunkSize) {
                    bytesProcessed += chunkSize;
                    currentFileBytes += chunkSize;
                    final elapsedSeconds =
                        stopwatch.elapsed.inMilliseconds / 1000.0;
                    final speed = elapsedSeconds > 0
                        ? (bytesProcessed / (1024 * 1024)) / elapsedSeconds
                        : 0.0;
                    final remainingBytes = totalBytes - bytesProcessed;
                    final etaSeconds = speed > 0
                        ? (remainingBytes / (1024 * 1024)) / speed
                        : 0.0;

                    progressNotifier.value = FileOperationProgress(
                      totalFiles: totalFiles,
                      currentFileIndex: i + 1,
                      currentFileName: fileName,
                      percentage: totalBytes > 0
                          ? (bytesProcessed / totalBytes)
                          : (i / totalFiles),
                      speedMBs: speed,
                      eta: Duration(seconds: etaSeconds.round()),
                      totalBytes: totalBytes > 0 ? totalBytes : 1,
                      bytesProcessed: bytesProcessed,
                      currentFileBytes: currentFileBytes,
                      currentFileTotal: size,
                    );
                  },
                );
                // 受限源防护：FUSE 元数据可见但内容被拦时 Dart IO 会复制出
                // 0 字节文件，校验大小并回退 shell copyItem 重试。
                await _verifyAndRetryRestrictedCopy(
                  srcFile.path,
                  finalDestPath,
                  size,
                  bypassUseRoot,
                );
                // 源文件删除失败不应中断整个剪切流程（避免剪切变复制 + 剪贴板不消失）
                try {
                  await srcFile.delete();
                } catch (delErr) {
                  debugPrint(
                    'Cut source file delete failed (already copied): $delErr',
                  );
                }
              }
            } else {
              await _copyFileWithProgress(
                srcFile,
                destFile,
                onChunkCopied: (chunkSize) {
                  bytesProcessed += chunkSize;
                  currentFileBytes += chunkSize;
                  final elapsedSeconds =
                      stopwatch.elapsed.inMilliseconds / 1000.0;
                  final speed = elapsedSeconds > 0
                      ? (bytesProcessed / (1024 * 1024)) / elapsedSeconds
                      : 0.0;
                  final remainingBytes = totalBytes - bytesProcessed;
                  final etaSeconds = speed > 0
                      ? (remainingBytes / (1024 * 1024)) / speed
                      : 0.0;

                  progressNotifier.value = FileOperationProgress(
                    totalFiles: totalFiles,
                    currentFileIndex: i + 1,
                    currentFileName: fileName,
                    percentage: totalBytes > 0
                        ? (bytesProcessed / totalBytes)
                        : (i / totalFiles),
                    speedMBs: speed,
                    eta: Duration(seconds: etaSeconds.round()),
                    totalBytes: totalBytes > 0 ? totalBytes : 1,
                    bytesProcessed: bytesProcessed,
                    currentFileBytes: currentFileBytes,
                    currentFileTotal: size,
                  );
                },
              );
              // 受限源防护：FUSE 元数据可见但内容被拦时 Dart IO 会复制出
              // 0 字节文件，校验大小并回退 shell copyItem 重试。
              await _verifyAndRetryRestrictedCopy(
                srcFile.path,
                finalDestPath,
                size,
                bypassUseRoot,
              );
            }
          }
        }

        if (_isCut) {
          // 源目录删除采用容错策略：单个失败不应中断整个流程，
          // 否则会导致剪切变复制且剪贴板不自动消失。
          final cutSourcePaths = List<String>.from(_clipboardPaths);
          for (final srcPath in _clipboardPaths) {
            // 受限源目录：Dart IO typeSync 被 FUSE 拦截返回 notFound，走 shell rm
            if (bypassUseRoot != null && _needsBypass(srcPath)) {
              try {
                await RootShizukuService.deleteItem(
                  srcPath,
                  useRoot: bypassUseRoot,
                );
              } catch (delErr) {
                debugPrint('Cut restricted source dir delete failed: $delErr');
              }
              continue;
            }
            final type = FileSystemEntity.typeSync(srcPath);
            if (type == FileSystemEntityType.directory) {
              final dir = Directory(srcPath);
              if (dir.existsSync()) {
                try {
                  await dir.delete(recursive: true);
                } catch (delErr) {
                  debugPrint(
                    'Cut source dir delete failed (already copied): $delErr',
                  );
                }
              }
            }
          }
          // 剪切完成后即时裁剪媒体列表，防止分类页残留已移走的文件
          MediaProvider.instance?.pruneDeletedMediaPaths(cutSourcePaths);
        }

        if (_isCut &&
            _sourceArchiveForCut != null &&
            _internalSourcePathsForCut != null) {
          try {
            await ArchiveService.deleteItemsFromArchive(
              archivePath: _sourceArchiveForCut!,
              internalPathsToDelete: _internalSourcePathsForCut!,
            );
          } catch (delErr) {
            debugPrint('Cut archive item delete failed: $delErr');
          }
        }

        if (clearAfterPaste) {
          _clearActiveClipboard();
        }

        _highlightedPaths.clear();
        _highlightedPaths.addAll(finalTopLevelDestPaths);
        _shouldScrollToHighlight = true;
        // 粘贴产物主动触发系统媒体扫描（普通 File I/O 写入不会自动进相册索引）。
        unawaited(MediaScannerService.scanPaths(finalTopLevelDestPaths));

        Timer(const Duration(milliseconds: 2000), () {
          bool changed = false;
          for (final path in finalTopLevelDestPaths) {
            if (_highlightedPaths.remove(path)) {
              changed = true;
            }
          }
          if (changed) {
            notifyListeners();
          }
        });
      } catch (e) {
        debugPrint('Error pasting file: $e');
        // 用户可见的失败反馈：此前只 debugPrint，剪切/复制失败时 UI 无任何
        // 提示（用户无从得知操作未完成）。取消操作保持静默。
        final isCancelled = e.toString().contains('Cancelled');
        if (!isCancelled && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).e1(e)),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        progressNotifier.value = null;
        activeTab.isLoading = false;
        _isPasting = false;
        // 去掉500ms硬延迟，文件复制完成后立即刷新（文件系统已落盘）
        await loadDirectory(currentPath, showLoading: false, clearCache: true);
        // 如果是剪切操作，刷新本地源目录
        final sourceDir = savedSourcePath != null
            ? p.dirname(savedSourcePath)
            : null;
        if (sourceDir != null && sourceDir != currentPath) {
          for (int i = 0; i < _tabs.length; i++) {
            if (!_tabs[i].isRemote && _tabs[i].currentPath == sourceDir) {
              await loadDirectoryForTab(
                i,
                sourceDir,
                showLoading: false,
                clearCache: true,
              );
              break;
            }
          }
        }
        notifyListeners();
      }
    } finally {
      // 远程粘贴/上传完成后，保持 activeTab 在目标远程 pane，使顶部地址栏
      // 与当前查看的远程窗口保持一致。本地粘贴则恢复原来的 activeTab。
      if (!targetIsRemote) {
        _activeTabIndex = oldIndex;
      }
    }
  }

  // ── 无授权直访（变体）与纯 SAF 模式（无 root / 无 Shizuku）的受限目录粘贴链路 ──
  //
  // 背景一（变体通道，_pasteRestrictedAndroidViaVariants）：部分设备内核的
  // case-fold 会忽略零宽字符（U+200B），FUSE 对 /Android/{data,obb} 的访问控制
  // 按路径串匹配 ⇒ 注入零宽（或 '/./' 组件）的变体路径可用标准 Dart IO 直读。
  // 浏览层的「无需授权直访」与删除通道 ④ 一直依赖它；v3.5.8 之前复制/剪切也是
  // 靠剪贴板变体路径「漏判成普通路径」意外走通的（v3.5.8 修正判定后反而失效）。
  // 这里把它显式补回：无需任何授权，与浏览/删除同源。
  //
  // 背景二（SAF 通道，_pasteRestrictedAndroidViaSaf）：变体不可达的设备（如已
  // 修补内核）上，用户经系统选择器授权 Android/data/<包名> 目录树后，浏览
  // （原生 listDirectory）与删除（File.delete / 零宽变体通道）都可行，但复制/
  // 剪切此前硬性要求 root/Shizuku——读取链路只接了 shell（statItem/copyItem），
  // 没接 SAF 读取。以下方法补上 SAF 通道：源内容经 ContentResolver 读取
  // （downloadPathViaSaf，等价 openInputStream/openFileDescriptor → 落盘，
  // 文件/目录通吃、原生递归），落盘目标恒为普通目录（或已授权树内），与普通
  // 复制共用 Dart IO 写出。有 root/Shizuku 时仍优先走原精细链路，不经过这里。

  /// 受限源「无授权直访」变体探测：零宽变体 + '/./' 变体，任一可达即返回其
  /// 类型；全部不可达返回 null。与浏览层多级策略的 ③④ 通道同源。
  /// [cleanPath] 必须是已剥离变体标记的标准路径。
  Future<FileSystemEntityType?> _typeViaNoAuthVariants(String cleanPath) async {
    final t = await typeViaRestrictedVariants(cleanPath);
    if (t != null) return t;
    final dot = _androidDotVariantPath(cleanPath);
    if (dot == null) return null;
    try {
      final t2 = FileSystemEntity.typeSync(dot);
      if (t2 != FileSystemEntityType.notFound) return t2;
    } catch (_) {}
    return null;
  }

  /// 经「无授权直访」变体通道把受限条目复制到普通路径 [destPath]（文件/目录
  /// 通吃，目录递归）。先试零宽变体（[tryCopyTreeViaRestrictedVariants] 既有
  /// 递归实现），再试 '/./' 变体。任一通道成功返回 true。
  Future<bool> _copyRestrictedViaNoAuthVariants(
    String srcPath,
    String destPath,
  ) async {
    if (await tryCopyTreeViaRestrictedVariants(srcPath, destPath)) return true;
    final dot = _androidDotVariantPath(srcPath);
    if (dot == null) return false;
    try {
      final t = FileSystemEntity.typeSync(dot);
      if (t == FileSystemEntityType.notFound) return false;
      if (t == FileSystemEntityType.directory) {
        await _copyDirViaDartIo(Directory(dot), Directory(destPath));
      } else {
        await File(dot).copy(destPath);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 变体路径下的目录递归复制：list() 返回的子路径自带变体前缀，递归延续
  /// 同一通道（不再触碰干净路径的 Dart IO）。
  Future<void> _copyDirViaDartIo(Directory src, Directory dest) async {
    if (!dest.existsSync()) {
      dest.createSync(recursive: true);
    }
    await for (final entity in src.list(followLinks: false)) {
      final name = entity.path.split('/').last;
      final target = '${dest.path}/$name';
      if (entity is Directory) {
        await _copyDirViaDartIo(entity, Directory(target));
      } else if (entity is File) {
        await entity.copy(target);
      }
    }
  }

  /// 把 Android/{data,obb} 受限源（调用方已确保剪贴板全部为受限源且逐源
  /// [_typeViaNoAuthVariants] 可达）复制/剪切到当前普通目录 —— 零宽 / '/./'
  /// 变体通道，**无需 root/Shizuku/SAF 任何授权**（与浏览层「无需授权直访」、
  /// 删除通道 ④ 同源，即 v3.5.8 之前复制/剪切实际依赖的通道）。
  /// 进度对话框/loading 的建立与清理均由 [_pasteFileToTab] 统一负责（本方法
  /// 在其内层 try 中调用，其外层 finally 兜底刷新目标/源目录与状态复位），
  /// 这里只更新传输进度。剪切收尾复用与删除链路完全一致的 [_deleteRestrictedItem]。
  Future<void> _pasteRestrictedAndroidViaVariants(
    BuildContext context, {
    required bool clearAfterPaste,
  }) async {
    final cutSources = _isCut
        ? List<String>.from(_clipboardPaths)
        : const <String>[];
    final List<String> finalTopLevelDestPaths = [];
    Object? failure;
    bool cancelled = false;
    final total = _clipboardPaths.length;
    for (int i = 0; i < total; i++) {
      final srcPath = stripRestrictedVariantMarkers(_clipboardPaths[i]);
      if (_isOperationCancelled) {
        cancelled = true;
        break;
      }
      final name = p.basename(srcPath);

      // 变体通道无逐块回调，按条目推进度（与 shell cp/mv 链路粒度一致）。
      progressNotifier.value = FileOperationProgress(
        totalFiles: total,
        currentFileIndex: i + 1,
        currentFileName: name,
        percentage: total > 0 ? i / total : 0,
        speedMBs: 0.0,
        eta: Duration.zero,
        totalBytes: 1,
        bytesProcessed: 0,
      );

      try {
        String destPath = p.join(currentPath, name);
        final destType = FileSystemEntity.typeSync(destPath);
        final srcType = await _typeViaNoAuthVariants(srcPath);
        final srcIsDir = srcType == FileSystemEntityType.directory;
        if (destType != FileSystemEntityType.notFound &&
            srcIsDir != (destType == FileSystemEntityType.directory)) {
          // 同名但类型不同：静默避让，不弹误导性的「文件已存在」。
          destPath = _getUniquePath(destPath, srcIsDir);
        } else if (destType != FileSystemEntityType.notFound) {
          // 冲突语义与主链路一致：弹同名对话框。
          ConflictDialogResponse? response;
          if (context.mounted) {
            response = await ConflictDialog.show(
              context,
              fileName: name,
              sourceFile: File(srcPath),
              destFile: File(destPath),
            );
          }
          final resolution = response?.result ?? ConflictResult.cancel;
          if (resolution == ConflictResult.cancel) {
            cancelled = true; // 与主链路一致：取消不清剪贴板，便于重试
            break;
          } else if (resolution == ConflictResult.skip) {
            continue;
          } else if (resolution == ConflictResult.keepBoth) {
            destPath = _getUniquePath(
              destPath,
              srcIsDir,
            );
          } else if (resolution == ConflictResult.rename) {
            final customName = response?.customName ?? name;
            destPath = _getUniquePath(
              p.join(p.dirname(destPath), customName),
              srcIsDir,
            );
          }
          // overwrite：直接落盘（File.copy 截断写 / 目录合并）。
        }

        final ok = await _copyRestrictedViaNoAuthVariants(srcPath, destPath);
        if (!ok) {
          throw Exception('Variant copy failed: $srcPath -> $destPath');
        }
        finalTopLevelDestPaths.add(destPath);
        if (_isCut) {
          // 剪切收尾：删除受限源。复用删除链路（shell → 直删 → 变体），
          // 用户实测「能删除」的设备上该链路可用；失败不中断（避免剪切变
          // 复制且剪贴板不消失），仅记日志。
          try {
            await _deleteRestrictedItem(srcPath);
          } catch (delErr) {
            debugPrint('[ZenFile] 变体剪切源删除失败（已复制成功）: $delErr');
          }
        }
      } catch (e) {
        failure = e;
        break; // 与既有受限链路一致：单项失败终止余项
      }
    }

    if (cutSources.isNotEmpty) {
      MediaProvider.instance?.pruneDeletedMediaPaths(cutSources);
    }
    if (failure != null && !cancelled) {
      debugPrint('[ZenFile] 变体受限粘贴失败: $failure');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e1(failure)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      // 失败即返回：交由外层 finally 清理进度与刷新目标/源目录。
      return;
    }

    if (clearAfterPaste && !cancelled) {
      _clearActiveClipboard();
    }
    _highlightedPaths.clear();
    _highlightedPaths.addAll(finalTopLevelDestPaths);
    _shouldScrollToHighlight = true;
    // 粘贴产物主动触发系统媒体扫描（普通 File I/O 写入不会自动进相册索引）。
    unawaited(MediaScannerService.scanPaths(finalTopLevelDestPaths));
  }

  /// 把 Android/{data,obb} 受限源（调用方已确保 SAF 树就绪且剪贴板全部为受限源）
  /// 复制/剪切到当前普通目录。进度对话框/loading 的建立与清理均由
  /// [_pasteFileToTab] 统一负责（本方法在其内层 try 中调用，其外层 finally 兜底
  /// 刷新目标/源目录与状态复位），这里只更新传输进度。剪切收尾复用与删除链路
  /// 完全一致的 [_deleteRestrictedItem]。
  Future<void> _pasteRestrictedAndroidViaSaf(
    BuildContext context, {
    required bool clearAfterPaste,
  }) async {
    final cutSources = _isCut
        ? List<String>.from(_clipboardPaths)
        : const <String>[];
    final List<String> finalTopLevelDestPaths = [];
    Object? failure;
    bool cancelled = false;
    final total = _clipboardPaths.length;
    for (int i = 0; i < total; i++) {
      final srcPath = stripRestrictedVariantMarkers(_clipboardPaths[i]);
      if (_isOperationCancelled) {
        cancelled = true;
        break;
      }
      final name = p.basename(srcPath);

      // SAF 读取无逐块回调，按条目推进度（与 shell cp/mv 链路粒度一致）。
      progressNotifier.value = FileOperationProgress(
        totalFiles: total,
        currentFileIndex: i + 1,
        currentFileName: name,
        percentage: total > 0 ? i / total : 0,
        speedMBs: 0.0,
        eta: Duration.zero,
        totalBytes: 1,
        bytesProcessed: 0,
      );

      try {
        String destPath = p.join(currentPath, name);
        final destType = FileSystemEntity.typeSync(destPath);
        final srcType = await _typeViaNoAuthVariants(srcPath);
        final srcIsDir = srcType == FileSystemEntityType.directory;
        if (destType != FileSystemEntityType.notFound &&
            srcIsDir != (destType == FileSystemEntityType.directory)) {
          // 同名但类型不同：静默避让，不弹误导性的「文件已存在」。
          destPath = _getUniquePath(destPath, srcIsDir);
        } else if (destType != FileSystemEntityType.notFound) {
          // 冲突语义与主链路一致：弹同名对话框。
          ConflictDialogResponse? response;
          if (context.mounted) {
            response = await ConflictDialog.show(
              context,
              fileName: name,
              sourceFile: File(srcPath),
              destFile: File(destPath),
            );
          }
          final resolution = response?.result ?? ConflictResult.cancel;
          if (resolution == ConflictResult.cancel) {
            cancelled = true; // 与主链路一致：取消不清剪贴板，便于重试
            break;
          } else if (resolution == ConflictResult.skip) {
            continue;
          } else if (resolution == ConflictResult.keepBoth) {
            destPath = _getUniquePath(
              destPath,
              srcIsDir,
            );
          } else if (resolution == ConflictResult.rename) {
            final customName = response?.customName ?? name;
            destPath = _getUniquePath(
              p.join(p.dirname(destPath), customName),
              srcIsDir,
            );
          }
          // overwrite：直接落盘（原生 FileOutputStream 截断写 / 目录合并）
        }

        // SAF 读取通道：文件直接拷字节，目录原生递归整树落盘（含空目录）。
        final ok = await SafAndroidDataService.downloadPathViaSaf(
          srcPath,
          destPath,
        );
        if (!ok) {
          throw Exception('SAF copy failed: $srcPath -> $destPath');
        }
        finalTopLevelDestPaths.add(destPath);
        if (_isCut) {
          // 剪切收尾：删除受限源。复用删除链路（shell → 直删 → 变体），
          // 用户实测「能删除」的设备上该链路可用；失败不中断（避免剪切变
          // 复制且剪贴板不消失），仅记日志。
          try {
            await _deleteRestrictedItem(srcPath);
          } catch (delErr) {
            debugPrint('[ZenFile] SAF 剪切源删除失败（已复制成功）: $delErr');
          }
        }
      } catch (e) {
        failure = e;
        break; // 与既有受限链路一致：单项失败终止余项
      }
    }

    if (cutSources.isNotEmpty) {
      MediaProvider.instance?.pruneDeletedMediaPaths(cutSources);
    }
    if (failure != null && !cancelled) {
      debugPrint('[ZenFile] SAF restricted paste failed: $failure');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e1(failure)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      // 失败即返回：交由外层 finally 清理进度与刷新目标/源目录。
      return;
    }

    if (clearAfterPaste && !cancelled) {
      _clearActiveClipboard();
    }
    _highlightedPaths.clear();
    _highlightedPaths.addAll(finalTopLevelDestPaths);
    _shouldScrollToHighlight = true;
    // 粘贴产物主动触发系统媒体扫描（普通 File I/O 写入不会自动进相册索引）。
    unawaited(MediaScannerService.scanPaths(finalTopLevelDestPaths));
  }

  /// 无授权变体模式：把普通剪贴板条目写入受限目标目录（Android/{data,obb}）。
  ///
  /// 与「受限源复制出来」的 [_pasteRestrictedAndroidViaVariants] 互为镜像：
  /// 那条路把变体施加在**源**侧，这里施加在**目标**侧。无需 root/Shizuku/SAF，
  /// 仅靠内核 case-fold 忽略零宽字符的特性直写（已修补内核的设备全失败，
  /// 由调用方回退 SAF / 报错）。文件=覆盖写；目录=整树合并写入。剪切成功后
  /// 删除普通源（失败不中断，与既有 SAR 链路一致）。
  /// 返回 true 表示至少成功写入一项，调用方据此决定是否跳过 SAF 兜底。
  Future<bool> _pasteLocalIntoRestrictedViaVariants(
    BuildContext context,
  ) async {
    final cutSources = _isCut
        ? List<String>.from(_clipboardPaths)
        : const <String>[];
    final List<String> finalTopLevelDestPaths = [];
    Object? failure;
    bool cancelled = false;
    final total = _clipboardPaths.length;
    final cleanDestDir = stripRestrictedVariantMarkers(currentPath);

    for (int i = 0; i < total; i++) {
      final srcPath = _clipboardPaths[i];
      if (_isOperationCancelled) {
        cancelled = true;
        break;
      }
      final name = p.basename(srcPath);
      progressNotifier.value = FileOperationProgress(
        totalFiles: total,
        currentFileIndex: i + 1,
        currentFileName: name,
        percentage: total > 0 ? i / total : 0,
        speedMBs: 0.0,
        eta: Duration.zero,
        totalBytes: 1,
        bytesProcessed: 0,
      );
      try {
        final destPath = p.join(cleanDestDir, name);
        bool ok;
        if (_isCut) {
          // 剪切：先试同卷 rename（零拷贝），失败再退整树复制。
          ok = await tryRenameToRestrictedVariant(srcPath, destPath);
          if (!ok) {
            ok = await tryWriteTreeToRestrictedVariant(srcPath, destPath);
            if (ok) {
              // 复制成功后删除普通源，保持「剪切」语义。
              try {
                final st = await FileSystemEntity.type(srcPath);
                if (st == FileSystemEntityType.directory) {
                  await Directory(srcPath).delete(recursive: true);
                } else if (st != FileSystemEntityType.notFound) {
                  await File(srcPath).delete();
                }
              } catch (delErr) {
                debugPrint('[ZenFile] 变体剪切源删除失败: $delErr');
              }
            }
          }
        } else {
          ok = await tryWriteTreeToRestrictedVariant(srcPath, destPath);
        }
        if (!ok) {
          throw Exception('Variant write failed: $srcPath -> $destPath');
        }
        finalTopLevelDestPaths.add(destPath);
      } catch (e) {
        failure = e;
        break;
      }
    }

    if (cutSources.isNotEmpty) {
      MediaProvider.instance?.pruneDeletedMediaPaths(cutSources);
    }
    if (failure != null && !cancelled && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context).e1(failure)),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    if (context.mounted && failure == null && !cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isCut
                ? L10n.of(context).msg05d3c93c
                : L10n.of(context).msgb7e3a1c2,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    progressNotifier.value = null;
    _isPasting = false;
    unawaited(MediaScannerService.scanPaths(finalTopLevelDestPaths));
    return finalTopLevelDestPaths.isNotEmpty;
  }

  /// 纯 SAF 模式：把普通剪贴板条目写入受限目标目录（Android/{data,obb} 树内，
  /// 调用方已确保树授权）。文件=同名探测→SAF 删旧→上传；目录=同名目录合并 /
  /// 同名非目录删除后整树写入。剪切成功后删除普通源（失败不中断）。
  Future<void> _pasteLocalIntoRestrictedViaSaf(BuildContext context) async {
    try {
      final cutSources = _isCut
          ? List<String>.from(_clipboardPaths)
          : const <String>[];
      // 目标层同名快照只取一次（覆盖语义探测用），子层在各递归内自取。
      List<FileItemModel>? existingInDest = await _safListRestrictedDir(
        currentPath,
      );
      for (final rawSrc in _clipboardPaths) {
        final srcPath = stripRestrictedVariantMarkers(rawSrc);
        final name = p.basename(srcPath);
        final destPath = p.join(currentPath, name);
        final t = FileSystemEntity.typeSync(srcPath);
        if (t == FileSystemEntityType.directory) {
          if (!await _safWriteTreeIntoRestricted(srcPath, destPath)) {
            throw Exception('SAF write failed: $srcPath -> $destPath');
          }
        } else {
          // 覆盖语义与 shell cp 保持一致：同名先删（SAF createDocument 遇同名
          // 会自动改名 "name (1)"，必须先清理旧条目再写入）。
          if (existingInDest != null &&
              existingInDest.any((it) => it.name == name)) {
            await SafAndroidDataService.deleteViaSaf(destPath);
          }
          if (!await SafAndroidDataService.uploadFileViaSaf(
            srcPath,
            currentPath,
            name,
          )) {
            throw Exception('SAF write failed: $srcPath -> $destPath');
          }
        }
      }
      for (final srcPath in cutSources) {
        try {
          final st = FileSystemEntity.typeSync(srcPath);
          if (st == FileSystemEntityType.directory) {
            await Directory(srcPath).delete(recursive: true);
          } else if (st != FileSystemEntityType.notFound) {
            await File(srcPath).delete();
          }
        } catch (e) {
          debugPrint('[ZenFile] SAF 写入受限目录后删除普通源失败: $e');
        }
      }
      if (cutSources.isNotEmpty) {
        MediaProvider.instance?.pruneDeletedMediaPaths(cutSources);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCut
                  ? L10n.of(context).msg05d3c93c
                  : L10n.of(context).msgb7e3a1c2,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error pasting into restricted dir via SAF: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e1(e)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      progressNotifier.value = null;
      _isPasting = false;
    }
  }

  /// 经 SAF 把普通目录 [srcDir] 整树写入受限目标目录 [restrictedDestDir]（树内）。
  /// 目标同名目录已存在则合并写入；同名非目录先删再建（覆盖语义）。任一步
  /// 失败返回 false。SAF createDocument 遇同名会生成 "name (1)"，因此每层
  /// 先做同名快照、逐项覆盖前清理旧条目。
  Future<bool> _safWriteTreeIntoRestricted(
    String srcDir,
    String restrictedDestDir,
  ) async {
    try {
      final existing = await _safListRestrictedDir(
        p.dirname(restrictedDestDir),
      );
      final destName = p.basename(restrictedDestDir);
      final sameNameDir =
          existing?.any((it) => it.name == destName && it.isDirectory) ?? false;
      final sameNameOther =
          existing?.any((it) => it.name == destName && !it.isDirectory) ??
          false;
      if (sameNameOther) {
        await SafAndroidDataService.deleteViaSaf(restrictedDestDir);
      }
      if (!sameNameDir) {
        if (!await SafAndroidDataService.createFolderViaSaf(
          p.dirname(restrictedDestDir),
          destName,
        )) {
          return false;
        }
      }
      // 本层同名快照：覆盖写文件前清理旧条目。
      final childExisting = await _safListRestrictedDir(restrictedDestDir);
      for (final entity in Directory(srcDir).listSync(followLinks: false)) {
        final name = p.basename(entity.path);
        if (entity is Directory) {
          if (!await _safWriteTreeIntoRestricted(
            entity.path,
            p.join(restrictedDestDir, name),
          )) {
            return false;
          }
        } else if (entity is File) {
          if (childExisting != null &&
              childExisting.any((it) => it.name == name)) {
            await SafAndroidDataService.deleteViaSaf(
              p.join(restrictedDestDir, name),
            );
          }
          if (!await SafAndroidDataService.uploadFileViaSaf(
            entity.path,
            restrictedDestDir,
            name,
          )) {
            return false;
          }
        }
      }
      return true;
    } catch (e) {
      debugPrint('[ZenFile] SAF 受限目录整树写入失败: $e');
      return false;
    }
  }

  /// 经 SAF 列出受限目录（Android/{data,obb} 内）的内容；失败返回 null。
  /// [restrictedDir] 为用户可见标准路径（/storage/emulated/0/Android/...）。
  /// 与 [_trySafAccess] 的区别：隐藏文件始终列出（覆盖探测不能漏点名的条目），
  /// 且不做「未授权返回 null 之外」的额外语义。
  Future<List<FileItemModel>?> _safListRestrictedDir(
    String restrictedDir,
  ) async {
    var rel = restrictedDir.replaceAll(RegExp(r'/+'), '/');
    const root = '/storage/emulated/0/';
    if (!rel.startsWith(root)) return null;
    rel = rel.substring(root.length);
    final isObb = rel.startsWith('Android/obb');
    final marker = isObb ? 'Android/obb' : 'Android/data';
    if (!rel.startsWith(marker)) return null;
    final sub = rel.substring(marker.length).replaceAll(RegExp(r'^/+'), '');
    return SafAndroidDataService.listAndroidDataSubDirViaSAF(
      sub,
      showHiddenFiles: true,
      isObb: isObb,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 粘贴重名冲突（本地 ↔ 远程统一处理）
  // ─────────────────────────────────────────────────────────────────────────

  /// 远程条目 → 冲突弹窗用的信息。
  ///
  /// 部分协议/服务端（openlist、某些 WebDAV 实现）对未知 mtime 返回 epoch 0，
  /// 直接显示会变成「1970-01-01」，按**未知**处理（弹窗显示 `—`）更诚实。
  ConflictFileInfo _conflictInfoFromRemote(RemoteFileItem item) =>
      ConflictFileInfo(
        size: item.size >= 0 ? item.size : null,
        modified: item.modified.millisecondsSinceEpoch > 0
            ? item.modified
            : null,
      );

  /// 目标远程目录里「已有条目名 → 大小/时间」，作为重名判定与弹窗信息源。
  ///
  /// 旧实现只看 `activeTab.currentFiles`（**页面缓存**）：目录尚未加载、列表过期
  /// （刚新建、上次传输后未刷新、被其它客户端改动）时判不出重名 → 静默覆盖或又
  /// 写一份，用户看到「没有弹窗，直接又创建了一份」；且弹窗拿不到远程条目信息，
  /// 只能传 `File('')` → 大小显示 `0 B`、时间显示 `1970-01-01`。
  ///
  /// 因此这里对每个目标目录做一次**真实 LIST**（按目录缓存：一次粘贴最多多一次
  /// 请求，且这些协议的命令本就被客户端串行化）；LIST 失败才退回页面缓存。
  ///
  /// ⚠️ 例外：远程**加密**目录（`cryptremote`）的 `currentPath` 是虚拟路径，用底层
  /// remote 客户端 LIST 它拿不到解密后的名字（只会有密文名 / 直接报错），而该 tab 的
  /// 页面缓存里正是解密后的显示名 —— 恰好是判重需要的名字，所以这类目录直接用页面
  /// 缓存，不对服务端发这次 LIST。
  Future<Map<String, ConflictFileInfo>> _remoteEntriesForConflict(
    RemoteClient client,
    String dirPath,
    Map<String, Map<String, ConflictFileInfo>> cache,
  ) async {
    final cached = cache[dirPath];
    if (cached != null) return cached;

    Map<String, ConflictFileInfo>? fromPageCache() {
      if (!(activeTab.isRemote && activeTab.currentPath == dirPath))
        return null;
      return {
        for (final f in activeTab.currentFiles)
          f.name: ConflictFileInfo(
            size: f.size,
            modified: f.modified.millisecondsSinceEpoch > 0 ? f.modified : null,
          ),
      };
    }

    Map<String, ConflictFileInfo> entries;
    final pageCache = fromPageCache();
    if (activeTab.isCryptRemote && pageCache != null) {
      entries = pageCache;
    } else {
      try {
        final items = await client.listDirectory(dirPath, forceRefresh: true);
        entries = {for (final e in items) e.name: _conflictInfoFromRemote(e)};
      } catch (e) {
        debugPrint('[ZenFile] 冲突检测列目录失败 $dirPath: $e');
        entries = pageCache ?? <String, ConflictFileInfo>{};
      }
    }
    cache[dirPath] = entries;
    return entries;
  }

  // 目标目录名判重/唯一化：`lib/core/utils.dart` 的 [uniqueNameAgainst]
  // （抽成公共函数以便单测；本地/远程各粘贴链路共用同一实现）。

  /// 粘贴重名冲突的统一处理（本地↔本地 / 本地↔远程 / 远程↔本地 / 远程↔远程共用）。
  ///
  /// 返回值：
  /// - `null` → 用户选择「取消粘贴」，调用方应中断整次粘贴；
  /// - `shouldProcess == false` → 「跳过」本条；
  /// - 否则用返回的 `destPath` 继续传输（已应用「保留两者 / 重命名」）。
  ///
  /// [resolution] 是最终生效的策略（无冲突时为 overwrite），供「同服务器剪切走
  /// 服务端 rename」这类分支判断是否需要先删掉已存在的目标。
  ///
  /// ⚠️ [destExists] 必须由调用方以各自**可信**的方式判定：本地目标用
  /// `FileSystemEntity.typeSync`，远程目标用 [_remoteEntriesForConflict] 的真实
  /// LIST 结果 —— 不要再用「页面列表里有没有这条」当唯一依据。
  ///
  /// [sourceInfo]/[destInfo] 用于远程侧（没有本地路径）：不给就对本地路径 stat，
  /// 拿不到（notFound）时弹窗显示 `—`。
  Future<({String destPath, bool shouldProcess, ConflictResult resolution})?>
  _resolveTransferConflict({
    required BuildContext context,
    required String fileName,
    required String destPath,
    required bool destExists,
    File? sourceFile,
    File? destFile,
    ConflictFileInfo? sourceInfo,
    ConflictFileInfo? destInfo,
    ConflictResult? cachedResolution,
    void Function(ConflictResult resolution)? onApplyToAll,
    required String Function(String desiredName) uniquePathFor,
  }) async {
    if (!destExists) {
      return (
        destPath: destPath,
        shouldProcess: true,
        resolution: ConflictResult.overwrite,
      );
    }
    var resolution = cachedResolution;
    ConflictDialogResponse? response;
    if (resolution == null) {
      if (!context.mounted) return null;
      response = await ConflictDialog.show(
        context,
        fileName: fileName,
        sourceFile: sourceFile ?? File(''),
        destFile: destFile ?? File(''),
        sourceInfo: sourceInfo,
        destInfo: destInfo,
      );
      if (response == null) return null;
      resolution = response.result;
      if (resolution == ConflictResult.cancel) return null;
      if (response.applyToAll &&
          (resolution == ConflictResult.overwrite ||
              resolution == ConflictResult.keepBoth ||
              resolution == ConflictResult.skip)) {
        onApplyToAll?.call(resolution);
      }
    }
    switch (resolution) {
      case ConflictResult.cancel:
        return null;
      case ConflictResult.skip:
        return (
          destPath: destPath,
          shouldProcess: false,
          resolution: resolution,
        );
      case ConflictResult.keepBoth:
        return (
          destPath: uniquePathFor(fileName),
          shouldProcess: true,
          resolution: resolution,
        );
      case ConflictResult.rename:
        final customName = response?.customName;
        final desired = (customName == null || customName.isEmpty)
            ? fileName
            : customName;
        // 防注入：冲突对话框里用户可能输入含 '/' 的名称，直接 join 会拼出
        // 嵌套路径、下载时把中间目录建出来。清洗为单段名后再参与唯一化。
        final safeDesired = sanitizeFileName(desired) ?? fileName;
        return (
          destPath: uniquePathFor(safeDesired),
          shouldProcess: true,
          resolution: resolution,
        );
      case ConflictResult.overwrite:
        return (
          destPath: destPath,
          shouldProcess: true,
          resolution: resolution,
        );
    }
  }

  Future<void> _pasteFromRemoteToLocal(
    BuildContext context,
    bool clearAfterPaste,
  ) async {
    final conn = _remoteClipboardConnection;
    if (conn == null) {
      progressNotifier.value = null;
      return;
    }

    // _clearActiveClipboard() 会在 finally 中清空 _isCut/_remoteClipboardItems，故先缓存
    // 剪切来源信息，供结束后刷新源目录使用。
    final bool remoteWasCut = _isCut;
    final NetworkConnectionModel? remoteSourceConn = _remoteClipboardConnection;
    final String remoteSourceDir = _remoteClipboardItems.isNotEmpty
        ? p.dirname(_remoteClipboardItems.first.path)
        : '/';

    // issue #83：后台传输必须复用权威工厂（含逐连接 SOCKS5 代理设置）。
    // 此前这里 hand-roll 构造 client，5 个 proxy* 字段全部丢失 ⇒ 目录列表
    // 走代理正常、GET/PUT 直连超时；改用工厂同时修掉本地化 type 精确比较失配。
    RemoteClient? client;
    try {
      client = createRemoteClient(conn);
    } catch (e) {
      debugPrint('Unsupported remote connection for paste: $e');
    }

    if (client == null) {
      _isPasting = false;
      return;
    }

    _activeTransferClient = client;
    // 共享客户端可能残留上次取消的标志，传输前重置（与上传路径保持一致）
    client.resetCancel();
    progressNotifier.backgroundMode = false;
    _isOperationCancelled = false;
    _isPasting = true;
    activeTab.isLoading = true;
    progressNotifier.value = FileOperationProgress(
      totalFiles: _remoteClipboardItems.length,
      currentFileIndex: 1,
      currentFileName: 'Connecting...',
      percentage: 0.0,
      speedMBs: 0.0,
      eta: Duration.zero,
      totalBytes: 1,
      bytesProcessed: 0,
    );
    notifyListeners();

    try {
      await client.connect();
    } catch (e) {
      debugPrint('Failed to connect to remote server for paste: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e2(e)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      activeTab.isLoading = false;
      _isPasting = false;
      notifyListeners();
      return;
    }

    try {
      final totalTopLevel = _remoteClipboardItems.length;

      // Pre-count total files and estimate total bytes for accurate progress
      int totalFileCount = 0;
      int totalBytesAll = 0;
      int topLevelFileBytesSum = 0;
      int topLevelFileCount = 0;
      int directoryFileCount = 0;
      for (final item in _remoteClipboardItems) {
        if (item.isDirectory) {
          final dirCount = await _countRemoteFiles(client, item.path);
          totalFileCount += dirCount;
          directoryFileCount += dirCount;
        } else {
          totalFileCount += 1;
          topLevelFileBytesSum += item.size;
          topLevelFileCount++;
        }
      }
      // Guard against zero
      if (totalFileCount == 0) totalFileCount = totalTopLevel;

      final int averageFileSize = (topLevelFileCount > 0)
          ? (topLevelFileBytesSum / topLevelFileCount).round()
          : 1024 * 1024;
      totalBytesAll =
          topLevelFileBytesSum + directoryFileCount * averageFileSize;
      if (totalBytesAll <= 0) totalBytesAll = 1;

      progressNotifier.value = FileOperationProgress(
        totalFiles: totalFileCount,
        currentFileIndex: 0,
        currentFileName: 'Starting...',
        percentage: 0.0,
        speedMBs: 0.0,
        eta: Duration.zero,
        totalBytes: totalBytesAll,
        bytesProcessed: 0,
      );

      final targetPath = currentPath;
      int processedFileCount = 0;
      int bytesDone = 0;
      int previousFilesBytes = 0;
      final stopwatch = Stopwatch()..start();
      ConflictResult? cachedResolution;
      // issue #83：最后一个文件报 100% 后 WebDAV 仍要 sink.flush()/close()
      // （大视频可达 20–30s），此处先关进度对话框，收尾继续在后台完成。
      bool dialogClosedEarly = false;
      // UI 赋值节流时间戳（文件夹分支与单文件分支共用）：高频 onProgress
      // 回调直接赋值 progressNotifier 会打满 UI isolate，导致传输中点击
      // 「后台/取消」按钮无响应。50ms 一帧，首帧/完成帧强制放行。
      DateTime? uiEmitAt;

      for (int i = 0; i < _remoteClipboardItems.length; i++) {
        if (_isOperationCancelled) {
          throw Exception('Cancelled');
        }

        final remoteItem = _remoteClipboardItems[i];

        // 远程 → 本地：与本地复制/剪切**完全一致**的「文件已存在」弹窗。
        // 历史实现对本链路没有任何重名检测，直接 downloadFile 覆盖同名文件
        // （用户反馈：远程到本地没有弹窗）。本地目标用真实文件系统判定，
        // 所以这里天然可信，不受页面缓存影响。
        final candidateDest = p.join(targetPath, remoteItem.name);
        final decision = await _resolveTransferConflict(
          context: context,
          fileName: remoteItem.name,
          destPath: candidateDest,
          destExists:
              FileSystemEntity.typeSync(candidateDest) !=
              FileSystemEntityType.notFound,
          destFile: File(candidateDest),
          sourceInfo: _conflictInfoFromRemote(remoteItem),
          cachedResolution: cachedResolution,
          onApplyToAll: (r) => cachedResolution = r,
          uniquePathFor: (desired) => _getUniquePath(
            p.join(targetPath, desired),
            remoteItem.isDirectory,
          ),
        );
        if (decision == null) throw Exception('Cancelled');
        if (!decision.shouldProcess) continue;
        final destPath = decision.destPath;

        // 防嵌套闸门：目标位置已存在同名文件夹时，绝不能把文件下载进去
        // （会形成「X/X」嵌套——远程复制偶发自动创建同名文件夹、文件
        // 藏在里面的历史 Bug）。冲突对话框的「保留两者」在已存在项是
        // 目录时也不会换名（_getUniquePath 只查 File），这里做最终守卫：
        // 跳过该条目并明确提示，绝不静默嵌套。
        final bool targetTypeConflict = remoteItem.isDirectory
            ? File(destPath).existsSync()
            : Directory(destPath).existsSync();
        if (targetTypeConflict) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${L10n.of(context).msg_transfer_target_conflict}: ${remoteItem.name}',
                ),
                backgroundColor: Colors.orangeAccent,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          continue;
        }

        if (remoteItem.isDirectory) {
          // For folders, track progress per-file inside the directory
          final dirStartFileCount = processedFileCount;
          // 文件夹内已完成文件的真实字节累计。旧实现只传 onFileStart、
          // 不传 onFileProgress：文件夹下载期间 onProgress 一次都不触发，
          // 内圈停 0（currentFileTotal 用平均大小估算，视觉上只有外圈在动）。
          // 同时外圈字节用「平均文件大小 × 文件数」估算，偏差不小。
          int dirCompletedBytes = 0;
          await _downloadRemoteDirectory(
            client,
            remoteItem.path,
            destPath,
            onFileStart: (fileName) {
              processedFileCount++;
            },
            onFileProgress: (fileName, fileSize, prog) {
              if (dialogClosedEarly) return;
              bytesDone =
                  previousFilesBytes +
                  dirCompletedBytes +
                  (fileSize * prog).round();
              // UI 赋值节流（见 uiEmitAt 注释）：首帧/完成帧强制放行。
              final now = DateTime.now();
              final forceFrame = prog <= 0 || prog >= 1.0;
              if (!forceFrame &&
                  uiEmitAt != null &&
                  now.difference(uiEmitAt!) <
                      const Duration(milliseconds: 50)) {
                return;
              }
              uiEmitAt = now;
              final elapsedSeconds = stopwatch.elapsed.inMilliseconds / 1000.0;
              final speedMBs = elapsedSeconds > 0 && totalBytesAll > 0
                  ? (bytesDone / (1024 * 1024)) / elapsedSeconds
                  : 0.0;
              final remainingBytes = totalBytesAll - bytesDone;
              final etaSeconds = speedMBs > 0
                  ? (remainingBytes / (1024 * 1024)) / speedMBs
                  : 0.0;

              progressNotifier.value = FileOperationProgress(
                totalFiles: totalFileCount,
                currentFileIndex: processedFileCount,
                currentFileName: fileName,
                percentage: (processedFileCount + prog) / totalFileCount,
                speedMBs: speedMBs,
                eta: Duration(seconds: etaSeconds.round()),
                totalBytes: totalBytesAll,
                bytesProcessed: bytesDone,
                currentFileBytes: (fileSize * prog).round(),
                currentFileTotal: fileSize,
              );
              if (prog >= 1.0) dirCompletedBytes += fileSize;
            },
          );
          // 真实字节替代旧的平均估算：外圈字节与 ETA 更准。
          previousFilesBytes += dirCompletedBytes;
          bytesDone = previousFilesBytes;
        } else {
          // For single files, show byte-level progress within this file
          final fileSize = remoteItem.size > 0
              ? remoteItem.size
              : averageFileSize;

          bytesDone = previousFilesBytes;
          final elapsedSeconds = stopwatch.elapsed.inMilliseconds / 1000.0;
          final speedMBs = elapsedSeconds > 0 && totalBytesAll > 0
              ? (bytesDone / (1024 * 1024)) / elapsedSeconds
              : 0.0;
          progressNotifier.value = FileOperationProgress(
            totalFiles: totalFileCount,
            currentFileIndex: processedFileCount + 1,
            currentFileName: remoteItem.name,
            percentage: processedFileCount / totalFileCount,
            speedMBs: speedMBs,
            eta: Duration.zero,
            totalBytes: totalBytesAll,
            bytesProcessed: bytesDone,
            currentFileBytes: 0,
            currentFileTotal: fileSize,
          );

          await client.downloadFile(
            remoteItem.path,
            destPath,
            (prog) {
              if (dialogClosedEarly) return;
              bytesDone = previousFilesBytes + (fileSize * prog).round();
              // UI 赋值节流（见 uiEmitAt 注释）：首帧/完成帧强制放行。
              final now = DateTime.now();
              final forceFrame = prog <= 0 || prog >= 1.0;
              if (!forceFrame &&
                  uiEmitAt != null &&
                  now.difference(uiEmitAt!) <
                      const Duration(milliseconds: 50)) {
                return;
              }
              uiEmitAt = now;
              final elapsedSeconds = stopwatch.elapsed.inMilliseconds / 1000.0;
              final speedMBs = elapsedSeconds > 0 && totalBytesAll > 0
                  ? (bytesDone / (1024 * 1024)) / elapsedSeconds
                  : 0.0;
              final remainingBytes = totalBytesAll - bytesDone;
              final etaSeconds = speedMBs > 0
                  ? (remainingBytes / (1024 * 1024)) / speedMBs
                  : 0.0;

              final currentProcessed = processedFileCount + prog;
              progressNotifier.value = FileOperationProgress(
                totalFiles: totalFileCount,
                currentFileIndex: processedFileCount + 1,
                currentFileName: remoteItem.name,
                percentage: currentProcessed / totalFileCount,
                speedMBs: speedMBs,
                eta: Duration(seconds: etaSeconds.round()),
                totalBytes: totalBytesAll,
                bytesProcessed: bytesDone,
                currentFileBytes: (fileSize * prog).round(),
                currentFileTotal: fileSize,
              );
              // issue #83：最后一包到达即关对话框，flush/disconnect/目录刷新
              // 在后台继续；不让用户对着 100% 的进度环比等 20–30 秒。
              if (prog >= 1.0 && i == _remoteClipboardItems.length - 1) {
                dialogClosedEarly = true;
                progressNotifier.value = null;
              }
            },
            // 列表已带文件大小：SMB/FTP 免去传输中再查一次大小（该查询与
            // 下载共用会话，偶发超时会让整个文件进度冻结——内圈消失根因）。
            expectedSize: remoteItem.size > 0 ? remoteItem.size : null,
          );
          previousFilesBytes += fileSize;
          bytesDone = previousFilesBytes;
          processedFileCount++;
          // 顺序传输模式下每传完一个文件立即刷新目录（Issue #83 用户反馈）：
          // 弱网批量下载时用户能马上看到已落盘的文件，而不是等整批结束。
          if (!(conn.concurrentTransfer) &&
              !activeTab.isRemote &&
              !_isOperationCancelled) {
            try {
              await loadDirectory(activeTab.currentPath, showLoading: false);
            } catch (_) {}
          }
        }

        if (_isCut) {
          try {
            await client.delete(remoteItem.path, remoteItem.isDirectory);
          } catch (e) {
            debugPrint('Failed to delete remote item after cut: $e');
          }
        }
      }
      stopwatch.stop();
    } catch (e) {
      debugPrint('Error pasting from remote: $e');
      if (context.mounted) {
        if (_isOperationCancelled ||
            e.toString().contains('Cancelled') ||
            e.toString().contains('aborted')) {
          // Local download cancelled: no server cleanup needed
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).e1(e)),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } finally {
      _activeTransferClient = null;
      try {
        await client.disconnect();
      } catch (_) {}
      progressNotifier.value = null;
      if (clearAfterPaste) {
        _clearActiveClipboard();
      }
      activeTab.isLoading = false;
      await loadDirectory(currentPath, showLoading: false, clearCache: true);
      // 剪切操作：刷新远程源目录。_clearActiveClipboard() 已清空 _isCut/_remoteClipboardItems，
      // 故使用前面缓存的 remoteWasCut/remoteSourceConn/remoteSourceDir。
      if (remoteWasCut && remoteSourceConn != null) {
        for (int i = 0; i < _tabs.length; i++) {
          if (_tabs[i].isRemote && _tabs[i].currentPath == remoteSourceDir) {
            try {
              final tabClient = createRemoteClient(_tabs[i].remoteConnection!);
              await tabClient.connect();
              _tabs[i].remoteClient = tabClient;
              await loadDirectoryForTab(
                i,
                remoteSourceDir,
                showLoading: false,
                clearCache: true,
              );
            } catch (e) {
              debugPrint('Failed to refresh remote source tab: $e');
            }
            break;
          }
        }
        // 广播给全屏 RemoteExplorerScreen（非 tab），使其刷新当前目录，
        // 避免“原文件残留 / 返回后页面丢失”。
        _remoteSourceChangedController.add(
          RemoteSourceChanged(remoteSourceConn, remoteSourceDir),
        );
      }
      notifyListeners();
    }
  }

  Future<void> _pasteLocalToRemote(
    BuildContext context,
    bool clearAfterPaste,
  ) async {
    final client = activeTab.remoteClient;
    if (client == null) {
      progressNotifier.value = null;
      return;
    }
    // 记录上传目标 tab 索引：上传目标是当前活跃远程 tab，但传输过程中用户可能
    // 切换到其它面板，故此处先捕获，供结束后精准刷新目标 tab（避免污染活跃面板）。
    final int targetTabIndex = activeTabIndex;

    // _clearActiveClipboard() 会在 finally 中清空 _isCut/_clipboardPaths，故先缓存
    // 剪切来源信息，供结束后刷新本地源目录使用。
    final bool localWasCut = _isCut;
    final List<String> localSourcePaths = List<String>.from(_clipboardPaths);

    _activeTransferClient = client;
    // 共享客户端（activeTab.remoteClient）可能残留上次取消的标志，传输前重置
    client.resetCancel();
    progressNotifier.backgroundMode = false;
    _isOperationCancelled = false;
    _isPasting = true;
    activeTab.isLoading = true;
    notifyListeners();

    // 记录最后一个上传文件的信息，供 scheduleRemoteRefreshAfterUpload 主动最终化
    String? lastUploadedName;
    int lastUploadedSize = 0;

    try {
      final totalTopLevel = _clipboardPaths.length;

      // 精确统计总文件数和总字节数（递归遍历目录），替代原先「目录内文件用
      // 平均大小估算」的做法，使进度条分母准确。
      // 使用 compute() 将同步递归遍历移至独立 isolate，避免主线程卡顿。
      final stats = await compute(
        _countLocalFilesAndBytesIsolate,
        List<String>.from(_clipboardPaths),
      );
      int totalFileCount = stats[0];
      int totalBytesAll = stats[1];
      // 受限源（其它应用的 Android/data|obb 文件）Dart IO 不可见，
      // isolate 统计为 0；经 shell 补充真实计数，并解析上传可用的绕过模式
      bool? bypassUseRoot;
      if (_clipboardPaths.any(_needsBypass)) {
        bypassUseRoot = await _resolveBypassMode();
        if (bypassUseRoot == null) {
          throw Exception('Restricted source requires ROOT or Shizuku');
        }
        for (final path in _clipboardPaths.where(_needsBypass)) {
          final st = await RootShizukuService.statItem(
            path,
            useRoot: bypassUseRoot,
          );
          if (st == null) continue;
          if (st.isDirectory) {
            final r = await _countRestrictedFilesAndBytes(path, bypassUseRoot);
            totalFileCount += r[0];
            totalBytesAll += r[1];
          } else {
            totalFileCount += 1;
            totalBytesAll += st.size;
          }
        }
      }
      if (totalFileCount == 0) totalFileCount = totalTopLevel;
      if (totalBytesAll <= 0) totalBytesAll = 1;

      int processedFileCount = 0;
      int bytesDone = 0;
      // 并发上传进度聚合：每个文件独立记录已传字节，不再依赖「一次只传一个
      // 文件」的 previousFilesBytes 假设（详见 _UploadProgressTracker）。
      late final _UploadProgressTracker _tracker = _UploadProgressTracker(
        totalBytesAll,
        totalFileCount,
      );
      int _lastTrackerBytes = 0;
      // 滑动窗口实时速率：避免累计平均速率在文件间停顿时持续衰减。
      final speedTracker = _TransferSpeedTracker(
        window: const Duration(seconds: 2),
      );
      // 节流：WebDAV/FTP 的 onProgress 每 64KB 调用一次（千兆下每秒约 16000 次），
      // 若每次都 speedTracker.add 会触发 O(n) 的 _evict，2 秒窗口内累积数万样本
      // 导致 O(n²) 性能下降，拖慢事件循环，进度条和速率卡顿不准。
      // bytesDone/percentage 每次 O(1) 更新，speedTracker.add 限制为每 50ms 一次。
      int pendingSpeedDelta = 0;
      DateTime? lastSpeedUpdate;
      // UI 赋值节流：字节累计/tracker 每次回调都必须执行（丢字节），但
      // progressNotifier 赋值 50ms 一帧即可——WebDAV/FTP 的 onProgress 每
      // 64KB 一帧，千兆下每秒上千次赋值会把 UI isolate 打满，传输中点击
      // 「后台/取消」按钮无响应。首帧/完成帧强制放行。
      DateTime? uiEmitAt;

      // 统一构造进度通知，保证 percentage / bytesProcessed / speed / eta 一致。
      // [key] 唯一标识一个文件（并发 job 传 remotePath）；省略时用文件名。
      void emitProgress(
        String fileName,
        int currentFileSize,
        double currentFileProg, {
        String? key,
      }) {
        // 并发安全：每个文件独立累计，由 _tracker 聚合。tracker.touch 内部已
        // clamp 到 [0,1] 并同文件单调（重复 / 乱序回调不会让已上报进度回退）。
        _tracker.touch(
          key ?? fileName,
          fileName,
          currentFileSize,
          currentFileProg,
        );
        final newBytes = _tracker.bytesDone;
        if (newBytes > _lastTrackerBytes) {
          pendingSpeedDelta += newBytes - _lastTrackerBytes;
          _lastTrackerBytes = newBytes;
          final now = DateTime.now();
          if (lastSpeedUpdate == null ||
              now.difference(lastSpeedUpdate!) >=
                  const Duration(milliseconds: 50)) {
            speedTracker.add(pendingSpeedDelta);
            pendingSpeedDelta = 0;
            lastSpeedUpdate = now;
          }
        }
        bytesDone = newBytes;
        processedFileCount = _tracker.filesDone;
        final pct = (bytesDone / totalBytesAll).clamp(0.0, 1.0);
        final speedMBs = speedTracker.currentMBs();
        final remainingBytes = totalBytesAll - bytesDone;
        final etaSeconds = speedMBs > 0
            ? (remainingBytes / (1024 * 1024)) / speedMBs
            : 0.0;
        // 内圈固定追踪「焦点文件」（最早进入且未完成者）：单调推进，完成一个才
        // 切下一个，不再随任意文件的回调乱跳；名字与进度取自同一文件。
        final now = DateTime.now();
        final forceFrame = currentFileProg <= 0 || currentFileProg >= 1.0;
        if (!forceFrame &&
            uiEmitAt != null &&
            now.difference(uiEmitAt!) < const Duration(milliseconds: 50)) {
          return;
        }
        uiEmitAt = now;
        progressNotifier.value = FileOperationProgress(
          totalFiles: totalFileCount,
          currentFileIndex:
              processedFileCount + (_tracker.inFlight > 0 ? 1 : 0),
          currentFileName: _tracker.focusName.isEmpty
              ? fileName
              : _tracker.focusName,
          percentage: pct,
          speedMBs: speedMBs,
          eta: Duration(seconds: etaSeconds.round()),
          totalBytes: totalBytesAll,
          bytesProcessed: bytesDone,
          currentFileBytes: _tracker.focusBytes,
          currentFileTotal: _tracker.focusSize,
        );
      }

      ConflictResult? cachedResolution;
      // 目标远程目录的「已有条目」缓存（按目录），供重名判定与弹窗信息使用。
      final Map<String, Map<String, ConflictFileInfo>> remoteEntriesCache = {};

      // 顶级文件先收集、循环结束后再统一并发上传（仅 WebDAV / OpenList 等
      // 支持并发的客户端走有界并发），这样「复制多个文件到远程」时多个文件的
      // 「本地→服务器→网盘」等待能重叠，不必等上一个传完网盘才传下一个。
      final List<_UploadJob> _pendingFileJobs = [];
      final List<_CutItem> _pendingCutItems = [];

      for (int i = 0; i < _clipboardPaths.length; i++) {
        if (_isOperationCancelled) throw Exception('Cancelled');

        final srcPath = _clipboardPaths[i];
        final name = p.basename(srcPath);
        String destPath = _buildRemotePath(currentPath, name);
        var isDir =
            FileSystemEntity.typeSync(srcPath) ==
            FileSystemEntityType.directory;

        // 受限源：typeSync 不可见，经 shell stat 判定（不存在则跳过）
        if (bypassUseRoot != null && _needsBypass(srcPath)) {
          final st = await RootShizukuService.statItem(
            srcPath,
            useRoot: bypassUseRoot,
          );
          if (st == null) continue;
          isDir = st.isDirectory;
        }

        // 原地加密源：剪贴板里是**虚拟明文路径**，磁盘上是密文实体（清应用
        // 数据 / 未登记目录时尤甚）。与本地「密文 → 明文目标」的既定语义
        // 一致（见 [_cryptAwareTransferFile]）：**原样上传密文**（磁盘密文名 +
        // 密文字节），绝不自动解密 —— 远程端没有密钥，「明文名 + 密文内容」
        // 的假文件谁也打不开，合法密文才能被本应用/ crypt 工具重新识别。
        // 剪切成功后删除磁盘上的物理源（虚拟路径 typeSync 是 notFound，
        // 普通删除分支删不到它）。此前该场景直接报
        // 「Local file not found」。
        final cryptSrc = await _analyzeCryptSource(srcPath);
        if (cryptSrc.mount != null && cryptSrc.isEncrypted) {
          final diskName = p.basename(cryptSrc.physical);
          destPath = _buildRemotePath(currentPath, diskName);
          final destEntriesCrypt = await _remoteEntriesForConflict(
            client,
            currentPath,
            remoteEntriesCache,
          );
          final decisionCrypt = await _resolveTransferConflict(
            context: context,
            fileName: diskName,
            destPath: destPath,
            destExists: destEntriesCrypt.containsKey(diskName),
            sourceFile: File(cryptSrc.physical),
            destInfo: destEntriesCrypt[diskName],
            cachedResolution: cachedResolution,
            onApplyToAll: (r) => cachedResolution = r,
            uniquePathFor: (desired) {
              final unique = uniqueNameAgainst(
                destEntriesCrypt.keys.toSet(),
                desired,
              );
              destEntriesCrypt[unique] =
                  destEntriesCrypt[diskName] ?? const ConflictFileInfo();
              return _buildRemotePath(currentPath, unique);
            },
          );
          if (decisionCrypt == null) throw Exception('Cancelled');
          if (decisionCrypt.shouldProcess) {
            destPath = decisionCrypt.destPath;
            if (cryptSrc.isDirectory) {
              // 密文目录：直接遍历**物理**目录上传 —— 密文名在磁盘上真实
              // 存在，逐层原样上传即得等价密文目录（与本地分支同语义）。
              await _uploadLocalDirectory(
                client,
                cryptSrc.physical,
                destPath,
                onFileProgress: (fileName, fileSize, prog, key) {
                  emitProgress(fileName, fileSize, prog, key: key);
                },
                onJobDone: (n, s) {
                  lastUploadedName = n;
                  lastUploadedSize = s;
                },
              );
            } else {
              int fileSize = 0;
              try {
                fileSize = File(cryptSrc.physical).lengthSync();
              } catch (_) {}
              emitProgress(diskName, fileSize, 0.0);
              try {
                await client.uploadFile(cryptSrc.physical, destPath, (prog) {
                  emitProgress(diskName, fileSize, prog);
                });
              } catch (e) {
                if (client.isCancelled) throw Exception('Cancelled');
                rethrow;
              }
              // 标记该文件进度完成（_tracker 据此累加；不再使用 previousFilesBytes）
              emitProgress(diskName, fileSize, 1.0);
              lastUploadedName = p.basename(destPath);
              lastUploadedSize = fileSize;
            }
            destEntriesCrypt[p.basename(destPath)] = ConflictFileInfo(
              modified: DateTime.now(),
            );
            if (_isCut) {
              try {
                await _deletePhysical(
                  cryptSrc.physical,
                  isDir: cryptSrc.isDirectory,
                );
              } catch (e) {
                debugPrint('Failed to delete crypt source after cut: $e');
              }
            }
          }
          continue;
        }

        // 重名检测：对目标远程目录做一次真实 LIST（按目录缓存），不再只看页面
        // 缓存 activeTab.currentFiles —— 目录未加载 / 列表过期时旧写法判不出重名，
        // 会直接覆盖或又写一份（用户反馈：本地到远程没有弹窗）。
        final destEntries = await _remoteEntriesForConflict(
          client,
          currentPath,
          remoteEntriesCache,
        );
        final decision = await _resolveTransferConflict(
          context: context,
          fileName: name,
          destPath: destPath,
          destExists: destEntries.containsKey(name),
          sourceFile: File(srcPath),
          destInfo: destEntries[name],
          cachedResolution: cachedResolution,
          onApplyToAll: (r) => cachedResolution = r,
          uniquePathFor: (desired) {
            final unique = uniqueNameAgainst(destEntries.keys.toSet(), desired);
            destEntries[unique] = destEntries[name] ?? const ConflictFileInfo();
            return _buildRemotePath(currentPath, unique);
          },
        );
        if (decision == null) throw Exception('Cancelled');
        if (!decision.shouldProcess) continue;
        destPath = decision.destPath;

        if (isDir) {
          await _uploadLocalDirectory(
            client,
            srcPath,
            destPath,
            bypassUseRoot: bypassUseRoot,
            // 计数改在「文件完成」时推进（原先放在 onFileStart）：emitProgress 里
            // 用 `processedFileCount + 1` 表示当前文件序号，若提前自增，目录里的
            // 第一个文件会显示成 2/N。单文件分支本来就是完成后自增，两处必须一致。
            onFileProgress: (fileName, fileSize, prog, key) {
              emitProgress(fileName, fileSize, prog, key: key);
            },
            onJobDone: (n, s) {
              lastUploadedName = n;
              lastUploadedSize = s;
            },
          );
          if (_isCut) {
            _pendingCutItems.add(
              _CutItem(
                srcPath: srcPath,
                isDir: true,
                bypassUseRoot: bypassUseRoot,
              ),
            );
          }
        } else {
          // 受限源：先经 shell cp 暂存到 app 外部缓存（app 可读），
          // 上传暂存文件，完成后清理；大小取 shell stat 结果
          String? stagedPath;
          String uploadSrc = srcPath;
          int fileSize;
          if (bypassUseRoot != null && _needsBypass(srcPath)) {
            final st = await RootShizukuService.statItem(
              srcPath,
              useRoot: bypassUseRoot,
            );
            if (st == null) continue;
            fileSize = st.size;
            stagedPath = await _stageRestrictedFile(srcPath, bypassUseRoot);
            uploadSrc = stagedPath;
          } else {
            try {
              fileSize = File(srcPath).lengthSync();
            } catch (_) {
              fileSize = 0;
            }
          }

          // 预热帧必须带 key=destPath：_runUploadJobs 的进度/完成回调统一用
          // j.remotePath 当 key。若这里缺省（用文件名当 key），tracker 会为每个
          // 顶级文件多造一个「永不更新也永不结算」的幽灵条目，且它排在最前
          // —— 内圈（focus=最早插入的在途条目）会永远指向幽灵、恒为 0%。
          // OpenList 本机代理模式上传等待长，内圈卡 0 才被注意到。
          emitProgress(name, fileSize, 0.0, key: destPath);
          // 不在此处 await 上传：收集为作业，循环结束后统一并发上传
          // （见下方「批量并发上传顶级文件」段）。剪切源删除一并延后处理。
          _pendingFileJobs.add(
            _UploadJob(
              name: name,
              localPath: uploadSrc,
              remotePath: destPath,
              size: fileSize,
              stagedPath: stagedPath,
              srcPath: srcPath,
              isCut: _isCut,
              bypassUseRoot: bypassUseRoot,
            ),
          );
        }

        // 记入目标目录缓存：同一次粘贴里若存在同名（来自不同源目录）的后续条目，
        // 也能正确判为冲突，而不是把前一个刚上传的覆盖掉。
        destEntries[p.basename(destPath)] = ConflictFileInfo(
          modified: DateTime.now(),
        );
      }

      // ---- 批量并发上传顶级文件 ----
      // 循环里只收集 _pendingFileJobs，不逐个 await；这里一次性并发上传
      // （WebDAV / OpenList 走有界并发，文件间「本地→服务器→网盘」的等待重叠，
      // 不再等上一个传完网盘才传下一个，节省大量本地→服务器空闲带宽）。
      if (_pendingFileJobs.isNotEmpty) {
        await _runUploadJobs(
          client,
          _pendingFileJobs,
          onFileProgress: (name, size, prog, key) =>
              emitProgress(name, size, prog, key: key),
          onJobDone: (n, s) {
            lastUploadedName = n;
            lastUploadedSize = s;
          },
        );
      }

      // ---- 剪切模式：延迟删除本地源 ----
      // 必须在所有并发上传成功完成后再删源，否则中途失败 / 取消会丢源文件。
      if (_isCut) {
        // 1) 顶级目录源（含受限目录，走 shell 删除）
        for (final cut in _pendingCutItems) {
          if (_isOperationCancelled) break;
          try {
            if (cut.bypassUseRoot != null && _needsBypass(cut.srcPath)) {
              await RootShizukuService.deleteItem(
                cut.srcPath,
                useRoot: cut.bypassUseRoot!,
              );
            } else {
              await _deletePhysical(cut.srcPath, isDir: cut.isDir);
            }
          } catch (e) {
            debugPrint('Failed to delete local source dir after cut: $e');
          }
        }
        // 2) 顶级文件源（已上传成功的才删）
        for (final job in _pendingFileJobs) {
          if (!job.isCut || job.srcPath == null) continue;
          if (_isOperationCancelled) break;
          try {
            if (job.bypassUseRoot != null && _needsBypass(job.srcPath!)) {
              await RootShizukuService.deleteItem(
                job.srcPath!,
                useRoot: job.bypassUseRoot!,
              );
            } else {
              await _deletePhysical(job.srcPath!, isDir: false);
            }
          } catch (e) {
            debugPrint('Failed to delete local source file after cut: $e');
          }
        }
      }

      // 上传循环结束后，服务端可能还在把临时文件最终化为目标文件。
      // 最终化检测和目录刷新由 scheduleRemoteRefreshAfterUpload 后台轮询负责
      // （上传路径不再自行等待最终化，避免与轮询同时操作 FTP 连接导致竞争和闪退）。
    } catch (e) {
      debugPrint('Error pasting local to remote: $e');
      // 取消（Cancelled）：静默处理，不弹任何提示（2026-12-15 用户确认移除
      // 「正在取消操作…」SnackBar——点取消时进度弹窗立即关闭已是足够反馈，
      // 长时间底部横幅反而遮挡操作栏）。中止上传的后台清理照常进行，完成后
      // 由 onAbortedUploadCleaned 刷新当前远程目录。
      if (_isOperationCancelled ||
          e.toString().contains('Cancelled') ||
          e.toString().contains('aborted')) {
        if (context.mounted) {
          final messenger = ScaffoldMessenger.of(context);
          final shownAt = DateTime.now();
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text(L10n.of(context).cancelling_operation)),
                ],
              ),
              // 有界时长（10 秒）：中止后台清理的回调（onAbortedUploadCleaned）
              // 在远程→远程等链路不触发时，提示也能自行消失，不再悬挂
              // 5 分钟被感知为「一直弹窗」（2026-12-20 用户反馈）。
              duration: const Duration(seconds: 10),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _dismissCancelSnackBar = () {
            _dismissCancelSnackBar = null;
            final elapsed = DateTime.now().difference(shownAt).inMilliseconds;
            final waitMs = elapsed < 1200 ? (1200 - elapsed) : 0;
            Future.delayed(Duration(milliseconds: waitMs), () {
              try {
                messenger.hideCurrentSnackBar();
              } catch (_) {}
            });
          };
          if (_abortedUploadCleanupDone) {
            _dismissCancelSnackBar?.call();
          }
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e1(e)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _activeTransferClient = null;
      progressNotifier.value = null;
      if (clearAfterPaste) _clearActiveClipboard();
      // 注意：**不再**在上传结束后立即刷新目标远程 tab（旧逻辑会立刻 LIST 可见
      // 目录，把 openlist 本机储存的 staging 中间态——临时文件 + 目标文件 0KB 增长——
      // 暴露给用户，见问题2/问题3）。最终化完成后的目录揭示统一交给
      // [scheduleRemoteRefreshAfterUpload]（轮询 finalizeUpload，仅最终化成功后
      // 一次性刷新可见目录），避免用户看到中间态，也消除 FTP 单连接高频 LIST 竞争。
      // 剪切操作：刷新本地源目录。_clearActiveClipboard() 已清空 _isCut/_clipboardPaths，
      // 故使用前面缓存的 localWasCut/localSourcePaths。
      if (localWasCut && localSourcePaths.isNotEmpty) {
        await refreshLocalSourceAfterCut(localSourcePaths);
      }
      activeTab.isLoading = false;
      _isPasting = false;
      // 重置取消标志：即使传输被取消，也需要 scheduleRemoteRefreshAfterUpload
      // 执行至少一次刷新，清理目录中残留的临时文件显示。
      _isOperationCancelled = false;
      notifyListeners();
      // 上传后服务端可能延迟清理临时文件，延迟再刷一次以保证 UI 干净。
      // 注意：必须在 _isPasting = false 之后启动，否则后台轮询会因 _isPasting
      // 仍为 true 而立即退出，导致 UI 不自动刷新。
      scheduleRemoteRefreshAfterUpload(
        currentPath,
        targetTabIndex,
        targetName: lastUploadedName ?? '',
        expectedSize: lastUploadedSize,
      );
    }
  }

  /// 本地剪贴板 → 远程加密目录（cryptremote://）粘贴。
  ///
  /// 与「加密上传」菜单共用 [_encryptUploadEntry]（`encryptPlain: false`），于是：
  /// - 明文条目 → **原样上传，不自动加密**（2026-10-24 用户要求：加密目录里
  ///   密文与普通文件可以共存，复制进来的普通文件应当保持普通）；
  /// - **已加密条目**（从本地原地加密目录、或之前下载下来的密文里复制过来）
  ///   → 内容按原字节直传，**不做二次加密**。
  ///
  /// ⚠️ 绝不能落到 [_pasteLocalToRemote]：那条链路不支持密文直传，且冲突判定
  /// 发生在密文名空间里，与解密视图的真实名空间对不上。
  ///
  /// 重名按 [_resolveTransferConflict] 统一处理（弹窗里「服务端已有条目」来自对
  /// 目标目录的**真实 LIST**，不是页面缓存）。剪贴板为「剪切」时，只有上传成功
  /// 的条目才会删除本地源。
  Future<void> _pasteLocalToRemoteCrypt(
    BuildContext context,
    bool clearAfterPaste,
  ) async {
    final client = activeTab.remoteClient;
    if (client == null) {
      progressNotifier.value = null;
      return;
    }
    final mount = await _activeCryptRemoteMount();
    if (mount == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_remote_crypt_open_failed),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    if (!context.mounted) return;

    final int targetTabIndex = activeTabIndex;
    final virtualDir = activeTab.currentPath;
    final serverParent = mount.virtualToRemoteServerPath(virtualDir);
    final bool localWasCut = _isCut;
    final List<String> sourcePaths = List<String>.from(_clipboardPaths);
    if (sourcePaths.isEmpty) return;

    _activeTransferClient = client;
    client.resetCancel();
    progressNotifier.backgroundMode = false;
    _isOperationCancelled = false;
    _isPasting = true;
    activeTab.isLoading = true;
    _showTransferProgressDialog(context);
    notifyListeners();

    try {
      // 目标目录的真实条目（名字是**解密后**的真实名）——重名判定只信这次 LIST。
      final destEntries = <String, ConflictFileInfo>{};
      try {
        final listed = await RemoteCryptDirectoryLister(
          mount,
          client,
        ).listDirectory(virtualDir, showHidden: true, onlyEncrypted: false);
        for (final e in listed) {
          destEntries[e.name] = ConflictFileInfo(
            size: e.size,
            modified: e.modified,
          );
        }
      } catch (e) {
        debugPrint('[ZenFile] 加密上传：列出目标密文目录失败 $serverParent: $e');
      }

      // 先把本地源解析成「磁盘真实路径」：本地加密目录里的条目是**虚拟路径**
      // （磁盘上存的是密文名 + 密文内容），直接 File(src) 读不到。
      // isEncrypted 决定服务端名空间：密文条目走密文名（与直传语义一致），
      // 明文条目走明文名（原样上传，见 [_encryptUploadEntry] 的 encryptPlain）。
      final resolved =
          <({String src, String physical, bool isDir, bool isEncrypted})>[];
      for (final src in sourcePaths) {
        if (src.startsWith('cryptremote://') || src.startsWith('remote://')) {
          // 兜底：远程条目不该走到这里（复制远程条目会置远程剪贴板，走
          // cryptRemoteCopyOrMove）。真出现就跳过，别拿虚拟路径当本地文件读。
          debugPrint('[ZenFile] 加密上传：跳过非本地条目 $src');
          continue;
        }
        final a = await _analyzeCryptSource(src);
        resolved.add((
          src: src,
          physical: a.physical,
          isDir: a.isDirectory,
          isEncrypted: a.isEncrypted,
        ));
      }
      if (resolved.isEmpty) return;

      // 进度分母用**磁盘真实路径**统计：加密目录条目的虚拟路径磁盘上不存在，
      // 按它统计会把字节数算成 0（进度条直接跳满）。
      final stats = await compute(
        _countLocalFilesAndBytesIsolate,
        resolved.map((r) => r.physical).toList(),
      );
      final int totalFiles = stats[0] > 0 ? stats[0] : resolved.length;
      int totalBytes = stats[1];
      if (totalBytes <= 0) totalBytes = 1;

      int previousFilesBytes = 0;
      int processedFiles = 0;
      ConflictResult? cachedResolution;
      final tmpDir = await _cryptTmpDir();
      try {
        for (var i = 0; i < resolved.length; i++) {
          if (_isOperationCancelled) throw Exception('Cancelled');
          final src = resolved[i].src;
          final localPhysical = resolved[i].physical;
          final isDir = resolved[i].isDir;
          final entryIsCipher = resolved[i].isEncrypted;
          final base = p.basename(src);
          // 单条字节数同样按磁盘真实路径统计，否则加密目录条目的当前文件
          // 大小恒为 0。
          final itemBytes = (await compute(
            _countLocalFilesAndBytesIsolate,
            <String>[localPhysical],
          ))[1];

          // 真实名空间里的重名判定。密文条目的服务端名由真实名重新加密得到；
          // 明文条目原样上传，服务端名就是明文名本身（不加密）。
          final desiredPlain = _plainNameForCryptUpload(
            base,
            mount,
            isDirectory: isDir,
          );
          var finalPlain = desiredPlain;
          String serverPathFor(String plain) => _joinRemotePath(
            serverParent,
            entryIsCipher
                ? (isDir
                      ? mount.crypt.encryptDirName(plain)
                      : mount.crypt.encryptFileName(plain))
                : plain,
          );

          // 弹窗需要 BuildContext：界面已销毁就把这次粘贴按「取消」处理
          // （否则会在已卸载的树上弹对话框）。
          if (!context.mounted) throw Exception('Cancelled');
          final decision = await _resolveTransferConflict(
            context: context,
            fileName: desiredPlain,
            destPath: serverPathFor(desiredPlain),
            destExists: destEntries.containsKey(desiredPlain),
            sourceFile: isDir ? null : File(localPhysical),
            destInfo: destEntries[desiredPlain],
            cachedResolution: cachedResolution,
            onApplyToAll: (r) => cachedResolution = r,
            uniquePathFor: (name) {
              final unique = uniqueNameAgainst(destEntries.keys.toSet(), name);
              finalPlain = unique;
              return serverPathFor(unique);
            },
          );
          if (decision == null) throw Exception('Cancelled');
          if (!decision.shouldProcess) continue;

          final int baseBytes = previousFilesBytes;
          await _encryptUploadEntry(
            localPhysical,
            client,
            mount,
            serverParent,
            tmpDir.path,
            (name, prog) {
              final done = baseBytes + (itemBytes * prog).round();
              progressNotifier.value = FileOperationProgress(
                totalFiles: totalFiles,
                currentFileIndex: processedFiles + 1,
                currentFileName: name,
                percentage: (done / totalBytes).clamp(0.0, 1.0),
                speedMBs: 0.0,
                eta: Duration.zero,
                totalBytes: totalBytes,
                bytesProcessed: done,
                currentFileBytes: (itemBytes * prog).round(),
                currentFileTotal: itemBytes,
              );
            },
            plainNameOverride: finalPlain,
            // 粘贴语义：明文条目原样上传（不自动加密），密文条目仍直传。
            encryptPlain: false,
          );
          previousFilesBytes += itemBytes;
          processedFiles++;

          // 记入目标目录缓存：同一次粘贴里同名（来自不同源目录）的后续条目也应
          // 判为冲突，而不是把前一个刚上传的覆盖掉。
          destEntries[finalPlain] = ConflictFileInfo(modified: DateTime.now());

          if (localWasCut) {
            try {
              final type = FileSystemEntity.typeSync(localPhysical);
              if (type == FileSystemEntityType.directory) {
                await Directory(localPhysical).delete(recursive: true);
              } else {
                await File(localPhysical).delete();
              }
            } catch (e) {
              debugPrint('[ZenFile] 加密上传后删除本地源失败: $e');
            }
          }
        }
      } finally {
        try {
          tmpDir.deleteSync(recursive: true);
        } catch (_) {}
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).quick_transfer_complete),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('[ZenFile] 本地 → 远程加密目录粘贴失败: $e');
      if (context.mounted) {
        final cancelled = e.toString().contains('Cancelled');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancelled
                  ? L10n.of(context).msga45bac47
                  : '${L10n.of(context).vault_encrypt_upload_failed}: $e',
            ),
            backgroundColor: cancelled ? null : Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _activeTransferClient = null;
      progressNotifier.value = null;
      _isPasting = false;
      _isOperationCancelled = false;
      if (clearAfterPaste) _clearActiveClipboard();
      if (localWasCut && sourcePaths.isNotEmpty) {
        await refreshLocalSourceAfterCut(sourcePaths);
      }
      try {
        await loadDirectoryForTab(
          targetTabIndex,
          virtualDir,
          showLoading: false,
          clearCache: true,
        );
      } catch (_) {}
      activeTab.isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _pasteRemoteToRemote(
    BuildContext context,
    bool clearAfterPaste,
  ) async {
    final sourceClient = await _createRemoteClient(_remoteClipboardConnection!);
    final targetClient = activeTab.remoteClient;
    if (sourceClient == null || targetClient == null) {
      progressNotifier.value = null;
      return;
    }
    // 记录上传目标 tab 索引（上传目标是当前活跃远程 tab），供结束后精准刷新。
    final int targetTabIndex = activeTabIndex;

    // _clearActiveClipboard() 会在 finally 中清空 _isCut/_remoteClipboardItems，故先缓存
    // 剪切来源信息，供结束后刷新源目录使用。
    final bool r2rWasCut = _isCut;
    final NetworkConnectionModel? r2rConn = _remoteClipboardConnection;
    final String r2rSourceDir = _remoteClipboardItems.isNotEmpty
        ? p.dirname(_remoteClipboardItems.first.path)
        : '/';

    // 同一远程服务器下的剪切：直接 rename 移动，避免先下载到本地再上传。
    // 复制（非剪切）仍走 download+upload；跨服务器剪切也必须实际传输。
    final bool isSameServer =
        _remoteClipboardConnection != null &&
        activeTab.remoteConnection != null &&
        _isSameRemoteConnection(
          _remoteClipboardConnection!,
          activeTab.remoteConnection!,
        );
    final bool sameServerCut = _isCut && isSameServer;
    final bool sameServerCopy = !_isCut && isSameServer;

    progressNotifier.backgroundMode = false;
    _isOperationCancelled = false;
    _isPasting = true;
    activeTab.isLoading = true;
    notifyListeners();

    final tempDir = Directory(
      '/storage/emulated/0/ZenFile/.temp_${DateTime.now().millisecondsSinceEpoch}',
    );
    if (!tempDir.existsSync()) tempDir.createSync(recursive: true);

    // 记录最后一个上传文件的信息，供 scheduleRemoteRefreshAfterUpload 主动最终化
    String? lastUploadedName;
    int lastUploadedSize = 0;

    try {
      await sourceClient.connect();
      final totalTopLevel = _remoteClipboardItems.length;

      // 精确统计总文件数和总字节数（递归遍历远程目录），替代原先「目录内文件
      // 用平均大小估算」的做法。远程→远程需要下载+上传，总字节数 ×2。
      int totalFileCount = 0;
      int totalBytesAll = 0;
      if (sameServerCut || sameServerCopy) {
        // 同服务器移动是服务端元数据操作，不实际传输字节，进度按文件数即可。
        totalFileCount = totalTopLevel;
        totalBytesAll = 1;
      } else {
        for (final item in _remoteClipboardItems) {
          if (item.isDirectory) {
            final r = await _countRemoteFilesAndBytes(sourceClient, item.path);
            totalFileCount += r.fileCount;
            totalBytesAll += r.totalBytes;
          } else {
            totalFileCount += 1;
            totalBytesAll += item.size;
          }
        }
        if (totalFileCount == 0) totalFileCount = totalTopLevel;
        totalBytesAll *= 2; // 下载 + 上传
        if (totalBytesAll <= 0) totalBytesAll = 1;
      }

      int processedFileCount = 0;
      int bytesDone = 0;
      int previousFilesBytes = 0;
      ConflictResult? cachedResolution;
      // 目标远程目录的「已有条目」缓存（按目录），供重名判定与弹窗信息使用。
      final Map<String, Map<String, ConflictFileInfo>> remoteEntriesCache = {};
      // 滑动窗口实时速率：避免累计平均速率在文件间停顿时持续衰减。
      final speedTracker = _TransferSpeedTracker(
        window: const Duration(seconds: 2),
      );
      // 节流：同 _pasteLocalToRemote，避免高频 onProgress 导致 O(n²) 性能问题。
      int pendingSpeedDelta = 0;
      DateTime? lastSpeedUpdate;
      // UI 赋值节流（同 _pasteLocalToRemote）：progressNotifier 赋值 50ms 一帧，
      // 首帧/完成帧强制放行，防止高频回调打满 UI isolate。
      DateTime? uiEmitAt;

      // 统一构造进度通知，保证 percentage / bytesProcessed / speed / eta 一致。
      // 远程→远程总字节数 = 真实字节数 ×2（下载+上传），previousFilesBytes
      // 在下载完成和上传完成时分别累加 fileSize，使 bytesDone 连续递增。
      void emitProgress(
        String fileName,
        int currentFileSize,
        double currentFileProg,
      ) {
        final newBytesDone =
            previousFilesBytes + (currentFileSize * currentFileProg).round();
        if (newBytesDone > bytesDone) {
          pendingSpeedDelta += newBytesDone - bytesDone;
          bytesDone = newBytesDone;
          final now = DateTime.now();
          if (lastSpeedUpdate == null ||
              now.difference(lastSpeedUpdate!) >=
                  const Duration(milliseconds: 50)) {
            speedTracker.add(pendingSpeedDelta);
            pendingSpeedDelta = 0;
            lastSpeedUpdate = now;
          }
        }
        final pct = (bytesDone / totalBytesAll).clamp(0.0, 1.0);
        final speedMBs = speedTracker.currentMBs();
        final remainingBytes = totalBytesAll - bytesDone;
        final etaSeconds = speedMBs > 0
            ? (remainingBytes / (1024 * 1024)) / speedMBs
            : 0.0;
        final now = DateTime.now();
        final forceFrame = currentFileProg <= 0 || currentFileProg >= 1.0;
        if (!forceFrame &&
            uiEmitAt != null &&
            now.difference(uiEmitAt!) < const Duration(milliseconds: 50)) {
          return;
        }
        uiEmitAt = now;
        progressNotifier.value = FileOperationProgress(
          totalFiles: totalFileCount,
          currentFileIndex: processedFileCount + 1,
          currentFileName: fileName,
          percentage: pct,
          speedMBs: speedMBs,
          eta: Duration(seconds: etaSeconds.round()),
          totalBytes: totalBytesAll,
          bytesProcessed: bytesDone,
          currentFileBytes: (currentFileSize * currentFileProg).round(),
          currentFileTotal: currentFileSize,
        );
      }

      // 同服务器移动用文件数进度（元数据操作无实际字节传输，无速率）。
      void emitMoveProgress(String name, int index, int total, {int fileSize = 0}) {
        final pct = total > 0 ? (index / total).clamp(0.0, 1.0) : 1.0;
        progressNotifier.value = FileOperationProgress(
          totalFiles: total,
          currentFileIndex: index,
          currentFileName: name,
          percentage: pct,
          speedMBs: -1.0,
          eta: Duration.zero,
          totalBytes: total,
          bytesProcessed: index,
          currentFileTotal: fileSize,
        );
      }

      for (int i = 0; i < _remoteClipboardItems.length; i++) {
        if (_isOperationCancelled) throw Exception('Cancelled');

        final remoteItem = _remoteClipboardItems[i];
        final tempPath = p.join(tempDir.path, remoteItem.name);
        String destPath = _buildRemotePath(currentPath, remoteItem.name);

        // 重名检测：与本地复制一致的弹窗（对目标远程目录做真实 LIST，见
        // _remoteEntriesForConflict）。旧实现只看页面缓存，且弹窗两侧都传
        // File('') → 大小显示 `0 B`、时间显示 `1970-01-01`，等于没有可用信息。
        final destEntries = await _remoteEntriesForConflict(
          targetClient,
          currentPath,
          remoteEntriesCache,
        );
        final destExists = destEntries.containsKey(remoteItem.name);
        final decision = await _resolveTransferConflict(
          context: context,
          fileName: remoteItem.name,
          destPath: destPath,
          destExists: destExists,
          sourceInfo: _conflictInfoFromRemote(remoteItem),
          destInfo: destEntries[remoteItem.name],
          cachedResolution: cachedResolution,
          onApplyToAll: (r) => cachedResolution = r,
          uniquePathFor: (desired) {
            final unique = uniqueNameAgainst(destEntries.keys.toSet(), desired);
            destEntries[unique] =
                destEntries[remoteItem.name] ?? const ConflictFileInfo();
            return _buildRemotePath(currentPath, unique);
          },
        );
        if (decision == null) throw Exception('Cancelled');
        if (!decision.shouldProcess) continue;
        destPath = decision.destPath;
        final bool overwriteExisting =
            destExists && decision.resolution == ConflictResult.overwrite;

        // 同服务器剪切：优先服务端 rename 直接移动，避免下载到本地再上传。
        // rename 失败（个别协议/目录不支持）时回退到下方 download+upload 常规流程。
        bool movedInPlace = false;
        if (sameServerCut || sameServerCopy) {
          try {
            // 覆盖已存在目标：WebDAV 的 MOVE 默认不覆盖，需先删除目标；
            // 其它协议 rename 多数自动覆盖，删除目标亦无副作用。
            if (overwriteExisting) {
              try {
                await targetClient.delete(destPath, remoteItem.isDirectory);
              } catch (_) {}
            }
            emitMoveProgress(remoteItem.name, processedFileCount + 1, totalTopLevel, fileSize: remoteItem.size);
            _activeServerOpClient = targetClient;
            _activeServerOpDestPath = destPath;
            _activeServerOpRefreshDir = currentPath;
            _activeServerOpExpectedSize = remoteItem.size > 0 ? remoteItem.size : null;
            try {
              if (sameServerCut) {
                await targetClient.rename(remoteItem.path, destPath);
              } else {
                await targetClient.copy(remoteItem.path, destPath);
              }
            } finally {
              _activeServerOpClient = null;
              _activeServerOpDestPath = null;
              _activeServerOpRefreshDir = null;
              _activeServerOpExpectedSize = null;
            }
            processedFileCount++;
            emitMoveProgress(remoteItem.name, processedFileCount, totalTopLevel, fileSize: remoteItem.size);
            if (totalTopLevel > 1) {
              unawaited(loadDirectory(currentPath, showLoading: false, recordHistory: false, forceRefresh: true));
            }
            movedInPlace = true;
          } catch (e) {
            if (_isOperationCancelled) rethrow;
            debugPrint(
              'Remote in-place move failed, fallback to download+upload: $e',
            );
          }
        }

        if (!movedInPlace) {
          // Step 1: Download from source remote to local temp
          if (remoteItem.isDirectory) {
            await _downloadRemoteDirectory(
              sourceClient,
              remoteItem.path,
              tempPath,
              onFileStart: (fileName) {
                processedFileCount++;
              },
              onFileProgress: (fileName, fileSize, prog) {
                emitProgress(fileName, fileSize, prog);
                if (prog >= 1.0) {
                  previousFilesBytes += fileSize;
                }
              },
            );
            // Step 2: Upload from local temp to target remote
            await _uploadLocalDirectory(
              targetClient,
              tempPath,
              destPath,
              onFileStart: (fileName) {
                processedFileCount++;
              },
              onFileProgress: (fileName, fileSize, prog, key) {
                emitProgress(fileName, fileSize, prog);
                if (prog >= 1.0) {
                  previousFilesBytes += fileSize;
                }
              },
            );
          } else {
            final fileSize = remoteItem.size > 0 ? remoteItem.size : 0;
            // 下载阶段
            await sourceClient.downloadFile(
              remoteItem.path,
              tempPath,
              (prog) {
                emitProgress(remoteItem.name, fileSize, prog);
              },
              expectedSize: remoteItem.size > 0 ? remoteItem.size : null,
            );
            previousFilesBytes += fileSize;
            // 上传阶段
            await targetClient.uploadFile(tempPath, destPath, (prog) {
              emitProgress(remoteItem.name, fileSize, prog);
            });
            previousFilesBytes += fileSize;
            processedFileCount++;
            lastUploadedName = p.basename(destPath);
            lastUploadedSize = fileSize;
          }
        }

        // 记入目标目录缓存：同一次粘贴里若还有同名条目（来自不同源目录），
        // 也能正确判为冲突，而不是覆盖刚传输完的那一份。
        destEntries[p.basename(destPath)] = ConflictFileInfo(
          modified: DateTime.now(),
        );

        // Step 3: Delete source if cut（rename 路径已移动源文件，无需删除）
        if (_isCut && !movedInPlace) {
          try {
            await sourceClient.delete(remoteItem.path, remoteItem.isDirectory);
          } catch (e) {
            debugPrint('Failed to delete remote source item after cut: $e');
          }
        }
      }

      // 服务端最终化检测和目录刷新由 scheduleRemoteRefreshAfterUpload 轮询负责
      // （上传路径不再自行等待最终化，避免与轮询同时操作 FTP 连接导致竞争和闪退）。

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isCut
                  ? L10n.of(context).msg05d3c93c
                  : L10n.of(context).msgb7e3a1c2,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error pasting remote to remote: $e');
      if (context.mounted) {
        if (_isOperationCancelled ||
            e.toString().contains('Cancelled') ||
            e.toString().contains('aborted')) {
          final messenger = ScaffoldMessenger.of(context);
          final shownAt = DateTime.now();
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text(L10n.of(context).cancelling_operation)),
                ],
              ),
              // 有界时长（10 秒）：中止后台清理的回调（onAbortedUploadCleaned）
              // 在远程→远程等链路不触发时，提示也能自行消失，不再悬挂
              // 5 分钟被感知为「一直弹窗」（2026-12-20 用户反馈）。
              duration: const Duration(seconds: 10),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _dismissCancelSnackBar = () {
            _dismissCancelSnackBar = null;
            final elapsed = DateTime.now().difference(shownAt).inMilliseconds;
            final waitMs = elapsed < 1200 ? (1200 - elapsed) : 0;
            Future.delayed(Duration(milliseconds: waitMs), () {
              try {
                messenger.hideCurrentSnackBar();
              } catch (_) {}
            });
          };
          if (_abortedUploadCleanupDone) {
            _dismissCancelSnackBar?.call();
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).e1(e)),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } finally {
      try {
        await sourceClient.disconnect();
      } catch (_) {}
      // Clean up temp directory
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
      progressNotifier.value = null;
      if (clearAfterPaste) _clearActiveClipboard();
      // 精准刷新目标远程 tab，避免污染全局活跃面板。
      await loadDirectoryForTab(
        targetTabIndex,
        currentPath,
        showLoading: false,
        clearCache: true,
      );
      // 剪切操作：刷新远程源目录。_clearActiveClipboard() 已清空 _isCut/_remoteClipboardItems，
      // 故使用前面缓存的 r2rWasCut/r2rConn/r2rSourceDir。
      if (r2rWasCut && r2rConn != null) {
        for (int i = 0; i < _tabs.length; i++) {
          if (_tabs[i].isRemote && _tabs[i].currentPath == r2rSourceDir) {
            try {
              final tabClient = createRemoteClient(_tabs[i].remoteConnection!);
              await tabClient.connect();
              _tabs[i].remoteClient = tabClient;
              await loadDirectoryForTab(
                i,
                r2rSourceDir,
                showLoading: false,
                clearCache: true,
              );
            } catch (e) {
              debugPrint('Failed to refresh remote source tab: $e');
            }
            break;
          }
        }
        // 广播给全屏 RemoteExplorerScreen（非 tab），使其刷新当前目录，
        // 避免“原文件残留 / 返回后页面丢失”。
        _remoteSourceChangedController.add(
          RemoteSourceChanged(r2rConn, r2rSourceDir),
        );
      }
      activeTab.isLoading = false;
      _isPasting = false;
      // 重置取消标志：即使传输被取消，也需要 scheduleRemoteRefreshAfterUpload
      // 执行至少一次刷新，清理目录中残留的临时文件显示。
      _isOperationCancelled = false;
      notifyListeners();
      // 同服务器移动走 rename，不产生服务端临时文件，无需 finalize 轮询刷新。
      if (!sameServerCut) {
        // 上传后服务端可能延迟清理临时文件，延迟再刷一次以保证 UI 干净。
        // 注意：必须在 _isPasting = false 之后启动，否则后台轮询会因 _isPasting
        // 仍为 true 而立即退出，导致 UI 不自动刷新。
        scheduleRemoteRefreshAfterUpload(
          currentPath,
          targetTabIndex,
          targetName: lastUploadedName ?? '',
          expectedSize: lastUploadedSize,
        );
      }
    }
  }

  /// 判断两个远程连接是否指向同一服务器（同协议/主机/端口/用户名）。
  /// rootPath 可能不同（同一服务器的不同挂载根）仍视为同服务器，
  /// 因为 rename 移动只需在同一服务器的任意两个路径间进行。
  bool _isSameRemoteConnection(
    NetworkConnectionModel a,
    NetworkConnectionModel b,
  ) {
    return a.type == b.type &&
        a.host == b.host &&
        a.port == b.port &&
        a.username == b.username;
  }

  Future<RemoteClient?> _createRemoteClient(NetworkConnectionModel conn) async {
    // issue #83：跨服务器复制的源端同样走权威工厂，避免 GET 绕过 SOCKS5。
    try {
      return createRemoteClient(conn);
    } catch (e) {
      debugPrint('Unsupported remote connection for copy: $e');
      return null;
    }
  }

  /// Recursively counts files in a remote directory (requires listDirectory calls).
  Future<int> _countRemoteFiles(RemoteClient client, String remotePath) async {
    try {
      final items = await client.listDirectory(remotePath);
      int count = 0;
      for (final item in items) {
        if (item.isDirectory) {
          count += await _countRemoteFiles(client, item.path);
        } else {
          count += 1;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  /// 递归统计远程目录的真实文件数和总字节数。
  /// 返回 (fileCount, totalBytes)。需要多次 listDirectory 调用，
  /// 但只在传输前执行一次，换取进度条分母的准确性。
  Future<({int fileCount, int totalBytes})> _countRemoteFilesAndBytes(
    RemoteClient client,
    String remotePath,
  ) async {
    try {
      final items = await client.listDirectory(remotePath);
      int count = 0;
      int bytes = 0;
      for (final item in items) {
        if (item.isDirectory) {
          final r = await _countRemoteFilesAndBytes(client, item.path);
          count += r.fileCount;
          bytes += r.totalBytes;
        } else {
          count += 1;
          bytes += item.size;
        }
      }
      return (fileCount: count, totalBytes: bytes);
    } catch (_) {
      return (fileCount: 0, totalBytes: 0);
    }
  }

  /// 多文件粘贴的有界并发度。仅作用于 client.supportsConcurrentUpload 为 true
  /// 的协议（WebDAV / OpenList 本机代理）且未开启「单文件顺序传输」设置：
  /// 把「本地→服务器→网盘」的等待在多个文件间重叠，避免上一个文件传完网盘、
  /// 本地→服务器带宽空闲时才开始下一个。
  /// 取 4 是在「充分重叠」与「不压垮手机 / OpenList 本机代理」之间的折中。
  static const int _kMaxConcurrentUploads = 4;

  /// 递归收集本地目录子树的所有叶子文件（含受限源的暂存文件），写入 [jobs]，
  /// 同时把所有需要创建的远程目录路径写入 [dirs]。收集阶段不发起任何上传，
  /// 调用方随后统一建目录、再统一上传，从而把多文件并发跑满。
  Future<void> _collectLocalUploadJobs(
    RemoteClient client,
    String localDirPath,
    String remoteDirPath,
    List<_UploadJob> jobs,
    List<String> dirs, {
    bool? bypassUseRoot,
  }) async {
    dirs.add(remoteDirPath);
    // 受限目录：listSync 被 FUSE 拦截，经 shell listFiles 遍历，文件暂存后上传
    if (bypassUseRoot != null && _needsBypass(localDirPath)) {
      final children = await RootShizukuService.listFiles(
        localDirPath,
        useRoot: bypassUseRoot,
      );
      for (final child in children) {
        if (_isOperationCancelled) throw Exception('Cancelled');
        final remotePath = _buildRemotePath(remoteDirPath, child.name);
        if (child.isDirectory) {
          await _collectLocalUploadJobs(
            client,
            child.path,
            remotePath,
            jobs,
            dirs,
            bypassUseRoot: bypassUseRoot,
          );
        } else {
          final staged = await _stageRestrictedFile(child.path, bypassUseRoot);
          jobs.add(
            _UploadJob(
              name: child.name,
              localPath: staged,
              remotePath: remotePath,
              size: child.size,
              stagedPath: staged,
            ),
          );
        }
      }
      return;
    }
    final localDir = Directory(localDirPath);
    final items = localDir.listSync();
    for (final item in items) {
      if (_isOperationCancelled) throw Exception('Cancelled');
      final name = p.basename(item.path);
      final remotePath = _buildRemotePath(remoteDirPath, name);
      if (item is Directory) {
        await _collectLocalUploadJobs(
          client,
          item.path,
          remotePath,
          jobs,
          dirs,
          bypassUseRoot: bypassUseRoot,
        );
      } else if (item is File) {
        int fileSize = 0;
        try {
          fileSize = item.lengthSync();
        } catch (_) {}
        jobs.add(
          _UploadJob(
            name: name,
            localPath: item.path,
            remotePath: remotePath,
            size: fileSize,
          ),
        );
      }
    }
  }

  /// 有界并发上传：把 [jobs] 中的文件以最多 [_kMaxConcurrentUploads] 个同时
  /// 上传到 [client]。仅当 client.supportsConcurrentUpload 为 true 且用户未
  /// 开启「单文件顺序传输」时并发；以下任一情况逐个 await（旧行为，保证
  /// SFTP / FTP / SMB 等单连接协议安全）：
  /// * 单连接协议（不支持并发上传）；
  /// * 设置里开启了「稳定（单文件顺序）」传输模式 —— 每个文件传完立即落盘
  ///   到服务器，网络中断时已完成的文件不丢失（峰值速度让位于稳定性）。
  ///
  /// [onFileProgress] 与 _pasteLocalToRemote 里的 emitProgress 对接，由
  /// [_UploadProgressTracker] 聚合多文件并发下的进度。受限源暂存文件在 finally
  /// 里清理，与旧实现一致。
  Future<void> _runUploadJobs(
    RemoteClient client,
    List<_UploadJob> jobs, {
    required void Function(String name, int size, double prog, String key)
    onFileProgress,
    void Function(String name, int size)? onJobDone,
  }) async {
    if (jobs.isEmpty) return;

    Future<void> runOne(_UploadJob j) async {
      // key 用唯一的目标路径：不同子目录的同名文件不会被聚合器当成同一个。
      final key = j.remotePath;
      onFileProgress(j.name, j.size, 0.0, key);
      try {
        await client.uploadFile(j.localPath, j.remotePath, (prog) {
          onFileProgress(j.name, j.size, prog, key);
        });
        // 显式补一帧 1.0：个别协议 uploadFile 的末帧不是精确 1.0，缺这一帧会让
        // 文件永远留在 tracker 的在途表里，外圈卡在 99%。已结算过的文件再
        // touch 是 no-op，重复安全。
        onFileProgress(j.name, j.size, 1.0, key);
        // 每个文件上传成功后通知上层（用于跟踪最后一次上传的文件，
        // 供 OpenList 本机代理的 finalize 轮询检测）。并发下「最后一个
        // 完成」的会覆盖，任意一个已上传文件都能触发刷新，符合预期。
        onJobDone?.call(j.name, j.size);
      } finally {
        if (j.stagedPath != null) {
          try {
            File(j.stagedPath!).delete();
          } catch (_) {}
        }
      }
    }

    // 逐连接并发开关：新字段 concurrentTransfer=true 表示并发；
    // 未配置/旧连接默认 false=顺序（与旧全局开关默认行为一致）。
    final bool concurrentForThisConn =
        activeTab.remoteConnection?.concurrentTransfer ?? false;
    if (!client.supportsConcurrentUpload || !concurrentForThisConn) {
      // 单连接协议，或该连接未开启「多文件并发传输」：严格串行。
      // 顺序模式下每个文件 uploadFile 返回即代表服务器已落盘确认，
      // 中断时已完成文件的进度与数据均保留（Issue #83 用户反馈场景）。
      for (final j in jobs) {
        if (_isOperationCancelled) throw Exception('Cancelled');
        await runOne(j);
        // 顺序传输模式下每传完一个文件立即刷新远程目录（Issue #83 用户反馈）：
        // 上传目标 = 活跃远程 tab，逐个确认落盘后马上可见，弱网体验明显更好。
        // 顺手摘掉 finalize 待定标记：文件已由服务器确认，无需再等轮询揭示。
        if (!_isOperationCancelled && activeTab.isRemote) {
          try {
            _pendingFinalizePaths[_activeTabIndex]?.remove(
              activeTab.currentPath,
            );
            await loadDirectoryForTab(
              _activeTabIndex,
              activeTab.currentPath,
              showLoading: false,
            );
          } catch (_) {}
        }
      }
      return;
    }

    // 无状态 HTTP 协议（WebDAV / OpenList）：多文件并发，重叠等待。
    int cursor = 0;
    Object? firstError;
    // 一处失败后不再领取新任务，但【不取消全局】——让已在途的上传自然完成。
    // 旧实现立即 client.cancel() + _isOperationCancelled=true，会把其它正常在途
    // 的 PUT 一并掐断，用户看到「传一半就取消」；随后 loadDirectory 触发
    // resetCancel() 的 force:true 又强关连接池，弹出「连接已断开」。OpenList
    // 302 模式下某个文件 size 校验偶发失败就会连累整批，故改为失败隔离。
    bool stopTakingNew = false;
    Future<void> worker() async {
      while (true) {
        if (_isOperationCancelled || stopTakingNew) return;
        final i = cursor;
        if (i >= jobs.length) return;
        cursor = i + 1; // 单线程 Dart 下「读+自增」原子，无需加锁
        final j = jobs[i];
        try {
          await runOne(j);
        } catch (e) {
          if (firstError == null) firstError = e;
          // 只停新任务，不 cancel、不设 _isOperationCancelled：在途上传继续完成。
          stopTakingNew = true;
          return;
        }
        if (_isOperationCancelled) return;
      }
    }

    final n = jobs.length < _kMaxConcurrentUploads
        ? jobs.length
        : _kMaxConcurrentUploads;
    final workers = [for (int w = 0; w < n; w++) worker()];
    await Future.wait(workers);
    if (firstError != null) throw firstError!;
  }

  /// 递归上传整个本地目录到远程（用于普通复制/粘贴，非分类同步）。
  ///
  /// v3.7.8 起改为：先扁平收集整个子树的叶子文件，统一建好所有目录，再一次性
  /// 有界并发上传（仅 WebDAV / OpenList 等支持并发的客户端；其余回退串行）。
  /// 这样「本地→服务器→网盘」的等待在多个文件间重叠，大幅缩短多文件总耗时
  /// （OpenList 本机代理模式下尤为明显：单文件 PUT 要等它把数据传到网盘才返回，
  /// 串行会空闲大量本地→服务器带宽）。
  Future<void> _uploadLocalDirectory(
    RemoteClient client,
    String localDirPath,
    String remoteDirPath, {
    void Function(String fileName)? onFileStart,
    void Function(String fileName, int fileSize, double progress, String key)?
    onFileProgress,
    void Function(String name, int size)? onJobDone,
    bool? bypassUseRoot,
  }) async {
    final jobs = <_UploadJob>[];
    final dirs = <String>[];
    await _collectLocalUploadJobs(
      client,
      localDirPath,
      remoteDirPath,
      jobs,
      dirs,
      bypassUseRoot: bypassUseRoot,
    );
    for (final d in dirs) {
      if (_isOperationCancelled) throw Exception('Cancelled');
      await client.createDirectory(d);
    }
    if (jobs.isEmpty) return;
    // onFileStart 每个文件只触发一次（原来每次进度回调都调用，补发的完成帧
    // 会让它多计一次；远程→远程链路用该回调推进 processedFileCount）。
    final startedKeys = <String>{};
    await _runUploadJobs(
      client,
      jobs,
      onFileProgress: (name, size, prog, key) {
        if (startedKeys.add(key)) onFileStart?.call(name);
        onFileProgress?.call(name, size, prog, key);
      },
      onJobDone: onJobDone,
    );
  }

  /// 递归统计受限目录的文件数与总字节数（shell listFiles 替代 Dart 遍历），
  /// 用于上传进度分母修正。
  Future<List<int>> _countRestrictedFilesAndBytes(
    String path,
    bool useRoot,
  ) async {
    int count = 0;
    int bytes = 0;
    final children = await RootShizukuService.listFiles(path, useRoot: useRoot);
    for (final child in children) {
      if (child.isDirectory) {
        final r = await _countRestrictedFilesAndBytes(child.path, useRoot);
        count += r[0];
        bytes += r[1];
      } else {
        count += 1;
        bytes += child.size;
      }
    }
    return [count, bytes];
  }

  /// 递归下载整个远程目录到本地（用于普通复制/粘贴，非分类同步）。
  Future<void> _downloadRemoteDirectory(
    RemoteClient client,
    String remoteDirPath,
    String localDirPath, {
    void Function(String fileName)? onFileStart,
    void Function(String fileName, int fileSize, double progress)?
    onFileProgress,
  }) async {
    final List<RemoteFileItem> remoteItems = await client.listDirectory(
      remoteDirPath,
    );
    // 自指检测：个别 SMB 服务器对「文件路径」执行 list 会返回该文件自身
    // （父路径不可能是子路径，故条目路径与所查路径相等即自指）。此时
    // remoteDirPath 实际是文件而非目录——若按目录处理会先建出同名文件夹
    // 再把文件拷进去，形成「X/X」嵌套（远程复制偶发自动创建同名文件夹、
    // 文件藏在里面的历史 Bug）。检测到自指条目时按文件直接落盘。
    RemoteFileItem? selfItem;
    for (final it in remoteItems) {
      if (!it.isDirectory && _sameRemotePath(it.path, remoteDirPath)) {
        selfItem = it;
        break;
      }
    }
    if (selfItem != null) {
      // 提到闭包外：闭包捕获的变量不参与类型提升，闭包内 selfItem 仍是可空类型。
      final self = selfItem;
      onFileStart?.call(self.name);
      onFileProgress?.call(self.name, self.size, 0.0);
      await client.downloadFile(self.path, localDirPath, (prog) {
        onFileProgress?.call(self.name, self.size, prog);
      }, expectedSize: self.size > 0 ? self.size : null);
      return;
    }
    final localDir = Directory(localDirPath);
    if (!localDir.existsSync()) {
      localDir.createSync(recursive: true);
    }
    for (final item in remoteItems) {
      if (_isOperationCancelled) throw Exception('Cancelled');
      final destPath = p.join(localDirPath, item.name);
      if (item.isDirectory) {
        // 防嵌套闸门：本地已存在同名文件时，不能把目录建/拷到文件路径上。
        if (File(destPath).existsSync()) {
          debugPrint('跳过远程目录下载：目标已存在同名文件 $destPath');
          continue;
        }
        await _downloadRemoteDirectory(
          client,
          item.path,
          destPath,
          onFileStart: onFileStart,
          onFileProgress: onFileProgress,
        );
      } else {
        // 防嵌套闸门：本地已存在同名文件夹时，不能把文件下载进去
        // （「X/X」嵌套）。直接跳过该文件。
        if (Directory(destPath).existsSync()) {
          debugPrint('跳过远程文件下载：目标已存在同名文件夹 $destPath');
          continue;
        }
        onFileStart?.call(item.name);
        onFileProgress?.call(item.name, item.size, 0.0);
        await client.downloadFile(item.path, destPath, (prog) {
          onFileProgress?.call(item.name, item.size, prog);
        }, expectedSize: item.size > 0 ? item.size : null);
      }
    }
  }

  /// 远程路径比较（忽略首尾空白与末尾斜杠）。父路径不可能是子路径，
  /// 故「条目路径 == 所查目录路径」即 list 返回了自身（该路径实为文件）。
  static bool _sameRemotePath(String a, String b) {
    String norm(String s) {
      var out = s.trim();
      while (out.length > 1 && out.endsWith('/')) {
        out = out.substring(0, out.length - 1);
      }
      return out;
    }

    return norm(a) == norm(b);
  }

  // ===================== 分类同步（文件级 · 本地 ↔ 远程） =====================

  /// 计算一组本地文件路径的最长公共目录前缀（镜像式同步的相对基准）。
  /// 路径以 '/' 分隔（Android 本地路径）。
  static String longestCommonDir(List<String> paths) {
    if (paths.isEmpty) return '';
    if (paths.length == 1) return _localDirname(paths.first);
    final split = paths.map((s) => s.split('/')).toList();
    final first = split.first;
    int common = 0;
    for (int i = 0; i < first.length; i++) {
      final seg = first[i];
      bool ok = true;
      for (int j = 1; j < split.length; j++) {
        if (split[j].length <= i || split[j][i] != seg) {
          ok = false;
          break;
        }
      }
      if (!ok) break;
      common++;
    }
    return first.sublist(0, common).join('/');
  }

  static String _localDirname(String path) {
    final idx = path.lastIndexOf('/');
    if (idx <= 0) return idx == 0 ? '/' : '';
    return path.substring(0, idx);
  }

  static String _localBasename(String path) {
    final idx = path.lastIndexOf('/');
    return idx >= 0 ? path.substring(idx + 1) : path;
  }

  /// 本地文件相对 [base] 的相对路径（以 '/' 分隔）。
  static String _localRelative(String file, String base) {
    if (base.isEmpty) return file;
    final f = file.split('/');
    final b = base.split('/');
    int i = 0;
    while (i < f.length && i < b.length && f[i] == b[i]) {
      i++;
    }
    return f.sublist(i).join('/');
  }

  /// 远程路径的父目录（按 '/' 分隔，规避平台 context 差异）。
  static String _remoteDirname(String remotePath) {
    final idx = remotePath.lastIndexOf('/');
    if (idx <= 0) return '/';
    return remotePath.substring(0, idx);
  }

  static String _remoteBasename(String remotePath) {
    final idx = remotePath.lastIndexOf('/');
    return idx >= 0 ? remotePath.substring(idx + 1) : remotePath;
  }

  /// 拼接远程目录基准与相对路径（rel 以 '/' 分隔）。
  static String _joinRemote(String base, String rel) {
    final b = base.endsWith('/') ? base.substring(0, base.length - 1) : base;
    final r = rel.startsWith('/') ? rel.substring(1) : rel;
    if (r.isEmpty) return b.isEmpty ? '/' : b;
    return '$b/$r';
  }

  int _localFileSize(String path) {
    try {
      return File(path).lengthSync();
    } catch (_) {
      return -1;
    }
  }

  bool _isAlreadyExistsError(Object e) {
    final s = e.toString().toLowerCase();
    return s.contains('405') ||
        s.contains('301') ||
        s.contains('already exist') ||
        s.contains('exists') ||
        s.contains('550') ||
        // SMB/smbj 目标已存在：STATUS_OBJECT_NAME_COLLISION (0xc0000035)。
        // 备份到共享根（如 /sda2）时 _ensureRemoteDir 逐段 mkdir 会在第一段
        // 就撞上已存在的共享目录，旧判断漏掉这个状态码导致「备份失败」。
        s.contains('status_object_name_collision') ||
        s.contains('0xc0000035') ||
        s.contains('name collision');
  }

  /// 幂等地创建远程目录（逐段创建，已存在的段忽略）。
  Future<void> _ensureRemoteDir(
    RemoteClient client,
    String serverDirPath,
  ) async {
    var clean = serverDirPath;
    if (!clean.startsWith('/')) clean = '/$clean';
    final parts = clean.split('/').where((s) => s.isNotEmpty).toList();
    String cur = '';
    for (final part in parts) {
      cur = cur.isEmpty ? '/$part' : '$cur/$part';
      try {
        await client.createDirectory(cur);
      } catch (e) {
        if (_isAlreadyExistsError(e)) continue;
        rethrow;
      }
    }
  }

  /// 列出远程目录（带缓存，避免重复请求）。
  Future<List<RemoteFileItem>> _listRemoteDirCached(
    RemoteClient client,
    String dir,
    Map<String, List<RemoteFileItem>> cache,
  ) async {
    if (cache.containsKey(dir)) return cache[dir]!;
    try {
      final items = await client.listDirectory(dir);
      cache[dir] = items;
      return items;
    } catch (_) {
      cache[dir] = const <RemoteFileItem>[];
      return const <RemoteFileItem>[];
    }
  }

  /// 查询远程文件大小；不存在返回 null。
  Future<int?> _remoteFileSize(
    RemoteClient client,
    String remoteFilePath,
    Map<String, List<RemoteFileItem>> cache,
  ) async {
    final parent = _remoteDirname(remoteFilePath);
    final name = _remoteBasename(remoteFilePath);
    final items = await _listRemoteDirCached(client, parent, cache);
    for (final it in items) {
      if (!it.isDirectory && it.name == name) return it.size;
    }
    return null;
  }

  /// 同步一个或多个「文件级」单元：仅同步 [CategorySyncPair.localFiles] 中列出的
  /// 实际分类文件（而非整文件夹），并保留其在公共本地基准下的相对结构。
  /// - 幂等：远程/本地已存在且大小一致则跳过传输（修复「二次同步失败」）。
  /// - 剪枝：若某文件曾已同步（有记录）但远程/本地副本已被删除，则撤销其云徽记录。
  Future<CategorySyncResult> syncCategoryPairs({
    required List<CategorySyncPair> pairs,
    SyncDirection direction = SyncDirection.localToRemote,
    required String categoryLabel,
    void Function(String status)? onStatus,
    void Function(String name, int size, double progress)? onProgress,
  }) async {
    await CategorySyncService.init();
    final syncedLocalPaths = <String>[];
    int transferredUnits = 0;
    _isOperationCancelled = false;

    final allRecords = CategorySyncService.getAllRecords();
    final keptRecords = <CategorySyncRecord>[];
    for (final r in allRecords) {
      if (r.category == categoryLabel) keptRecords.add(r);
    }
    final recordByLocal = <String, CategorySyncRecord>{};
    for (final r in keptRecords) {
      recordByLocal[r.localPath] = r;
    }

    void dropRecord(String localPath) {
      keptRecords.removeWhere((r) => r.localPath == localPath);
      recordByLocal.remove(localPath);
    }

    void upsertRecord(CategorySyncRecord rec) {
      keptRecords.removeWhere(
        (r) => r.localPath == rec.localPath && r.toRemote == rec.toRemote,
      );
      keptRecords.add(rec);
      recordByLocal[rec.localPath] = rec;
    }

    Future<void> persist() async {
      final remaining = <CategorySyncRecord>[];
      for (final r in allRecords) {
        if (r.category != categoryLabel) remaining.add(r);
      }
      remaining.addAll(keptRecords);
      await CategorySyncService.saveAllRecords(remaining);
    }

    for (final pair in pairs) {
      final parsed = _parseRemotePath(pair.remoteTargetPath);
      if (parsed == null) {
        onStatus?.call('跳过无效远程路径: ${pair.remoteTargetPath}');
        continue;
      }
      final conn = _connectionById(parsed.connectionId);
      if (conn == null) {
        onStatus?.call('未找到远程连接: ${parsed.connectionId}');
        continue;
      }
      final localFiles = pair.localFiles
          .where((f) => !f.startsWith('remote://'))
          .toList();
      final localDir = pair.localDir;
      if (localDir.isEmpty && localFiles.isEmpty) {
        continue;
      }
      final dirCache = <String, List<RemoteFileItem>>{};
      RemoteClient client = FileManagerProvider.createRemoteClient(conn);
      // 备份过程可能连续上传多个大文件，轻 SMB 服务端（路由器 USB 共享等）
      // 中途偶发对单条请求停止响应（smbj Timeout expired）。把「单文件上传」
      // 抽成可重试单元：遇到连接/超时类错误时重建整个 client 再试一次，
      // 避免一个文件超时就中断整批、后续文件全部没备份（issue 备份一半报错）。
      Future<void> uploadOne(String localFile) async {
        final name = _localBasename(localFile);
        final rel = _localRelative(localFile, localDir);
        final remoteFilePath = _joinRemote(parsed.remotePath, rel);
        final localSize = _localFileSize(localFile);
        Future<void> attempt() async {
          final remoteSize = await _remoteFileSize(
            client,
            remoteFilePath,
            dirCache,
          );
          final rec = recordByLocal[localFile];
          // 远程副本已被删除 -> 撤销旧记录，重新上传（不再跳过）。
          // 原逻辑「远程副本被删就丢弃记录且不重传」导致远程目录删文件后
          // 部分类别提示失败、部分提示成功但实际未备份。
          if (rec != null && remoteSize == null) {
            onStatus?.call('远程副本已删除，重新备份: $name');
            dropRecord(localFile);
            // fall-through to upload
          }
          if (remoteSize != null &&
              localSize >= 0 &&
              remoteSize == localSize) {
            // 已存在且一致 -> 保持云徽，跳过传输。
            upsertRecord(
              CategorySyncRecord(
                category: categoryLabel,
                localPath: localFile,
                remotePath: '${pair.remoteTargetPath}/$rel',
                size: localSize,
                toRemote: true,
              ),
            );
            syncedLocalPaths.add(localFile);
            return;
          }
          await _ensureRemoteDir(client, _remoteDirname(remoteFilePath));
          onStatus?.call('上传 $name');
          onProgress?.call(name, localSize, 0.0);
          await client.uploadFile(localFile, remoteFilePath, (prog) {
            onProgress?.call(name, localSize, prog);
          });
          upsertRecord(
            CategorySyncRecord(
              category: categoryLabel,
              localPath: localFile,
              remotePath: '${pair.remoteTargetPath}/$rel',
              size: localSize,
              toRemote: true,
            ),
          );
          syncedLocalPaths.add(localFile);
        }

        try {
          await attempt();
        } catch (e) {
          if (_isOperationCancelled || !isRemoteConnectionLostError(e)) {
            rethrow;
          }
          onStatus?.call('连接超时，重连后重试: $name');
          try {
            await client.disconnect();
          } catch (_) {}
          client = FileManagerProvider.createRemoteClient(conn);
          await client.connect();
          await attempt();
        }
      }

      try {
        await client.connect();

        if (direction == SyncDirection.localToRemote ||
            direction == SyncDirection.bidirectional) {
          onStatus?.call('同步本地 → 远程');
          for (final localFile in localFiles) {
            if (_isOperationCancelled) throw Exception('Cancelled');
            await uploadOne(localFile);
          }
        }

        if (direction == SyncDirection.remoteToLocal ||
            direction == SyncDirection.bidirectional) {
          onStatus?.call('同步远程 → 本地');
          // 仅下载该类别识别的文件格式（与扫描过滤一致），不同步目录里其它格式文件。
          final categoryFilter = FileUtils.categoryFileFilter(categoryLabel);
          Future<void> downloadDir(
            String remoteDir,
            String localDest,
            String relAcc,
          ) async {
            if (_isOperationCancelled) throw Exception('Cancelled');
            final localDirObj = Directory(localDest);
            if (!localDirObj.existsSync()) {
              try {
                localDirObj.createSync(recursive: true);
              } catch (_) {}
            }
            final List<RemoteFileItem> items = await _listRemoteDirCached(
              client,
              remoteDir,
              dirCache,
            );
            for (final item in items) {
              if (_isOperationCancelled) throw Exception('Cancelled');
              final destPath = p.join(localDest, item.name);
              final rel = relAcc.isEmpty ? item.name : '$relAcc/${item.name}';
              if (item.isDirectory) {
                await downloadDir(item.path, destPath, rel);
                continue;
              }
              // 跳过非本类别格式的文件（如图片类别不同步视频/文档等）。
              if (!categoryFilter(item.name)) continue;
              final rec = recordByLocal[destPath];
              final localExists = File(destPath).existsSync();
              if (rec != null && !localExists) {
                onStatus?.call('本地已删除，取消云徽: ${item.name}');
                dropRecord(destPath);
                continue;
              }
              final localSize = _localFileSize(destPath);
              if (localExists && localSize >= 0 && item.size == localSize) {
                upsertRecord(
                  CategorySyncRecord(
                    category: categoryLabel,
                    localPath: destPath,
                    remotePath: '${pair.remoteTargetPath}/$rel',
                    size: item.size,
                    toRemote: false,
                  ),
                );
                syncedLocalPaths.add(destPath);
                continue;
              }
              onStatus?.call('下载 ${item.name}');
              onProgress?.call(item.name, item.size, 0.0);
              await client.downloadFile(
                item.path,
                destPath,
                (prog) {
                  onProgress?.call(item.name, item.size, prog);
                },
                expectedSize: item.size > 0 ? item.size : null,
              );
              upsertRecord(
                CategorySyncRecord(
                  category: categoryLabel,
                  localPath: destPath,
                  remotePath: '${pair.remoteTargetPath}/$rel',
                  size: item.size,
                  toRemote: false,
                ),
              );
              syncedLocalPaths.add(destPath);
            }
          }

          await downloadDir(parsed.remotePath, localDir, '');
        }
        transferredUnits++;
      } catch (e) {
        onStatus?.call('同步失败: $e');
        await persist();
        rethrow;
      } finally {
        try {
          await client.disconnect();
        } catch (_) {}
      }
      await persist();
    }
    return CategorySyncResult(
      syncedLocalPaths: syncedLocalPaths,
      transferredUnits: transferredUnits,
      syncedCount: syncedLocalPaths.length,
    );
  }

  _ParsedRemotePath? _parseRemotePath(String path) {
    if (!path.startsWith('remote://')) return null;
    final uriPart = path.substring('remote://'.length);
    final sep = uriPart.indexOf('|');
    if (sep < 0) return null;
    return _ParsedRemotePath(
      connectionId: uriPart.substring(0, sep),
      remotePath: uriPart.substring(sep + 1),
    );
  }

  NetworkConnectionModel? _connectionById(String id) {
    final conns = NetworkConnectionsService.getConnections();
    for (final c in conns) {
      if (c.id == id) return c;
    }
    return null;
  }

  String _getUniquePath(String destPath, bool isDir) {
    // 文件和文件夹共用同一个目录项命名空间：避让时必须检查**任意类型**的
    // 同名条目。旧实现 isDir=true 只看 Directory(...).existsSync()，
    // 目标上是同名「文件」时会原样返回 destPath ⇒ 点「保留两者」仍然撞名。
    bool occupied(String candidate) {
      try {
        return FileSystemEntity.typeSync(candidate) !=
            FileSystemEntityType.notFound;
      } catch (_) {
        return false;
      }
    }

    if (!occupied(destPath)) return destPath;
    int counter = 1;
    final parent = p.dirname(destPath);
    // 文件保留扩展名位置（`a.apk` → `a (1).apk`）；文件夹整体加后缀
    // （`a.apk/` → `a.apk (1)/`），与原行为一致。
    final ext = isDir ? '' : p.extension(destPath);
    final base = isDir ? p.basename(destPath) : p.basenameWithoutExtension(destPath);
    while (true) {
      final candidate = p.join(parent, '$base ($counter)$ext');
      if (!occupied(candidate)) return candidate;
      counter++;
    }
  }

  String _getCopyUniquePath(String destPath, bool isDir) {
    String parent = p.dirname(destPath);
    if (isDir) {
      String base = p.basename(destPath);
      String copyBase = '$base (copy)';
      if (!Directory(p.join(parent, copyBase)).existsSync()) {
        return p.join(parent, copyBase);
      }
      int counter = 1;
      while (true) {
        final candidate = p.join(parent, '$copyBase ($counter)');
        if (!Directory(candidate).existsSync()) {
          return candidate;
        }
        counter++;
      }
    } else {
      String ext = p.extension(destPath);
      String base = p.basenameWithoutExtension(destPath);
      String copyBase = '$base (copy)';
      if (!File(p.join(parent, '$copyBase$ext')).existsSync()) {
        return p.join(parent, '$copyBase$ext');
      }
      int counter = 1;
      while (true) {
        final candidate = p.join(parent, '$copyBase ($counter)$ext');
        if (!File(candidate).existsSync()) {
          return candidate;
        }
        counter++;
      }
    }
  }

  void _updateSubsequentDestPaths(
    List<Map<String, dynamic>> items,
    int startIndex,
    String oldParentPath,
    String newParentPath,
  ) {
    for (int j = startIndex; j < items.length; j++) {
      final subDest = items[j]['destPath'] as String;
      if (p.isWithin(oldParentPath, subDest) || subDest == oldParentPath) {
        final relativePart = p.relative(subDest, from: oldParentPath);
        items[j]['destPath'] = p.join(newParentPath, relativePart);
      }
    }
  }

  // ===== Android 受限路径（Android/data|obb）复制/上传绕过支持 =====
  //
  // Android 11+ FUSE 层使 app 进程对其它应用的 /storage/emulated/0/Android/
  // {data,obb} 文件完全不可见（typeSync/existsSync/lengthSync/openRead 均失败，
  // 与是否授予系统 root 权限无关——那是 shell 用户的权限）。浏览层已通过
  // Root/Shizuku 在 /data/media/0 底层路径正常列出这些文件，但复制/上传链路
  // 此前仍走 Dart IO，导致"传输失败：Local file not found"。以下辅助方法
  // 让复制/上传对受限路径统一改走 shell 命令。

  /// 是否位于 FUSE 受限区（其它应用的 Android/data、Android/obb 文件）。
  /// 自身包名目录 app 本身可读写，无需绕过。
  bool _isRestrictedAndroidPath(String path) {
    // 与 isRestrictedPath 同理：先剥离绕过变体标记再判定，避免变体路径
    // （界面上不可见）漏判成普通路径、被交给 Dart IO 触发 EACCES。
    path = stripRestrictedVariantMarkers(path);
    if (!path.startsWith('/storage/emulated/0/Android/')) return false;
    final sub = path
        .substring('/storage/emulated/0/Android/'.length)
        .replaceAll(RegExp(r'/+$'), '');
    // 匹配 data 或 data/... 以及 obb 或 obb/...
    if (sub != 'data' &&
        !sub.startsWith('data/') &&
        sub != 'obb' &&
        !sub.startsWith('obb/'))
      return false;
    // 自身外部目录（如 Android/data/com.sequl.zenfile2/cache）可正常访问
    return !sub.startsWith('data/com.sequl.zenfile2') &&
        !sub.startsWith('obb/com.sequl.zenfile2');
  }

  /// 是否为 Android/{data,obb} 根目录本身（非深层子路径）。
  /// 根层几乎不可能为空（至少包含各应用包名目录），用于区分「ROM 拦截」
  /// 与「目录真的为空」。
  bool _isAndroidDataObbRoot(String path) {
    final normalized = path
        .replaceAll(RegExp(r'/+'), '/')
        .replaceAll(RegExp(r'/+$'), '');
    return normalized == '/storage/emulated/0/Android/data' ||
        normalized == '/storage/emulated/0/Android/obb';
  }

  /// 生成 '/./' 变体路径：'/storage/emulated/0/Android/data' →
  /// '/storage/emulated/0/Android/./data'。vivo 等定制 ROM 对
  /// /Android/{data,obb} 的 FUSE/SELinux 拦截基于路径串匹配，插入 '/./'
  /// 组件可绕过该检查（用户经收藏夹自定义路径验证该机制可行）。
  /// 非 Android 区路径返回 null。
  String? _androidDotVariantPath(String path) {
    const base = '/storage/emulated/0/Android/';
    final normalized = path.replaceAll(RegExp(r'/+'), '/');
    if (!normalized.startsWith(base)) return null;
    return '/storage/emulated/0/Android/./${normalized.substring(base.length)}';
  }

  /// 尝试通过 SAF（系统文件选择器授权）访问受限路径。
  /// 已有授权时直接列出；无授权时返回 null（由调用方决定是否弹出授权）。
  Future<List<FileItemModel>?> _trySafAccess(String path) async {
    // 判断是 data 还是 obb
    final isObb = path.contains('/Android/obb');
    final hasAccess = isObb
        ? (await SafAndroidDataService.getAndroidObbTreeUri()) != null
        : (await SafAndroidDataService.getAndroidDataTreeUri()) != null;
    if (!hasAccess) {
      debugPrint('[ZenFile] SAF: no stored permission for $path');
      return null;
    }

    // 计算相对于 Android/data 或 Android/obb 的子路径
    final marker = isObb
        ? '/storage/emulated/0/Android/obb'
        : '/storage/emulated/0/Android/data';
    String subPath = '';
    if (path.length > marker.length) {
      subPath = path.substring(marker.length).replaceAll(RegExp(r'^/+'), '');
    }

    debugPrint('[ZenFile] SAF: listing subPath="$subPath" for $path');
    final items = await SafAndroidDataService.listAndroidDataSubDirViaSAF(
      subPath,
      showHiddenFiles: _showHiddenFiles,
      isObb: isObb,
    );
    return items;
  }

  /// 受限路径且 Dart IO 不可见（需要走 shell 绕过）。
  ///
  /// ⚠️ 部分 ROM（FUSE 以 EACCES 而非 ENOENT 拒绝）上 `typeSync` 不是返回
  /// `notFound`，而是**直接抛** `PathAccessException: Exists failed (errno 13)`。
  /// 这里必须捕获：否则复制/粘贴/上传的旁路判定自身就会崩，且异常会被上层
  /// 当成普通失败吞掉（表现为「受限目录里复制文件没反应」）。stat 被拒本身
  /// 就等价于「app 进程读不到内容」⇒ 判定为需要旁路。
  bool _needsBypass(String path) {
    if (!_isRestrictedAndroidPath(path)) return false;
    try {
      return FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound;
    } catch (_) {
      return true;
    }
  }

  /// 轻量探测目录第一层是否有任何条目（用于子树枚举结果的合理性校验）。
  /// 第一层 listSync 本身失败时保守返回 true（视为有内容 ⇒ 枚举不完整）。
  bool _dirHasChildrenSync(String path) {
    try {
      return Directory(path).listSync(followLinks: false).isNotEmpty;
    } catch (_) {
      return true;
    }
  }

  /// Android/{data,obb} 受限源在「FUSE 元数据可见、内容读取被拦」的 ROM 上，
  /// Dart IO 复制会产生 0 字节目标文件且不报错（lengthSync 返回元数据大小、
  /// 实际读流为空）。此校验比对目标实际字节数与收集时的源元数据大小，
  /// 不一致时删除目标并回退 shell copyItem（底层优先双跳 + SAF 兜底）重试；
  /// copyItem 内部已对纯 Shizuku 场景回退 SAF 读取真实内容，仍失败才抛异常。
  /// 仅对受限源路径生效。注意：即便 expectedSize<=0（ROM 完全拦截导致 stat
  /// 也拿不到真实大小），只要目标为 0 字节仍要重取，否则会静默 0 字节。
  Future<void> _verifyAndRetryRestrictedCopy(
    String srcPath,
    String destPath,
    int expectedSize,
    bool? bypassUseRoot,
  ) async {
    if (bypassUseRoot == null) return;
    if (!_isRestrictedAndroidPath(srcPath)) return;
    try {
      final actual = await File(destPath).length();
      // 大小一致：成功
      if (expectedSize > 0 && actual == expectedSize) return;
      // 目标已有真实内容（覆盖 stat 不准/返回 0 的极少数情形）
      if (actual > 0) return;
    } catch (_) {
      return; // 目标读不到等异常：交由上层既有流程统一处理
    }
    // 目标 0 字节或大小不符：删除后用 shell（底层优先）+ SAF 兜底重取真实内容
    try {
      await File(destPath).delete();
    } catch (_) {}
    await RootShizukuService.copyItem(
      srcPath,
      destPath,
      useRoot: bypassUseRoot,
    );
  }

  /// 解析受限操作可用的执行模式：root 优先（对 FUSE 与底层路径均有完全
  /// 权限）。不依据当前 tab 的 useRootMode——用户从受限目录复制后导航到
  /// 普通目录粘贴时，tab 模式已被重置为 false，会误选 Shizuku（底层路径
  /// 无其它应用文件读权限）。返回 null 表示均不可用。
  Future<bool?> _resolveBypassMode() async {
    final status = await RootShizukuService.checkStatus();
    final rootOk = status.isRootAvailable;
    final shizukuOk =
        status.isShizukuAvailable && status.shizukuPermissionGranted;
    if (rootOk) return true;
    if (shizukuOk) return false;
    return null;
  }

  /// 将受限源文件经 shell `cp` 暂存到共享存储隐藏目录 `.nfile_temp`
  /// （app 经 FUSE 可读写，root/shell 经 FUSE 路径可写），返回 app 可直接
  /// 读取的暂存路径；供远程上传等只能读 Dart File 的链路使用。调用方
  /// 负责删除。
  ///
  /// 不再暂存到 getExternalStorageDirectories()（app 外部 files 目录）：
  /// 该路径经底层 /data/media/0 写入后文件属主为 root/shell，app 经 FUSE
  /// 读取自身外部目录下的他人属主文件会被拒绝，导致上传报
  /// "Local file not found"。`.nfile_temp` 方案与「直接打开受限文件」
  /// 的暂存实现（已验证可用）完全一致。
  Future<String> _stageRestrictedFile(String srcPath, bool useRoot) async {
    const stageDirPath = '/storage/emulated/0/.nfile_temp';
    final dir = Directory(stageDirPath);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final stageName =
        'zenfile_stage_${DateTime.now().millisecondsSinceEpoch}_${p.basename(srcPath)}';
    final stagedPath = p.join(stageDirPath, stageName);
    await RootShizukuService.copyItem(srcPath, stagedPath, useRoot: useRoot);
    return stagedPath;
  }

  /// 递归收集受限目录的全部子项（shell listFiles 替代 Dart listSync），
  /// 追加到 itemsToProcess 并累加 totalBytes。
  Future<void> _collectRestrictedDir(
    String srcPath,
    String topDestPath,
    List<Map<String, dynamic>> items,
    bool useRoot,
    int Function() getTotal,
    void Function(int) addTotal,
  ) async {
    final children = await RootShizukuService.listFiles(
      srcPath,
      useRoot: useRoot,
    );
    for (final child in children) {
      final destPath = p.join(topDestPath, child.name);
      if (child.isDirectory) {
        items.add({
          'source': Directory(child.path),
          'destPath': destPath,
          'size': 0,
          'isDir': true,
          'restricted': true,
        });
        await _collectRestrictedDir(
          child.path,
          destPath,
          items,
          useRoot,
          getTotal,
          addTotal,
        );
      } else {
        addTotal(getTotal() + child.size);
        items.add({
          'source': File(child.path),
          'destPath': destPath,
          'size': child.size,
          'isDir': false,
          'restricted': true,
        });
      }
    }
  }

  Future<void> _copyFileWithProgress(
    File source,
    File destination, {
    required Function(int chunkSize) onChunkCopied,
  }) async {
    final reader = source.openRead();
    final writer = destination.openWrite();

    // 进度通知节流：openRead 每 64KB 一个 chunk，高速复制时每秒可达数千次
    // 回调 → 数千次 ValueNotifier 通知 + 进度对象分配，UI 线程被重建淹没。
    // 字节累计不丢：两次通知之间的 chunk 字节合并成一次回调（调用方只做 +=）。
    var pendingBytes = 0;
    final notifyWatch = Stopwatch()..start();
    // 写盘背压：IOSink.add 只入队不等待，源快目标慢（内部存储 → SD/U 盘）时
    // 未落盘数据会在内存里无限堆积（ANR 取证 RssHwm≈1.2GB 的成因之一）。
    // 每积压 4MB await flush 一次，把在途缓冲限制在常数级。
    var unflushedBytes = 0;
    const flushThreshold = 4 * 1024 * 1024;

    try {
      await for (final chunk in reader) {
        if (_isOperationCancelled) {
          await writer.close();
          if (await destination.exists()) {
            await destination.delete();
          }
          throw Exception('Cancelled');
        }
        writer.add(chunk);
        pendingBytes += chunk.length;
        unflushedBytes += chunk.length;
        if (unflushedBytes >= flushThreshold) {
          await writer.flush();
          unflushedBytes = 0;
        }
        if (notifyWatch.elapsedMilliseconds >= 100) {
          onChunkCopied(pendingBytes);
          pendingBytes = 0;
          notifyWatch.reset();
        }
      }
      if (pendingBytes > 0) {
        onChunkCopied(pendingBytes);
      }
    } finally {
      await writer.close();
    }
  }

  /// [toTrash] 为 null（删除确认弹窗被跳过）时沿用回收站设置的既有默认
  /// 行为；非 null 时以本次弹窗勾选状态为准（勾选=进回收站，不勾=直接删除）。
  /// zip:// / 远程 / 加密实体等分支不支持回收站，不受该参数影响。
  Future<void> deleteFile(String path, {bool? toTrash}) async {
    // zip:// 条目删除：从所属 zip 重写移除并刷新（v2）。
    if (path.startsWith('zip://')) {
      await deleteZipEntries([path]);
      return;
    }
    // Look up the file to check if it has a remote source
    final file = currentFiles.cast<FileItemModel?>().firstWhere(
      (f) => f?.path == path,
      orElse: () => null,
    );

    // If we're in a remote tab, always delete from the remote server
    // (covers both directly-browsed remote files and cached remote files)
    if (activeTab.isRemote && activeTab.remoteClient != null) {
      if (file == null) {
        debugPrint('Cannot delete $path: file not found in current list');
        return;
      }
      final remotePath = file.remoteSource?.path ?? file.path;
      // 走统一自愈入口：切后台后原生会话被回收时自动重建连接并重试一次，
      // 而不是把「会话已失效」直接抛给用户（旧行为=只能退出连接重进）。
      // cryptremote 也走这里，但 _rebuildRemoteClient 会拒绝重建（其会话归
      // CryptStreamServer 管），行为与旧版一致。
      try {
        await _withRemoteRetry<void>(
          activeTab,
          (client) => client.delete(remotePath, file.isDirectory),
          tag: 'delete',
        );
      } catch (e) {
        debugPrint('Error deleting remote file: $e');
        rethrow;
      }
      await loadDirectory(currentPath, showLoading: false, clearCache: true);
      return;
    }

    // 加密文件删除：源为加密实体时走物理删除（绕过回收站）。删除不泄露内容，
    // 与普通文件删除一致不设保险箱会话闸门（「保护方向/无明文出口不验」）。
    if (!activeTab.isRemote) {
      final cryptSrc = await _analyzeCryptSource(path);
      if (cryptSrc.mount != null && cryptSrc.isEncrypted) {
        await _deletePhysical(cryptSrc.physical, isDir: cryptSrc.isDirectory);
        await refreshCryptMountPoints();
        await _refreshTabForPath(p.dirname(path));
        MediaProvider.instance?.pruneDeletedMediaPaths([path]);
        return;
      }
    }

    // Local file deletion
    try {
      if (toTrash ?? RecycleBinService.isEnabled()) {
        await RecycleBinService.moveToTrash(path, useRoot: useRootMode);
      } else {
        if (isRestrictedPath(path)) {
          await _deleteRestrictedItem(path);
        } else {
          final type = FileSystemEntity.typeSync(path);
          if (type == FileSystemEntityType.directory) {
            await Directory(path).delete(recursive: true);
          } else {
            await File(path).delete();
          }
        }
      }
      await loadDirectory(currentPath, showLoading: false, clearCache: true);
      // 本地删除后即时通知媒体列表裁剪，避免分类页残留空白图标。
      MediaProvider.instance?.pruneDeletedMediaPaths([path]);
    } catch (e) {
      debugPrint('Error deleting file: $e');
      rethrow;
    }
  }

  Future<void> renameFile(
    String oldPath,
    String newName, [
    BuildContext? context,
  ]) async {
    // zip://（压缩包内）重命名：文件改末段名 / 目录改子树前缀（v2 重写链路）。
    if (oldPath.startsWith('zip://')) {
      await renameZipEntry(oldPath, newName, context);
      return;
    }
    // 单段名校验（所有分支的统一入口）：名称含 '/' 等路径分隔符时
    // p.join(dirname, name) 会拼出嵌套路径（a.jpg → a.jpg/a.jpg），
    // rename() 因父目录不存在而失败，随后 _renameWithFallback 兜底会把
    // 父目录真的建出来并 copy 进去——表现为「自动创建同名文件夹、文件
    // 躺在文件夹里」。非法名称在此直接拒绝，不进入任何文件系统操作。
    final nameProblem = validateFileName(newName);
    if (nameProblem != null) {
      debugPrint('[ZenFile] 重命名被拒绝（$nameProblem）：$newName');
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(fileNameProblemText(L10n.of(context), nameProblem)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    try {
      // 加密目录内重命名：物理名需按配置重加密。重命名不暴露内容（纯密文名
      // 操作），不设保险箱会话闸门。仅拦截「真实加密实体」；
      // 明文文件（即便位于加密挂载点内）走下方原生逻辑。
      if (!activeTab.isRemote && !isRestrictedPath(oldPath)) {
        final cryptSrc = await _analyzeCryptSource(oldPath);
        if (cryptSrc.mount != null && cryptSrc.isEncrypted) {
          final parentPhysical = p.dirname(cryptSrc.physical);
          final newPhysicalName = cryptSrc.isDirectory
              ? cryptSrc.mount!.crypt.encryptDirName(newName)
              : cryptSrc.mount!.crypt.encryptFileName(newName);
          final newPhysical = p.join(parentPhysical, newPhysicalName);
          await _renameWithFallback(
            cryptSrc.isDirectory
                ? Directory(cryptSrc.physical)
                : File(cryptSrc.physical),
            newPhysical,
          );
          await refreshCryptMountPoints();
          await _refreshTabForPath(p.dirname(oldPath));
          _evictImageCache(oldPath);
          _evictImageCache(newPhysical);
          return;
        }
      }
      // 远程加密重命名（cryptremote://）：密文名需用密码按「文件名/目录名」重加密。
      // 重命名不暴露内容（纯密文名操作），不设保险箱会话闸门。
      if (activeTab.isCryptRemote && activeTab.remoteClient != null) {
        final mount =
            CryptStreamServer.instance.findRemoteMount(oldPath) ??
            await _buildRemoteMountForPath(oldPath);
        if (mount == null) {
          debugPrint('[ZenFile] 远程加密重命名失败：未找到挂载点 $oldPath');
          return;
        }
        final file = currentFiles.where((f) => f.path == oldPath).firstOrNull;
        final isDir = file?.isDirectory ?? false;
        final serverOld = mount.virtualToRemoteServerPath(oldPath);
        final serverParent = p.dirname(serverOld);
        final encName = isDir
            ? mount.crypt.encryptDirName(newName)
            : mount.crypt.encryptFileName(newName);
        final serverNew = serverParent.endsWith('/')
            ? '$serverParent$encName'
            : '$serverParent/$encName';
        await activeTab.remoteClient!.rename(serverOld, serverNew);
        await loadDirectory(currentPath, showLoading: false, clearCache: true);
        _evictImageCache(oldPath);
        _evictImageCache(serverNew);
        return;
      }

      String finalNewPath;
      if (activeTab.isRemote && activeTab.remoteClient != null) {
        final newPath = '${p.url.dirname(oldPath)}/$newName';
        // 自愈：会话被回收时自动重建连接并重试一次（旧行为只能退出连接重进）。
        await _withRemoteRetry<void>(
          activeTab,
          (client) => client.rename(oldPath, newPath),
          tag: 'rename',
        );
        finalNewPath = newPath;
      } else if (isRestrictedPath(oldPath)) {
        await RootShizukuService.renameItem(
          oldPath,
          newName,
          useRoot: useRootMode,
        );
        finalNewPath = p.join(p.dirname(oldPath), newName);
      } else {
        final newPath = p.join(p.dirname(oldPath), newName);
        finalNewPath = newPath;
        // 冲突处理：目标名已存在且与自身不同，弹出冲突对话框，避免静默覆盖/误删。
        // 与粘贴等其它操作保持一致的交互（覆盖 / 保留两者 / 重命名 / 取消）。
        if (context != null) {
          final targetType = FileSystemEntity.typeSync(newPath);
          final normalizedOld = p.normalize(oldPath);
          final normalizedNew = p.normalize(newPath);
          // 仅大小写不同的改名（a.jpg → a.JPG）：Android 模拟存储（FUSE/sdcardfs）
          // 大小写不敏感，typeSync(newPath) 会命中源文件自身而误弹冲突框；
          // 此类改名在大小写不敏感存储上不可能撞到别的文件，直接执行不询问。
          final isCaseOnlyRename =
              normalizedNew != normalizedOld &&
              normalizedNew.toLowerCase() == normalizedOld.toLowerCase();
          if (targetType != FileSystemEntityType.notFound &&
              normalizedNew != normalizedOld &&
              !isCaseOnlyRename) {
            final response = await ConflictDialog.show(
              context,
              fileName: newName,
              sourceFile: File(oldPath),
              destFile: File(newPath),
            );
            if (response == null ||
                response.result == ConflictResult.cancel ||
                response.result == ConflictResult.skip) {
              return; // 用户取消，不执行重命名
            }
            if (response.result == ConflictResult.keepBoth) {
              finalNewPath = _getUniquePath(
                newPath,
                targetType == FileSystemEntityType.directory,
              );
            } else if (response.result == ConflictResult.rename &&
                response.customName != null &&
                response.customName!.isNotEmpty) {
              // 冲突对话框里用户又输入了非法名称（含路径分隔符等）：
              // 提示并放弃本次重命名，避免拼出嵌套路径。
              final customProblem = validateFileName(response.customName!);
              if (customProblem != null) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        fileNameProblemText(L10n.of(context), customProblem),
                      ),
                      backgroundColor: Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
                return;
              }
              finalNewPath = p.join(p.dirname(oldPath), response.customName!);
            }
            // ConflictResult.overwrite：保持 finalNewPath = newPath，直接覆盖
          }
        }
        final type = FileSystemEntity.typeSync(oldPath);
        final FileSystemEntity entity = type == FileSystemEntityType.directory
            ? Directory(oldPath)
            : File(oldPath);
        final normalizedOld = p.normalize(oldPath);
        final normalizedFinal = p.normalize(finalNewPath);
        // 仅大小写不同的改名：FUSE/sdcardfs 会把 rename 当成同名操作而静默保留旧大小写，
        // 需要经临时名两步改名才能让新大小写真正落盘。
        final isCaseOnlyRename =
            normalizedFinal != normalizedOld &&
            normalizedFinal.toLowerCase() == normalizedOld.toLowerCase();
        if (isCaseOnlyRename) {
          await _renameCasePreserving(entity, finalNewPath);
        } else {
          await _renameWithFallback(entity, finalNewPath);
        }
      }
      // 刷新被重命名文件所在目录对应的 tab（而非全局 activeTab），
      // 避免双窗口下刷新错面板导致列表/缩略图仍显示旧内容（如旧截图）。
      await _refreshTabForPath(p.dirname(oldPath));
      // 清理新旧路径的缩略图缓存，确保重命名后缩略图立即以真实内容刷新。
      _evictImageCache(oldPath);
      _evictImageCache(finalNewPath);
    } catch (e) {
      debugPrint('Error renaming file: $e');
      rethrow;
    }
  }

  /// 刷新包含指定目录路径的本地 tab（优先匹配）；找不到对应 tab 时回退到 activeTab。
  /// 用于重命名/删除等操作后精准刷新目标面板，而不是盲目刷新全局 activeTab。
  Future<void> _refreshTabForPath(String dirPath) async {
    final normalized = p.normalize(dirPath);
    for (int i = 0; i < _tabs.length; i++) {
      if (!_tabs[i].isRemote &&
          p.normalize(_tabs[i].currentPath) == normalized) {
        await loadDirectoryForTab(
          i,
          _tabs[i].currentPath,
          showLoading: false,
          clearCache: true,
          recordHistory: false,
        );
        return;
      }
    }
    await loadDirectory(currentPath, showLoading: false, clearCache: true);
  }

  /// 从 Flutter 全局图片缓存中剔除指定路径的缩略图，强制下次重新解码，
  /// 避免重命名/覆盖后列表仍显示旧的缩略图（如旧截图）。
  void _evictImageCache(String path) {
    try {
      PaintingBinding.instance.imageCache.evict(FileImage(File(path)));
    } catch (_) {}
  }

  static int _caseRenameCounter = 0;

  /// 仅大小写不同的改名（a.jpg → a.JPG）专用：在大小写不敏感的 FUSE/sdcardfs 上，
  /// 直接 rename 会被当作「同名改名」静默忽略，目录项仍保留旧大小写。
  /// 经同目录临时名两步改名，强制文件系统创建新目录项，让新大小写真正落盘。
  Future<void> _renameCasePreserving(
    FileSystemEntity entity,
    String newPath,
  ) async {
    final oldPath = entity.path;
    final dir = p.dirname(oldPath);
    String tmp;
    do {
      _caseRenameCounter++;
      tmp = p.join(
        dir,
        '.zenfile_case_${DateTime.now().microsecondsSinceEpoch}_$_caseRenameCounter.tmp',
      );
    } while (FileSystemEntity.typeSync(tmp) != FileSystemEntityType.notFound);

    await _renameWithFallback(entity, tmp);
    // rename 后实体路径已变为 tmp，第二步要用新对象
    final FileSystemEntity tmpEntity =
        FileSystemEntity.typeSync(tmp) == FileSystemEntityType.directory
        ? Directory(tmp)
        : File(tmp);
    try {
      await _renameWithFallback(tmpEntity, newPath);
    } catch (e) {
      // 第二步失败则尝试回滚到原名，避免留下 .tmp 残留
      try {
        await _renameWithFallback(tmpEntity, oldPath);
      } catch (_) {}
      rethrow;
    }
  }

  /// 重命名实体，若 rename() 失败（跨文件系统/路径过长/权限等），
  /// 回退到 复制 + 删除 以确保操作成功（与系统文件管理器行为一致）。
  Future<void> _renameWithFallback(
    FileSystemEntity entity,
    String newPath,
  ) async {
    try {
      await entity.rename(newPath);
    } catch (e) {
      debugPrint('rename() failed, falling back to copy+delete: $e');
      // 回退到复制 + 删除
      if (entity is File) {
        final srcFile = entity;
        // 防嵌套闸门：目标路径已存在同名目录时，绝不能把文件 copy 进去
        // （那会形成「文件夹/同名文件」）。正常流程上游已校验名称为
        // 单段，这里是最后防线——直接报错让用户看到失败。
        if (Directory(newPath).existsSync()) {
          throw Exception('目标已存在同名文件夹：${p.basename(newPath)}');
        }
        final parentDir = Directory(p.dirname(newPath));
        if (!parentDir.existsSync()) {
          await parentDir.create(recursive: true);
        }
        await srcFile.copy(newPath);
        try {
          await srcFile.delete();
        } catch (delErr) {
          debugPrint(
            'Source delete after copy failed (rename fallback): $delErr',
          );
        }
      } else if (entity is Directory) {
        final srcDir = entity;
        // 防嵌套闸门：目标路径已存在同名文件时，不能把目录内容拷进去。
        if (File(newPath).existsSync()) {
          throw Exception('目标已存在同名文件：${p.basename(newPath)}');
        }
        final destDir = Directory(newPath);
        if (!destDir.existsSync()) {
          await destDir.create(recursive: true);
        }
        await _copyDirectory(srcDir, destDir);
        try {
          await srcDir.delete(recursive: true);
        } catch (delErr) {
          debugPrint(
            'Source dir delete after copy failed (rename fallback): $delErr',
          );
        }
      }
    }
  }

  bool get currIsRemote => activeTab.isRemote && activeTab.remoteClient != null;

  /// Build a remote path joining current [dir] with [name] using '/' separator.
  String _buildRemotePath(String dir, String name) {
    final base = dir.endsWith('/') ? dir : '$dir/';
    return '$base$name';
  }

  /// 最近一次「新建文件/文件夹」失败的原因。受限目录（其它应用 Android/{data,obb}）
  /// 下 shell/SAF 都可能被系统拒绝，过去 provider 只返回 null、UI 无任何反馈，
  /// 表现为「点了新建完全没反应」。现在把原因透给 UI 展示，便于用户自查与反馈。
  /// 成功时置 null。
  String? _lastCreateError;
  String? get lastCreateError => _lastCreateError;

  Future<String?> createFolder(String name) async {
    _lastCreateError = null;
    // v1 裁剪：zip://（压缩包内浏览）只读，不支持在压缩包内新建文件夹。
    if (activeTab.isZipView) {
      _lastCreateError = '压缩包内暂不支持新建';
      return null;
    }
    // 单段名校验：名称含 '/' 时 p.join 会拼出嵌套路径，Directory.create()
    // 会把中间目录一并建出（a/b → 建出文件夹 a、里面放 b），与重命名
    // 链路同源。入口直接拒绝。
    final nameProblem = validateFileName(name);
    if (nameProblem != null) {
      _lastCreateError = '名称不合法：不能包含 / 或 \\ 等路径分隔符';
      return null;
    }
    try {
      // 远程加密新建文件夹（cryptremote://）：目录名需用密码加密为密文
      if (activeTab.isCryptRemote && activeTab.remoteClient != null) {
        if (!await _ensureVaultSession(null)) return null;
        final mount =
            CryptStreamServer.instance.findRemoteMount(currentPath) ??
            await _buildRemoteMountForPath(currentPath);
        if (mount == null) return null;
        final serverParent = mount.virtualToRemoteServerPath(currentPath);
        final encName = mount.crypt.encryptDirName(name);
        final serverNew = serverParent.endsWith('/')
            ? '$serverParent$encName'
            : '$serverParent/$encName';
        await activeTab.remoteClient!.createDirectory(serverNew);
        await loadDirectory(currentPath, showLoading: false, clearCache: true);
        return name;
      }
      String finalName = name;
      final targetPath = currIsRemote
          ? _buildRemotePath(currentPath, name)
          : p.join(currentPath, name);
      // 受限目录（其它应用 Android/{data,obb}）经 dart:io 无法 stat（FUSE 拒绝访问），
      // typeSync 会抛异常被外层 catch 静默吞掉导致创建“不起作用”；故跳过重名检查，
      // 直接走 SAF/root 创建。重名由底层（DocumentsContract 抛异常 / shell）自然处理。
      if (!currIsRemote &&
          !isRestrictedPath(currentPath) &&
          FileSystemEntity.typeSync(targetPath) !=
              FileSystemEntityType.notFound) {
        final uniquePath = _getUniquePath(targetPath, true);
        finalName = p.basename(uniquePath);
      }
      if (currIsRemote && activeTab.remoteClient != null) {
        final remotePath = _buildRemotePath(currentPath, finalName);
        // 自愈：会话被回收时自动重建连接并重试一次。
        await _withRemoteRetry<void>(
          activeTab,
          (client) => client.createDirectory(remotePath),
          tag: 'createFolder',
        );
      } else if (isRestrictedPath(currentPath)) {
        // 干净的 /Android/data 路径下 dart:io mkdir 被 FUSE 拒绝，shell/SAF
        // 在无特权设备上同样失败（用户截图中的「两者均不可写」）。改用与
        // 「粘贴进受限目录」同源的零宽变体通道；失败才回退 shell/SAF。
        final variantName = await tryCreateEntryViaRestrictedVariants(
          currentPath,
          finalName,
          isDirectory: true,
        );
        if (variantName != null) {
          finalName = variantName;
        } else {
          await RootShizukuService.createFolder(
            currentPath,
            finalName,
            useRoot: useRootMode,
          );
        }
      } else {
        final newPath = p.join(currentPath, finalName);
        await Directory(newPath).create();
      }
      // 增量添加新文件夹到列表，避免整目录重载的1-2秒延迟
      final newItem = FileItemModel.fromCustom(
        path: p.join(currentPath, finalName),
        isDirectory: true,
        size: 0,
        modified: DateTime.now(),
      );
      final cur = List<FileItemModel>.from(activeTab.currentFiles);
      cur.insert(0, newItem);
      activeTab.currentFiles = cur;
      notifyListeners();
      return finalName;
    } catch (e, st) {
      // ⚠️ 旧代码写的是 '创建文件夹出错：{e}'（漏了 $），真实异常永远不会被打印，
      // 这也是前几轮受限目录新建失败「查不到原因」的直接原因。
      debugPrint('创建文件夹出错：$e');
      debugPrint('堆栈：$st');
      _lastCreateError = e.toString();
      return null;
    }
  }

  /// 新建文件夹成功后自动打开该文件夹（本地 / 远程一致；远程加密目录由
  /// createFolder 内部刷新原目录，密文路径构造复杂暂不自动进入）。
  Future<void> openCreatedFolder(String createdName) async {
    if (!_autoOpenCreatedFolder || activeTab.isCryptRemote) return;
    final parent = activeTab.currentPath;
    final newPath = currIsRemote
        ? _buildRemotePath(parent, createdName)
        : p.join(parent, createdName);
    await loadDirectory(newPath);
  }

  Future<String?> createFile(String name) async {
    _lastCreateError = null;
    // v1 裁剪：zip://（压缩包内浏览）只读，不支持在压缩包内新建文件。
    if (activeTab.isZipView) {
      _lastCreateError = '压缩包内暂不支持新建';
      return null;
    }
    // 单段名校验：同 createFolder，防止嵌套路径建出中间目录。
    final nameProblem = validateFileName(name);
    if (nameProblem != null) {
      _lastCreateError = '名称不合法：不能包含 / 或 \\ 等路径分隔符';
      return null;
    }
    try {
      String finalName = name;
      final targetPath = currIsRemote
          ? _buildRemotePath(currentPath, name)
          : p.join(currentPath, name);
      // 受限目录（其它应用 Android/{data,obb}）dart:io 无法 stat，跳过重名检查直接走 SAF/root 创建。
      if (!currIsRemote &&
          !isRestrictedPath(currentPath) &&
          FileSystemEntity.typeSync(targetPath) !=
              FileSystemEntityType.notFound) {
        final uniquePath = _getUniquePath(targetPath, false);
        finalName = p.basename(uniquePath);
      }
      if (currIsRemote && activeTab.remoteClient != null) {
        final remotePath = _buildRemotePath(currentPath, finalName);
        // 自愈：会话被回收时自动重建连接并重试一次。
        await _withRemoteRetry<void>(
          activeTab,
          (client) => client.createFile(remotePath),
          tag: 'createFile',
        );
      } else if (isRestrictedPath(currentPath)) {
        final variantName = await tryCreateEntryViaRestrictedVariants(
          currentPath,
          finalName,
          isDirectory: false,
        );
        if (variantName != null) {
          finalName = variantName;
        } else {
          await RootShizukuService.createFile(
            currentPath,
            finalName,
            useRoot: useRootMode,
          );
        }
      } else {
        final newPath = p.join(currentPath, finalName);
        await File(newPath).create();
      }
      // 增量添加新文件到列表
      final newItem = FileItemModel.fromCustom(
        path: p.join(currentPath, finalName),
        isDirectory: false,
        size: 0,
        modified: DateTime.now(),
      );
      final cur = List<FileItemModel>.from(activeTab.currentFiles);
      cur.add(newItem);
      activeTab.currentFiles = cur;
      notifyListeners();
      return finalName;
    } catch (e, st) {
      debugPrint('Error creating file: $e');
      debugPrint('Stack: $st');
      _lastCreateError = e.toString();
      return null;
    }
  }

  Future<void> updateFileInList(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        final stat = await file.stat();
        bool updated = false;
        for (var tab in _tabs) {
          final index = tab.currentFiles.indexWhere(
            (item) => item.path == filePath,
          );
          if (index != -1) {
            final oldItem = tab.currentFiles[index];
            tab.currentFiles[index] = FileItemModel(
              entity: oldItem.entity,
              name: oldItem.name,
              path: oldItem.path,
              isDirectory: oldItem.isDirectory,
              size: stat.size,
              modified: stat.modified,
            );
            updated = true;
          }
        }
        if (updated) {
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error updating file in list: $e');
    }
  }

  Future<void> createArchive({
    required String archiveName,
    required String format,
    required int compressionLevel,
    String? password,
    int? splitSizeMB,
    required bool deleteSource,
    required bool separateArchives,
    List<String>? targetPaths,
    BuildContext? context,
  }) async {
    final paths =
        targetPaths ??
        (selectedPaths.isNotEmpty ? selectedPaths.toList() : [currentPath]);
    // v1 裁剪：zip://（压缩包内浏览）只读，不支持把压缩包内条目再压缩到压缩包
    // 内（虚拟路径无法参与真实压缩）。
    if (paths.any((p) => p.startsWith('zip://'))) return;

    // 纯 Shizuku 下，若压缩源位于其它应用的 Android/{data,obb}，dart:io 读不到内容，
    // 需在 startCompression spawn isolate 之前经 SAF 递归下载到本地临时目录，再交给压缩
    // isolate 处理；压缩完成（deleteSource 时）由 isolate 删除临时源副本，真实受限源保持不变。
    List<String> effectivePaths = paths;
    if (!useRootMode) {
      final restrictedSources = paths.where(_isRestrictedAndroidPath).toList();
      if (restrictedSources.isNotEmpty) {
        // 预请求授权（首次会弹系统选择器）：按每个受限源所属「包名目录」精确授权。
        // 旧的「先看有没有 data/obb 全局授权」逻辑不成立——Android 11+ 把授权
        // 粒度限制在具体包名目录（根层级不可授权），一棵树只覆盖自己的包名目录。
        for (final src in restrictedSources) {
          await SafAndroidDataService.ensureTreeForPath(src);
        }
        final tmpBase = await Directory.systemTemp.createTemp(
          'zenfile_saf_src_',
        );
        final downloaded = <String>[];
        for (final src in paths) {
          if (_isRestrictedAndroidPath(src)) {
            final isObb = src.contains('/Android/obb/');
            final dest = p.join(tmpBase.path, p.basename(src));
            if (await SafAndroidDataService.downloadPathViaSaf(
              src,
              dest,
              isObb: isObb,
            )) {
              downloaded.add(dest);
            }
          } else {
            downloaded.add(src);
          }
        }
        effectivePaths = downloaded;
        if (effectivePaths.isEmpty) {
          if (context != null && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(L10n.of(context).restricted_dir_unauthorized),
              ),
            );
          }
          selectedPaths.clear();
          notifyListeners();
          return;
        }
      }
    }

    // Check size limit for TAR.LZ4 / TAR.ZSTD / 7Z（均需较大内存缓冲）
    if (format == 'tar.lz4' || format == 'tar.zst' || format == '7z') {
      final totalSize = await _calculateTotalSize(paths);
      if (totalSize > 600 * 1024 * 1024) {
        if (context != null && context.mounted) {
          await FileActionDialogs.showWarningDialog(
            context,
            title: L10n.of(context).msg3df5ef6c,
            content: format == '7z'
                ? L10n.of(context).sevenz_size_warning
                : L10n.of(context).tar_zstd_size_warning,
          );
        }
        selectedPaths.clear();
        notifyListeners();
        return;
      }
    }

    selectedPaths.clear();
    notifyListeners();

    // 受限目录（纯 Shizuku 无 root）：shell(uid 2000) 经 FUSE 无其它应用
    // Android/{data,obb} 写权限，无法直接把压缩包写到 currentPath。
    // 改为先压缩到本地临时文件，由 BackgroundArchiveService 完成后经 SAF 上传到目标目录
    // （逐文件模式另走服务端写入，此处仅处理单包场景，逐文件模式回落原逻辑）。
    if (isRestrictedPath(currentPath) && !useRootMode && !separateArchives) {
      // 受限目录的压缩包要经 SAF 写回目标目录，而 SAF 只能按「包名目录」粒度授权
      // （Android 11+ 禁止授予 Android/data 根）。启动前先确认目标树可用：
      // 否则会出现「进度条跑完、目标目录里却找不到压缩包」——过去几轮反复反馈
      // 「压缩包不行」正是这个原因（写回失败只在后台 debugPrint，界面无感知）。
      final treeReady = await SafAndroidDataService.ensureTreeForPath(
        currentPath,
      );
      if (!treeReady) {
        final reason = RootShizukuService.isAndroidDataObbRoot(currentPath)
            ? 'Android/data 与 Android/obb 根目录不支持写入，请进入具体应用目录'
            : '未获得该目录的写入授权';
        if (context != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${L10n.of(context).msg5fa802be}: $reason'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
            ),
          );
        }
        selectedPaths.clear();
        notifyListeners();
        return;
      }
      final tempDir = Directory.systemTemp;
      final tempFileName = '$archiveName.$format';
      final tempPath = p.join(tempDir.path, tempFileName);
      if (context != null && context.mounted) {
        await BackgroundArchiveService.instance.startCompression(
          context: context,
          sourcePaths: effectivePaths,
          destinationPath: p.join(currentPath, tempFileName),
          format: format,
          level: compressionLevel,
          deleteSource: deleteSource,
          password: password,
          splitSizeMB: splitSizeMB,
          separateArchives: separateArchives,
          targetRefreshDir: currentPath,
          writeDestinationPath: tempPath,
          safLocalPath: tempPath,
          safParentDir: currentPath,
          safFileName: tempFileName,
          safIsObb: currentPath.contains('/Android/obb/'),
          provider: this,
        );
      } else {
        try {
          await ArchiveService.createArchive(
            sourcePaths: effectivePaths,
            destinationDir: tempDir.path,
            archiveName: archiveName,
            format: format,
            compressionLevel: compressionLevel,
            password: password,
            splitSizeMB: splitSizeMB,
            deleteSource: deleteSource,
            separateArchives: separateArchives,
          );
          final ok = await SafAndroidDataService.uploadFileViaSaf(
            tempPath,
            currentPath,
            tempFileName,
            isObb: currentPath.contains('/Android/obb/'),
          );
          if (ok) {
            try {
              await File(tempPath).delete();
            } catch (_) {}
          }
        } catch (e) {
          debugPrint('Error creating restricted archive: $e');
        }
        await loadDirectory(currentPath, showLoading: false, clearCache: true);
      }
      return;
    }

    if (context != null && context.mounted) {
      var destinationPath = p.join(currentPath, '$archiveName.$format');
      // 如果目标路径已存在，自动重命名（快手.zip → 快手(1).zip → 快手(2).zip）
      int counter = 1;
      while (File(destinationPath).existsSync()) {
        destinationPath = p.join(currentPath, '$archiveName($counter).$format');
        counter++;
      }
      // 保存当前路径用于完成后刷新，避免依赖可能失效的 context
      final targetDir = currentPath;
      await BackgroundArchiveService.instance.startCompression(
        context: context,
        sourcePaths: effectivePaths,
        destinationPath: destinationPath,
        format: format,
        level: compressionLevel,
        deleteSource: deleteSource,
        password: password,
        splitSizeMB: splitSizeMB,
        separateArchives: separateArchives,
        targetRefreshDir: targetDir,
        onComplete: () {
          loadDirectory(targetDir, showLoading: false, clearCache: true);
        },
        provider: this,
      );
      // startCompression 启动 Isolate 后立即返回（不等待压缩完成），
      // 压缩进度由 BackgroundOperationProgressDialog 显示。
      // 不设置 activeTab.isLoading = true，否则会在压缩期间一直显示 loading 遮罩，
      // 叠加在进度弹窗后面造成"卡住"观感；目录刷新由 _onOperationComplete 负责。
    } else {
      try {
        await ArchiveService.createArchive(
          sourcePaths: effectivePaths,
          destinationDir: currentPath,
          archiveName: archiveName,
          format: format,
          compressionLevel: compressionLevel,
          password: password,
          splitSizeMB: splitSizeMB,
          deleteSource: deleteSource,
          separateArchives: separateArchives,
        );
      } catch (e) {
        debugPrint('Error creating archive: $e');
      }

      selectedPaths.clear();
      await loadDirectory(currentPath, showLoading: false, clearCache: true);
    }
  }

  Future<int> _calculateTotalSize(List<String> paths) async {
    int total = 0;
    for (final path in paths) {
      try {
        final type = FileSystemEntity.typeSync(path);
        if (type == FileSystemEntityType.file) {
          total += File(path).lengthSync();
        } else if (type == FileSystemEntityType.directory) {
          final dir = Directory(path);
          await for (final entity in dir.list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is File) {
              total += entity.lengthSync();
            }
          }
        }
      } catch (e) {
        debugPrint('Error calculating size for $path: $e');
      }
    }
    return total;
  }

  Future<void> extractArchiveDirectly(BuildContext context, String path) async {
    // v1 裁剪：zip:// 虚拟路径（压缩包内条目）无法直接解压 —— 条目不是真实
    // 文件。「解压到当前位置」请走 extractZipEntriesToParent（浏览页已接线）。
    if (path.startsWith('zip://')) return;
    // 默认解压到压缩包所在位置（ExtractArchiveDialog 会根据 archivePath 自动取 dirname，此处兜底传入压缩包目录）
    final archiveDir = p.dirname(path);
    // 预检：ZIP / 7z / RAR 是否加密。加密包必须在拿到密码后才开始解压——
    // 否则 ZIP 会「不报错地」解出一堆 0 字节文件，7z 会停在 0% 才报加密异常（真机反馈）。
    var needsPassword = await ArchiveService.archiveNeedsPasswordAsync(path);
    String? password;
    var passwordRejected = false;
    while (context.mounted) {
      final res = await ExtractArchiveDialog.show(
        context,
        archiveName: p.basename(path),
        archiveDir: archiveDir,
        archivePath: path,
        passwordRequired: needsPassword,
        initialPassword: password,
        passwordRejected: passwordRejected,
      );
      if (res == null || !context.mounted) return;
      password = res.password;
      if (needsPassword && (password == null || password.isEmpty)) {
        // 没填密码就不启动（对话框自身会以红色提示「该压缩包已加密」），
        // 这里直接再问一次，避免拿空密码解出 0 字节文件。
        passwordRejected = false;
        continue;
      }
      final result = await BackgroundArchiveService.instance.startExtraction(
        context: context,
        archivePath: path,
        destinationDir: res.destinationDir,
        password: password,
        provider: this,
      );
      if (result == ArchiveOpResult.passwordRequired ||
          result == ArchiveOpResult.passwordInvalid) {
        // 密码问题：重新弹「输入密码」（对话框会显示红色「密码错误，请重新输入」），
        // 而不是丢一句「解压失败」让用户以为压缩包损坏。
        needsPassword = true;
        passwordRejected = result == ArchiveOpResult.passwordInvalid;
        password = null;
        if (!context.mounted) return;
        continue;
      }
      return;
    }
  }

  bool hasNativeViewer(String path) {
    // IM 追加后缀（`app.apk.1`）会让 MIME 嗅探与扩展名判定全部失配 → 按归一化路径判型。
    final typePath = FileUtils.stripImAppendedSuffix(path);
    final mimeType = lookupMimeType(typePath) ?? '';
    final ext = FileUtils.effectiveExtensionWithDot(typePath);
    const docExts = [
      '.pdf',
      '.doc',
      '.docx',
      '.xls',
      '.xlsx',
      '.ppt',
      '.pptx',
      '.epub',
      '.odt',
    ];

    if (FileUtils.isArchive(path)) return true;
    if (mimeType.startsWith('image/')) return true;
    if (mimeType.startsWith('video/')) return true;
    if (mimeType.startsWith('audio/')) return true;
    if (FileUtils.isTextOrCode(path)) return true;
    if (const ['.db', '.sqlite', '.sqlite3', '.db3'].contains(ext)) return true;
    if (docExts.contains(ext)) return true;
    if (ApkInstallerService.isApk(path)) return true;
    // Fallback: any other file can be viewed as text/code in our built-in editor
    return true;
  }

  Future<void> openFileNatively(
    BuildContext context,
    String path, {
    bool showTypePickerForUnknown = false,
    List<String>? siblingPaths,
    List<String>? siblingNames,
  }) async {
    final opened = await _tryOpenBuiltInDirectly(
      context,
      path,
      siblingPaths: siblingPaths,
      siblingNames: siblingNames,
    );
    if (opened) return;

    if (showTypePickerForUnknown) {
      await _pickAndOpenBuiltInType(
        context,
        path,
        saveDefault: false,
        siblingPaths: siblingPaths,
        siblingNames: siblingNames,
      );
      return;
    }

    // 未知格式：弹统一「打开方式」弹窗（ES 样式：本应用默认勾选 + 外部应用列表
    // + 始终/仅此一次），由 showOpenWithSheet 执行选择结果
    await showOpenWithSheet(
      context,
      path,
      siblingPaths: siblingPaths,
      siblingNames: siblingNames,
    );
  }

  /// 尝试按文件实际类型直接用内置查看器/播放器打开。
  /// 返回是否成功打开（true = 已处理；false = 未知格式，需要让用户选择类型）。
  Future<bool> _tryOpenBuiltInDirectly(
    BuildContext context,
    String path, {
    List<String>? siblingPaths,
    List<String>? siblingNames,
    // 受限目录临时副本专用：跳过「同目录播放列表」收集。列表里是干净受限
    // 路径，逐个做加密探测会在 Navigator.push 之前抛错（点击无响应）。
    bool includeSiblingPlaylist = true,
  }) async {
    // 保存原始路径（用于播放列表索引查找），然后对加密文件进行解密/流式处理
    final originalPath = path;
    path = await _decryptCryptFileIfNeeded(path);

    // 对加密文件应使用解密后的真实路径判断 MIME（OpenList 等可能无加密后缀），
    // 解密后路径回退到原始路径兜底。
    // 若三者都判不出（密文名无扩展名 + 流式 URL 无扩展名），再用解密出的
    // 真实文件名兜底，避免落到「未知格式」导致无法播放。
    final realName = await _realNameOfEncryptedFile(originalPath);
    // IM 追加后缀（`app.apk.1`）会骗过 MIME 嗅探与扩展名判定，统一按归一化路径判型：
    // 真实读写仍用原始 path，只有「这是什么类型」的判断走归一化名字。
    final mimeType =
        lookupMimeType(FileUtils.stripImAppendedSuffix(path)) ??
        lookupMimeType(FileUtils.stripImAppendedSuffix(originalPath)) ??
        (realName != null
            ? lookupMimeType(FileUtils.stripImAppendedSuffix(realName))
            : null) ??
        '';
    final ext = FileUtils.effectiveExtensionWithDot(realName ?? path);
    const docExts = [
      '.pdf',
      '.doc',
      '.docx',
      '.xls',
      '.xlsx',
      '.ppt',
      '.pptx',
      '.epub',
      '.odt',
    ];

    // 「是否按远程占位文件交给播放器」：只有**远程标签页下的远程路径**才需要播放器等缓存落盘。
    // ⚠️ 不能单看 `activeTab.isRemote`：用户停在远程标签页时，「最近」页 / 分类页 / 收藏夹 /
    // 全局搜索等入口传进来的仍是**本地绝对路径**；误标 isRemote 会让播放器进入
    // 「等待下载完成」的轮询（video_player_screen.dart:428 / audio_player_screen.dart:389），
    // 而那个下载永远不会发生 ⇒ 本地音视频一直「缓存中」/ 黑屏（用户反馈的
    // 「视频和音频都是缓存/加载错误」）。本地存储卷上、或本机确实存在的文件一律按本地处理。
    final isRemotePlaceholder =
        activeTab.isRemote &&
        !_isPathOnLocalStorage(path) &&
        !File(path).existsSync();

    if (FileUtils.isArchive(path)) {
      if (!context.mounted) return true;
      // 压缩包不再跳独立查看页：改为在**当前浏览 tab 内**以虚拟路径
      // `zip://{zip绝对路径}|{内部目录}` 进入，像进入普通子目录一样浏览。
      // 历史栈由 loadDirectory 内的 _pushPathToHistory 自然 push ——
      // 从 zip 视图按返回/手势，上一条就是 zip 所在的真实目录。
      await loadDirectory(FileUtils.buildZipVirtualPath(path, ''));
      return true;
    }

    // 「内容是文本、MIME 却像音视频」的格式（.m3u / .srt / .lrc …）必须在下面
    // 的 image / video / audio MIME 分支**之前**拦下：`.m3u` 的 MIME 是
    // `audio/x-mpegurl`，不拦就会掉进音频播放器，而「打开方式 → 本应用打开」
    // 又会因为本方法已经返回 true 而不再弹类型选择器 ⇒ 用户只能先把后缀改成
    // .txt（GitHub issue #43）。
    // 加密文件用解密出的真实名再判一次：流式 URL 的后缀不可信。
    if (FileUtils.isTextDespiteMediaMime(path) ||
        (realName != null && FileUtils.isTextDespiteMediaMime(realName))) {
      if (!context.mounted) return true;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TextEditorScreen(filePath: path)),
      );
      return true;
    }

    if (mimeType.startsWith('image/')) {
      if (!context.mounted) return true;
      // path 可能已是流式解密 URL（加密图片），直接交给查看器渲染
      final isStream = path.startsWith('http://127.0.0.1');
      // 浏览页打开图片时把「同目录图片列表」一并交给查看器（视频分支一直这么做）。
      // ⚠️ 加密目录同样要传：列表按**原始路径**收集，其中加密条目会被逐个换成
      //    流式解密 URL（否则查看器拿密文路径解码失败，退化成「1 of 1」不能滑动）。
      final siblingImages = (siblingPaths != null && siblingPaths.isNotEmpty)
          ? CryptImageSiblings(
              _withCurrentReplaced(siblingPaths, originalPath, path),
              siblingNames ?? const [],
            )
          : _siblingImagePathsInCurrentTab(
              originalPath,
              currentDisplayPath: path,
            );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImageViewerScreen(
            imagePath: path,
            streamUrl: isStream ? path : null,
            siblingPaths: siblingImages?.paths,
            siblingNames: siblingImages?.names,
          ),
        ),
      );
      return true;
    }

    // GitHub issue #114：.rmvb/.rm 等 RealMedia 格式 MIME 嗅探常返回空或
    // application/*，单看 mimeType 会漏判并弹「选择文件类型」。用扩展名兜底，
    // 与下方播放列表收集的 `|| FileUtils.isVideo` 判定保持一致（isVideo 已含
    // .rmvb/.rm）。解码是否可行由播放器自身决定，这里只保证「按视频直接打开」。
    if (mimeType.startsWith('video/') || FileUtils.isVideo(realName ?? path)) {
      if (!context.mounted) return true;
      final folderVideoItems = includeSiblingPlaylist
          ? activeTab.currentFiles
              .where(
                (f) =>
                    !f.isDirectory &&
                    (lookupMimeType(f.displayPath)?.startsWith('video/') ==
                            true ||
                        FileUtils.isVideo(f.displayPath)),
              )
              .toList()
          : <FileItemModel>[];
      final folderVideoFiles = folderVideoItems.map((f) => f.path).toList();
      // 对播放列表中的加密文件也进行解密。受限干净路径的首步 File.exists
      // 会抛 PathAccessException，这里逐个兜底，避免整个打开链中断。
      final decryptedVideoFiles = <String>[];
      for (final vp in folderVideoFiles) {
        try {
          decryptedVideoFiles.add(await _decryptCryptFileIfNeeded(vp));
        } catch (_) {
          decryptedVideoFiles.add(vp);
        }
      }
      int initialIndex = folderVideoFiles.indexOf(originalPath);
      if (initialIndex == -1) initialIndex = 0;

      // 播放列表显示真实文件名（f.name 已由 CryptDirectoryLister 解密），
      // 不再用密文名或流式 URL 的 basename（后者会显示成 decrypt.mp4?path=...）。
      final hasPlaylist = decryptedVideoFiles.isNotEmpty;
      final videoTitles = hasPlaylist
          ? folderVideoItems.map((f) => f.name).toList()
          : <String>[realName ?? p.basename(originalPath)];

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(
            videoPath: path,
            playlist: hasPlaylist ? decryptedVideoFiles : [path],
            playlistTitles: videoTitles,
            initialIndex: initialIndex,
            isRemote: isRemotePlaceholder,
          ),
        ),
      );
      return true;
    }

    if (mimeType.startsWith('audio/')) {
      if (!context.mounted) return true;
      final folderAudioFiles = includeSiblingPlaylist
          ? activeTab.currentFiles
              .where(
                (f) =>
                    !f.isDirectory &&
                    (lookupMimeType(
                              FileUtils.stripImAppendedSuffix(f.path),
                            )?.startsWith('audio/') ==
                            true ||
                        FileUtils.isAudio(f.path)),
              )
              .toList()
          : <FileItemModel>[];

      // 对播放列表中的加密文件也进行解密（受限路径逐项兜底，同上）。
      final decryptedAudioPaths = <String>[];
      for (final f in folderAudioFiles) {
        try {
          decryptedAudioPaths.add(await _decryptCryptFileIfNeeded(f.path));
        } catch (_) {
          decryptedAudioPaths.add(f.path);
        }
      }

      List<SongModel>? allSongs;
      int initialIndex = 0;

      // ⚠️ 必须用 originalPath 匹配：此时 path 已经是解密后的临时文件/流式 URL，
      // 与列表里的（虚拟/物理）路径永远不相等，导致 allSongs 一直是 null，
      // 播放器只能自行扫描目录 → 播放列表显示密文名且播放失败。
      if (folderAudioFiles.isNotEmpty &&
          folderAudioFiles.any((f) => f.path == originalPath)) {
        allSongs = [];
        for (int i = 0; i < folderAudioFiles.length; i++) {
          final file = folderAudioFiles[i];
          // 显示真实文件名（file.name 已由 CryptDirectoryLister 解密），而非密文名
          final displayName = file.name;
          final songMap = {
            '_id': i,
            '_data': decryptedAudioPaths[i],
            'title': p.basenameWithoutExtension(displayName),
            'artist': L10n.of(context).msg5e32276d,
            'album': L10n.of(context).msg497ec49d,
            'duration': 0,
            'size': file.size,
            'display_name': displayName,
            'display_name_wo_ext': p.basenameWithoutExtension(displayName),
            'is_music': true,
          };
          allSongs.add(SongModel(songMap));
          if (file.path == originalPath) {
            initialIndex = i;
          }
        }
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AudioPlayerScreen(
            audioPath: path,
            // 标题同样用解密后的真实文件名（path 可能是带时间戳的临时文件名）
            title: realName ?? p.basename(originalPath),
            allSongs: allSongs,
            initialIndex: initialIndex,
            isRemote: isRemotePlaceholder,
          ),
        ),
      );
      return true;
    }

    if (FileUtils.isTextOrCode(path)) {
      if (!context.mounted) return true;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TextEditorScreen(filePath: path)),
      );
      return true;
    }

    if (const ['.db', '.sqlite', '.sqlite3', '.db3'].contains(ext)) {
      if (!context.mounted) return true;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DatabaseReaderScreen(filePath: path)),
      );
      return true;
    }

    if (docExts.contains(ext)) {
      if (!context.mounted) return true;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DocumentViewerScreen(filePath: path)),
      );
      return true;
    }

    if (ApkInstallerService.isApk(path)) {
      if (!context.mounted) return true;
      if (PreferencesService.getApkOpenMode() == 'chooser') {
        // 系统选择器模式：允许 InstallerX / InstallWithOptions 等第三方安装器接管
        await openWithSystemChooser(
          path,
          mimeType: 'application/vnd.android.package-archive',
        );
      } else {
        await ApkInstallerService.installApk(context, path);
      }
      return true;
    }

    return false;
  }

  /// 弹出文件类型选择器，按用户选定的 text/audio/video/image 类型打开。
  /// [saveDefault] 为 true 时把具体类型存为默认动作。
  Future<void> _pickAndOpenBuiltInType(
    BuildContext context,
    String path, {
    bool saveDefault = false,
    List<String>? siblingPaths,
    List<String>? siblingNames,
  }) async {
    final ext = FileUtils.effectiveExtensionWithDot(path);

    final builtInType = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) =>
          PickFileTypeSheet(fileName: p.basename(path), fileExtension: ext),
    );

    if (builtInType == null || !context.mounted) return;

    if (saveDefault) {
      await PreferencesService.saveDefaultOpenAction(ext, builtInType);
    }

    await _openBuiltInByType(
      context,
      path,
      builtInType,
      siblingPaths: siblingPaths,
      siblingNames: siblingNames,
    );
  }

  /// 用内置文本编辑器打开（并可编辑）任意文件。
  ///
  /// 「打开方式 → 本应用打开」对 `.m3u` / `.srt` 这类「MIME 像音视频、内容
  /// 其实是文本」的文件会被 [_tryOpenBuiltInDirectly] 直接接管（判成音频），
  /// 用户没有机会指定「我就是想编辑文本」；本入口显式给出这个选择，并绕开
  /// 已保存的默认打开方式偏好（GitHub issue #43）。
  Future<void> openFileWithTextEditor(BuildContext context, String path) async {
    final target = await _decryptCryptFileIfNeeded(path);
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TextEditorScreen(filePath: target)),
    );
  }

  /// 弹出统一「打开方式」选择弹窗（ES 文件管理器样式，见 [OpenWithAppDialog]），
  /// 返回用户的选择；关闭弹窗返回 null。
  ///
  /// 选「仅此一次」的外部应用时按扩展名记忆，下次弹窗默认勾选并置顶该应用、
  /// 本应用排第二行；选「始终」由调用方按扩展名保存默认，不再走此记忆。
  Future<OpenWithAppChoice?> showOpenWithAppChoiceDialog(
    BuildContext context,
    String path, {
    String? mimeType,
  }) async {
    var extSource = path;
    if (extSource.startsWith('remote://')) {
      final sep = extSource.indexOf('|');
      if (sep >= 0) extSource = extSource.substring(sep + 1);
    }
    final ext = FileUtils.effectiveExtensionWithDot(extSource);
    final preferredPackage = PreferencesService.getLastOnceOpenWithApp(ext);
    final choice = await showDialog<OpenWithAppChoice>(
      context: context,
      builder: (_) => OpenWithAppDialog(
        // 先建好 Future：弹窗内重建不会重复查询
        appsFuture: getExternalOpenWithApps(
          path,
          mimeType: mimeType,
          preferredPackage: preferredPackage,
        ),
      ),
    );
    if (choice != null && !choice.always) {
      if (choice.isNative || choice.app == null) {
        await PreferencesService.clearLastOnceOpenWithApp(ext);
      } else {
        await PreferencesService.saveLastOnceOpenWithApp(
          ext,
          choice.app!.packageName,
        );
      }
    }
    return choice;
  }

  /// 统一「打开方式」弹窗入口并执行选择结果。
  /// 用于三点菜单 / 长按菜单 / 分类页的「打开方式...」入口，以及 openFile 在
  /// 「跳过打开方式对话框」关闭且无已存默认时的每次打开前置弹窗。
  ///
  /// [siblingPaths] / [siblingNames]：同目录列表透传（加密目录图片没有它就退化
  /// 成「1 of 1」不能左右滑动，与 openFileNatively 的约定一致）。
  Future<void> showOpenWithSheet(
    BuildContext context,
    String path, {
    List<String>? siblingPaths,
    List<String>? siblingNames,
  }) async {
    // 扩展名口径：远程路径（remote:// 或远程 tab 的服务器路径）必须从
    // **真实远程文件名**取 ext —— 否则用本地缓存名会让不同远程文件记住
    // 同一个应用（2026-12-15 用户反馈：文本记住的应用串到图片）。
    var extSource = path;
    if (path.startsWith('remote://')) {
      final sep = path.indexOf('|');
      if (sep >= 0) extSource = path.substring(sep + 1);
    }
    final ext = FileUtils.effectiveExtensionWithDot(extSource);
    final mime = lookupMimeType(FileUtils.stripImAppendedSuffix(extSource)) ?? '';

    // 是否远程文件：remote:// 前缀，或远程 tab 下本机不存在的服务器路径。
    // 远程文件交给外部应用必须先下载到本地（原生 chooser 只认真实本地文件）。
    final isRemotePath = path.startsWith('remote://') ||
        (activeTab.isRemote &&
            !path.startsWith('http') &&
            !_isPathOnLocalStorage(path) &&
            !File(path).existsSync());
    String? remoteServerPath;
    NetworkConnectionModel? remoteConn;
    if (isRemotePath) {
      remoteServerPath = path.startsWith('remote://')
          ? (path.contains('|') ? path.substring(path.indexOf('|') + 1) : path)
          : path;
      remoteConn = activeTab.remoteConnection;
    }

    final choice = await showOpenWithAppChoiceDialog(
      context,
      path,
      mimeType: mime.isEmpty ? null : mime,
    );
    if (choice == null || !context.mounted) return;

    if (choice.isNative) {
      if (choice.always) {
        await PreferencesService.saveDefaultOpenAction(ext, 'native');
      }
      final opened = await _tryOpenBuiltInDirectly(
        context,
        path,
        siblingPaths: siblingPaths,
        siblingNames: siblingNames,
      );
      if (!opened && context.mounted) {
        await _pickAndOpenBuiltInType(
          context,
          path,
          saveDefault: false,
          siblingPaths: siblingPaths,
          siblingNames: siblingNames,
        );
      }
      return;
    }

    // 外部应用：记住（始终）后按包名直达，否则仅此一次
    final pkg = choice.app!.packageName;
    if (choice.always) {
      await PreferencesService.saveDefaultOpenAction(ext, 'external:$pkg');
    }
    if (isRemotePath && remoteServerPath != null && remoteConn != null) {
      // ⚠️ 不能只看 lookupMimeType：rmvb/rm/asf/f4v 嗅探常为空或
      // application/*，漏判会让这些远程文件跌出流式分支走「未知格式」
      // 下载兜底（issue #114）。FileUtils.isVideo 已与分类页后缀表对齐，
      // 取并集兜底。
      final isMedia = mime.startsWith('video/') ||
          mime.startsWith('audio/') ||
          FileUtils.isVideo(extSource) ||
          FileUtils.isAudio(extSource);
      if (isMedia) {
        // 远程媒体三点菜单「打开方式」→ 外部流式播放，不下载（用户要求：
        // 点击打开=播放）。复用 openFile 媒体分支同一套流式链路：WebDAV 直连
        // URL 优先，其余协议起本地代理（已绑 anyIPv4，交外部时换 LAN IP）。
        RemoteClient? streamClient;
        RemoteClient? seekClient;
        try {
          streamClient = createRemoteClient(remoteConn);
          await streamClient.connect();
          // 音频外部打开必须走本地无认证反代：WebDAV 直连 URL 内嵌
          // user:pass@，VLC / 系统音乐等外部播放器不会把它转成 Basic Auth 头，
          // 拿到 401 → VLC 无响应 / 系统音乐一直转圈（2026-12-15 截图反馈）。
          // 视频直连已验证正常，保持不变；音频置 null 让下方启动本地反代。
          String? streamUrl = mime.startsWith('audio/')
              ? null
              : await streamClient.getStreamUrl(remoteServerPath);
          if (streamUrl == null) {
            int? fileSize;
            try {
              final size = await streamClient
                  .getFileSize(remoteServerPath)
                  .timeout(const Duration(seconds: 5));
              if (size > 0) fileSize = size;
            } catch (_) {}
            seekClient = createRemoteClient(remoteConn);
            await seekClient.connect();
            streamUrl = await RemoteStreamingService.instance.startStreaming(
              streamClient,
              remoteServerPath,
              p.basename(remoteServerPath),
              fileSize: fileSize,
              seekClient: seekClient,
            );
          }
          if (!context.mounted) return;
          await openRemoteStreamWithExternalApp(
            context,
            streamUrl,
            mimeType: mime,
            packageName: pkg,
            displayName: p.basename(remoteServerPath),
          );
        } catch (e) {
          if (_isRemoteCacheCancelled || e.toString().contains('Cancelled')) {
            return;
          }
          debugPrint('[showOpenWithSheet] 远程媒体流式启动失败，回退下载: $e');
          if (!context.mounted) return;
          await openRemoteFileWithExternalApp(
            context,
            remoteServerPath,
            mimeType: mime,
            packageName: pkg,
            connection: remoteConn,
          );
        }
      } else {
        // 远程非媒体（图片/文档/压缩包等）：下载到本地缓存后交外部应用。
        await openRemoteFileWithExternalApp(
          context,
          remoteServerPath,
          mimeType: mime,
          packageName: pkg,
          connection: remoteConn,
        );
      }
    } else {
      await openWithSystemChooser(path, packageName: pkg);
    }
  }

  /// 媒体分类页直达查看器/播放器之前的「打开方式」闸门。
  ///
  /// 分类页的视频/图片/音频 tile 直达内置查看器（为保留相册滑动浏览等体验，
  /// 不改走 openFile），但按需求这些类别**无默认时也要弹「打开方式」**：
  /// * 该扩展名已存过默认 → 直接按现状打开（返回 true，调用方继续推查看器）
  /// * 设置里开启「跳过打开方式对话框」 → 同上
  /// * 无默认且未跳过 → 弹统一「打开方式」弹窗：
  ///   - 本应用（+始终 则存默认）→ 返回 true 继续内置打开
  ///   - 外部应用（+始终 则存 `external:<包名>`）→ 按包名直达并返回 false
  /// * 用户取消弹窗 → 返回 false，什么都不做
  ///
  /// ⚠️ 仅支持本地路径（remote:// / http 的远程媒体无法交给外部应用，
  /// 直接返回 true 保持原有内置打开行为）。
  Future<bool> ensureOpenWithChoice(BuildContext context, String path) async {
    if (path.startsWith('remote://') ||
        path.startsWith('cryptremote://') ||
        path.startsWith('http')) {
      return true;
    }
    final ext = FileUtils.effectiveExtensionWithDot(path);
    final saved = PreferencesService.getDefaultOpenAction(ext);
    if (saved != null) {
      // 已记住外部应用：分类页直达也尊重外部默认（与 openFile 行为一致）
      if (saved.startsWith('external:')) {
        await openWithSystemChooser(
          path,
          packageName: saved.substring('external:'.length),
        );
        return false;
      }
      if (saved == 'external') {
        await openWithSystemChooser(path);
        return false;
      }
      return true; // 'native' 或具体内置类型：继续内置打开
    }
    if (_skipOpenWithDialog) return true;

    final choice = await showOpenWithAppChoiceDialog(context, path);
    if (choice == null || !context.mounted) return false;
    if (choice.isNative) {
      if (choice.always) {
        await PreferencesService.saveDefaultOpenAction(ext, 'native');
      }
      return true;
    }
    final pkg = choice.app!.packageName;
    if (choice.always) {
      await PreferencesService.saveDefaultOpenAction(ext, 'external:$pkg');
    }
    await openWithSystemChooser(path, packageName: pkg);
    return false;
  }

  /// 远程媒体（视频/音频）「打开方式」决策闸门（2026-12-15 用户要求：首次点击
  /// 或没有「始终记住」时都弹「打开方式」，与本地行为一致）。
  ///
  /// * 已存默认（`native` / `external:<pkg>`）→ 直达，不弹窗。
  /// * 设置里开了「跳过打开方式对话框」→ 本应用内置播放，不弹窗。
  /// * `forceNative`（用户从三点菜单选「本应用打开」）→ 内置播放，不弹窗。
  /// * 其余（首次 / 上次选了「仅此一次」）→ 弹统一「打开方式」：
  ///   - 本应用（+始终存 `native`）→ 内置流式播放；
  ///   - 外部应用（+始终存 `external:<pkg>`）→ 外部流式播放；
  ///   - 取消 → `shouldOpen=false`，什么都不做。
  ///
  /// [ext]：真实远程扩展名（存默认用）；[mime]：传给应用列表弹窗筛出可播应用。
  Future<({bool shouldOpen, String? action, String? pkg})>
      _decideRemoteMediaOpenAction(
    BuildContext context,
    String displayName,
    String ext,
    String mime, {
    required bool forceNative,
  }) async {
    if (forceNative) {
      return (shouldOpen: true, action: 'native', pkg: null);
    }
    final saved = PreferencesService.getDefaultOpenAction(ext);
    if (saved != null) {
      if (saved.startsWith('external:')) {
        return (
          shouldOpen: true,
          action: 'external',
          pkg: saved.substring('external:'.length),
        );
      }
      if (saved == 'external') {
        return (shouldOpen: true, action: 'external', pkg: null);
      }
      return (shouldOpen: true, action: 'native', pkg: null);
    }
    if (_skipOpenWithDialog) {
      return (shouldOpen: true, action: 'native', pkg: null);
    }

    final choice = await showOpenWithAppChoiceDialog(
      context,
      displayName,
      mimeType: mime,
    );
    if (choice == null || !context.mounted) {
      return (shouldOpen: false, action: null, pkg: null);
    }
    if (choice.isNative) {
      if (choice.always) {
        await PreferencesService.saveDefaultOpenAction(ext, 'native');
      }
      return (shouldOpen: true, action: 'native', pkg: null);
    }
    final pkg = choice.app!.packageName;
    if (choice.always) {
      await PreferencesService.saveDefaultOpenAction(ext, 'external:$pkg');
    }
    return (shouldOpen: true, action: 'external', pkg: pkg);
  }

  /// 按指定内置类型（text/audio/video/image）以应用内查看器/播放器打开文件
  Future<void> _openBuiltInByType(
    BuildContext context,
    String path,
    String type, {

    /// 调用方已知的同目录图片列表（加密目录 / 保险箱沙盒 / 远程加密目录）。
    /// ⚠️ 必须透传：`_siblingImagePathsInCurrentTab` 只认 `activeTab.currentFiles`，
    /// 而加密浏览页的条目根本不在浏览页标签的列表里 ⇒ 丢弃它等于「打开后只有 1 张」。
    List<String>? siblingPaths,
    List<String>? siblingNames,
  }) async {
    // 「是否按远程占位文件交给播放器」：只有**远程标签页下的远程路径**才需要播放器等缓存落盘。
    // ⚠️ 不能单看 `activeTab.isRemote`：用户停在远程标签页时，「最近」页 / 分类页 / 收藏夹 /
    // 全局搜索等入口传进来的仍是**本地绝对路径**；误标 isRemote 会让播放器进入
    // 「等待下载完成」的轮询（video_player_screen.dart:428 / audio_player_screen.dart:389），
    // 而那个下载永远不会发生 ⇒ 本地音视频一直「缓存中」/ 黑屏（用户反馈的
    // 「视频和音频都是缓存/加载错误」）。本地存储卷上、或本机确实存在的文件一律按本地处理。
    final isRemotePlaceholder =
        activeTab.isRemote &&
        !_isPathOnLocalStorage(path) &&
        !File(path).existsSync();
    switch (type) {
      case 'text':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TextEditorScreen(filePath: path)),
        );
        break;
      case 'image':
        final decPath = await _decryptCryptFileIfNeeded(path);
        final isStream = decPath.startsWith('http://127.0.0.1');
        // 同 _tryOpenBuiltInDirectly：列表按**原始路径**收集，加密条目再由
        // displayPathResolver 在查看器里逐张解密。
        // 调用方（加密目录浏览页）已给出列表时优先用它：这类条目不在
        // `activeTab.currentFiles` 里，自己收集必然拿到 null ⇒ 退化成单张、
        // 不能左右滑（沙盒加密图片的历史症状）。
        final provided = siblingPaths != null && siblingPaths.isNotEmpty;
        final siblingImages = provided
            ? CryptImageSiblings(
                _withCurrentReplaced(siblingPaths, path, decPath),
                siblingNames ?? const [],
              )
            : _siblingImagePathsInCurrentTab(path, currentDisplayPath: decPath);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ImageViewerScreen(
              imagePath: decPath,
              streamUrl: isStream ? decPath : null,
              siblingPaths: siblingImages?.paths,
              siblingNames: siblingImages?.names,
            ),
          ),
        );
        break;
      case 'video':
        // 远程标签页且文件未在本地缓存：启动流式播放
        if (activeTab.isRemote &&
            activeTab.remoteClient != null &&
            !File(path).existsSync()) {
          final streamUrl = await _setupRemoteMediaStream(path);
          if (streamUrl != null && context.mounted) {
            final conn = activeTab.remoteConnection;
            if (conn != null) {
              // 同目录视频作为播放列表（列目录失败时自动退化为单文件播放）
              await _openRemoteMediaWithPlaylist(
                context,
                streamUrl: streamUrl,
                connectionId: conn.id,
                remotePath: path,
                listClient: activeTab.remoteClient!,
                isVideo: true,
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      VideoPlayerScreen(videoPath: streamUrl, isRemote: true),
                ),
              );
            }
            break;
          }
          // 流式失败，回退：下载到本地缓存后播放
          if (context.mounted) {
            final localPath = await _downloadRemoteFileToCache(path);
            if (localPath != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoPlayerScreen(
                    videoPath: localPath,
                    playlist: [localPath],
                    initialIndex: 0,
                    isRemote: true,
                  ),
                ),
              );
              break;
            }
          }
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(
              videoPath: path,
              playlist: [path],
              initialIndex: 0,
              isRemote: isRemotePlaceholder,
            ),
          ),
        );
        break;
      case 'audio':
        // 远程标签页且文件未在本地缓存：启动流式播放
        if (activeTab.isRemote &&
            activeTab.remoteClient != null &&
            !File(path).existsSync()) {
          final streamUrl = await _setupRemoteMediaStream(path);
          if (streamUrl != null && context.mounted) {
            final conn = activeTab.remoteConnection;
            if (conn != null) {
              // 同目录音频作为播放队列（列目录失败时退化为单曲播放）
              await _openRemoteMediaWithPlaylist(
                context,
                streamUrl: streamUrl,
                connectionId: conn.id,
                remotePath: path,
                listClient: activeTab.remoteClient!,
                isVideo: false,
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AudioPlayerScreen(
                    audioPath: streamUrl,
                    title: p.basenameWithoutExtension(path),
                    isRemote: true,
                  ),
                ),
              );
            }
            break;
          }
          // 流式失败，回退：下载到本地缓存后播放
          if (context.mounted) {
            final localPath = await _downloadRemoteFileToCache(path);
            if (localPath != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AudioPlayerScreen(
                    audioPath: localPath,
                    title: p.basenameWithoutExtension(path),
                    isRemote: true,
                  ),
                ),
              );
              break;
            }
          }
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AudioPlayerScreen(
              audioPath: path,
              title: p.basename(path),
              isRemote: isRemotePlaceholder,
            ),
          ),
        );
        break;
      default:
        // 兜底：以文本方式打开
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TextEditorScreen(filePath: path)),
        );
    }
  }

  /// 通过系统选择器（Intent.createChooser）打开文件或 URL
  /// 支持本地文件路径和 HTTP(S) URL（远程流式播放）
  static const _platformChannel = MethodChannel(
    'com.sequl.zenfile/root_shizuku',
  );

  /// 列出远程目录中与当前文件同类型的媒体文件，构建播放列表。
  ///
  /// 返回 `(playlist, titles, initialIndex)`，条目路径统一为
  /// `remote://{connId}|{远程路径}`（与分类页/自定义远程扫描保持一致），
  /// 播放器切换时按需解析（`VideoPlayerScreen._resolveRemotePath`）。
  /// 无法构建时返回 null（调用方降级为单文件播放）。
  ///
  /// 取列表的顺序：
  /// 1. **优先用当前标签页已加载的 [currentFiles]**——但必须先确认里面**确实含当前
  ///    这个文件**（证明它就是同一个目录）。从远程浏览页点开的视频走这条：列表与
  ///    用户眼前看到的文件完全一致，且零额外请求（FTP 目录 LIST 很慢，多一次往返
  ///    会让播放器迟迟打不开）。
  /// 2. 缓存不适用（用户从分类页/自定义远程扫描等外部入口打开）→ 才做**真实 LIST**，
  ///    拿服务器当前内容，不受过期缓存影响。
  ///
  /// 筛选/排序/下标计算见 [selectRemoteMediaFiles] 等纯函数。
  Future<(List<String>, List<String>, int)?> _buildRemoteMediaPlaylist({
    required RemoteClient client,
    required String connectionId,
    required String remotePath,
    required bool isVideo,
  }) async {
    var files = <RemoteMediaCandidate>[];

    // 1) 页面缓存（仅当能证明缓存就是当前文件所在目录时使用）
    final cached = selectRemoteMediaFiles(
      activeTab.currentFiles.map(
        (f) => (path: f.path, name: f.name, isDirectory: f.isDirectory),
      ),
      isVideo: isVideo,
    );
    if (cached.any((f) => f.path == remotePath)) {
      files = cached;
    }

    // 2) 缓存不适用：真实 LIST
    if (files.isEmpty) {
      try {
        final parent = p.dirname(remotePath);
        final entries = await client.listDirectory(parent);
        files = selectRemoteMediaFiles(
          entries.map(
            (e) => (path: e.path, name: e.name, isDirectory: e.isDirectory),
          ),
          isVideo: isVideo,
        );
      } catch (e) {
        debugPrint('构建远程播放列表失败（列目录异常）: $e');
      }
    }

    if (files.isEmpty) return null;
    return (
      buildRemotePlaylistPaths(connectionId, files),
      files.map((f) => f.name).toList(),
      remotePlaylistIndexOf(files, remotePath),
    );
  }

  /// 远程**视频 / 音频**打开的统一入口。
  ///
  /// 为什么要收敛成一个函数：本项目的「打开远程媒体」入口分支极多 —— 远程浏览页的
  /// WebDAV 直连 / 本地代理两条子分支、`remote://` 前缀（分类页、自定义远程扫描）的
  /// 两条子分支、`_openBuiltInByType` 的 video 分支……历史上已多次出现「只改了一处、
  /// 其余入口照旧」的漏改。视频与音频共用同一套「建列表 → 打开」流程，就不会再漏。
  ///
  /// - 视频 → [VideoPlayerScreen]，playlist 为同目录视频；
  /// - 音频 → [AudioPlayerScreen]，队列用**手工构造的 SongModel** 表达同目录音频
  ///   （规则见 `buildRemoteAudioSongMaps`：`_data` 同样填 `remote://{connId}|{path}`，
  ///   播放器既有的 `_resolveRemotePath` 会在切歌时按需建流，播放器侧无需改动）。
  ///
  /// [streamUrl] 当前文件的播放地址（WebDAV 直连 HTTP URL 或本地代理 URL）；
  /// [remotePath] 当前文件在服务器上的真实路径；[listClient] 用于列目录，
  /// 应传标签页自身已连接的 client（不要用正在推流的 client）。
  /// 列表构建失败时退化为单文件播放，绝不影响「能打开」这件事。
  Future<void> _openRemoteMediaWithPlaylist(
    BuildContext context, {
    required String streamUrl,
    required String connectionId,
    required String remotePath,
    required RemoteClient listClient,
    required bool isVideo,
    String? title,
  }) async {
    final pl = await _buildRemoteMediaPlaylist(
      client: listClient,
      connectionId: connectionId,
      remotePath: remotePath,
      isVideo: isVideo,
    );
    if (!context.mounted) return;

    if (isVideo) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(
            videoPath: streamUrl,
            playlist: pl?.$1,
            playlistTitles: (pl == null || pl.$2.isEmpty) ? null : pl.$2,
            initialIndex: pl?.$3 ?? 0,
            isRemote: true,
          ),
        ),
      );
      return;
    }

    // 音频：把同目录音频装成 SongModel 队列（构建失败时传 null → 播放器退化为单曲）
    final songMaps = pl == null
        ? const <Map<String, dynamic>>[]
        : buildRemoteAudioSongMaps(pl.$1, pl.$2);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AudioPlayerScreen(
          audioPath: streamUrl,
          title: title ?? p.basenameWithoutExtension(remotePath),
          allSongs: songMaps.isEmpty
              ? null
              : songMaps.map((m) => SongModel(m)).toList(),
          initialIndex: pl?.$3 ?? 0,
          isRemote: true,
        ),
      ),
    );
  }

  /// 为远程文件启动流式播放，返回播放 URL。
  /// WebDAV 优先走直连 HTTP 流式（libmpv 原生 Range 请求，流畅不卡顿），
  /// FTP/SFTP 等走本地代理服务器（边下载边推流）。
  /// 失败时返回 null，调用方应回退到下载模式。
  Future<String?> _setupRemoteMediaStream(String remotePath) async {
    try {
      final conn = activeTab.remoteConnection;
      if (conn == null) return null;

      // 优先尝试 WebDAV 直连流式 URL（libmpv 原生 HTTP Range 请求，与正常扩展名文件一致）
      final directClient = createRemoteClient(conn);
      try {
        final streamUrl = await directClient.getStreamUrl(remotePath);
        if (streamUrl != null) {
          debugPrint('_setupRemoteMediaStream: 使用直连流式 URL');
          return streamUrl;
        }
      } finally {
        // getStreamUrl 不需要 connect，但创建了 client 需要断开以防泄漏
        try {
          await directClient.disconnect();
        } catch (_) {}
      }

      // 非 HTTP 流协议（FTP/SFTP 等）：通过本地代理服务器
      final fileItem = currentFiles
          .where((f) => f.path == remotePath)
          .firstOrNull;
      final knownSize = (fileItem != null && fileItem.size > 0)
          ? fileItem.size
          : null;

      final downloadClient = createRemoteClient(conn);
      await downloadClient.connect();
      final seekClient = createRemoteClient(conn);
      await seekClient.connect();

      final proxyUrl = await RemoteStreamingService.instance.startStreaming(
        downloadClient,
        remotePath,
        p.basename(remotePath),
        fileSize: knownSize,
        seekClient: seekClient,
      );
      return proxyUrl;
    } catch (e) {
      debugPrint('_setupRemoteMediaStream 失败: $e');
      return null;
    }
  }

  /// 下载远程文件到本地缓存，返回本地路径。
  /// 失败时返回 null。
  Future<String?> _downloadRemoteFileToCache(String remotePath) async {
    try {
      final remoteClient = activeTab.remoteClient;
      if (remoteClient == null) return null;
      final cacheDir = Directory('/storage/emulated/0/ZenFile');
      if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
      final cachePath = p.join(cacheDir.path, p.basename(remotePath));
      if (!File(cachePath).existsSync()) {
        await remoteClient.downloadFile(remotePath, cachePath, (progress) {});
      }
      return cachePath;
    } catch (e) {
      debugPrint('_downloadRemoteFileToCache 失败: $e');
      return null;
    }
  }

  /// 把远程文件完整下载到本地缓存目录并返回本地路径。
  /// 与「exists 就跳过」不同：先删除可能残留的半截/损坏文件，下载后校验
  /// 「文件存在 + 非空 + 大小与远程一致（若可获取）」，不一致则删除重试一次；
  /// 仍失败抛出明确异常——绝不再把坏文件交给系统安装器/压缩包查看器（会导致解析出错）。
  /// [client] 已连接的远程客户端；[remotePath] 远程路径；[fileName] 缓存文件名。
  /// 下载远程文件到本地缓存并校验完整性（供打开 / 安装远程文件使用）。
  ///
  /// 传入 [progressContext] 时弹出一个可取消的下载进度弹窗（文件名 + 百分比
  /// / 已下载字节 + 取消按钮）。此前打开远程 .apk（100~200 MB，尤其移动网络
  /// / VPN 下）全程无任何提示，用户会误以为点击没生效（Issue #83 反馈）。
  /// 小文件弹窗一闪而过，属可接受代价；取消后删除半截缓存并抛出 Cancelled。
  /// 取消远程缓存下载时置位：catch 里静音报错 SnackBar（手动取消不是错误，
  /// 不该再弹红色提示惊扰用户）。
  bool _isRemoteCacheCancelled = false;

  Future<String> _downloadRemoteFileVerified(
    RemoteClient client,
    String remotePath,
    String fileName, {
    BuildContext? progressContext,
  }) async {
    // 上一次下载取消后 isCancelled 残留在客户端（及连接池）上，再次点击
    // 同一个 .apk 会立刻失败并报「本地 0 字节」（Issue #83 用户反馈）。
    // 进入下载前统一重置；已经取消过的客户端还要断开重连，清掉连接池里的
    // 半截会话。
    client.resetCancel();
    if (client.isCancelled) {
      try {
        await client.disconnect();
      } catch (_) {}
      try {
        await client.connect();
      } catch (_) {}
    }

    final cacheDir = Directory('/storage/emulated/0/ZenFile');
    if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
    final cachePath = p.join(cacheDir.path, fileName);

    // 清除可能的残留损坏文件（旧版本的半截下载会让 exists 判断误以为已就绪）
    if (File(cachePath).existsSync()) {
      try {
        await File(cachePath).delete();
      } catch (_) {}
    }

    // 总大小优先取当前目录列表（远程 tab 已 LIST 过的条目）；getFileSize
    // 走网络且部分服务器不支持，取不到时弹窗会卡在「0 B」不动——目录列表
    // 兜底让总大小与实时字节从一开始就可见（Issue #83 用户反馈）。
    int? remoteSize;
    final listedItem = currentFiles
        .where((f) => f.path == remotePath || f.name == fileName)
        .firstOrNull;
    if (listedItem != null && listedItem.size > 0) {
      remoteSize = listedItem.size;
    } else {
      try {
        remoteSize = await client
            .getFileSize(remotePath)
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        remoteSize = null;
      }
    }

    // —— 进度弹窗（可取消）——
    ValueNotifier<double>? progressNotifier;
    ValueNotifier<int>? bytesNotifier;
    ProgressDialogHandle? dialogHandle;
    _isRemoteCacheCancelled = false;
    var downloadCancelled = false;
    if (progressContext != null && progressContext.mounted) {
      progressNotifier = ValueNotifier<double>(-1); // -1 = 总大小未知（不定态）
      bytesNotifier = ValueNotifier<int>(0);
      dialogHandle = ProgressDialogHandle();
      showDialog(
        context: progressContext,
        barrierDismissible: false,
        builder: (dialogContext) {
          dialogHandle?.attach(dialogContext);
          // builder 内捕获局部引用：关闭动画期间外层变量可能已被置 null，
          // 直接用 `progressNotifier!` 会在 150ms 关闭动画里撞 Null check
          // 闪灰屏（ErrorWidget）。
          final pNotifier = progressNotifier!;
          final bNotifier = bytesNotifier!;
          final l10n = L10n.of(dialogContext);
          return PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(l10n.remote_download_progress),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<double>(
                    valueListenable: pNotifier,
                    builder: (_, prog, __) => LinearProgressIndicator(
                      value: prog < 0 ? null : prog.clamp(0.0, 1.0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: bNotifier,
                    builder: (_, bytes, __) {
                      final totalStr = (remoteSize != null && remoteSize > 0)
                          ? ' / ${FileUtils.formatBytes(remoteSize, 1)}'
                          : '';
                      return Text(
                        pNotifier.value >= 0
                            ? '${(pNotifier.value * 100).toStringAsFixed(1)}%  ·  '
                                  '${FileUtils.formatBytes(bytes, 1)}$totalStr'
                            : '${FileUtils.formatBytes(bytes, 1)}$totalStr',
                        style: Theme.of(dialogContext).textTheme.bodySmall,
                      );
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    downloadCancelled = true;
                    _isRemoteCacheCancelled = true;
                    client.cancel();
                    // 立即关弹窗：等 finally 的 closeDialog 要等下载循环
                    // 收尾（断连等），取消后多挂几秒体验很差。
                    dialogHandle?.close();
                    dialogHandle = null;
                  },
                  child: Text(l10n.ui_cancel),
                ),
              ],
            ),
          );
        },
      );
    }

    void closeDialog() {
      dialogHandle?.close();
      dialogHandle = null;
      // 不在这里同步 dispose 通知器：AlertDialog 关闭自带约 150ms 退场动画，
      // 动画期间 ValueListenableBuilder 仍在监听，同步 dispose 会撞
      // 「disposed 后仍被监听」直接灰屏（ErrorWidget）。置 null 交由 GC 回收。
      progressNotifier = null;
      bytesNotifier = null;
    }

    try {
      for (int attempt = 0; attempt < 2; attempt++) {
        // 重试前重置取消标志并重建连接：上次尝试可能已把客户端置为取消态，
        // 不重置的话第二次尝试会立刻失败。
        if (attempt > 0 && !downloadCancelled) {
          client.resetCancel();
          try {
            await client.disconnect();
          } catch (_) {}
          try {
            await client.connect();
          } catch (_) {}
        }
        try {
          await client.downloadFile(remotePath, cachePath, (progress) {
            // 实时字节直接读缓存文件大小：部分协议 progress 抖动或
            // fileSize 为 null 时仍能显示真实进度，避免卡在「0 B」。
            int currentBytes = 0;
            try {
              final f = File(cachePath);
              if (f.existsSync()) currentBytes = f.lengthSync();
            } catch (_) {}

            if (remoteSize != null && remoteSize > 0) {
              final estBytes = (progress * remoteSize).round();
              final actualBytes = currentBytes > 0 ? currentBytes : estBytes;
              bytesNotifier?.value = actualBytes;
              progressNotifier?.value = progress > 0
                  ? progress
                  : (actualBytes / remoteSize).clamp(0.0, 1.0);
            } else {
              progressNotifier?.value = progress;
              if (currentBytes > 0) {
                bytesNotifier?.value = currentBytes;
              }
            }
          });
        } catch (e) {
          debugPrint('远程文件下载失败(尝试${attempt + 1}): $e');
        }
        if (downloadCancelled) {
          // 用户取消：清理半截缓存并中止（不再重试）。
          try {
            await File(cachePath).delete();
          } catch (_) {}
          throw Exception('Cancelled');
        }
        final f = File(cachePath);
        if (await f.exists()) {
          final sz = await f.length();
          bytesNotifier?.value = sz;
          final ok =
              sz > 0 &&
              (remoteSize == null || remoteSize <= 0 || sz == remoteSize);
          if (ok) return cachePath;
        }
        // 校验失败：删除后重试
        try {
          await File(cachePath).delete();
        } catch (_) {}
      }

      if (downloadCancelled) throw Exception('Cancelled');
      final finalSize = File(cachePath).existsSync()
          ? await File(cachePath).length()
          : 0;
      throw Exception(
        '远程文件下载不完整（本地 ${finalSize} 字节'
        '${remoteSize != null && remoteSize > 0 ? ' / 远程 $remoteSize 字节' : ''}），无法打开',
      );
    } finally {
      closeDialog();
    }
  }

  /// [packageName]：非空 = 直接用「始终」记住的默认应用打开（应用内自主记忆，
  /// 不依赖系统解析器——裸 ACTION_VIEW 会被系统预置的默认应用直接接管，视频/
  /// 音频/图片尤甚）。原生侧按包名直开；失败（如应用已被卸载）自动回退系统选择器。
  Future<void> openWithSystemChooser(
    String path, {
    String? mimeType,
    String? packageName,
    String? mediaTitle,
  }) async {
    // IM 追加后缀（`app.apk.1`）也要给出正确的系统 MIME，否则系统选择器认不出。
    final mime =
        mimeType ??
        lookupMimeType(FileUtils.stripImAppendedSuffix(path)) ??
        '*/*';
    // 系统选择器是原生 UI，拿不到「应用内语言」（该语言只作用于 Flutter 层），
    // 标题必须由这里传入，否则永远是硬编码中文。取不到 context 时传 null，
    // 由系统使用自带的本地化标题兜底。
    final chooserCtx = navigatorKey.currentContext;
    Future<void> invoke(String? pkg) =>
        _platformChannel.invokeMethod('openWithChooser', {
          'path': path,
          'mimeType': mime,
          if (pkg != null) 'packageName': pkg,
          if (chooserCtx != null) 'title': L10n.of(chooserCtx).open_with_title,
          if (mediaTitle != null && mediaTitle.isNotEmpty)
            'mediaTitle': mediaTitle,
        });
    try {
      await invoke(packageName);
    } catch (e) {
      debugPrint(
        '[openWithSystemChooser] $path (${packageName ?? 'chooser'}): $e',
      );
      if (packageName != null) {
        // 记住的应用已不可用（卸载/停用等）：回退系统选择器，别让文件打不开
        try {
          await invoke(null);
        } catch (_) {}
      }
    }
  }

  /// 把本地流代理 URL（http://127.0.0.1:port/...）转换为外部应用可跨进程访问的
  /// 本机 LAN IP URL。代理已改绑 [InternetAddress.anyIPv4]，故 LAN IP 可达。
  ///
  /// * WebDAV 直连 URL（http(s)://user:pass@host/path）：host 非 127.0.0.1，原样返回。
  /// * 本地代理 URL：host 换成本机 LAN IP（优先 wlan，其次任一非回环 IPv4）。
  /// * 取不到 LAN IP（极端：仅移动数据且无 wlan）：原样返回，外部大概率打不开，
  ///   但保持行为不崩溃；内置播放器仍用 127.0.0.1 不受影响。
  Future<String> _externalStreamUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final host = uri.host.toLowerCase();
    if (host != '127.0.0.1' && host != 'localhost' && host != '::1') {
      return url; // 直连 URL，外部可达
    }
    final ips = await LanClient.getLocalIps();
    if (ips.isEmpty) return url;
    return uri.replace(host: ips.first).toString();
  }

  /// 远程**媒体**文件交给外部应用「流式播放」的入口（2026-12-15 用户明确要求：
  /// 点击打开=播放，不是保存，故绝不下载到本地）。
  ///
  /// 原生 openWithChooser 对 http(s):// URL 直接 ACTION_VIEW —— 外部播放器
  /// （VLC / MX Player 等）本就支持流式 URL。本地代理 URL 经 [_externalStreamUrl]
  /// 换成本机 LAN IP 后即可跨进程访问。
  ///
  /// [streamUrl]：已启动的流式 URL —— WebDAV 直连（带认证）或本地代理 127.0.0.1。
  /// [packageName]：已记住的「始终」应用包名，非空时直达。
  Future<void> openRemoteStreamWithExternalApp(
    BuildContext context,
    String streamUrl, {
    required String mimeType,
    String? packageName,
    String? displayName,
  }) async {
    final externalUrl = await _externalStreamUrl(streamUrl);
    debugPrint('[远程外部流式] ${WebdavDebugLog.mask(streamUrl)} -> '
        '${WebdavDebugLog.mask(externalUrl)} mime=$mimeType pkg=$packageName');
    await openWithSystemChooser(
      externalUrl,
      mimeType: mimeType,
      packageName: packageName,
      // 本地反代 URL 是 /stream.mp3，不带真实文件名；传给外部播放器显示正确
      // 标题（VLC 认 "title"，Android 标准 extra 是 EXTRA_TITLE）。
      mediaTitle: displayName,
    );
  }

  /// 远程文件交给外部应用打开的统一入口。
  ///
  /// 原生层的 openWithChooser 只认三类 path：http(s)://、content://、**真实存在的本地
  /// 文件路径**。远程服务器路径（/Tencent/...）本机不存在、本地代理流 URL
  /// （http://127.0.0.1:port）跨进程不可达 —— 直接交给 chooser 必然失败
  /// （2026-12-15 用户反馈：远程图片/视频/音频选外部应用打不开）。
  /// 因此统一先下载到本应用缓存目录，再把**本地文件**交给外部应用。
  ///
  /// [remotePath]：远程服务器上的真实路径（用于下载与扩展名判定）。
  /// [mimeType]：按远程真实文件名解析出的 MIME（外部应用据此匹配 intent filter）。
  /// [packageName]：已记住的「始终」应用包名，非空时直达。
  /// [connection]：连接对象；为空时从 activeTab.remoteConnection 兜底。
  Future<void> openRemoteFileWithExternalApp(
    BuildContext context,
    String remotePath, {
    required String mimeType,
    String? packageName,
    NetworkConnectionModel? connection,
  }) async {
    final conn = connection ?? activeTab.remoteConnection;
    if (conn == null) return;
    RemoteClient? client;
    try {
      client = createRemoteClient(conn);
      await client.connect();
      final fileName = p.basename(remotePath);
      final localPath = await _downloadRemoteFileVerified(
        client,
        remotePath,
        fileName,
        progressContext: context,
      );
      if (!context.mounted) return;
      await openWithSystemChooser(
        localPath,
        mimeType: mimeType,
        packageName: packageName,
      );
    } catch (e) {
      if (_isRemoteCacheCancelled || e.toString().contains('Cancelled')) return;
      debugPrint('[openRemoteFileWithExternalApp] 下载/外部打开失败: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).e26(e))),
        );
      }
    } finally {
      try {
        await client?.disconnect();
      } catch (_) {}
    }
  }

  /// 查询可打开 [path] 的外部应用列表（第三方在前、系统应用在后，标签升序）。
  ///
  /// 若 [preferredPackage]（上次「仅此一次」选中的外部应用）仍可打开该文件，
  /// 则将其排到最顶部、本应用排到第二行，方便快速再次选择；否则本应用仍排第一。
  Future<List<ExternalOpenWithApp>> getExternalOpenWithApps(
    String path, {
    String? mimeType,
    String? preferredPackage,
  }) async {
    try {
      final mime =
          mimeType ??
          lookupMimeType(FileUtils.stripImAppendedSuffix(path)) ??
          '*/*';
      final raw = await _platformChannel.invokeMethod<List<dynamic>>(
        'getOpenWithApps',
        {'mimeType': mime, 'path': path},
      );
      if (raw == null) return const <ExternalOpenWithApp>[];
      final apps = raw
          .map((e) => ExternalOpenWithApp.fromMap(e))
          .whereType<ExternalOpenWithApp>()
          .toList();
      final prefIdx = preferredPackage == null
          ? -1
          : apps.indexWhere(
              (a) => !a.isSelf && a.packageName == preferredPackage);
      if (prefIdx > 0) {
        final preferred = apps.removeAt(prefIdx);
        apps.insert(0, preferred);
        final selfIdx = apps.indexWhere((a) => a.isSelf);
        if (selfIdx > 1) {
          final self = apps.removeAt(selfIdx);
          apps.insert(1, self);
        }
      }
      return apps;
    } catch (e) {
      debugPrint('[getExternalOpenWithApps] $e');
      return const <ExternalOpenWithApp>[];
    }
  }

  // ───────────────────────────────────────────────────────────────────
  // 加密会话闸门 + 加密感知文件操作（Issue 1：原地加密文件可重命名/复制/移动/删除，
  // 明文 ↔ 密文之间自动加解密；执行前需通过保险箱会话解锁闸门）
  // ───────────────────────────────────────────────────────────────────

  /// 返回可用于弹窗的 [BuildContext]（优先用调用方传入的，否则用全局 navigatorKey）。
  BuildContext? _gateContext(BuildContext? context) =>
      context ?? navigatorKey.currentContext;

  /// 本地路径是否触达加密内容，需要会话解锁闸门（远程路径忽略）。
  Future<bool> _needsLocalCryptAccess(String path) async {
    if (path.startsWith('remote://') || path.startsWith('http')) return false;
    // 受限目录（其它应用 Android/{data,obb}）在 app 进程里连 stat 都会被
    // FUSE 拒绝（errno 13），下面第一句 File(path).exists() 直接抛异常 →
    // openFile 在建立临时副本之前就中断，表现为「点击文件毫无反应」。
    // 加密挂载点不可能建在受限区，直接按明文放行；真实读写由 openFile 的
    // 受限临时副本链路负责。
    if (_isRestrictedAndroidPath(path)) return false;
    // ⚠️ 顺序至关重要：必须先判「真实存在且非加密的本地明文文件」。
    // 原地加密会把父目录（甚至存储根目录）登记进「加密目录登记表」，
    // _appendRecordedDirMounts 据此构造的挂载点 containsPath 会命中该目录下
    // **所有**路径；若先查挂载点，任何普通明文文件都会被误判成加密内容 →
    // 打开任意文件都弹「保险箱解锁」（回归 bug）。
    // 密文文件的虚拟路径在磁盘上并不存在，不会命中此短路，仍会走下方闸门。
    if (await File(path).exists() && !await _isEncryptedPhysicalFile(path)) {
      return false;
    }
    await _ensureCryptMountsLoaded();
    if (_findCryptMountForBrowse(path) != null) return true;
    if (await _ephemeralMountForDir(p.dirname(path)) != null) return true;
    if (await _ancestorCryptMountFor(path) != null) return true;
    if (await _isEncryptedPhysicalFile(path)) return true;
    return false;
  }

  /// 加密相关操作前的会话解锁闸门。
  ///
  /// 返回 `true`=已解锁可继续；`false`=用户取消。无可用 context 时保守放行
  /// （理论上调用方总能提供 context 或全局 navigatorKey 可用）。
  Future<bool> _ensureVaultSession(BuildContext? context) async {
    final ctx = _gateContext(context);
    if (ctx == null) return true;
    return requireVaultSessionUnlock(ctx);
  }

  /// 解析本地路径的加密上下文。
  ///
  /// 返回：`(mount 挂载点, physical 磁盘真实物理路径, isEncrypted 是否加密实体,
  /// isDirectory 是否目录)`。挂载点为 null 且 isEncrypted 为 false 表示普通明文。
  Future<
    ({
      CryptMountPoint? mount,
      String physical,
      bool isEncrypted,
      bool isDirectory,
    })
  >
  _analyzeCryptSource(String path) async {
    // 受限路径（其它应用的 Android/{data,obb}）短路：app 进程的 Dart IO 连
    // stat 都会被 FUSE 拒绝（`PathAccessException: Exists failed`），下面每一步
    // 加密判定都跑不动 —— 而本函数在删除/重命名链路上**位于 try 之外**，
    // 一抛就直接冒泡成「操作失败」。且加密挂载点只可能建在用户可控目录，
    // 不会落在受限区，直接按「明文、无挂载点」返回即可（真实读写由上游的
    // 受限旁路通道负责）。isDirectory 用受限通道探测，取不到按文件处理。
    if (_isRestrictedAndroidPath(path)) {
      return (
        mount: null,
        physical: path,
        isEncrypted: false,
        isDirectory:
            await typeViaRestrictedVariants(path) ==
            FileSystemEntityType.directory,
      );
    }
    await _ensureCryptMountsLoaded();
    CryptMountPoint? mount = _findCryptMountForBrowse(path);
    // 普通明文文件（不在任何加密挂载点内、且确实非加密）：无需加密处理。
    if (mount == null &&
        await File(path).exists() &&
        !await _isEncryptedPhysicalFile(path)) {
      final isDir = await FileSystemEntity.isDirectory(path);
      return (
        mount: null,
        physical: path,
        isEncrypted: false,
        isDirectory: isDir,
      );
    }
    mount ??= await _ephemeralMountForDir(p.dirname(path));
    mount ??= await _ancestorCryptMountFor(path);
    String physical = path;
    if (mount != null) {
      physical = await mount.resolvePhysicalPath(path);
    } else if (await _isEncryptedPhysicalFile(path)) {
      mount = await _buildMasterMountFor(p.dirname(path));
      if (mount != null) physical = await mount.resolvePhysicalPath(path);
    }
    final isDir = await FileSystemEntity.isDirectory(physical);
    // 目录是否密文同样只能看磁盘事实，不能用 `physical != path` 判断：
    // 原地加密目录**会把目录名换成密文名**，但挂载点根（容器）不换名，
    // 两种情形下 `physical` 都可能等于 `path`，旧写法会把「从仍加密的文件夹里
    // 复制子文件夹出去」误判成明文，用户拿到的是密文文件。
    //
    // ⚠️ 源方向用 [CryptOperations.dirNeedsCryptTransfer]（"目录里有密文"也算），
    // 与目标方向的 [CryptOperations.isDirectoryStillEncrypted]（只看目录名）
    // 是**两个不同语义**：解密传输是逐条处理的，明文条目原样复制，不存在
    // 「把用户文件静默加密」的风险；反过来若源方向也只看目录名，从「夹带密文
    // 文件的普通目录」复制出去的密文文件会原样落到明文目标，往加密目录里复制
    // 时还会走「整目录加密」分支把已有密文二次加密。
    final isEncrypted =
        mount != null &&
        (isDir
            ? await CryptOperations.dirNeedsCryptTransfer(
                physical,
                mount: mount,
              )
            : await _isEncryptedPhysicalFile(physical));
    return (
      mount: mount,
      physical: physical,
      isEncrypted: isEncrypted,
      isDirectory: isDir,
    );
  }

  /// 解析目标目录的加密上下文（[folder] 为虚拟目录路径）。
  ///
  /// ⚠️ 只有目标目录**当前确实是加密目录实体**时才返回挂载点，否则一律返回
  /// `(null, folder)` 按明文目标处理：
  /// - 解析出的物理路径 ≠ 虚拟路径 ⇒ 该目录在磁盘上的真实名字是密文名
  ///   （`resolvePhysicalPath` 只在磁盘上确实存在那个密文路径时才会给出不同结果，
  ///   这里再用 `exists` 复核，避免后缀/编码不一致时按密文写进不存在的路径）；
  /// - 解析结果就是它自己时（挂载点根 / 普通目录），交给
  ///   [CryptOperations.isDirectoryStillEncrypted] 按磁盘事实判定。
  ///
  /// 绝不能沿用「是挂载点根就继续加密」「目录里有密文就继续加密」这类信号：
  /// 前者会让**已解密的目录**继续加密新文件；后者会让「文件夹里只躺着一个密文
  /// 文件」的普通文件夹（用户只原位加密了其中一个文件、或从别处拷来一个密文
  /// 文件）把新复制/剪切进来的文件**静默加密**（用户反馈的 bug）。
  ///
  /// 挂载点查找与浏览层 [loadDirectory] 对齐（持久化挂载点 → 目录内确有密文 →
  /// 逐级上溯祖先）：加密目录里的子路径是**虚拟路径**，磁盘上并不存在，
  /// 少了祖先兜底会把「往加密目录里粘贴」当成明文目标、按明文写进不存在的路径。
  /// 真实存在的目录不做祖先探测（省掉多余的目录扫描开销）。
  Future<({CryptMountPoint? mount, String physicalDir})> _analyzeCryptDestDir(
    String folder,
  ) async {
    // 受限目标目录短路（同 _analyzeCryptSource）：Dart IO stat 会被 FUSE 拒绝
    // 抛 EACCES，且 _ephemeralMountForDir 还要扫目录内容，在受限区必然失败。
    // 加密挂载点不会落在受限区 ⇒ 直接按明文目标返回，真实写入由上游的受限
    // 旁路通道负责。
    if (_isRestrictedAndroidPath(folder)) {
      return (mount: null, physicalDir: folder);
    }
    await _ensureCryptMountsLoaded();
    CryptMountPoint? mount = _findCryptMountForBrowse(folder);
    mount ??= await _ephemeralMountForDir(folder);
    if (mount == null && !await Directory(folder).exists()) {
      mount ??= await _ancestorCryptMountFor(folder);
    }
    if (mount == null) return (mount: null, physicalDir: folder);

    final resolved = await mount.resolvePhysicalPath(folder);
    final isSamePath =
        CryptMountService.normalizePosix(resolved) ==
        CryptMountService.normalizePosix(folder);
    if (!isSamePath) {
      // 磁盘上的真实名字是密文名 → 目录实体本身就是一个加密目录
      if (await Directory(resolved).exists()) {
        return (mount: mount, physicalDir: resolved);
      }
      // 既不是它自己、也没有对应的密文路径 → 不是加密目录
      return (mount: null, physicalDir: folder);
    }
    // 磁盘上就是它自己：只有目录名本身是密文名才算加密目录，
    // 「夹带零星密文的普通目录」「挂载点根容器」都不算。
    if (await CryptOperations.isDirectoryStillEncrypted(folder, mount: mount)) {
      return (mount: mount, physicalDir: folder);
    }
    return (mount: null, physicalDir: folder);
  }

  /// 删除磁盘上的物理文件/目录（加密场景绕过回收站，直接物理删除）。
  Future<void> _deletePhysical(String physical, {required bool isDir}) async {
    if (isDir) {
      await Directory(physical).delete(recursive: true);
    } else {
      await File(physical).delete();
    }
  }

  /// 加密感知的复制/移动（剪切）单个条目。
  ///
  /// [isCut]=true 为移动（完成后删除源）；false 为复制（保留源）。
  ///
  /// **语义约定（用户明确要求，勿改）**：复制/剪切只负责「搬运」，**不得改变
  /// 文件的加密状态** —— 密文走到哪都还是密文，不会有任何一步自动解密。
  /// 要拿到明文只能显式走「解密」。四个分支：
  /// - 密文 → 明文目标：**原样搬运**密文（磁盘名 + 字节都不动；复制留源，移动删源）
  /// - 明文 → 密文目标：用目标目录配置加密到目标（复制留源明文；移动删源明文）
  /// - 密文 → 密文目标：跨配置重加密（先解密到临时明文，再加密到目标）；
  ///   这是**目标本身是加密目录**的必要步骤（换钥匙不重加密等于写进一份解不开的
  ///   文件），产物仍是密文，不属于「自动解密」
  /// - 两端皆明文：普通复制
  /// [onProgress] 为**字节级**进度回调（当前文件已处理字节, 当前文件总字节），
  /// 由调用方（粘贴进度弹窗）聚合显示；缺省时不影响任何行为。
  Future<void> _cryptAwareCopyOrMove({
    required String source,
    required String destFolder,
    required bool isCut,
    void Function(int bytes, int total)? onProgress,
  }) async {
    final src = await _analyzeCryptSource(source);
    final dst = await _analyzeCryptDestDir(destFolder);

    final plainName = p.basename(source); // UI 展示的解密名即目标明文名

    if (src.isDirectory) {
      await _cryptAwareTransferDir(
        src: src,
        dst: dst,
        plainName: plainName,
        isCut: isCut,
        onProgress: onProgress,
      );
    } else {
      await _cryptAwareTransferFile(
        src: src,
        dst: dst,
        plainName: plainName,
        isCut: isCut,
        onProgress: onProgress,
      );
    }

    // 加密内容已变化：清空 ephemeral 缓存并刷新相关 tab，让浏览页即时显示。
    await refreshCryptMountPoints();
    await _refreshTabForPath(destFolder);
    final srcDir = p.dirname(source);
    if (srcDir != destFolder) await _refreshTabForPath(srcDir);
    if (isCut) MediaProvider.instance?.pruneDeletedMediaPaths([source]);
  }

  /// 测试注入点：只跑 [_cryptAwareCopyOrMove] 的**核心搬运逻辑**（挂载点解析 +
  /// 明文/密文方向分支），**不做**刷新浏览页、不发 UI 通知。
  ///
  /// 为什么需要它：复制/剪切的核心语义（尤其「密文走到哪都还是密文」）值得用本机
  /// 集成测试锁死，而 `copyItem`/`moveItem` 尾部会 `loadDirectory` 刷新标签页 ——
  /// 在 `testWidgets` 的 FakeAsync 里真实文件 IO 与刷新会互相等待而挂起，只能靠
  /// 真机复现。这里把纯逻辑摘出来，用普通 `test()` 即可验证。
  ///
  /// 生产链路恒不经过本方法（`copyItem` / `moveItem` / `_pasteCryptAware` 各自直接
  /// 调 `_cryptAwareCopyOrMove`）。
  @visibleForTesting
  Future<void> debugCryptTransfer({
    required String source,
    required String destFolder,
    required bool isCut,
    void Function(int bytes, int total)? onProgress,
  }) async {
    final src = await _analyzeCryptSource(source);
    final dst = await _analyzeCryptDestDir(destFolder);
    final plainName = p.basename(source);
    if (src.isDirectory) {
      await _cryptAwareTransferDir(
        src: src,
        dst: dst,
        plainName: plainName,
        isCut: isCut,
        onProgress: onProgress,
      );
    } else {
      await _cryptAwareTransferFile(
        src: src,
        dst: dst,
        plainName: plainName,
        isCut: isCut,
        onProgress: onProgress,
      );
    }
  }

  Future<void> _cryptAwareTransferFile({
    required ({
      CryptMountPoint? mount,
      String physical,
      bool isEncrypted,
      bool isDirectory,
    })
    src,
    required ({CryptMountPoint? mount, String physicalDir}) dst,
    required String plainName,
    required bool isCut,
    void Function(int bytes, int total)? onProgress,
  }) async {
    if (src.isEncrypted && dst.mount == null) {
      // 密文 → 明文目标：**原样搬运密文，不自动解密**。
      //
      // 复制/剪切只负责搬运，不得改变文件的加密状态（用户明确要求：加密文件
      // 复制到其它目录后「仍然是密文文件，不再自动解密」）。落盘名沿用磁盘上的
      // **密文名**，这样目标里躺着的是一份可被 crypt 工具/本应用重新识别并使用
      // 的合法密文文件，而不是「明文名 + 密文内容」那种打开必乱的假文件。
      //
      // ⚠️ 不要改回「解密到目标」：那会让「复制」与菜单里的「解密」产生歧义，
      // 用户无法通过一次复制就静默拿到明文。要明文请走「解密」（本地 =
      // `VaultCryptService.decryptInPlace`；远程 = `decryptRemoteInPlace`）。
      // 远端方向同理：远程加密文件复制到本地也是原样搬运密文，见 `_pasteFileToTab`。
      final diskName = p.basename(src.physical);
      await _plainCopyPhysical(
        src.physical,
        dst.physicalDir,
        diskName,
        isDir: false,
      );
      if (isCut) await _deletePhysical(src.physical, isDir: false);
    } else if (!src.isEncrypted && dst.mount != null) {
      // 明文 → 密文：用目标目录配置加密到目标
      final encName = dst.mount!.crypt.encryptFileName(plainName);
      final destEnc = p.join(dst.physicalDir, encName);
      await CryptOperations(
        dst.mount!,
      ).encryptFileTo(src.physical, destEnc, onFileProgress: onProgress);
      if (isCut) await _deletePhysical(src.physical, isDir: false);
    } else if (src.isEncrypted && dst.mount != null) {
      // 密文 → 密文：跨配置重加密（先解密到临时明文，再加密到目标）。
      // 同一份数据要过两遍（解密 + 加密），若两次都原样上报，进度会冲到 200%；
      // 这里把两遍各映射到当前文件的 0~50% 与 50~100%，观感与单遍一致。
      void Function(int, int)? firstPass;
      void Function(int, int)? secondPass;
      if (onProgress != null) {
        final report = onProgress;
        firstPass = (bytes, total) =>
            report(total > 0 ? bytes ~/ 2 : 0, total ~/ 2);
        secondPass = (bytes, total) =>
            report(total > 0 ? total ~/ 2 + bytes ~/ 2 : 0, total);
      }
      final tempDir = await _getCryptTempDir();
      final tmpPlain = p.join(
        tempDir,
        '${DateTime.now().millisecondsSinceEpoch}_$plainName',
      );
      await CryptOperations(
        src.mount!,
      ).decryptFileTo(src.physical, tmpPlain, onFileProgress: firstPass);
      final encName = dst.mount!.crypt.encryptFileName(plainName);
      final destEnc = p.join(dst.physicalDir, encName);
      await CryptOperations(
        dst.mount!,
      ).encryptFileTo(tmpPlain, destEnc, onFileProgress: secondPass);
      try {
        await File(tmpPlain).delete();
      } catch (_) {}
      if (isCut) await _deletePhysical(src.physical, isDir: false);
    } else {
      // 两端皆明文（源是挂载点内未加密的普通文件 / 目标也是明文目录）：
      // 按普通复制处理。⚠️ 绝不能只删源 —— `_pasteCryptAware` 会把剪贴板里的
      // 每个条目都送进本方法（只要其中有一个涉及加密），只删不复制＝静默丢文件。
      await _plainCopyPhysical(
        src.physical,
        dst.physicalDir,
        plainName,
        isDir: false,
      );
      if (isCut) await _deletePhysical(src.physical, isDir: false);
    }
  }

  /// 明文 → 明文的兜底复制（保留源），用于 crypt 传输分支里的「两端皆明文」。
  Future<void> _plainCopyPhysical(
    String srcPath,
    String destDir,
    String name, {
    required bool isDir,
  }) async {
    final destPath = p.join(destDir, name);
    if (isDir) {
      final dest = Directory(destPath);
      if (!await dest.exists()) await dest.create(recursive: true);
      await _copyDirectory(Directory(srcPath), dest);
    } else {
      final parent = Directory(destDir);
      if (!await parent.exists()) await parent.create(recursive: true);
      await File(srcPath).copy(destPath);
    }
  }

  Future<void> _cryptAwareTransferDir({
    required ({
      CryptMountPoint? mount,
      String physical,
      bool isEncrypted,
      bool isDirectory,
    })
    src,
    required ({CryptMountPoint? mount, String physicalDir}) dst,
    required String plainName,
    required bool isCut,
    void Function(int bytes, int total)? onProgress,
  }) async {
    if (src.isEncrypted && dst.mount == null) {
      // 密文目录 → 明文目标：整棵树**原样搬运密文，不自动解密**（同文件分支）。
      // 磁盘上的密文目录名与各层密文名都保留，目标里得到一份等价的密文目录。
      final diskName = p.basename(src.physical);
      await _plainCopyPhysical(
        src.physical,
        dst.physicalDir,
        diskName,
        isDir: true,
      );
      if (isCut) await _deletePhysical(src.physical, isDir: true);
    } else if (!src.isEncrypted && dst.mount != null) {
      await _encryptDirPlainToCrypt(
        srcPlainDir: src.physical,
        dstMount: dst.mount!,
        destParentDir: dst.physicalDir,
        cryptDirName: plainName,
        onProgress: onProgress,
      );
      if (isCut) await _deletePhysical(src.physical, isDir: true);
    } else if (src.isEncrypted && dst.mount != null) {
      // 跨配置重加密：解密到临时目录，再加密到目标
      final tempDir = await _getCryptTempDir();
      final tmpPlainDir = p.join(
        tempDir,
        '${DateTime.now().millisecondsSinceEpoch}_$plainName',
      );
      await _decryptDirCryptToPlain(
        srcMount: src.mount!,
        srcPhysicalDir: src.physical,
        destParentDir: tempDir,
        plainDirName: p.basename(tmpPlainDir),
      );
      await _encryptDirPlainToCrypt(
        srcPlainDir: tmpPlainDir,
        dstMount: dst.mount!,
        destParentDir: dst.physicalDir,
        cryptDirName: plainName,
        onProgress: onProgress,
      );
      try {
        await Directory(tmpPlainDir).delete(recursive: true);
      } catch (_) {}
      if (isCut) await _deletePhysical(src.physical, isDir: true);
    } else {
      // 两端皆明文（源是挂载点内未加密的普通目录 / 目标也是明文目录）：
      // 按普通复制处理，同样不能只删源（见 [_plainCopyPhysical] 注释）。
      await _plainCopyPhysical(
        src.physical,
        dst.physicalDir,
        plainName,
        isDir: true,
      );
      if (isCut) await _deletePhysical(src.physical, isDir: true);
    }
  }

  /// 递归解密一个加密目录到明文目录（保留源）。
  Future<void> _decryptDirCryptToPlain({
    required CryptMountPoint srcMount,
    required String srcPhysicalDir,
    required String destParentDir,
    required String plainDirName,
    void Function(int bytes, int total)? onProgress,
  }) async {
    final plainDir = Directory(p.join(destParentDir, plainDirName));
    if (!await plainDir.exists()) await plainDir.create(recursive: true);
    final lister = CryptDirectoryLister(srcMount);
    final entries = await lister.listDirectory(
      srcPhysicalDir,
      onlyEncrypted: false,
    );
    for (final entry in entries) {
      final childPlain = p.join(plainDir.path, entry.name);
      if (entry.isDirectory) {
        await _decryptDirCryptToPlain(
          srcMount: srcMount,
          srcPhysicalDir: entry.physicalPath,
          destParentDir: plainDir.path,
          plainDirName: entry.name,
          onProgress: onProgress,
        );
      } else if (entry.isEncrypted) {
        await CryptOperations(srcMount).decryptFileTo(
          entry.physicalPath,
          childPlain,
          onFileProgress: onProgress,
        );
      } else {
        // 源目录内混入的明文文件：直接复制
        await File(entry.physicalPath).copy(childPlain);
      }
    }
  }

  /// 递归加密一个明文目录到加密目录（保留源）。
  Future<void> _encryptDirPlainToCrypt({
    required String srcPlainDir,
    required CryptMountPoint dstMount,
    required String destParentDir,
    required String cryptDirName,
    void Function(int bytes, int total)? onProgress,
  }) async {
    final cryptDirNameEnc = dstMount.crypt.encryptDirName(cryptDirName);
    final cryptDir = Directory(p.join(destParentDir, cryptDirNameEnc));
    if (!await cryptDir.exists()) await cryptDir.create(recursive: true);
    final entities = await Directory(srcPlainDir).list().toList();
    for (final entity in entities) {
      final childName = p.basename(entity.path);
      if (entity is Directory) {
        await _encryptDirPlainToCrypt(
          srcPlainDir: entity.path,
          dstMount: dstMount,
          destParentDir: cryptDir.path,
          cryptDirName: childName,
          onProgress: onProgress,
        );
      } else if (entity is File) {
        final encName = dstMount.crypt.encryptFileName(childName);
        await CryptOperations(dstMount).encryptFileTo(
          entity.path,
          p.join(cryptDir.path, encName),
          onFileProgress: onProgress,
        );
      }
    }
  }

  /// 粘贴场景中是否有任一源或目标处于加密目录（需要走 crypt 传输）。
  Future<bool> _pasteInvolvesCrypt() async {
    await _ensureCryptMountsLoaded();
    final dst = await _analyzeCryptDestDir(currentPath);
    if (dst.mount != null) return true;
    for (final sp in _clipboardPaths) {
      final src = await _analyzeCryptSource(sp);
      if (src.mount != null && src.isEncrypted) return true;
    }
    return false;
  }

  /// 递归统计条目的总字节数与文件数，作为 crypt 粘贴进度条的**分母**。
  ///
  /// 读不到长度的条目按 0 计（不影响流程，只是该条目不贡献进度）。
  Future<({int bytes, int files})> _measureCryptSource(String path) async {
    try {
      final type = await FileSystemEntity.type(path, followLinks: false);
      if (type == FileSystemEntityType.directory) {
        var bytes = 0;
        var files = 0;
        await for (final e in Directory(
          path,
        ).list(recursive: true, followLinks: false)) {
          if (e is File) {
            files++;
            try {
              bytes += await e.length();
            } catch (_) {}
          }
        }
        return (bytes: bytes, files: files);
      }
      if (type == FileSystemEntityType.file) {
        try {
          return (bytes: await File(path).length(), files: 1);
        } catch (_) {}
      }
    } catch (_) {}
    return (bytes: 0, files: 0);
  }

  /// 加密感知粘贴：源或目标任一处于加密目录时，逐条走 crypt 传输。
  ///
  /// ⚠️ 只做「明文 → 加密目录」的加密；反向（加密文件 → 普通目录）**原样搬运密文**，
  /// 不会自动解密 —— 这是用户明确要求的产品语义（复制 ≠ 解密）。详见
  /// `_cryptAwareCopyOrMove`。
  ///
  /// 进度：分母取所有源条目（目录递归）的总字节，分子 = 已完成源条目的**前缀和**
  /// + 当前文件内部已处理字节。历史实现只按「第几个条目」推进（`totalBytes: 1`、
  /// `currentFileBytes: 0`），而 crypt 传输是流式逐块读写、单条目可能要几十秒，
  /// 于是弹窗里外圈只在文件间跳变、内圈恒为 0、速率恒为「—」
  /// （用户反馈：复制文件进加密文件夹时进度条没有实时进度）。
  Future<void> _pasteCryptAware(
    BuildContext context,
    bool clearAfterPaste,
  ) async {
    final srcs = List<String>.from(_clipboardPaths);
    final isCut = _isCut;
    activeTab.isLoading = true;
    notifyListeners();

    // 预统计分母：总字节 / 总文件数 / 各源条目前缀和。
    final sizes = <int>[];
    final fileCounts = <int>[];
    for (final sp in srcs) {
      final m = await _measureCryptSource(sp);
      sizes.add(m.bytes);
      fileCounts.add(m.files);
    }
    var totalBytes = sizes.fold<int>(0, (a, b) => a + b);
    if (totalBytes <= 0) totalBytes = 1;
    var totalFileCount = fileCounts.fold<int>(0, (a, b) => a + b);
    if (totalFileCount <= 0) totalFileCount = srcs.length;
    final prefixBytes = <int>[];
    var runningBytes = 0;
    for (final s in sizes) {
      prefixBytes.add(runningBytes);
      runningBytes += s;
    }

    int processedFileCount = 0;
    int bytesDone = 0;
    // 滑动窗口实时速率：与远程复制链路一致，避免累计平均速率在文件间停顿处衰减。
    final speedTracker = _TransferSpeedTracker(
      window: const Duration(seconds: 2),
    );
    // 节流：64KiB 分块下 onFileProgress 调用极密（大文件每秒上千次），
    // speedTracker.add 限制为每 50ms 一次，避免窗口内样本爆炸拖慢事件循环。
    int pendingSpeedDelta = 0;
    DateTime? lastSpeedUpdate;

    try {
      for (var i = 0; i < srcs.length; i++) {
        // 与普通复制链路一致：弹窗点「停止」后不再继续后续条目
        // （正在加解密的那一个条目会跑完，避免留下半成品密文）。
        if (_isOperationCancelled) throw Exception('Cancelled');

        final sp = srcs[i];
        final plainName = p.basename(sp);
        final baseBytes = prefixBytes[i];
        final entryBytes = sizes[i];

        // 统一构造进度通知，保证 percentage / bytesProcessed / speed / eta 一致。
        void emit(int currentFileBytes, int currentFileTotal) {
          final newBytesDone = (baseBytes + currentFileBytes).clamp(
            0,
            totalBytes,
          );
          if (newBytesDone > bytesDone) {
            pendingSpeedDelta += newBytesDone - bytesDone;
            bytesDone = newBytesDone;
            final now = DateTime.now();
            if (lastSpeedUpdate == null ||
                now.difference(lastSpeedUpdate!) >=
                    const Duration(milliseconds: 50)) {
              speedTracker.add(pendingSpeedDelta);
              pendingSpeedDelta = 0;
              lastSpeedUpdate = now;
            }
          }
          final pct = (bytesDone / totalBytes).clamp(0.0, 1.0);
          final speedMBs = speedTracker.currentMBs();
          final remainingBytes = totalBytes - bytesDone;
          final etaSeconds = speedMBs > 0
              ? (remainingBytes / (1024 * 1024)) / speedMBs
              : 0.0;
          progressNotifier.value = FileOperationProgress(
            totalFiles: totalFileCount,
            currentFileIndex: processedFileCount + 1,
            currentFileName: plainName,
            percentage: pct,
            speedMBs: speedMBs,
            eta: Duration(seconds: etaSeconds.round()),
            totalBytes: totalBytes,
            bytesProcessed: bytesDone,
            currentFileBytes: currentFileBytes,
            currentFileTotal: currentFileTotal,
          );
        }

        // 条目起点先落一帧：让弹窗立刻显示当前文件名（并覆盖 "Preparing..."）。
        emit(0, entryBytes);

        await _cryptAwareCopyOrMove(
          source: sp,
          destFolder: currentPath,
          isCut: isCut,
          onProgress: emit,
        );

        // 该条目处理完：按前缀和终点对齐，保证整体进度必然收敛到 100%
        // （目录走 rename / 两端皆明文的兜底复制等分支不会逐块回调）。
        processedFileCount += fileCounts[i] > 0 ? fileCounts[i] : 1;
        pendingSpeedDelta += (baseBytes + entryBytes) - bytesDone;
        speedTracker.add(pendingSpeedDelta);
        pendingSpeedDelta = 0;
        bytesDone = (baseBytes + entryBytes).clamp(0, totalBytes);
        final endPct = (bytesDone / totalBytes).clamp(0.0, 1.0);
        final endSpeed = speedTracker.currentMBs();
        final endRemaining = totalBytes - bytesDone;
        progressNotifier.value = FileOperationProgress(
          totalFiles: totalFileCount,
          currentFileIndex: processedFileCount,
          currentFileName: plainName,
          percentage: endPct,
          speedMBs: endSpeed,
          eta: Duration(
            seconds: endSpeed > 0
                ? ((endRemaining / (1024 * 1024)) / endSpeed).round()
                : 0,
          ),
          totalBytes: totalBytes,
          bytesProcessed: bytesDone,
          currentFileBytes: entryBytes,
          currentFileTotal: entryBytes,
        );
      }
    } catch (e) {
      final cancelled = e.toString().contains('Cancelled');
      debugPrint('Crypt paste failed: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancelled ? L10n.of(context).msga45bac47 : L10n.of(context).e1(e),
            ),
            backgroundColor: cancelled ? null : Colors.redAccent,
          ),
        );
      }
    } finally {
      progressNotifier.value = null;
      // ⚠️ `_isPasting` 由 `_pasteFileToTab` 在进入本分支前置 true，本方法必须
      // 自己复位：否则它会永久留在 true，`loadDirectory` 的「远程→本地翻转」
      // 守卫（`if (_isPasting) return;`）会被一直挡住，之后从远程 tab 退回本地
      // 目录将无法翻转，表现为「浏览远程服务器时莫名卡在远程视图」。
      _isPasting = false;
      _isOperationCancelled = false;
      activeTab.isLoading = false;
      notifyListeners();
    }
    if (clearAfterPaste) _clearActiveClipboard();
    await loadDirectory(currentPath, showLoading: false, clearCache: true);
    notifyListeners();
  }

  Future<void> openFile(
    BuildContext context,
    String path, {
    bool forceNative = false,
    bool isRemoteStream = false,

    /// 同目录图片列表（原始路径/虚拟路径均可）。用于加密目录：查看器会经
    /// `displayPathResolver` 逐张解密后渲染，从而支持左右滑动切换。
    List<String>? siblingPaths,

    /// 与 [siblingPaths] 等长的显示名（加密条目传解密后的真实文件名）。
    List<String>? siblingNames,
  }) async {
    _highlightedPaths.clear();
    _highlightedPaths.add(path);
    notifyListeners();
    Timer(const Duration(milliseconds: 2000), () {
      if (_highlightedPaths.remove(path)) {
        notifyListeners();
      }
    });

    // zip:// 虚拟路径（压缩包内条目）：先解压到临时目录再按扩展名打开。
    // 必须放在所有本地/远程/加密链路之前 —— 虚拟路径经不起任何真实文件系统操作。
    if (path.startsWith('zip://')) {
      await openZipEntry(context, path);
      return;
    }

    // 本地真实压缩包：进入浏览 tab 的 zip:// 虚拟视图（与浏览页内点击压缩包一致）。
    // 分类页（压缩类别）/最近列表/全局搜索/收藏夹等入口都从这里进来。
    //
    // 「打开方式」闸门：压缩包**无默认时也要先弹统一「打开方式」弹窗**（不再默认
    // 用本应用的内置压缩浏览器）——选本应用才进入 zip 虚拟视图，选外部应用则
    // 按包名/系统选择器交给外部；「始终」按扩展名记住，下次不再弹。
    // （必须在本分支内判断：本分支在尾部统一弹窗分支之前 return。）
    final bool isLocalArchive =
        !isRemoteStream &&
        !path.startsWith('remote://') &&
        !path.startsWith('cryptremote://') &&
        !path.startsWith('http') &&
        FileUtils.isArchive(path) &&
        !activeTab.isRemote &&
        // 受限路径下 Dart IO 的 existsSync 会抛 errno 13，不能在这里探测；
        // 同时也不该把干净受限路径直接交给 zip 虚拟视图，先按普通文件走
        // 下方的临时副本链路。
        !_isRestrictedAndroidPath(path) &&
        File(path).existsSync();
    if (isLocalArchive) {
      final archiveExt = FileUtils.effectiveExtensionWithDot(path);
      final savedAction = PreferencesService.getDefaultOpenAction(archiveExt);
      if (savedAction != null && savedAction.startsWith('external:')) {
        // 已记住外部应用：直达（压缩包分支此前抢在 openAction 处理之前）
        await openWithSystemChooser(
          path,
          packageName: savedAction.substring('external:'.length),
        );
        return;
      }
      if (savedAction == 'external') {
        await openWithSystemChooser(path);
        return;
      }
      if (savedAction == null && !_skipOpenWithDialog) {
        final choice = await showOpenWithAppChoiceDialog(context, path);
        if (choice == null || !context.mounted) return;
        if (choice.isNative) {
          if (choice.always) {
            await PreferencesService.saveDefaultOpenAction(
              archiveExt,
              'native',
            );
          }
          // 选本应用：继续走下方 zip 虚拟视图（本应用对压缩包的内置打开方式）
        } else {
          final pkg = choice.app!.packageName;
          if (choice.always) {
            await PreferencesService.saveDefaultOpenAction(
              archiveExt,
              'external:$pkg',
            );
          }
          await openWithSystemChooser(path, packageName: pkg);
          return;
        }
      }
    }
    //
    // 导航惯例与「打开所在位置」(showFileInLocation) 完全一致——**在点击事件内
    // 同步启动 loadDirectory，先把内容写进浏览 tab 的 provider 状态，再做页面
    // 切换**（加载与切 tab 职责分离，互不依赖对方时序）：
    //   1) loadDirectory(zip://) 是纯 provider 状态写入（activeTab.currentPath /
    //      currentFiles），不依赖浏览页是否已挂载，await 返回后内容必然就位；
    //   2) setNavigateToBrowseTab(true) 走既有切 tab 通道（内部强制通知，即使
    //      notifier 残留 true 也能再次触发 HomeScreen 消费；didChangeDependencies
    //      的旧通道兜底同样能切过去——两条路都只负责切 tab，不承载加载职责）；
    //   3) popUntil 收起壳内/全屏页面。浏览页内点击时 popUntil 与 _switchTab(1)
    //      均为 no-op，内容已就位，行为与原先一致。
    //
    // ⚠️ 不要改回 v2 的「pendingBrowse + HomeScreen postFrame 异步消费」链：那条链
    // 把加载挂在 ValueNotifier 重建 → microtask → postFrame 三级异步跳变之后，
    // 任一环被抢先复位 notifier（home_screen.didChangeDependencies 只复位布尔不
    // 消费 pending），或 notifier 残留 true 时 ValueNotifier 同值不再通知，pending
    // 都会被静默丢弃——表现为「切到浏览页却停在根目录/原地不动」（v2 实测回归）。
    if (isLocalArchive) {
      // zip 解析失败已在 _loadZipDirectory 内提示并回退 zip 父目录；这里兜底吞掉
      // loadDirectory 可能抛出的异常（同 init 的防御），保证导航仍能进行。
      try {
        await loadDirectory(FileUtils.buildZipVirtualPath(path, ''));
      } catch (_) {}
      if (!context.mounted) return;
      // ⚠️ 必须用 Navigator.of(context) 而不是根 navigatorKey：触发页可能挂在
      // ShellNavigator 的**壳内嵌套 Navigator**（媒体分类页等）——根 navigatorKey
      // 的 popUntil 对它是 no-op，分类页壳收不起来。用触发页自己的 context 逐级
      // 向上找最近的 Navigator（与「打开所在位置」惯例 intent_handler 完全一致）：
      // 壳内页收到壳内 Navigator（pop 到透明基底），全屏页收到根 Navigator，都正确。
      Navigator.of(context).popUntil((r) => r.isFirst);
      setNavigateToBrowseTab(true);
      return;
    }

    // 加密会话解锁闸门：打开**本地加密文件**前必须已在本会话解锁过保险箱。
    // 远程文件（remote:// / 远程 tab / 流式 URL）不触达本地加密，跳过门禁。
    if (!isRemoteStream &&
        !path.startsWith('remote://') &&
        !path.startsWith('http') &&
        !activeTab.isRemote) {
      if (await _needsLocalCryptAccess(path) &&
          !await _ensureVaultSession(context)) {
        return;
      }
    }

    // 远程加密文件（客户端解密，v1 只读）：必须已在本会话解锁保险箱，再通过
    // crypt 流式服务「边拉取远程密文边本地解密」播放/查看。
    if (path.startsWith('cryptremote://')) {
      if (!await _ensureVaultSession(context)) return;
      // ⚠️ 加密目录里可能躺着**已不是密文**的条目（原地解密回写的明文、或手工
      // 放进去的普通文件）：它们的名字解密不出往返一致的结果，硬走「密文流式
      // 解密」只会失败。这种情况退回普通远程文件打开链路（远程流式/下载打开）。
      if (!_remoteCryptPathIsCiphertext(path)) {
        await openFile(
          context,
          _asPlainRemotePath(path),
          forceNative: forceNative,
        );
        return;
      }
      await _openRemoteCryptFile(
        context,
        path,
        siblingPaths: siblingPaths,
        siblingNames: siblingNames,
      );
      return;
    }

    // IM 追加后缀（`app.apk.1`）→ 归一化后再判型；真实读写仍用原始 path。
    final ext = FileUtils.effectiveExtensionWithDot(path);

    String targetPath = path;

    // Remote streaming URL (WebDAV HTTP URL): open directly with isRemote flag
    if (isRemoteStream) {
      final streamExt = FileUtils.effectiveExtensionWithDot(path);
      final streamMime = lookupMimeType(streamExt) ?? '';
      if (streamMime.startsWith('video/')) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(videoPath: path, isRemote: true),
          ),
        );
      } else if (streamMime.startsWith('audio/')) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AudioPlayerScreen(
              audioPath: path,
              title: p.basenameWithoutExtension(path),
              isRemote: true,
            ),
          ),
        );
      } else {
        await openFileNatively(
          context,
          targetPath,
          siblingPaths: siblingPaths,
          siblingNames: siblingNames,
        );
      }
      return;
    }

    // 在远程处理前，提取用于 hasNativeViewer 检查的真实路径（remote:// 需解析出实际文件路径）
    String checkPath = path;
    if (path.startsWith('remote://')) {
      final uriPart = path.substring('remote://'.length);
      final sepIdx = uriPart.indexOf('|');
      if (sepIdx >= 0) checkPath = uriPart.substring(sepIdx + 1);
    }
    final checkExt = FileUtils.effectiveExtensionWithDot(checkPath);

    String? openAction;
    // 已记住的「始终」外部应用包名（默认值存的是 `external:<包名>`）
    String? defaultExternalPkg;
    if (forceNative) {
      openAction = 'native';
    } else {
      final defaultAction = PreferencesService.getDefaultOpenAction(checkExt);
      if (defaultAction != null && defaultAction.startsWith('external:')) {
        openAction = 'external';
        defaultExternalPkg = defaultAction.substring('external:'.length);
      } else if (defaultAction == 'external') {
        openAction = 'external';
      }
    }

    // ===== 远程媒体首次/未记住弹「打开方式」闸门（2026-12-15 用户要求）=====
    // 位置：openAction 初算（上方）之后、remote:// 与 activeTab 两条媒体分支之前。
    // 只对**远程媒体**生效：本地文件 / 非媒体远程文件各有自己的弹窗链路，不受影响。
    // 决策结果覆盖 openAction / defaultExternalPkg，下面两处媒体分支直接复用。
    // ⚠️ 判据不能只看 lookupMimeType：rmvb/rm/asf/f4v 等 MIME 嗅探常返回空或
    // application/*，漏判会导致这些格式既不弹闸门也不走下方媒体分支（issue #114
    // 同类）。必须与 FileUtils.isVideo 取并集——它已与分类页后缀表对齐。
    final _mediaCheckMime = lookupMimeType(checkExt) ?? '';
    final isRemoteMediaCandidate = _mediaCheckMime.startsWith('video/') ||
        _mediaCheckMime.startsWith('audio/') ||
        FileUtils.isVideo(checkPath) ||
        FileUtils.isAudio(checkPath);
    final isRemoteContextForMedia = path.startsWith('remote://') ||
        (!isRemoteStream &&
            activeTab.isRemote &&
            !_isPathOnLocalStorage(path) &&
            !File(path).existsSync());
    if (isRemoteMediaCandidate && isRemoteContextForMedia) {
      final decision = await _decideRemoteMediaOpenAction(
        context,
        p.basename(checkPath),
        checkExt,
        _mediaCheckMime,
        forceNative: forceNative,
      );
      if (!decision.shouldOpen || !context.mounted) return;
      openAction = decision.action;
      defaultExternalPkg = decision.pkg;
    }

    // 处理 remote:// 格式的远程路径（来自自定义快捷方式扫描的媒体文件）
    if (path.startsWith('remote://')) {
      try {
        final uriPart = path.substring('remote://'.length);
        final separatorIndex = uriPart.indexOf('|');
        if (separatorIndex < 0) return;
        final connectionId = uriPart.substring(0, separatorIndex);
        final remotePath = uriPart.substring(separatorIndex + 1);
        final fileName = p.basename(remotePath);
        final fileExt = FileUtils.effectiveExtensionWithDot(fileName);
        final fileMime = lookupMimeType(fileExt) ?? '';
        // ⚠️ 不能只看 lookupMimeType：rmvb/rm/asf/f4v 嗅探常为空或
        // application/*，漏判会让这些远程文件跌出媒体分支（issue #114）。
        // FileUtils.isVideo 已与分类页后缀表对齐，取并集兜底。
        final isVideoFile =
            fileMime.startsWith('video/') || FileUtils.isVideo(remotePath);
        final isAudioFile =
            fileMime.startsWith('audio/') || FileUtils.isAudio(remotePath);

        final connections = NetworkConnectionsService.getConnections();
        final conn = connections.where((c) => c.id == connectionId).firstOrNull;
        if (conn == null) {
          debugPrint('远程连接未找到: $connectionId');
          return;
        }

        final remoteClient = createRemoteClient(conn);
        await remoteClient.connect();

        // 媒体文件：无论选择"打开"还是"打开方式..."都采用流式播放
        // "打开" → 本应用内置播放器；"打开方式..." → 系统选择器（VLC 等也可流式播放）
        if (isVideoFile || isAudioFile) {
          // 优先尝试直接流式 URL（WebDAV 支持 HTTP 流）
          // 音频外部打开强制走本地无认证反代（详见 showOpenWithSheet 注释）。
          final streamUrl = isAudioFile && openAction == 'external'
              ? null
              : await remoteClient.getStreamUrl(remotePath);
          if (streamUrl != null) {
            if (openAction == 'external') {
              // 外部打开：流式播放，不下载（2026-12-15 用户明确要求）。
              // WebDAV 直连 URL 已内嵌认证，外部播放器可直接流式；调用前断开
              // 本客户端连接避免泄漏（流式由播放器直连，不再经本进程取流）。
              await remoteClient.disconnect();
              await openRemoteStreamWithExternalApp(
                context,
                streamUrl,
                mimeType: fileMime,
                packageName: defaultExternalPkg,
                displayName: fileName,
              );
              return;
            }
            // WebDAV 流式播放：保持连接直到播放完成（由 GC 清理）
            // 视频/音频统一走同一入口：传同目录列表（视频为 playlist，音频为 SongModel 队列）
            await _openRemoteMediaWithPlaylist(
              context,
              streamUrl: streamUrl,
              connectionId: connectionId,
              remotePath: remotePath,
              listClient: remoteClient,
              isVideo: isVideoFile,
              title: p.basenameWithoutExtension(fileName),
            );
            return;
          }

          // 非 HTTP 流协议（FTP/SFTP 等）：通过本地代理服务器
          RemoteClient? seekClient;
          try {
            // 独立连接用于按需随机读取（拖动进度条），与后台顺序下载分开会话，
            // 避免 smbj 单会话并发不安全；代理 dispose 时会断开这两个独立连接，
            // 不影响远程浏览页/标签页的会话。
            seekClient = createRemoteClient(conn);
            await seekClient.connect();
            // 取文件大小以支持可 seek 流式（进度条/拖动进度条所需）。
            int? fileSize;
            try {
              final size = await remoteClient
                  .getFileSize(remotePath)
                  .timeout(const Duration(seconds: 5));
              if (size > 0) fileSize = size;
            } catch (_) {
              fileSize = null;
            }
            final proxyUrl = await RemoteStreamingService.instance
                .startStreaming(
                  remoteClient,
                  remotePath,
                  fileName,
                  fileSize: fileSize,
                  seekClient: seekClient,
                );
            if (openAction == 'external') {
              // 外部打开：本地代理 URL 换 LAN IP 后交外部播放器流式（不下载）。
              await openRemoteStreamWithExternalApp(
                context,
                proxyUrl,
                mimeType: fileMime,
                packageName: defaultExternalPkg,
                displayName: fileName,
              );
              return;
            }
            // 视频/音频统一入口：同目录列表一并传入（此前此处视频也是裸传，属漏改）
            await _openRemoteMediaWithPlaylist(
              context,
              streamUrl: proxyUrl,
              connectionId: connectionId,
              remotePath: remotePath,
              listClient: remoteClient,
              isVideo: isVideoFile,
              title: p.basenameWithoutExtension(fileName),
            );
            return;
          } catch (e) {
            debugPrint('远程流式代理启动失败，回退到下载模式: $e');
            if (seekClient != null) {
              try {
                await seekClient.disconnect();
              } catch (_) {}
            }
          }
        }

        // 非媒体文件（MIME 未知）：remote:// 路径无法被系统安装器/压缩包查看器
        // 直接读取，必须先完整下载到本地缓存并校验，再从本地打开。
        if (!isVideoFile && !isAudioFile) {
          try {
            final localPath = await _downloadRemoteFileVerified(
              remoteClient,
              remotePath,
              fileName,
              progressContext: context,
            );
            targetPath = localPath;
            await remoteClient.disconnect();
            if (openAction == 'external') {
              // 已存「始终」默认：不套 createChooser，交系统解析器记默认应用
              await openWithSystemChooser(
                targetPath,
                mimeType: lookupMimeType(fileExt) ?? '*/*',
                packageName: defaultExternalPkg,
              );
            } else {
              await openFileNatively(
                context,
                targetPath,
                showTypePickerForUnknown: true,
                siblingPaths: siblingPaths,
                siblingNames: siblingNames,
              );
            }
            return;
          } catch (e) {
            await remoteClient.disconnect();
            // 手动取消不是错误：静音，不弹红色 SnackBar（Issue #83 用户反馈）。
            if (_isRemoteCacheCancelled || e.toString().contains('Cancelled'))
              return;
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(L10n.of(context).e26(e))));
            }
            return;
          }
        }
        await remoteClient.disconnect();
      } catch (e) {
        debugPrint('远程路径文件打开失败: $e');
      }
    }

    // 远程文件：使用流式播放代理服务器实现边缓存边播放。
    //
    // ⚠️ 判据不能只看 `activeTab.isRemote`：用户停留在远程标签页时，「最近」页 /
    // 分类页 / 全局搜索等入口传进来的仍然是**本地绝对路径**，会被误当成远程文件：
    //   · 本地 pdf/txt → 弹「打开方式」→ 拿该路径去远程下载 → 0 字节 →
    //     「打开失败：远程文件下载不完整（本地 0 字节），无法打开」；
    //   · 本地音视频 → 走本地代理流式播放 → 代理永远等不到数据 → 一直「缓存中」/黑屏。
    // 本地真实存在的文件一律走本地链路（远程路径形如 /media/... ，本地不会存在）。
    // 判据 = 「语义上是本地存储卷」（复用 `_isPathOnLocalStorage`，与 loadDirectory
    // 的远程→本地翻转护栏同一套口径）**或**「本机确实存在这个文件」。
    final isLocalFile =
        _isPathOnLocalStorage(path) ||
        (!path.startsWith('remote://') &&
            !path.startsWith('http') &&
            File(path).existsSync());
    if (!isLocalFile && activeTab.isRemote && activeTab.remoteClient != null) {
      try {
        final fileMime = lookupMimeType(ext) ?? '';
        // ⚠️ 不能只看 lookupMimeType：rmvb/rm/asf/f4v 嗅探常为空或
        // application/*，漏判会让这些远程文件跌出媒体分支走「未知格式」
        // 下载兜底（issue #114）。FileUtils.isVideo 已与分类页后缀表对齐，
        // 取并集兜底。
        final isVideoFile =
            fileMime.startsWith('video/') || FileUtils.isVideo(path);
        final isAudioFile =
            fileMime.startsWith('audio/') || FileUtils.isAudio(path);
        final remoteClient = activeTab.remoteClient!;

        // 媒体文件：无论选择"打开"还是"打开方式..."都采用流式播放
        if (isVideoFile || isAudioFile) {
          // 优先尝试直接流式 URL（WebDAV 支持 HTTP 流）
          // 音频外部打开强制走本地无认证反代（详见 showOpenWithSheet 注释）。
          final streamUrl = isAudioFile && openAction == 'external'
              ? null
              : await remoteClient.getStreamUrl(path);
          if (streamUrl != null) {
            if (openAction == 'external') {
              // 外部打开：WebDAV 直连 URL（含认证）直接交外部播放器流式，不下载。
              await openRemoteStreamWithExternalApp(
                context,
                streamUrl,
                mimeType: fileMime,
                packageName: defaultExternalPkg,
                displayName: p.basename(path),
              );
              return;
            }
            // 直接流式播放 — 无需下载。
            // 视频/音频统一入口：同目录媒体一并传入（此前只在 remote:// 前缀分支建了列表，
            // 从远程浏览页直接点开的视频（真实服务器路径）没有列表；音频两个入口都没有）
            final conn = activeTab.remoteConnection;
            if (conn != null) {
              await _openRemoteMediaWithPlaylist(
                context,
                streamUrl: streamUrl,
                connectionId: conn.id,
                remotePath: path,
                listClient: remoteClient,
                isVideo: isVideoFile,
                title: p.basenameWithoutExtension(path),
              );
            } else if (isVideoFile) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      VideoPlayerScreen(videoPath: streamUrl, isRemote: true),
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AudioPlayerScreen(
                    audioPath: streamUrl,
                    title: p.basenameWithoutExtension(path),
                    isRemote: true,
                  ),
                ),
              );
            }
            return;
          }

          // 非 HTTP 流协议（FTP/SFTP 等）：通过本地代理服务器实现边缓存边播放
          RemoteClient? downloadClient;
          RemoteClient? seekClient;
          try {
            // 从当前文件列表获取文件大小，避免 getFileSize 网络调用（可耗 10-15s）
            final fileItem = currentFiles
                .where((f) => f.path == path)
                .firstOrNull;
            final knownSize = (fileItem != null && fileItem.size > 0)
                ? fileItem.size
                : null;
            // 使用独立连接（download + seek 各一）做流式传输，避免播放器关闭时
            // 代理 dispose 断开当前标签页（activeTab）的浏览会话，导致返回后
            // 远程文件列表变空。
            final conn = activeTab.remoteConnection!;
            downloadClient = createRemoteClient(conn);
            await downloadClient.connect();
            seekClient = createRemoteClient(conn);
            await seekClient.connect();
            final proxyUrl = await RemoteStreamingService.instance
                .startStreaming(
                  downloadClient,
                  path,
                  p.basename(path),
                  fileSize: knownSize,
                  seekClient: seekClient,
                );
            if (openAction == 'external') {
              // 外部打开：本地代理 URL 换 LAN IP 后交外部播放器流式（不下载）。
              await openRemoteStreamWithExternalApp(
                context,
                proxyUrl,
                mimeType: fileMime,
                packageName: defaultExternalPkg,
                displayName: p.basename(path),
              );
              return;
            }
            // SMB / FTP / SFTP 走代理流式，视频/音频统一入口
            await _openRemoteMediaWithPlaylist(
              context,
              streamUrl: proxyUrl,
              connectionId: conn.id,
              remotePath: path,
              listClient: remoteClient,
              isVideo: isVideoFile,
              title: p.basenameWithoutExtension(path),
            );
            return;
          } catch (e) {
            debugPrint('流式代理启动失败，回退到下载模式: $e');
            // 回退前断开已建立的独立连接，避免连接泄漏
            if (downloadClient != null) {
              try {
                await downloadClient.disconnect();
              } catch (_) {}
            }
            if (seekClient != null) {
              try {
                await seekClient.disconnect();
              } catch (_) {}
            }
          }
        }

        // 非媒体文件：先查已保存的默认打开动作，避免每次都弹「打开方式」。
        // 用户首次选择后（如「始终用本应用打开图片」），后续同扩展名文件直接打开，
        // 不再重复弹窗。
        if (!isVideoFile && !isAudioFile) {
          try {
            final fileName = p.basename(path);
            final fileExt = FileUtils.effectiveExtensionWithDot(path);

            // 读取用户已保存的默认打开动作（按扩展名）
            final savedAction = PreferencesService.getDefaultOpenAction(
              fileExt,
            );

            String selectedType; // 'external' or 'native'
            String? builtInType;
            // 首次弹窗选了「本应用 + 始终」：类型选择器选定后要把具体类型
            // 一并落盘，下次连类型选择也不再弹。
            bool rememberNative = false;
            // 已记住的「始终」外部应用包名（默认值 `external:<包名>`）
            String? savedExternalPkg;

            if (savedAction != null && savedAction.startsWith('external:')) {
              // 已记住外部应用：直达该应用，不弹窗
              selectedType = 'external';
              savedExternalPkg = savedAction.substring('external:'.length);
            } else if (savedAction == 'external') {
              // 旧版本存下的纯 external 值：直接走系统选择器，不弹窗
              selectedType = 'external';
            } else if (savedAction != null &&
                ['text', 'image', 'audio', 'video'].contains(savedAction)) {
              // 已保存具体内置类型：直接按类型打开，两个弹窗都跳过
              selectedType = 'native';
              builtInType = savedAction;
            } else if (savedAction == 'native') {
              // 已选"始终用本应用打开"但未保存具体类型：跳过 OpenWithSheet，直接选类型
              selectedType = 'native';
            } else {
              // 首次打开：统一「打开方式」弹窗（ES 样式，本应用默认勾选）
              final choice = await showOpenWithAppChoiceDialog(
                context,
                path,
                mimeType: fileMime.isEmpty ? null : fileMime,
              );

              if (choice == null || !context.mounted) return;

              if (choice.isNative) {
                if (choice.always) {
                  await PreferencesService.saveDefaultOpenAction(
                    fileExt,
                    'native',
                  );
                  rememberNative = true;
                }
                selectedType = 'native';
              } else {
                final pkg = choice.app!.packageName;
                if (choice.always) {
                  await PreferencesService.saveDefaultOpenAction(
                    fileExt,
                    'external:$pkg',
                  );
                }
                selectedType = 'external';
                savedExternalPkg = pkg;
              }
            }

            if (selectedType == 'external') {
              // 外部应用必须先把文件拿到本地，再交给外部应用打开
              final localPath = await _downloadRemoteFileVerified(
                remoteClient,
                path,
                fileName,
                progressContext: context,
              );
              if (context.mounted) {
                final mime = fileMime.isEmpty ? '*/*' : fileMime;
                if (savedExternalPkg != null) {
                  // 记住的应用直达
                  await openWithSystemChooser(
                    localPath,
                    mimeType: mime,
                    packageName: savedExternalPkg,
                  );
                } else {
                  // 旧版本存下的纯 external 值：直接弹系统选择器
                  await openWithSystemChooser(localPath, mimeType: mime);
                }
              }
              return;
            }

            // ===== 已知类型免「第二次弹窗」（2026-12-15 用户反馈优化）=====
            // 位置说明：必须在上方「打开方式」弹窗判定链**之后** —— 首次点击
            // 照常弹一次「打开方式」（与本地 showOpenWithSheet 一致）；用户
            // 记住「本应用」后（savedAction == 'native' 或某具体内置类型），
            // 已知 MIME 的文件不再弹「选择打开类型」，直接按真实类型打开。
            // 这与本地链路的同源逻辑一致：本地选本应用后走
            // _tryOpenBuiltInDirectly 按 MIME 直开，只有真未知格式才弹类型选择。
            if (selectedType == 'native' &&
                (fileMime.isNotEmpty || FileUtils.isTextOrCode(path))) {
              try {
                if (fileMime.startsWith('image/')) {
                  // 图片：构造远程目录图片列表（remote:// 形式）交给查看器，
                  // 支持左右滑动/无缝浏览整个远程目录。
                  final imgConn = activeTab.remoteConnection;
                  if (imgConn != null) {
                    const imageExts = [
                      '.jpg',
                      '.jpeg',
                      '.png',
                      '.gif',
                      '.bmp',
                      '.webp',
                      '.heic',
                      '.heif',
                      '.avif',
                      '.jxl',
                    ];
                    final remoteImages = currentFiles
                        .where(
                          (f) =>
                              !f.isDirectory &&
                              imageExts.contains(
                                FileUtils.effectiveExtensionWithDot(f.path),
                              ),
                        )
                        .map((f) => 'remote://${imgConn.id}|${f.path}')
                        .toList();
                    if (context.mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ImageViewerScreen(
                            imagePath: 'remote://${imgConn.id}|$path',
                            siblingPaths: remoteImages,
                          ),
                        ),
                      );
                    }
                    return;
                  }
                }
                // 文本/PDF/Office/数据库等：下载后走 openFileNatively，由
                // _tryOpenBuiltInDirectly 按真实类型分发（文档进文档查看器，
                // 不误进 TextEditor）。
                final localPath = await _downloadRemoteFileVerified(
                  remoteClient,
                  path,
                  fileName,
                  progressContext: context,
                );
                if (!context.mounted) return;
                if (builtInType != null) {
                  // 用户此前明确选过类型：按记住的类型打开（未知格式靠它
                  // 才不会反复弹窗）。
                  await _openBuiltInByType(context, localPath, builtInType);
                } else {
                  await openFileNatively(
                    context,
                    localPath,
                    siblingPaths: siblingPaths,
                    siblingNames: siblingNames,
                  );
                }
                return;
              } catch (e) {
                if (_isRemoteCacheCancelled ||
                    e.toString().contains('Cancelled')) {
                  return;
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(L10n.of(context).e26(e))),
                  );
                }
                return;
              }
            }

            // selectedType == 'native'：本应用打开
            if (builtInType == null) {
              builtInType = await showModalBottomSheet<String>(
                context: context,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (ctx) => PickFileTypeSheet(
                  fileName: fileName,
                  fileExtension: fileExt,
                ),
              );

              if (builtInType == null || !context.mounted) return;
              if (savedAction == 'native' || rememberNative) {
                await PreferencesService.saveDefaultOpenAction(
                  fileExt,
                  builtInType,
                );
              }
            }

            // 视频/音频直接流式播放，不下载到本地缓存
            if (builtInType == 'video' || builtInType == 'audio') {
              await _openBuiltInByType(context, path, builtInType);
              return;
            }

            // 图片：构造远程目录图片列表传给 ImageViewerScreen，
            // 让左右滑动浏览整个远程目录的图片（而非仅当前已缓存的单张）。
            if (builtInType == 'image') {
              final conn = activeTab.remoteConnection;
              if (conn != null) {
                const imageExts = [
                  '.jpg',
                  '.jpeg',
                  '.png',
                  '.gif',
                  '.bmp',
                  '.webp',
                  '.heic',
                  '.heif',
                  '.avif',
                  '.jxl',
                ];
                final remoteImages = currentFiles
                    .where(
                      (f) =>
                          !f.isDirectory &&
                          imageExts.contains(
                            FileUtils.effectiveExtensionWithDot(f.path),
                          ),
                    )
                    .map((f) => 'remote://${conn.id}|${f.path}')
                    .toList();
                final currentRemote = 'remote://${conn.id}|$path';
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ImageViewerScreen(
                        imagePath: currentRemote,
                        siblingPaths: remoteImages,
                      ),
                    ),
                  );
                }
                return;
              }
            }

            // 其它类型（文本/PDF 等）：下载后用内置查看器打开
            final localPath = await _downloadRemoteFileVerified(
              remoteClient,
              path,
              fileName,
              progressContext: context,
            );
            if (context.mounted) {
              await _openBuiltInByType(context, localPath, builtInType);
            }
            return;
          } catch (e) {
            // 手动取消不是错误：静音，不弹红色 SnackBar（Issue #83 用户反馈）。
            if (_isRemoteCacheCancelled || e.toString().contains('Cancelled'))
              return;
            debugPrint('远程非媒体文件下载/打开失败: $e');
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(L10n.of(context).e26(e))));
            }
            return;
          }
        }
      } catch (e) {
        debugPrint('下载远程文件失败: $e');
      }
    }

    // 受限目录（Android/{data,obb}）里的文件无法被本 app 的 Dart IO / 外部
    // 应用按干净路径打开（FUSE 拦截 errno 13），必须先拷到普通目录的临时文件
    // 再把 targetPath 换成临时副本。所有格式（含文本/代码、音视频）统一走这里。
    // ⚠️ 复制通道优先级：先用「无授权直访」变体（与「从受限目录复制出去」
    //    完全同源，真机已验证可用），再回退 shell/SAF —— 纯 Shizuku 下 shell
    //    cp 常写出 0 字节却返回成功，只看 existsSync 会把空文件交给播放器，
    //    症状同样是「点了没反应」。因此两条通道都要按内容长度复核。
    var restrictedTempReady = false;
    if (isRestrictedPath(path)) {
      Object? copyFailure;
      debugPrint('[ZenFile][RestrictedOpen] tap path=$path');
      try {
        final tempDir = Directory('/storage/emulated/0/.nfile_temp');
        if (!tempDir.existsSync()) {
          tempDir.createSync(recursive: true);
        }
        final tempPath = p.join(
          tempDir.path,
          'temp_restricted_${DateTime.now().millisecondsSinceEpoch}_${p.basename(path)}',
        );
        final tempFile = File(tempPath);
        bool tempReady() {
          try {
            return tempFile.existsSync() && tempFile.lengthSync() > 0;
          } catch (_) {
            return false;
          }
        }

        var copied = await _copyRestrictedViaNoAuthVariants(
          stripRestrictedVariantMarkers(path),
          tempPath,
        );
        if (copied && !tempReady()) copied = false;

        if (!copied) {
          // 变体不可达（内核已修补等）才走 shell/SAF；先清掉可能残留的空副本。
          try {
            if (tempFile.existsSync()) tempFile.deleteSync();
          } catch (_) {}
          try {
            await RootShizukuService.copyItem(
              path,
              tempPath,
              useRoot: activeTab.useRootMode,
            );
          } catch (e) {
            copyFailure = e;
            debugPrint('Shell/SAF copy failed for restricted file: $e');
          }
        }
        if (tempReady()) {
          targetPath = tempPath;
          restrictedTempReady = true;
          debugPrint('[ZenFile][RestrictedOpen] temp copy ready: $tempPath');
        } else {
          copyFailure ??= '临时副本为空或不可读';
          debugPrint('[ZenFile][RestrictedOpen] temp copy failed: $copyFailure');
        }
      } catch (e) {
        copyFailure = e;
        debugPrint('Error creating temporary copy for restricted file: $e');
      }
      if (targetPath == path && context.mounted) {
        // 不再静默把干净受限路径交给查看器（那样只会「点击无响应」）。
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e26('$copyFailure')),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    // 受限文件已在普通目录落地：这里直接按真实类型分派内置查看器。
    // 通用链路的「打开方式 / 默认动作 / 加密探测」几步会拿原始受限 path 做
    // 判定（或弹窗后静默 return），临时副本改写后容易出现「点了一下什么都没
    // 发生」。受限区本就不可能有加密挂载点，跳过这段最稳。
    if (restrictedTempReady && context.mounted) {
      debugPrint('[ZenFile][RestrictedOpen] dispatch viewer: $targetPath');
      final restrictedDefault = PreferencesService.getDefaultOpenAction(
        FileUtils.effectiveExtensionWithDot(path),
      );
      if (openAction == 'external' ||
          (restrictedDefault?.startsWith('external:') ?? false)) {
        await openWithSystemChooser(
          targetPath,
          packageName: defaultExternalPkg,
        );
        return;
      }
      final opened = await _tryOpenBuiltInDirectly(
        context,
        targetPath,
        includeSiblingPlaylist: false,
      );
      if (!opened) {
        await openFileNatively(
          context,
          targetPath,
          showTypePickerForUnknown: true,
        );
      }
      return;
    }

    // 本地加密文件（音视频 / 图片除外）：先临时解密成磁盘上真实存在的文件。
    //
    // 下面所有分支都按**扩展名 / 文件是否存在**判定，而 crypt 视图给出的 `path`
    // 是**只存在于视图里的虚拟明文路径**（磁盘上是密文名）。不先落地就会出现
    // 「原地加密的 apk 点了不弹安装器」「外部应用提示文件不存在」这类失败。
    // 音视频 / 图片由 `_materializeLocalCryptFileWithFeedback` 原样放行，继续走流式解密链路。
    //
    // ⚠️ 这一段**必须让用户看得见**：解密是个耗时动作，静默等待的用户会以为「没点中」
    // 而离开页面（详见 `_materializeLocalCryptFileWithFeedback` 的注释）。
    if (!activeTab.isRemote &&
        !path.startsWith('http') &&
        !path.startsWith('remote://') &&
        !path.startsWith('cryptremote://')) {
      final materialized = await _materializeLocalCryptFileWithFeedback(
        context,
        targetPath,
      );
      if (materialized == null) {
        // 解密失败：已经提示过用户，这里必须**中止**——继续往下会把一个不存在的
        // 路径丢给安装器/外部应用，症状是「安装包解析失败」，会被误判成包坏了。
        return;
      }
      targetPath = materialized;
    }

    // 默认/弹窗选择了"使用外部应用打开"
    if (openAction == 'external') {
      if (defaultExternalPkg != null) {
        // 「始终」记住的外部应用：直达（应用不可用时内部自动回退系统选择器）
        await openWithSystemChooser(
          targetPath,
          packageName: defaultExternalPkg,
        );
      } else {
        // 旧版本存下的纯 external 值：仅弹系统选择器（不记默认）
        await openWithSystemChooser(targetPath);
      }
      return;
    }

    // forceNative：来自「打开方式...」选择「本应用打开」，强制用内置查看器打开
    if (forceNative) {
      await openFileNatively(
        context,
        targetPath,
        showTypePickerForUnknown: true,
        siblingPaths: siblingPaths,
        siblingNames: siblingNames,
      );
      return;
    }

    // Universal default action check
    // ⚠️ 提到 APK/hasNativeViewer 分支之前：下面的统一弹窗分支同样要用它判断
    // 「该扩展名是否已存过默认」。
    final defaultAction = PreferencesService.getDefaultOpenAction(ext);

    // 「跳过"打开方式"对话框」关闭（默认）且该扩展名**没存过**默认打开方式：
    // 每次打开都先弹统一「打开方式」弹窗（ES 样式：本应用默认勾选 + 外部应用列表
    // + 始终/仅此一次）。浏览页 / 分类页 / 最近 / 收藏等入口统一走 openFile；
    // ⚠️ 必须排在 APK 分支之前——安装包（.apk/.xapk…）在无默认时**也要弹窗选择**，
    // 不再默认交给内置安装器。选「始终」存默认后同格式不再弹。
    if (defaultAction == null && !_skipOpenWithDialog) {
      final choice = await showOpenWithAppChoiceDialog(context, targetPath);
      if (choice != null && context.mounted) {
        if (choice.isNative) {
          if (choice.always) {
            await PreferencesService.saveDefaultOpenAction(ext, 'native');
          }
          if (ApkInstallerService.isApk(targetPath)) {
            // 本应用打开 APK = 内置安装器（保持「选择器模式」设置语义）
            if (PreferencesService.getApkOpenMode() == 'chooser') {
              await openWithSystemChooser(
                targetPath,
                mimeType: 'application/vnd.android.package-archive',
              );
            } else {
              await ApkInstallerService.installApk(context, targetPath);
            }
          } else {
            await openFileNatively(
              context,
              targetPath,
              showTypePickerForUnknown: true,
              siblingPaths: siblingPaths,
              siblingNames: siblingNames,
            );
          }
        } else {
          final pkg = choice.app!.packageName;
          if (choice.always) {
            await PreferencesService.saveDefaultOpenAction(
              ext,
              'external:$pkg',
            );
          }
          await openWithSystemChooser(targetPath, packageName: pkg);
        }
      }
      return;
    }

    // APK 安装包（含 .xapk/.apks/.apkm/.aab bundle）：优先使用内置安装器，
    // 即使用户设过"外部打开"默认也不走系统选择器，避免弹出"打开方式"
    if (ApkInstallerService.isApk(targetPath)) {
      if (PreferencesService.getApkOpenMode() == 'chooser') {
        // 系统选择器模式：交给第三方安装器（批量安装等场景更顺手）
        await openWithSystemChooser(
          targetPath,
          mimeType: 'application/vnd.android.package-archive',
        );
      } else {
        await ApkInstallerService.installApk(context, targetPath);
      }
      return;
    }

    if (hasNativeViewer(targetPath)) {
      if (defaultAction == 'native') {
        await openFileNatively(
          context,
          targetPath,
          siblingPaths: siblingPaths,
          siblingNames: siblingNames,
        );
        return;
      } else if (const [
        'text',
        'audio',
        'video',
        'image',
      ].contains(defaultAction)) {
        // 已保存的具体内置类型：直接以该类型用应用内查看器打开
        // ⚠️ 必须继续透传 siblingPaths：用户若把图片默认打开方式存成 image，
        // 这条分支就是唯一入口，丢掉列表 = 加密图片又变成「1 of 1」。
        await _openBuiltInByType(
          context,
          targetPath,
          defaultAction!,
          siblingPaths: siblingPaths,
          siblingNames: siblingNames,
        );
        return;
      }
    }

    // 默认：使用内置查看器打开
    await openFileNatively(
      context,
      targetPath,
      siblingPaths: siblingPaths,
      siblingNames: siblingNames,
    );
  }

  Future<void> moveItem(
    BuildContext context,
    String sourcePath,
    String destFolderPath, {
    bool showToast = true,
  }) async {
    final name = p.basename(sourcePath);
    final destPath = p.join(destFolderPath, name);

    if (sourcePath == destPath ||
        destFolderPath.startsWith(sourcePath + p.separator)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('无法将文件夹移动到自身或相同位置')));
      return;
    }

    // 加密感知移动（剪切）：源或目标任一处于加密目录时走 crypt 传输（自动加/解密）。
    if (!activeTab.isRemote) {
      final cryptSrc = await _analyzeCryptSource(sourcePath);
      final cryptDst = await _analyzeCryptDestDir(destFolderPath);
      if ((cryptSrc.mount != null && cryptSrc.isEncrypted) ||
          cryptDst.mount != null) {
        // 只在「明文出口」（源是密文、要落到非加密区）设保险箱会话闸门；
        // 搬入加密目录会触发自动加密，属「保护方向」，免验证（2026-10-02 拍板），
        // 与各加密入口的口径一致。源、目标都在加密区内时保守起见仍验证。
        final bool isPlainExit = cryptSrc.mount != null && cryptSrc.isEncrypted;
        if (isPlainExit && !await _ensureVaultSession(context)) return;
        await _cryptAwareCopyOrMove(
          source: sourcePath,
          destFolder: destFolderPath,
          isCut: true,
        );
        if (showToast && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(L10n.of(context).msg05d3c93c)));
        }
        return;
      }
    }

    // Ensure destination parent directory exists recursively
    final destDir = Directory(destFolderPath);
    if (!destDir.existsSync()) {
      await destDir.create(recursive: true);
    }

    activeTab.isLoading = true;
    notifyListeners();

    try {
      final isDir = FileSystemEntity.isDirectorySync(sourcePath);
      if (isRestrictedPath(sourcePath) || isRestrictedPath(destFolderPath)) {
        await RootShizukuService.moveItem(
          sourcePath,
          destPath,
          useRoot: activeTab.useRootMode,
        );
      } else {
        if (isDir) {
          final sourceDir = Directory(sourcePath);
          final destDir = Directory(destPath);
          if (!destDir.existsSync()) {
            await destDir.create(recursive: true);
          }
          try {
            await sourceDir.rename(destPath);
          } catch (e) {
            await _copyDirectory(sourceDir, destDir);
            await sourceDir.delete(recursive: true);
          }
        } else {
          final sourceFile = File(sourcePath);
          final destFile = File(destPath);
          try {
            if (destFile.existsSync()) {
              await destFile.delete();
            }
            await sourceFile.rename(destPath);
          } catch (e) {
            await sourceFile.copy(destPath);
            await sourceFile.delete();
          }
        }
      }

      // 移动成功后即时裁剪媒体列表，防止分类页残留已移走的文件
      MediaProvider.instance?.pruneDeletedMediaPaths([sourcePath]);

      if (showToast) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('成功移动 $name')));
      }
    } catch (e) {
      debugPrint('Error moving item: $e');
      if (showToast) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).e5(e))));
      }
    }

    // 稍等片刻确保文件系统已更新
    await Future.delayed(const Duration(milliseconds: 500));

    // 刷新目标目录所在的tab
    for (int i = 0; i < _tabs.length; i++) {
      if (_tabs[i].currentPath == destFolderPath) {
        await loadDirectoryForTab(
          i,
          destFolderPath,
          showLoading: false,
          clearCache: true,
        );
        break;
      }
    }
    // 刷新源目录（如果源目录是当前打开的其他tab）
    final sourceDir = p.dirname(sourcePath);
    if (sourceDir != destFolderPath) {
      for (int i = 0; i < _tabs.length; i++) {
        if (_tabs[i].currentPath == sourceDir) {
          await loadDirectoryForTab(
            i,
            sourceDir,
            showLoading: false,
            clearCache: true,
          );
          break;
        }
      }
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await for (var entity in source.list(recursive: false)) {
      if (entity is Directory) {
        final newDirectory = Directory(
          p.join(destination.absolute.path, p.basename(entity.path)),
        );
        await newDirectory.create();
        await _copyDirectory(entity.absolute, newDirectory);
      } else if (entity is File) {
        await entity.copy(p.join(destination.path, p.basename(entity.path)));
      }
    }
  }

  Future<void> copyItem(
    BuildContext context,
    String sourcePath,
    String destFolderPath, {
    bool showToast = true,
  }) async {
    final name = p.basename(sourcePath);
    final destPath = p.join(destFolderPath, name);

    if (sourcePath == destPath ||
        destFolderPath.startsWith(sourcePath + p.separator)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('无法将文件夹复制到自身或相同位置')));
      return;
    }

    // 加密感知复制：源或目标任一处于加密目录时走 crypt 传输（自动加/解密）。
    if (!activeTab.isRemote) {
      final cryptSrc = await _analyzeCryptSource(sourcePath);
      final cryptDst = await _analyzeCryptDestDir(destFolderPath);
      if ((cryptSrc.mount != null && cryptSrc.isEncrypted) ||
          cryptDst.mount != null) {
        // 只在「明文出口」（源是密文、要落到非加密区）设保险箱会话闸门；
        // 搬入加密目录会触发自动加密，属「保护方向」，免验证（2026-10-02 拍板），
        // 与各加密入口的口径一致。源、目标都在加密区内时保守起见仍验证。
        final bool isPlainExit = cryptSrc.mount != null && cryptSrc.isEncrypted;
        if (isPlainExit && !await _ensureVaultSession(context)) return;
        await _cryptAwareCopyOrMove(
          source: sourcePath,
          destFolder: destFolderPath,
          isCut: false,
        );
        if (showToast && context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(L10n.of(context).msgb7e3a1c2)));
        }
        return;
      }
    }

    // Ensure destination parent directory exists recursively
    final destDir = Directory(destFolderPath);
    if (!destDir.existsSync()) {
      await destDir.create(recursive: true);
    }

    activeTab.isLoading = true;
    notifyListeners();

    try {
      final isDir = FileSystemEntity.isDirectorySync(sourcePath);
      if (isRestrictedPath(sourcePath) || isRestrictedPath(destFolderPath)) {
        await RootShizukuService.copyItem(
          sourcePath,
          destPath,
          useRoot: activeTab.useRootMode,
        );
      } else {
        if (isDir) {
          final sourceDir = Directory(sourcePath);
          final destDir = Directory(destPath);
          if (!destDir.existsSync()) {
            await destDir.create(recursive: true);
          }
          await _copyDirectory(sourceDir, destDir);
        } else {
          final sourceFile = File(sourcePath);
          final destFile = File(destPath);
          if (destFile.existsSync()) {
            await destFile.delete();
          }
          await sourceFile.copy(destPath);
        }
      }

      if (showToast) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('成功复制 $name')));
      }
    } catch (e) {
      debugPrint('Error copying item: $e');
      if (showToast) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).e6(e))));
      }
    }

    // 稍等片刻确保文件系统已更新
    await Future.delayed(const Duration(milliseconds: 500));

    // 刷新目标目录所在的tab
    for (int i = 0; i < _tabs.length; i++) {
      if (_tabs[i].currentPath == destFolderPath) {
        await loadDirectoryForTab(
          i,
          destFolderPath,
          showLoading: false,
          clearCache: true,
        );
        break;
      }
    }
  }

  @override
  void dispose() {
    _persistTabsDebounce?.cancel();
    _storageVolumesDebounce?.cancel();
    _remoteSourceChangedController.close();
    _navigateToBrowseTabNotifier.dispose();
    _settingsSearchRequestNotifier.dispose();
    _quickActionRequestNotifier.dispose();
    super.dispose();
  }
}

/// 后台模式感知的进度通知器。
///
/// 当 [backgroundMode] 为 true（用户点击"后台"后），所有非 null 的进度赋值
/// 都会被忽略，避免进度对话框重新弹出。设置 null 始终生效以关闭对话框。
/// 新传输开始时需将 [backgroundMode] 重置为 false。
class _BackgroundAwareProgressNotifier
    extends ValueNotifier<FileOperationProgress?> {
  bool backgroundMode = false;
  VoidCallback? onClosed;

  _BackgroundAwareProgressNotifier() : super(null);

  @override
  set value(FileOperationProgress? newValue) {
    // 后台模式下忽略非 null 赋值；null 始终生效（用于关闭对话框）
    if (backgroundMode && newValue != null) return;
    super.value = newValue;
    // 进度置空（传输结束 / 取消）→ 同步清除最小化状态，浮窗按钮消失
    if (newValue == null) onClosed?.call();
  }
}

class FileOperationProgress {
  final int totalFiles;
  final int currentFileIndex;
  final String currentFileName;
  final double percentage; // 0.0 to 1.0
  final double speedMBs; // MB/s
  final Duration eta;
  final int totalBytes;
  final int bytesProcessed;
  final int currentFileBytes; // 当前文件已处理字节（弹窗内圈进度）
  final int currentFileTotal; // 当前文件总字节（内圈分母，0=未知/非字节操作）

  FileOperationProgress({
    required this.totalFiles,
    required this.currentFileIndex,
    required this.currentFileName,
    required this.percentage,
    required this.speedMBs,
    required this.eta,
    required this.totalBytes,
    required this.bytesProcessed,
    this.currentFileBytes = 0,
    this.currentFileTotal = 0,
  });
}

/// 实时传输速率计算器：基于滑动窗口统计最近一段时间内的字节增量，
/// 输出当前瞬时速率（MB/s），避免原先「累计平均速率」在文件间停顿时
/// 持续衰减、无法反映当前链路实际吞吐的问题。
///
/// 用法：
///   final speed = _TransferSpeedTracker(window: const Duration(seconds: 2));
///   speed.add(bytesDelta);   // 每次有字节完成时调用
///   speed.currentMBs();      // 取当前瞬时速率
class _TransferSpeedTracker {
  _TransferSpeedTracker({this.window = const Duration(seconds: 2)});

  final Duration window;

  /// Queue 替代 List：removeFirst() 是 O(1)，避免 removeAt(0) 的 O(n) 开销。
  final Queue<_Sample> _samples = Queue();
  int _totalBytes = 0;

  /// 窗口内有效字节累计，替代 currentMBs() 中的 O(n) fold 遍历。
  int _windowBytes = 0;

  void add(int bytesDelta) {
    if (bytesDelta <= 0) return;
    final now = DateTime.now();
    _samples.addLast(_Sample(now, bytesDelta));
    _totalBytes += bytesDelta;
    _windowBytes += bytesDelta;
    _evict(now);
  }

  /// 当前瞬时速率（MB/s）。窗口内无样本时返回 0。
  double currentMBs() {
    final now = DateTime.now();
    _evict(now);
    if (_windowBytes <= 0) return 0.0;
    final windowSeconds = window.inMilliseconds / 1000.0;
    if (windowSeconds <= 0) return 0.0;
    return (_windowBytes / (1024 * 1024)) / windowSeconds;
  }

  /// 累计已传输字节数（用于 ETA 的剩余字节计算）。
  int get totalBytes => _totalBytes;

  void _evict(DateTime now) {
    final cutoff = now.subtract(window);
    while (_samples.isNotEmpty && _samples.first.time.isBefore(cutoff)) {
      final removed = _samples.removeFirst();
      _windowBytes -= removed.bytes;
    }
  }
}

class _Sample {
  final DateTime time;
  final int bytes;
  _Sample(this.time, this.bytes);
}

// ===================== 分类同步辅助类型（顶层，供 FileManagerProvider 与 UI 共用） =====================

class _ParsedRemotePath {
  final String connectionId;
  final String remotePath;
  _ParsedRemotePath({required this.connectionId, required this.remotePath});
}

/// 分类同步方向。
enum SyncDirection { localToRemote, remoteToLocal, bidirectional }

/// 一个同步单元：把本地目录 [localDir] 与远程目标目录 [remoteTargetPath] 互相同步。
/// [remoteTargetPath] 形如 `remote://{connectionId}|{serverPath}`。
class CategorySyncPair {
  /// 本地基准目录（相对路径基准 / 远程→本地下载落地目录）。
  final String localDir;

  /// 需要同步的实际本地分类文件路径列表（仅这些文件，而非整文件夹）。
  final List<String> localFiles;

  /// 远程基准路径，形如 `remote://{connectionId}|{serverPath}`。
  final String remoteTargetPath;
  const CategorySyncPair({
    required this.localDir,
    required this.localFiles,
    required this.remoteTargetPath,
  });
}

/// 同步结果。
class CategorySyncResult {
  /// 本次同步覆盖（含跳过未变）的本地文件路径列表（用于云徽刷新）。
  final List<String> syncedLocalPaths;
  final int transferredUnits;
  final int syncedCount;
  const CategorySyncResult({
    this.syncedLocalPaths = const [],
    this.transferredUnits = 0,
    this.syncedCount = 0,
  });
}
