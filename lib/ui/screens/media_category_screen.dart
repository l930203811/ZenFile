import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:path/path.dart' as path_helper;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:audio_service/audio_service.dart';
import '../../providers/media_provider.dart';
import '../../services/heif_image_provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/pin_service.dart';
import '../../services/remote/remote_client.dart';
import '../../services/preferences_service.dart';
import '../../services/category_sync_service.dart';
import '../../services/remote_guard_service.dart';
import '../../services/audio_background_handler.dart';
import '../../core/utils.dart';
import '../../core/navigator_key.dart';
import '../../services/app_manager_service.dart';
import '../../services/media_thumbnail_service.dart';
import '../../services/thumb_byte_cache.dart';
import '../../services/folder_share_service.dart';
import '../../models/media_type.dart';
import 'image_viewer_screen.dart';
import 'video_player/video_player_screen.dart';
import 'audio_player/audio_player_screen.dart';
import 'audio_player/audio_artwork_widget.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../widgets/fast_scroll_thumb.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../widgets/file_action_dialogs.dart';
import '../widgets/selection_action_bar.dart';
import '../widgets/multi_select_action_bar.dart';
import '../widgets/liquid_bottom_bar.dart' show kLiquidNavTopGap;
import '../widgets/multi_select_action_dialog.dart';
import '../widgets/swipe_select_item_wrapper.dart';
import '../widgets/batch_rename_dialog.dart';
import '../widgets/create_archive_dialog.dart';
import '../widgets/archive_type_icon.dart';
import '../widgets/file_type_icon.dart';
import '../widgets/install_status_badge.dart';
import '../widgets/remote_path_picker.dart';
import '../widgets/circular_progress_dialog.dart';
import 'internal_file_picker_screen.dart';
import 'media_category_settings_screen.dart';
import '../navigation/shell_navigator.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../widgets/progress_overlay.dart';
import '../widgets/progress_ring_shell.dart';
import '../../services/crypt/crypt_operations.dart';
import '../../services/crypt/vault_crypt_service.dart';
import '../widgets/bulk_crypt_actions.dart';
import '../screens/vault_session_unlock_dialog.dart';
import '../screens/crypt_mount_edit_screen.dart';
import '../widgets/crypt_progress_dialog.dart';

/// 分类页缩略图统一比例：宽高 4:3（横向），网格瓦片与列表缩略图一致。
/// 之前网格用 0.8（4:5 竖向）、列表用 40×40 正方形，均不一致；按用户要求
/// 统一为 4:3，避免正方形裁掉画面两侧。
const double kCategoryThumbAspectRatio = 4 / 3;

/// 列表视图 4:3 缩略图尺寸（宽 48 × 高 36）。
const double kCategoryListThumbWidth = 48;
const double kCategoryListThumbHeight = 36;

/// 分类页文件名最大行数：跟随「文件名显示行数」档位（1 / 3 / 自动完整 8 行）。
/// 列表视图最多 8 行（对标 MT 管理器），网格视图限 3 行避免图标被挤没。
/// 用 select 只订阅 int 档位，避免 provider 其他 notifyListeners
/// 都让滚动中的整个列表重建。
int categoryNameLines(BuildContext context, {int fallback = 1}) {
  final lines = context.select<FileManagerProvider, int>(
    (p) => p.fileNameMaxLines,
  );
  if (fallback == 2) return lines.clamp(2, 3);
  return lines;
}

/// 媒体分类页右上角「查看与排序」菜单动作
enum _ViewMenuAction {
  sortNewest,
  sortOldest,
  sortDateWise,
  sortNewestGrouped,
  sortOldestGrouped,
  sortSizeLargest,
  sortSizeSmallest,
  // 名称排序（中文按拼音首字母 A-Z / Z-A）
  sortNameAsc,
  sortNameDesc,
  viewList,
  viewGrid,
  toggleShowRemoteFiles,
}

/// 分类页右上角同步菜单动作
/// 分类页「备份」菜单动作（仅本地→远程备份，无方向选择）。
enum _SyncMenuAction { toggleAuto, backupNow }

/// 分类页「本地 / 远程」内容过滤范围
enum _ScopeFilter { local, remote }

class MediaCategoryScreen extends StatefulWidget {
  final MediaType mediaType;
  final AssetPathEntity? album;
  final Function(int)? onNavigateTab;

  /// 文件夹视图下钻：非 null 时只显示该父目录下的媒体文件（扁平列表）。
  final String? folderPath;

  const MediaCategoryScreen({
    super.key,
    required this.mediaType,
    this.album,
    this.onNavigateTab,
    this.folderPath,
  });

  @override
  State<MediaCategoryScreen> createState() => _MediaCategoryScreenState();
}

class _MediaCategoryScreenState extends State<MediaCategoryScreen> {
  // Helper: check if artist string is effectively empty (null, empty, or "unknown" from plugin)
  static bool _isUnknownArtist(String? artist) =>
      FileUtils.isUnknownArtist(artist);

  /// 文件夹显示名：根目录显示「内部存储」，其余显示目录名。
  static String _folderDisplayName(String dir) {
    if (dir == '/storage/emulated/0') return '内部存储';
    return path_helper.basename(dir);
  }

  /// 从媒体条目（File 或 SongModel）提取文件路径，用于文件夹封面。
  static String? _sampleItemPath(dynamic item) {
    if (item is String) return item;
    if (item is FileSystemEntity) return item.path;
    if (item is SongModel) return item.data;
    return null;
  }

  Set<String> _selectedFilePaths = {};
  Set<String> _selectedAssetIds = {};

  /// 长按范围选择的锚点键（_keyOfItem 格式）。
  String? _rangeAnchorKey;

  /// 当前可见列表的有序键（各列表构建器 build 时写入，供长按范围填充定位索引）。
  List<String> _visibleOrderKeys = const [];

  /// _visibleOrderKeys 对应的源列表引用。分组 / 排序 / 滚动重建时源列表常常
  /// 是同一个引用，缓存命中时无需再把数万条逐项 map 成 key 列表。
  Object? _visibleOrderSource;

  void _rememberVisibleOrder(List<dynamic> items) {
    if (identical(_visibleOrderSource, items)) return;
    _visibleOrderSource = items;
    _visibleOrderKeys = items.map(_keyOfItem).toList();
  }

  bool get _isSelectionMode =>
      _selectedFilePaths.isNotEmpty || _selectedAssetIds.isNotEmpty;

  bool _showFoldersMode = false;
  List<AssetEntity> _albumAssets = [];
  bool _loadingAlbum = false;

  /// 分类页主列表滚动控制器（快滚滑块用）。
  ///
  /// 同一时间只会挂载一个滚动视图（grid/list/分组视图/文件夹视图互斥），
  /// 各列表构建器的滚动视图统一挂到这个 controller 上；视图切换时 offset
  /// 会由新视图的 applyContentDimensions 自动 clamp，不会越界。
  final ScrollController _categoryScrollController = ScrollController();

  /// 按月分组视图中被折叠的月份（组头文本为键，默认全部展开）
  final Set<String> _collapsedMonthGroups = <String>{};

  // 当前类别的视图模式：true=网格视图, false=列表视图
  late bool _isGridView;

  // 是否显示「继续播放」音频/视频控制器（保护隐私）
  late bool _showResumeAudio;
  late bool _showResumeVideo;

  // 当前类别是否开启「自动同步」（即同步菜单中显示三个方向按钮）
  bool _autoSyncEnabled = false;

  // 当前类别是否显示远程文件（false 时仅显示本地并隐藏「本地/远程」切换；
  // 「全部项目/文件夹」查看模式不受影响，仍正常显示）
  late bool _showRemoteFiles;

  /// 防止自动同步在每次重建时重复触发。
  bool _autoSyncTriggered = false;

  /// 当前「本地 / 远程」过滤范围。默认显示本地内容。
  _ScopeFilter _scopeFilter = _ScopeFilter.local;

  /// 同步菜单的 GlobalKey，用于在切换自动同步开关后让菜单保持展开。
  final GlobalKey<PopupMenuButtonState<_SyncMenuAction>> _syncMenuKey =
      GlobalKey<PopupMenuButtonState<_SyncMenuAction>>();

  /// 支持添加自定义远程目录的类别 → 中文标签。
  static const Map<MediaType, String> _categoryLabels = {
    MediaType.images: '图片',
    MediaType.videos: '视频',
    MediaType.audios: '音频',
    MediaType.documents: '文档',
    MediaType.archives: '压缩包',
    MediaType.downloads: '下载',
    MediaType.apks: '安装包',
    MediaType.screenshots: '截图',
  };

  String get _categoryLabel => _categoryLabels[widget.mediaType]!;

  /// 该类别是否支持远程同步（即支持添加自定义远程目录）。
  bool get _supportsRemoteSync => _categoryLabels.containsKey(widget.mediaType);

  /// 该类别是否支持「全部项目 / 文件夹」二级切换（仅图片/视频/音频有文件夹视图）。
  bool get _supportsFolderView =>
      widget.mediaType == MediaType.images ||
      widget.mediaType == MediaType.videos ||
      widget.mediaType == MediaType.audios;

  /// 是否应在该路径上显示云徽（远程路径，或已同步到远程的本地路径）。
  bool _showCloudBadge(String path) =>
      path.startsWith('remote://') ||
      CategorySyncService.isSyncedLocalPath(path);

  /// 判断某个媒体文件是否归属指定的文件夹磁贴。
  /// 本地文件按父目录精确匹配；远程文件（remote://）若其所在文件夹的 basename
  /// 与本地文件夹磁贴的 basename 一致，则视为同一逻辑文件夹（配合 provider 的文件夹合并，
  /// 下钻时不漏掉远程独有文件）。
  bool _belongsToFolder(String itemPath, String folderPath) {
    if (MediaProvider.parentOfPath(itemPath) == folderPath) return true;
    if (itemPath.startsWith('remote://')) {
      final itemFolderName = path_helper.basename(
        MediaProvider.parentOfPath(itemPath),
      );
      final folderName = path_helper.basename(folderPath);
      if (itemFolderName.isNotEmpty && itemFolderName == folderName)
        return true;
    }
    return false;
  }

  /// 把已置顶的项稳定前移到列表开头，其余保持原顺序。
  /// 与浏览页 file_manager_provider 的置顶行为保持一致。
  List<T> _applyPinnedOrder<T>(List<T> source, String Function(T) pathOf) {
    if (source.isEmpty) return source;
    // 懒分配：绝大多数用户没有置顶项，避免每次 build 都白建两个临时 List。
    List<T>? pinned;
    List<T>? rest;
    var firstPinnedIndex = -1;
    for (var i = 0; i < source.length; i++) {
      final item = source[i];
      if (PinService.isPinned(pathOf(item))) {
        if (pinned == null) {
          pinned = <T>[];
          firstPinnedIndex = i;
        }
        pinned.add(item);
      } else if (pinned != null) {
        (rest ??= <T>[]).add(item);
      }
    }
    if (pinned == null) return source;
    // 第一个置顶项之前的非置顶项保持原顺序，接在置顶项之后。
    return <T>[
      ...pinned,
      if (firstPinnedIndex > 0) ...source.sublist(0, firstPinnedIndex),
      ...?rest,
    ];
  }

  /// 根据当前 [_scopeFilter] 过滤媒体列表。
  /// 当 [_showRemoteFiles] 关闭时，强制仅返回本地文件。
  /// 过滤结果统一经 [_applyPinnedOrder] 使置顶项排在前面。
  List<T> _filterByScope<T>(List<T> source, String Function(T) pathOf) {
    if (source.isEmpty) return source;
    final wantRemote = _showRemoteFiles && _scopeFilter == _ScopeFilter.remote;
    // 单次遍历：全部匹配时保持原 List 引用（不生成新 List），
    // 让 _groupByMonth 的 identity 缓存可以命中；此前每次 build 都
    // `.where().toList()`，导致分组视图每次重建都 O(n) 重算。
    List<T>? filtered;
    for (var i = 0; i < source.length; i++) {
      final item = source[i];
      final matched = MediaProvider.isRemotePath(pathOf(item)) == wantRemote;
      if (matched) {
        filtered?.add(item);
      } else {
        filtered ??= source.sublist(0, i);
      }
    }
    final result = filtered ?? source;
    return _applyPinnedOrder(result, pathOf);
  }

  Future<void> _loadAutoSync() async {
    final enabled = await CategorySyncService.isAutoSyncEnabled(_categoryLabel);
    if (mounted) {
      setState(() {
        _autoSyncEnabled = enabled;
      });
    }
  }

  /// 等待媒体索引完成当前重扫。类别设置页添加远程目录会触发
  /// `MediaProvider.addCustomCategoryPath` → `loadMedia(forceRefresh: true)`，
  /// 若用户紧接着返回点「立即备份」，此时 `_collectCategoryFiles()` 读到的
  /// 本地媒体列表可能尚在重建 → `pairs` 为空 → 误报「未添加自定义远程路径」。
  /// 最多等待 15s，避免极端情况下无限挂起。
  Future<void> _waitForMediaReady(MediaProvider provider) async {
    if (!provider.isLoading) return;
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (provider.isLoading && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
    }
  }

  /// 打开类别界面时自动执行一次本地→远程备份（无需手动点击）。
  /// 若未开启自动备份，则仅在首次进入时记录文件数量基线。
  Future<void> _maybeAutoSync() async {
    if (!mounted) return;
    final provider = Provider.of<MediaProvider>(context, listen: false);
    await _waitForMediaReady(provider);
    final customPaths = provider.customCategoryPaths[_categoryLabel] ?? [];
    final remotePaths = customPaths
        .where((p) => p.startsWith('remote://'))
        .toList();
    if (remotePaths.isEmpty) return;
    final pairs = await _buildSyncPairs(remotePaths);
    if (pairs.isEmpty) return;
    await _runBackup(pairs, auto: true);
  }

  /// 手动「立即备份」：执行一次本地→远程备份。未添加远程路径时提示用户。
  Future<void> _runSyncNow() async {
    final provider = Provider.of<MediaProvider>(context, listen: false);
    await _waitForMediaReady(provider);
    final customPaths = provider.customCategoryPaths[_categoryLabel] ?? [];
    final remotePaths = customPaths
        .where((p) => p.startsWith('remote://'))
        .toList();
    if (remotePaths.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).ui_no_remote_path)),
        );
      }
      return;
    }
    final pairs = await _buildSyncPairs(remotePaths);
    if (pairs.isEmpty) {
      // 远程路径已配置但本地无该类别文件：不再误报「未添加自定义远程路径」。
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).ui_no_matching_files)),
        );
      }
      return;
    }
    await _runBackup(pairs);
  }

  /// 添加本地扫描路径到当前分类。
  Future<void> _addLocalPath() async {
    final fileManager = Provider.of<FileManagerProvider>(
      context,
      listen: false,
    );
    final provider = Provider.of<MediaProvider>(context, listen: false);
    final pickedPaths = await InternalFilePickerScreen.show(
      context,
      rootPath: fileManager.rootPath,
      pickDirectory: true,
    );
    if (pickedPaths != null && pickedPaths.isNotEmpty) {
      for (final p in pickedPaths) {
        provider.addCustomCategoryPath(_categoryLabel, p);
      }
    }
  }

  /// 添加远程扫描路径到当前分类。
  Future<void> _addRemotePath() async {
    final provider = Provider.of<MediaProvider>(context, listen: false);
    final remotePath = await showRemotePathPicker(context);
    if (remotePath != null) {
      provider.addCustomCategoryPath(_categoryLabel, remotePath);
    }
  }

  /// 统一的同步菜单项：左侧固定 24px 图标槽 + 12px 间距 + 文本，
  /// 保证「立即同步」与方向/开关项的标题左对齐，不再突兀。
  PopupMenuEntry<_SyncMenuAction> _syncMenuItem(
    _SyncMenuAction value,
    IconData? icon,
    String label,
  ) {
    final theme = Theme.of(context);
    return PopupMenuItem<_SyncMenuAction>(
      value: value,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: icon == null
                ? const SizedBox.shrink()
                : Icon(
                    icon,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
          ),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }

  /// 切换自动同步开关 / 选择方向后，让菜单保持展开（避免再次点击同步按钮）。
  void _reopenSyncMenu() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncMenuKey.currentState?.showButtonMenu();
    });
  }

  /// 根据当前类别构造「文件级」同步单元列表：仅同步实际分类文件，而非整文件夹。
  /// 本地源绝不包含 remote:// 路径，防止把自定义远程扫描路径里的文件再次同步回远程造成循环/重复。
  Future<List<CategorySyncPair>> _buildSyncPairs(
    List<String> remotePaths,
  ) async {
    final provider = Provider.of<MediaProvider>(context, listen: false);
    // 本地源只取实际分类文件，绝不包含 remote://。
    List<String> localFiles;
    String localDir;
    if (widget.folderPath != null) {
      // 下钻到某个文件夹后执行备份：该文件夹必须是本地路径。
      if (widget.folderPath!.startsWith('remote://')) return [];
      localFiles = _collectCategoryFiles(widget.folderPath);
      // 以主存储根为镜像基准，保留下钻文件夹名（如 DCIM）在远程结构中。
      localDir = _mirrorRoot(localFiles, fallback: widget.folderPath!);
    } else {
      final customPaths = provider.customCategoryPaths[_categoryLabel] ?? [];
      final localCustom = customPaths
          .where((p) => !p.startsWith('remote://') && p.isNotEmpty)
          .toList();
      if (localCustom.isNotEmpty) {
        // 有自定义本地扫描路径：只收集这些路径下的分类文件。
        localFiles = [];
        for (final dir in localCustom) {
          localFiles.addAll(_collectCategoryFiles(dir));
        }
        localDir = _mirrorRoot(localFiles, fallback: localCustom.first);
      } else {
        localFiles = _collectCategoryFiles();
        localDir = _mirrorRoot(localFiles, fallback: '/storage/emulated/0');
      }
    }
    // 仅本地→远程备份：本地无文件则无可备份。
    if (localFiles.isEmpty) return [];

    final pairs = <CategorySyncPair>[];
    for (final remotePath in remotePaths) {
      // 根视图直接用远程基准，镜像保留本地相对结构（DCIM/Pictures 等顶层目录）。
      final remoteBase = (widget.folderPath != null)
          ? _appendSegment(remotePath, path_helper.basename(widget.folderPath!))
          : remotePath;
      pairs.add(
        CategorySyncPair(
          localDir: localDir,
          localFiles: localFiles,
          remoteTargetPath: remoteBase,
        ),
      );
    }
    return pairs;
  }

  /// 计算镜像基准目录：优先用主存储根 `/storage/emulated/0`，
  /// 使 DCIM/Pictures 等顶层目录在远程结构中保留；不在主存储下的文件回退到最长公共目录。
  String _mirrorRoot(List<String> files, {required String fallback}) {
    if (files.isEmpty) return fallback;
    if (files.every(
      (f) => f.startsWith('/storage/emulated/0/') || f == '/storage/emulated/0',
    )) {
      return '/storage/emulated/0';
    }
    return FileManagerProvider.longestCommonDir(files);
  }

  /// 收集当前类别的本地文件路径（排除 remote://）。可限定在某文件夹 [scopeDir] 下。
  List<String> _collectCategoryFiles([String? scopeDir]) {
    final provider = Provider.of<MediaProvider>(context, listen: false);
    final List<String> paths = [];
    switch (widget.mediaType) {
      case MediaType.images:
        paths.addAll(provider.images.map((f) => f.path));
        break;
      case MediaType.videos:
        paths.addAll(provider.videos.map((f) => f.path));
        break;
      case MediaType.audios:
        paths.addAll(
          provider.audios
              .where((s) => !s.data.startsWith('remote://'))
              .map((s) => s.data),
        );
        break;
      case MediaType.screenshots:
        paths.addAll(provider.screenshots.map((f) => f.path));
        break;
      case MediaType.documents:
        paths.addAll(provider.documents.map((f) => f.path));
        break;
      case MediaType.archives:
        paths.addAll(provider.archives.map((f) => f.path));
        break;
      case MediaType.downloads:
        paths.addAll(provider.downloads.map((f) => f.path));
        break;
      case MediaType.apks:
        paths.addAll(provider.apks.map((f) => f.path));
        break;
    }
    var result = paths
        .where((p) => !p.startsWith('remote://') && p.isNotEmpty)
        .toList();
    if (scopeDir != null && scopeDir.isNotEmpty) {
      final prefix = scopeDir.endsWith('/') ? scopeDir : '$scopeDir/';
      result = result
          .where((p) => p == scopeDir || p.startsWith(prefix))
          .toList();
    }
    return result;
  }

  /// 在 remote://{connId}|{serverPath} 的 serverPath 末尾追加一段目录名。
  String _appendSegment(String remotePath, String name) {
    final sep = remotePath.indexOf('|');
    if (sep < 0) return remotePath;
    final prefix = remotePath.substring(0, sep + 1);
    final serverPath = remotePath.substring(sep + 1);
    final base = serverPath.endsWith('/') ? serverPath : '$serverPath/';
    return '$prefix$base$name';
  }

  /// 执行本地→远程备份。手动调用时显示进度对话框；[auto]=true 时静默执行（用于打开界面自动备份），
  /// 完成后记录已备份路径以显示云徽。
  Future<void> _runBackup(
    List<CategorySyncPair> pairs, {
    bool auto = false,
  }) async {
    final fm = Provider.of<FileManagerProvider>(context, listen: false);
    if (auto) {
      try {
        await fm.syncCategoryPairs(
          pairs: pairs,
          categoryLabel: _categoryLabel,
          onStatus: (_) {},
        );
        if (mounted) {
          setState(() {}); // 刷新云徽显示（记录已由 provider 持久化）
          // 立即触发媒体重扫，使本地/远程新增文件即时显示，无需等待后台扫描。
          Provider.of<MediaProvider>(
            context,
            listen: false,
          ).loadMedia(forceRefresh: true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(L10n.of(context).ui_sync_done)),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).ui_backup_failed(e.toString())),
            ),
          );
        }
      }
      return;
    }
    final statusNotifier = ValueNotifier<String>(L10n.of(context).ui_syncing);
    // 双层圆环进度：外圈=整体（已处理文件数/总文件数），内圈=当前文件上传进度。
    final progressNotifier = ValueNotifier<({double overall, double? inner})>((
      overall: 0,
      inner: null,
    ));
    var processed = 0;
    var currentName = '';
    final totalFiles = pairs.fold<int>(
      0,
      (sum, p) => sum + p.localFiles.length,
    );
    // 文件计数器（「3/10」）：仅在多文件时显示。
    final counterNotifier = ValueNotifier<String>('');
    // 进度弹窗句柄：弹窗由 showDialog 推在**根** Navigator，而分类页可能是
    // 「壳内嵌套 Navigator」里的页面（ShellNavigator.push）⇒ 关弹窗必须走句柄，
    // 不能用页面 context（详见 progress_overlay.dart 的 ProgressDialogHandle）。
    final dialogHandle = ProgressDialogHandle();
    void updateProgress(String name, double prog) {
      if (name != currentName) {
        currentName = name;
        processed++;
      }
      final overall = totalFiles > 0
          ? (processed - 1 + prog.clamp(0.0, 1.0)) / totalFiles
          : 0.0;
      progressNotifier.value = (
        overall: overall.clamp(0.0, 1.0),
        inner: prog.clamp(0.0, 1.0),
      );
      // 复用统一计数器（total <= 1 时返回 null ⇒ 不显示）。
      counterNotifier.value =
          ProgressRingShell.counterLabel(processed, totalFiles) ?? '';
    }

    // 关闭进度弹窗（幂等，可重复调用；弹窗已关时什么都不会做）。
    void closeDialog() => dialogHandle.close();

    // 取消 = 真的中断同步（syncCategoryPairs 的每个文件循环都会检查该标志），
    // 再关掉弹窗 —— 只关弹窗的话「取消」看起来像什么都没发生。
    void onCancel() {
      fm.cancelOperation();
      closeDialog();
    }

    // 点击「后台」后的最小化逻辑：关闭弹窗并注册重新打开回调，
    // 由分类页工具栏浮窗按钮（排序按钮左侧）调用 fm.resumeProgress() 重新打开。
    void onBg() {
      closeDialog();
      fm.minimizeProgress(() {
        CircularProgressDialog.show(
          context: context,
          title: L10n.of(context).ui_backup,
          statusNotifier: statusNotifier,
          progressNotifier: progressNotifier,
          counterNotifier: counterNotifier,
          handle: dialogHandle,
          onCancel: onCancel,
          onBackground: onBg,
        );
      });
    }

    if (mounted) {
      unawaited(
        CircularProgressDialog.show(
          context: context,
          title: L10n.of(context).ui_backup,
          statusNotifier: statusNotifier,
          progressNotifier: progressNotifier,
          counterNotifier: counterNotifier,
          handle: dialogHandle,
          onCancel: onCancel,
          onBackground: onBg,
        ),
      );
    }
    try {
      await fm.syncCategoryPairs(
        pairs: pairs,
        categoryLabel: _categoryLabel,
        onStatus: (s) => statusNotifier.value = s,
        onProgress: (name, size, prog) {
          statusNotifier.value = name;
          updateProgress(name, prog);
        },
      );
      if (mounted) {
        progressNotifier.value = (overall: 1.0, inner: null);
        fm.clearMinimizedProgress();
        closeDialog();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).ui_sync_done)));
        setState(() {}); // 刷新云徽显示（记录已由 provider 持久化）
        // 立即触发媒体重扫，使本地/远程新增文件即时显示，无需等待后台扫描。
        Provider.of<MediaProvider>(
          context,
          listen: false,
        ).loadMedia(forceRefresh: true);
      }
    } catch (e) {
      if (mounted) {
        fm.clearMinimizedProgress();
        closeDialog();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // 用户自己点了「取消」不算失败，给中性提示
            content: Text(
              fm.isOperationCancelled
                  ? L10n.of(context).msga45bac47
                  : L10n.of(context).ui_backup_failed(e.toString()),
            ),
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    // shimmer 占位动画的 ticker 改由 [_CategoryShimmerLoading] 自己持有：
    // 随占位出现而创建、随占位消失（数据到达）而销毁。此处原先的页面级
    // `..repeat()` 在加载完成后仍在空转，而分类页是首屏常驻 tab（IndexedStack
    // 保活），等于让帧调度永不进入空闲，白耗 CPU 与电量。

    if (widget.album == null &&
        widget.folderPath == null &&
        (widget.mediaType == MediaType.images ||
            widget.mediaType == MediaType.videos ||
            widget.mediaType == MediaType.audios)) {
      // 按类别独立记忆文件夹/全部项目查看模式；视频/音频默认文件夹查看，图片默认全部项目
      final defaultFolders =
          widget.mediaType == MediaType.videos ||
          widget.mediaType == MediaType.audios;
      _showFoldersMode = PreferencesService.getPreferFoldersInMedia(
        widget.mediaType.name,
        defaultValue: defaultFolders,
      );
    }

    // 按类别初始化视图模式：图片/截图默认网格，其余默认列表
    final defaultGrid =
        widget.mediaType == MediaType.images ||
        widget.mediaType == MediaType.screenshots;
    _isGridView = PreferencesService.getMediaCategoryGridView(
      widget.mediaType.name,
      defaultValue: defaultGrid,
    );

    // 加载播放器控制器显示状态，默认显示
    _showResumeAudio = PreferencesService.getShowResumeAudio();
    _showResumeVideo = PreferencesService.getShowResumeVideo();

    // 加载当前类别「显示远程文件」开关，默认开启（保持既有行为）
    _showRemoteFiles = PreferencesService.getShowRemoteFilesInCategory(
      widget.mediaType.name,
    );

    // 预加载分类同步缓存（云徽判定需在首帧前就绪）
    CategorySyncService.init();
    // 若是通过「远程文件夹」下钻进入的，则默认处于远程范围，否则默认本地范围。
    // 否则新页面 _scopeFilter 会回落到默认的 local，把远程文件夹里的文件按本地范围过滤掉 → 下钻后空白。
    if (widget.folderPath != null &&
        MediaProvider.isRemotePath(widget.folderPath!)) {
      // 远程保护开启且未解锁时：验证 PIN 通过后才进入远程范围（首帧后再弹验证页）
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if (await RemoteGuardService.guard(context) && mounted) {
          setState(() => _scopeFilter = _ScopeFilter.remote);
        }
      });
    }
    // 加载该类别的「自动同步」开关
    _loadAutoSync();

    if (widget.album != null) {
      _loadAlbumAssets();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          Permission.manageExternalStorage.isGranted.then((hasFullPermission) {
            if (hasFullPermission) {
              context.read<MediaProvider>().loadMedia();
            }
          });
        } catch (_) {}
      });
    }

    // 已移除「进入非媒体类别即触发默认目录递归扫描」逻辑：启动预扫描
    // （MediaStore 索引，毫秒级）已覆盖，进类别不再触发全盘递归。
  }

  Future<void> _loadAlbumAssets() async {
    setState(() => _loadingAlbum = true);
    try {
      final count = await widget.album!.assetCountAsync;
      final assets = await widget.album!.getAssetListPaged(
        page: 0,
        size: count,
      );
      if (mounted) {
        setState(() {
          _albumAssets = assets;
          _loadingAlbum = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingAlbum = false);
    }
  }

  String get _title {
    if (widget.album != null) {
      return widget.album!.name;
    }
    if (widget.folderPath != null) {
      return _folderDisplayName(widget.folderPath!);
    }
    switch (widget.mediaType) {
      case MediaType.images:
        return L10n.of(context).cat_images;
      case MediaType.videos:
        return L10n.of(context).cat_videos;
      case MediaType.audios:
        return L10n.of(context).cat_audios;
      case MediaType.documents:
        return L10n.of(context).cat_documents;
      case MediaType.archives:
        return L10n.of(context).msgc806d0fa;
      case MediaType.downloads:
        return L10n.of(context).cat_downloads;
      case MediaType.apks:
        return L10n.of(context).msg03070d08;
      case MediaType.screenshots:
        return L10n.of(context).cat_screenshots;
    }
  }

  /// 当前类别是否属于「无系统索引、需全盘递归扫描」的非媒体类别。
  bool get _isNonMediaScanType =>
      widget.mediaType == MediaType.documents ||
      widget.mediaType == MediaType.archives ||
      widget.mediaType == MediaType.downloads ||
      widget.mediaType == MediaType.apks;

  /// 非媒体类别对应的 provider 列表（供后台扫描期间判断是否为空）。
  List _nonMediaListFor(MediaProvider provider) {
    switch (widget.mediaType) {
      case MediaType.documents:
        return provider.documents;
      case MediaType.archives:
        return provider.archives;
      case MediaType.downloads:
        return provider.downloads;
      case MediaType.apks:
        return provider.apks;
      default:
        return const [];
    }
  }

  IconData get _emptyIcon {
    switch (widget.mediaType) {
      case MediaType.images:
        return Broken.image;
      case MediaType.videos:
        return Broken.video;
      case MediaType.audios:
        return Broken.music;
      case MediaType.documents:
        return Broken.document;
      case MediaType.archives:
        return Broken.box;
      case MediaType.downloads:
        return Broken.document_download;
      case MediaType.apks:
        return Icons.android_rounded;
      case MediaType.screenshots:
        return Broken.mobile;
    }
  }

  void _toggleSelection(String? filePath, String? assetId) {
    setState(() {
      if (filePath != null && filePath.isNotEmpty) {
        if (_selectedFilePaths.contains(filePath)) {
          _selectedFilePaths.remove(filePath);
        } else {
          _selectedFilePaths.add(filePath);
        }
      }
      if (assetId != null && assetId.isNotEmpty) {
        if (_selectedAssetIds.contains(assetId)) {
          _selectedAssetIds.remove(assetId);
        } else {
          _selectedAssetIds.add(assetId);
        }
      }
    });
    // 本页多选态是页面局部状态（不进 activeTab.selectedPaths），单独上报给壳层，
    // 让外层 4-tab 收起、本页操作栏贴底。
    ShellNavigator.setChildSelectionMode(_isSelectionMode);
  }

  /// 条目在范围选择中的键：文件条目用路径，媒体库资产用 `asset:<id>`。
  String _keyOfItem(dynamic item) {
    if (item is AssetEntity) return 'asset:${item.id}';
    final p = _sampleItemPath(item);
    return p ?? 'unknown:${item.hashCode}';
  }

  /// 把一次选择（路径 / 资产 id）转换为范围选择键。
  String? _keyOfSelection(String? filePath, String? assetId) {
    if (filePath != null && filePath.isNotEmpty) return filePath;
    if (assetId != null && assetId.isNotEmpty) return 'asset:$assetId';
    return null;
  }

  /// 长按（MT 式交互重构后，2026-12-19）：
  /// - 多选态长按「已选中」项 → 居中多选动作弹窗（动作作用于全部选中项）；
  /// - 其余（含多选态长按未选中项）→ 单文件三点菜单（与 ⋮ 按钮同一菜单，
  ///   居中样式）。
  void _handleItemLongPress({
    String? name,
    String? filePath,
    String? assetId,
  }) {
    if (_isSelectionMode) {
      final selected = (filePath != null && filePath.isNotEmpty)
          ? _selectedFilePaths.contains(filePath)
          : (assetId != null && assetId.isNotEmpty
              ? _selectedAssetIds.contains(assetId)
              : false);
      if (selected) {
        _showMultiSelectActionDialog();
        return;
      }
    }
    _showSingleItemOptions(
      name: name ??
          ((filePath != null && filePath.isNotEmpty)
              ? path_helper.basename(filePath)
              : ''),
      filePath: filePath,
      assetId: assetId,
    );
  }

  /// 左右滑选择（范围填充版）—— MT 管理器式多选入口（2026-12-19，
  /// 原「长按选择」语义由横向滑动接管，长按改为弹三点菜单/多选弹窗）：
  /// - 已勾选项：再次左右滑 → 取消该项勾选（与轻点勾选开关一致）；
  /// - 非多选状态：选中该项并记录为锚点（与 _toggleSelection 单选行为一致）；
  /// - 多选状态：自动把锚点与当前项之间的全部条目（按当前显示顺序，含两端）
  ///   加入选中；锚点失效时以列表中第一个已选中项为新锚点。
  /// 单击（_toggleSelection）不触发填充，只做普通勾选/取消勾选。
  void _swipeSelect(String? filePath, String? assetId) {
    final curKey = _keyOfSelection(filePath, assetId);
    if (curKey == null) return;
    final isSelected = curKey.startsWith('asset:')
        ? _selectedAssetIds.contains(curKey.substring(6))
        : _selectedFilePaths.contains(curKey);
    if (isSelected) {
      // 已勾选条目再次左右滑：取消该项勾选。
      setState(() {
        if (curKey.startsWith('asset:')) {
          _selectedAssetIds.remove(curKey.substring(6));
        } else {
          _selectedFilePaths.remove(curKey);
        }
        if (!_isSelectionMode || _rangeAnchorKey == curKey) {
          _rangeAnchorKey = null;
        }
      });
      ShellNavigator.setChildSelectionMode(_isSelectionMode);
      return;
    }
    if (!_isSelectionMode || _visibleOrderKeys.isEmpty) {
      _rangeAnchorKey = curKey;
      _toggleSelection(filePath, assetId);
      return;
    }
    final curIdx = _visibleOrderKeys.indexOf(curKey);
    if (curIdx < 0) {
      // 不在当前可见列表：退化为普通单选切换
      _rangeAnchorKey = curKey;
      _toggleSelection(filePath, assetId);
      return;
    }
    int anchorIdx = -1;
    final anchor = _rangeAnchorKey;
    if (anchor != null) {
      final i = _visibleOrderKeys.indexOf(anchor);
      // 主锚点仅在其条目仍处于选中状态时有效（否则以第一个已选中项为准）
      if (i >= 0) {
        final k = _visibleOrderKeys[i];
        final isSel = k.startsWith('asset:')
            ? _selectedAssetIds.contains(k.substring(6))
            : _selectedFilePaths.contains(k);
        if (isSel) anchorIdx = i;
      }
    }
    if (anchorIdx < 0) {
      for (int i = 0; i < _visibleOrderKeys.length; i++) {
        final k = _visibleOrderKeys[i];
        final isSel = k.startsWith('asset:')
            ? _selectedAssetIds.contains(k.substring(6))
            : _selectedFilePaths.contains(k);
        if (isSel) {
          anchorIdx = i;
          break;
        }
      }
    }
    if (anchorIdx < 0) {
      // 已选中项都不在当前列表：退化为普通单选切换
      _rangeAnchorKey = curKey;
      _toggleSelection(filePath, assetId);
      return;
    }
    final lo = anchorIdx < curIdx ? anchorIdx : curIdx;
    final hi = anchorIdx < curIdx ? curIdx : anchorIdx;
    setState(() {
      for (int i = lo; i <= hi; i++) {
        final k = _visibleOrderKeys[i];
        if (k.startsWith('asset:')) {
          _selectedAssetIds.add(k.substring(6));
        } else {
          _selectedFilePaths.add(k);
        }
      }
      // 锚点前移到本次长按项（连续长按可继续扩展范围）
      _rangeAnchorKey = curKey;
    });
    ShellNavigator.setChildSelectionMode(_isSelectionMode);
  }

  void _selectAll(MediaProvider provider) {
    final filePaths = <String>{};
    final assetIds = <String>{};
    // 候选条目的修改时间（供按月分组下「全选只选当前月份」使用）
    final pathDates = <String, DateTime>{};
    final isLocal = _scopeFilter == _ScopeFilter.local;

    if (widget.mediaType == MediaType.images) {
      // 下钻文件夹时，截图也归入该文件夹（与 build 显示列表一致），需同时遍历 screenshots
      // 且仅选中当前文件夹的文件（全部项目时 folderPath 为 null，全选所有）
      final imageSources = widget.folderPath != null
          ? <dynamic>[...provider.images, ...provider.screenshots]
          : provider.images;
      for (final e in imageSources) {
        if (e is FileSystemEntity) {
          if (widget.folderPath != null &&
              !_belongsToFolder(e.path, widget.folderPath!))
            continue;
          final isRemote = e.path.startsWith('remote://');
          if (isLocal ? !isRemote : isRemote) {
            filePaths.add(e.path);
            pathDates[e.path] = _getItemDateTime(e);
          }
        }
      }
    } else if (widget.mediaType == MediaType.videos) {
      for (final e in provider.videos) {
        if (e is FileSystemEntity) {
          if (widget.folderPath != null &&
              !_belongsToFolder(e.path, widget.folderPath!))
            continue;
          final isRemote = e.path.startsWith('remote://');
          if (isLocal ? !isRemote : isRemote) {
            filePaths.add(e.path);
            pathDates[e.path] = _getItemDateTime(e);
          }
        }
      }
    } else if (widget.mediaType == MediaType.screenshots) {
      for (final e in provider.screenshots) {
        if (e is FileSystemEntity) {
          if (widget.folderPath != null &&
              !_belongsToFolder(e.path, widget.folderPath!))
            continue;
          final isRemote = e.path.startsWith('remote://');
          if (isLocal ? !isRemote : isRemote) {
            filePaths.add(e.path);
            pathDates[e.path] = _getItemDateTime(e);
          }
        }
      }
    } else if (widget.mediaType == MediaType.audios) {
      for (final e in provider.audios) {
        final p = e.data;
        if (p.isEmpty) continue;
        if (widget.folderPath != null &&
            !_belongsToFolder(p, widget.folderPath!))
          continue;
        filePaths.add(p);
        pathDates[p] = _getItemDateTime(e);
      }
    } else if (widget.mediaType == MediaType.archives) {
      for (final e in provider.archives) {
        if (widget.folderPath != null &&
            !_belongsToFolder(e.path, widget.folderPath!))
          continue;
        final isRemote = e.path.startsWith('remote://');
        if (isLocal ? !isRemote : isRemote) {
          filePaths.add(e.path);
          pathDates[e.path] = _getItemDateTime(e);
        }
      }
    } else if (widget.mediaType == MediaType.downloads) {
      for (final e in provider.downloads) {
        if (widget.folderPath != null &&
            !_belongsToFolder(e.path, widget.folderPath!))
          continue;
        final isRemote = e.path.startsWith('remote://');
        if (isLocal ? !isRemote : isRemote) {
          filePaths.add(e.path);
          pathDates[e.path] = _getItemDateTime(e);
        }
      }
    } else if (widget.mediaType == MediaType.apks) {
      for (final e in provider.apks) {
        if (widget.folderPath != null &&
            !_belongsToFolder(e.path, widget.folderPath!))
          continue;
        final isRemote = e.path.startsWith('remote://');
        if (isLocal ? !isRemote : isRemote) {
          filePaths.add(e.path);
          pathDates[e.path] = _getItemDateTime(e);
        }
      }
    } else if (widget.mediaType == MediaType.documents) {
      for (final e in provider.documents) {
        if (widget.folderPath != null &&
            !_belongsToFolder(e.path, widget.folderPath!))
          continue;
        final isRemote = e.path.startsWith('remote://');
        if (isLocal ? !isRemote : isRemote) {
          filePaths.add(e.path);
          pathDates[e.path] = _getItemDateTime(e);
        }
      }
    }

    // 按月分组激活时，「全选」只选中当前已选条目所属月份的文件；
    // 当前未选中、跨月选中或日期未知时保持全选。
    final sortOrder = provider.getSortOrderForCategory(_categoryLabel);
    final isGroupedSort =
        sortOrder == MediaSortOrder.newestGrouped ||
        sortOrder == MediaSortOrder.oldestGrouped;
    if (isGroupedSort && _selectedFilePaths.isNotEmpty) {
      String? targetMonth;
      var singleMonth = true;
      for (final p in _selectedFilePaths) {
        final d = pathDates[p];
        if (d == null || d.millisecondsSinceEpoch <= 0) {
          singleMonth = false;
          break;
        }
        final k = _monthKeyOf(d);
        if (targetMonth == null) {
          targetMonth = k;
        } else if (targetMonth != k) {
          singleMonth = false;
          break;
        }
      }
      if (singleMonth && targetMonth != null) {
        final m = targetMonth;
        filePaths.removeWhere(
          (p) => pathDates[p] == null || _monthKeyOf(pathDates[p]!) != m,
        );
      }
    }

    setState(() {
      _selectedFilePaths = filePaths;
      _selectedAssetIds = assetIds;
    });
    ShellNavigator.setChildSelectionMode(_isSelectionMode);
  }

  /// 月份归组键（按月分组的「全选只选当前月份」用）
  String _monthKeyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// 反选：按当前可见顺序 keys 翻转选中状态（与浏览页 invertSelection 同语义，
  /// 只翻当前分类里可见的条目，媒体资产按 asset: 前缀区分）。
  void _invertSelection() {
    setState(() {
      for (final k in _visibleOrderKeys) {
        if (k.startsWith('asset:')) {
          final id = k.substring(6);
          if (_selectedAssetIds.contains(id)) {
            _selectedAssetIds.remove(id);
          } else {
            _selectedAssetIds.add(id);
          }
        } else {
          if (_selectedFilePaths.contains(k)) {
            _selectedFilePaths.remove(k);
          } else {
            _selectedFilePaths.add(k);
          }
        }
      }
    });
    ShellNavigator.setChildSelectionMode(_isSelectionMode);
  }

  /// 多选动作弹窗（与浏览页同一居中样式，[MultiSelectActionDialog]）：
  /// 标题显示选中计数；「设为首页」「加密」为浏览页特有（分类页选择集合
  /// 不在 provider.selectedPaths 里，加密/设首页链路拿不到正确目标）故隐藏；
  /// 选中含压缩包时追加「解压」。动作经 [_executeSelectionAction] 分发到
  /// 本页处理器（支持 remote:// 路径与媒体资产）。
  void _showMultiSelectActionDialog() {
    final fm = context.read<FileManagerProvider>();
    final count = _selectedFilePaths.length + _selectedAssetIds.length;
    MultiSelectActionDialog.show(
      context,
      fm,
      title: L10n.of(context).selectedcount(count),
      hideActions: const {'set_as_home', 'encrypt'},
      extraActions: _selectedFilePaths.any(FileUtils.isArchive)
          ? const ['extract']
          : const [],
      onAction: _executeSelectionAction,
    );
  }

  /// 多选弹窗动作分发：把浏览页动作键映射到本页既有处理器。
  Future<void> _executeSelectionAction(String action) async {
    switch (action) {
      case 'copy':
        await _handleCopyCut(false);
        break;
      case 'cut':
        await _handleCopyCut(true);
        break;
      case 'delete':
        await _handleDelete();
        break;
      case 'rename':
        await _handleBatchRename();
        break;
      case 'extract':
      case 'archive':
      case 'share':
      case 'favorite':
      case 'pin_to_top':
      case 'open_with':
        await _onSelectionActionSelected(action);
        break;
      case 'properties':
        await _showPropertiesDialog();
        break;
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedFilePaths.clear();
      _selectedAssetIds.clear();
      _rangeAnchorKey = null;
    });
    ShellNavigator.setChildSelectionMode(_isSelectionMode);
  }

  @override
  void dispose() {
    // 离开本页时复位壳层选择态，避免返回首页后 4-tab 被一直隐藏。
    ShellNavigator.setChildSelectionMode(false);
    _fallbackRefreshTimer?.cancel();
    _fallbackRefreshTimer = null;
    _categoryScrollController.dispose();
    super.dispose();
  }

  Future<void> _handleCopyCut(bool isCut) async {
    final fm = context.read<FileManagerProvider>();
    // 区分远程与本地选中项。
    final remoteSelected = _selectedFilePaths
        .where((p) => p.startsWith('remote://'))
        .toList();
    final localSelected = _selectedFilePaths
        .where((p) => !p.startsWith('remote://'))
        .toList();
    final paths = localSelected.toList();
    if (_selectedAssetIds.isNotEmpty) {
      final provider = context.read<MediaProvider>();
      final allAssets = [
        ...provider.images,
        ...provider.videos,
        ...provider.screenshots,
      ];
      for (final id in _selectedAssetIds) {
        final match = allAssets.where((a) => a.id == id).firstOrNull;
        if (match != null) {
          final f = await match.file;
          if (f != null) paths.add(f.path);
        }
      }
    }

    // 远程文件加入远程剪贴板（供远程浏览页粘贴）。
    if (remoteSelected.isNotEmpty) {
      final byConn = <String, List<String>>{};
      for (final rp in remoteSelected) {
        final parts = FileManagerProvider.parseRemotePathParts(rp);
        if (parts == null) continue;
        (byConn[parts[0]] ??= []).add(rp);
      }
      if (byConn.length == 1) {
        final conn = FileManagerProvider.connectionForRemotePath(
          remoteSelected.first,
        );
        if (conn != null) {
          final items = remoteSelected.map((rp) {
            final parts = FileManagerProvider.parseRemotePathParts(rp)!;
            final serverName = parts[1].split('/').last;
            return RemoteFileItem(
              name: serverName,
              path: parts[1],
              isDirectory: false,
              size: 0,
              modified: DateTime.now(),
            );
          }).toList();
          fm.setRemoteClipboard(items, isCut: isCut, connection: conn);
        }
      }
    }

    if (paths.isNotEmpty) {
      fm.setClipboard(paths, isCut: isCut);
    }
    if ((paths.isNotEmpty || remoteSelected.isNotEmpty) && mounted) {
      final total = paths.length + remoteSelected.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCut
                ? L10n.of(context).ui_cut_count(total)
                : L10n.of(context).ui_copied_count(total),
          ),
        ),
      );
      _clearSelection();
    }
  }

  Future<void> _handleDelete() async {
    final count = _selectedFilePaths.length + _selectedAssetIds.length;
    if (count == 0) return;

    // 删除前预览条目：文件路径直接用 basename；相册条目取 AssetEntity.title
    // （PhotoManager 的 title 就是文件名，同步可得，不必像确认后那样 await
    // file 打盘）。用 Map 建索引，避免「选中数 × 媒体库总数」的平方级匹配。
    final previewAssets = <String, AssetEntity>{};
    if (_selectedAssetIds.isNotEmpty) {
      final mp = context.read<MediaProvider>();
      for (final a in [...mp.images, ...mp.videos, ...mp.screenshots]) {
        previewAssets[a.id] = a;
      }
    }
    final previewItems = <DeleteConfirmItem>[
      ...FileActionDialogs.itemsFromPaths(_selectedFilePaths).items,
      for (final id in _selectedAssetIds)
        DeleteConfirmItem(
          name: previewAssets[id]?.title ?? id,
          isDirectory: false,
        ),
    ];

    final (confirm, toTrash) = await FileActionDialogs.showDeleteConfirmDialog(
      context,
      content: L10n.of(context).count1(count),
      // 混合本地+远程选择：含远程条目时「移入回收站」勾选框灰色禁用
      // （远程删除不经过回收站）；相册 AssetEntity 恒为本地，不影响判定。
      items: DeleteConfirmItems.from(
        previewItems,
        recycleBinSupported: FileActionDialogs.pathsSupportRecycleBin(
          _selectedFilePaths,
        ),
      ),
    );

    if (confirm == true && mounted) {
      final mediaProvider = context.read<MediaProvider>();
      final fm = context.read<FileManagerProvider>();
      final filePaths = _selectedFilePaths
          .where((p) => !p.startsWith('remote://'))
          .toList();
      final remotePaths = _selectedFilePaths
          .where((p) => p.startsWith('remote://'))
          .toList();
      final assetIds = _selectedAssetIds.toList();

      if (_selectedAssetIds.isNotEmpty) {
        final allAssets = [
          ...mediaProvider.images,
          ...mediaProvider.videos,
          ...mediaProvider.screenshots,
        ];
        for (final id in assetIds) {
          final match = allAssets.where((a) => a.id == id).firstOrNull;
          if (match != null) {
            final f = await match.file;
            if (f != null) filePaths.add(f.path);
          }
        }
      }

      // 远程文件走远程删除。
      if (remotePaths.isNotEmpty) {
        await FileManagerProvider.deleteRemotePaths(remotePaths);
      }
      // 本地文件走与浏览页同一套删除机制（受限路径多通道兜底、回收站带
      // root、目录递归），并收集失败路径做「删除失败」反馈——不再走
      // deleteMediaItems 的裸 File.delete（异常静默吞掉，删不掉也不提示）。
      var failedLocal = <String>[];
      if (filePaths.isNotEmpty) {
        failedLocal = await fm.deleteLocalPaths(filePaths, toTrash: toTrash);
      }
      if (remotePaths.isNotEmpty) {
        await mediaProvider.loadMedia(forceRefresh: true);
      }
      if (mounted) {
        final deletedCount = count - failedLocal.length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              failedLocal.isEmpty
                  ? L10n.of(context).count2(count)
                  : failedLocal.length == count
                  ? L10n.of(context).delete_failed
                  : L10n.of(context).count2(deletedCount),
            ),
          ),
        );
        _clearSelection();
      }
    }
  }

  Future<void> _handlePaste() async {
    final fm = context.read<FileManagerProvider>();
    if (!fm.hasClipboard) return;

    String destDir = '/storage/emulated/0/Download';
    if (widget.mediaType == MediaType.documents)
      destDir = '/storage/emulated/0/Documents';
    if (widget.mediaType == MediaType.archives)
      destDir = '/storage/emulated/0/Download';
    if (widget.mediaType == MediaType.apks)
      destDir = '/storage/emulated/0/Download';

    final dir = Directory(destDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);

    int pastedCount = 0;
    for (final src in fm.clipboardPaths) {
      try {
        final f = File(src);
        if (f.existsSync()) {
          final target = '${dir.path}/${src.split('/').last}';
          if (fm.isCut) {
            f.renameSync(target);
          } else {
            f.copySync(target);
          }
          pastedCount++;
        }
      } catch (_) {}
    }

    fm.clearClipboard();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          L10n.of(context).pastedcountdestdir(pastedCount, destDir),
        ),
      ),
    );
    await context.read<MediaProvider>().loadMedia(forceRefresh: true);
  }

  Future<void> _handleShare() async {
    final count = _selectedFilePaths.length + _selectedAssetIds.length;
    if (count == 0) return;

    final filePaths = _selectedFilePaths.toList();
    if (_selectedAssetIds.isNotEmpty) {
      final mediaProvider = context.read<MediaProvider>();
      final allAssets = [
        ...mediaProvider.images,
        ...mediaProvider.videos,
        ...mediaProvider.screenshots,
      ];
      for (final id in _selectedAssetIds) {
        final match = allAssets.where((a) => a.id == id).firstOrNull;
        if (match != null) {
          final f = await match.file;
          if (f != null) filePaths.add(f.path);
        }
      }
    }

    final exist = filePaths.where(FileSystemEntity.isFileSync).toList();
    if (exist.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).msgfadbb0bc)));
      }
      return;
    }

    // ⚠️ 必须走 [FolderShareService] 而不是直连 `Share.shareXFiles`：
    // 全库分享只有一个入口，JPEG/PNG 才会弹出「普通分享 / 安全分享」选择。
    // 此前分类页两处（本方法与 _showSingleItemOptions 的「分享」项）各自直连
    // `Share.shareXFiles`，导致「安全分享」只在图片查看器/文件管理器里出现，
    // 分类页三点菜单里没有（多入口不一致）。
    await FolderShareService.sharePaths(context, exist);
  }

  Future<void> _handleBatchRename() async {
    final count = _selectedFilePaths.length + _selectedAssetIds.length;
    if (count == 0) return;

    final mediaProvider = context.read<MediaProvider>();
    final filePaths = _selectedFilePaths.toList();
    final assetIds = _selectedAssetIds.toList();

    if (assetIds.isNotEmpty) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()),
      );

      try {
        final allAssets = [
          ...mediaProvider.images,
          ...mediaProvider.videos,
          ...mediaProvider.screenshots,
        ];
        for (final id in assetIds) {
          final match = allAssets.where((a) => a.id == id).firstOrNull;
          if (match != null) {
            final f = await match.file;
            if (f != null) filePaths.add(f.path);
          }
        }
      } catch (e) {
        debugPrint('Error resolving assets: $e');
      } finally {
        if (mounted) {
          Navigator.pop(context);
        }
      }
    }

    if (filePaths.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).msg3ad97542)));
      }
      return;
    }

    if (filePaths.length == 1) {
      if (mounted) {
        final filePath = filePaths.first;
        final currentName = path_helper.basename(filePath);
        final newName = await FileActionDialogs.showRenameDialog(
          context,
          currentName: currentName,
          title: L10n.of(context).msgc8ce4b36,
          hint: L10n.of(context).msgf139c5cf,
          actionText: L10n.of(context).msgc8ce4b36,
        );
        if (newName != null && newName.isNotEmpty && mounted) {
          if (filePath.startsWith('remote://')) {
            final ok = await FileManagerProvider.renameRemotePath(
              filePath,
              newName,
            );
            if (!ok && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(L10n.of(context).rename_failed)),
              );
              return;
            }
          } else {
            try {
              await context.read<FileManagerProvider>().renameFile(
                filePath,
                newName,
              );
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).e25(e))),
                );
              }
              return;
            }
          }
          _clearSelection();
          await context.read<MediaProvider>().loadMedia(forceRefresh: true);
        }
      }
      return;
    }

    if (!mounted) return;

    // 远程文件批量重命名（本地仍走 BatchRenameDialog）。
    if (filePaths.every((p) => p.startsWith('remote://'))) {
      final baseName = await FileActionDialogs.showRenameDialog(
        context,
        currentName: path_helper.basename(filePaths.first),
        title: L10n.of(context).msgc8ce4b36,
        hint: L10n.of(context).msgf139c5cf,
        actionText: L10n.of(context).msgc8ce4b36,
      );
      if (baseName != null && baseName.isNotEmpty && mounted) {
        await FileManagerProvider.renameRemotePaths(filePaths, baseName);
        _clearSelection();
        await context.read<MediaProvider>().loadMedia(forceRefresh: true);
      }
      return;
    }

    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (ctx) => BatchRenameDialog(
        provider: context.read<FileManagerProvider>(),
        selectedPaths: filePaths,
      ),
    );

    if (mounted) {
      _clearSelection();
      await context.read<MediaProvider>().loadMedia(forceRefresh: true);
    }
  }

  Future<void> _showPropertiesDialog({
    String? singleFilePath,
    String? singleAssetId,
  }) async {
    final resolved = <String>[];
    if (singleFilePath != null) {
      resolved.add(singleFilePath);
    } else {
      resolved.addAll(_selectedFilePaths);
    }

    final assetIds = singleAssetId != null
        ? [singleAssetId]
        : _selectedAssetIds.toList();
    if (assetIds.isNotEmpty) {
      final mediaProvider = context.read<MediaProvider>();
      final allAssets = [
        ...mediaProvider.images,
        ...mediaProvider.videos,
        ...mediaProvider.screenshots,
      ];
      for (final id in assetIds) {
        final match = allAssets.where((a) => a.id == id).firstOrNull;
        if (match == null) continue;
        final f = await match.file;
        if (f != null) resolved.add(f.path);
      }
    }

    if (!mounted || resolved.isEmpty) return;
    final fileProvider = context.read<FileManagerProvider>();
    showDialog(
      context: context,
      builder: (ctx) => PropertiesModalDialog(
        selectedPaths: resolved,
        provider: fileProvider,
      ),
    );
  }

  Future<void> _showSingleItemOptions({
    required String name,
    String? filePath,
    String? assetId,
  }) async {
    final bool isEncrypted =
        filePath != null && await CryptOperations.isEncryptedFile(filePath);
    if (!mounted) return;
    // 顶部标题：与浏览页 FileActionSheet 一致显示文件名；没有真实路径
    // （如仅拿到 asset 标题）时退回调用方传入的展示名，避免标题空白。
    final rawTitle = (filePath != null && filePath.isNotEmpty)
        ? path_helper.basename(filePath)
        : name;
    final sheetTitle = rawTitle.trim().isNotEmpty ? rawTitle : null;
    // 与浏览页文件/文件夹三点菜单一致：居中 Dialog 样式（2026-12-19 统一）。
    return ActionGridSheet.show(
      context,
      centered: true,
      title: sheetTitle,
      items: <ActionItem>[
        if (filePath != null && FileUtils.isArchive(filePath))
          ActionItem(
            icon: Broken.archive,
            label: L10n.of(context).ui_extract,
            onTap: () {
              context.read<FileManagerProvider>().extractArchiveDirectly(
                context,
                filePath,
              );
            },
          ),
        ActionItem(
          icon: Broken.document_copy,
          label: L10n.of(context).ui_copy,
          onTap: () async {
            if (filePath != null && filePath.startsWith('remote://')) {
              context.read<FileManagerProvider>().copyRemotePathToClipboard(
                filePath,
                isCut: false,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied $name to clipboard')),
                );
              }
              return;
            }
            String? target = filePath;
            if (assetId != null) {
              final provider = context.read<MediaProvider>();
              final allAssets = [
                ...provider.images,
                ...provider.videos,
                ...provider.screenshots,
              ];
              final match = allAssets.where((a) => a.id == assetId).firstOrNull;
              if (match != null) {
                final f = await match.file;
                target = f?.path;
              }
            }
            if (target != null && mounted) {
              context.read<FileManagerProvider>().setClipboard([
                target,
              ], isCut: false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Copied $name to clipboard')),
              );
            }
          },
        ),
        ActionItem(
          icon: Broken.scissor,
          label: L10n.of(context).ui_cut,
          onTap: () async {
            if (filePath != null && filePath.startsWith('remote://')) {
              context.read<FileManagerProvider>().copyRemotePathToClipboard(
                filePath,
                isCut: true,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Cut $name to clipboard')),
                );
              }
              return;
            }
            String? target = filePath;
            if (assetId != null) {
              final provider = context.read<MediaProvider>();
              final allAssets = [
                ...provider.images,
                ...provider.videos,
                ...provider.screenshots,
              ];
              final match = allAssets.where((a) => a.id == assetId).firstOrNull;
              if (match != null) {
                final f = await match.file;
                target = f?.path;
              }
            }
            if (target != null && mounted) {
              context.read<FileManagerProvider>().setClipboard([
                target,
              ], isCut: true);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text('Cut $name to clipboard')));
            }
          },
        ),
        ActionItem(
          icon: Broken.trash,
          label: L10n.of(context).ui_delete,
          destructive: true,
          onTap: () async {
            if (filePath != null && filePath.startsWith('remote://')) {
              final ok = await FileManagerProvider.deleteRemotePath(filePath);
              if (ok && mounted) {
                await context.read<MediaProvider>().loadMedia(
                  forceRefresh: true,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).name(name))),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).delete_failed)),
                );
              }
              return;
            }
            final (
              confirm,
              toTrash,
            ) = await FileActionDialogs.showDeleteConfirmDialog(
              context,
              content: L10n.of(context).msgee14ee27,
              items: DeleteConfirmItems.from([
                DeleteConfirmItem(name: name, isDirectory: false),
              ]),
            );
            if (confirm == true && mounted) {
              final mediaProvider = context.read<MediaProvider>();
              List<String> files = [];
              if (filePath != null) files.add(filePath);
              if (assetId != null) {
                final allAssets = [
                  ...mediaProvider.images,
                  ...mediaProvider.videos,
                  ...mediaProvider.screenshots,
                ];
                final match = allAssets
                    .where((a) => a.id == assetId)
                    .firstOrNull;
                if (match != null) {
                  final f = await match.file;
                  if (f != null) files.add(f.path);
                }
              }
              await mediaProvider.deleteMediaItems(
                filePaths: files,
                assetIds: assetId != null ? [assetId] : [],
                toTrash: toTrash,
              );
              if (files.isNotEmpty) {
                mediaProvider.pruneDeletedMediaPaths(files);
              }
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).name(name))),
                );
              }
            }
          },
        ),
        if (filePath != null)
          ActionItem(
            icon: Broken.edit,
            label: L10n.of(context).msgc8ce4b36,
            onTap: () async {
              if (filePath!.startsWith('remote://')) {
                final currentName = path_helper.basename(filePath!);
                final newName = await FileActionDialogs.showRenameDialog(
                  context,
                  currentName: currentName,
                  title: L10n.of(context).msgc8ce4b36,
                  hint: L10n.of(context).msgf139c5cf,
                  actionText: L10n.of(context).msgc8ce4b36,
                );
                if (newName != null && newName.isNotEmpty && mounted) {
                  final ok = await FileManagerProvider.renameRemotePath(
                    filePath!,
                    newName,
                  );
                  if (ok && mounted) {
                    await context.read<MediaProvider>().loadMedia(
                      forceRefresh: true,
                    );
                  } else if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(L10n.of(context).rename_failed)),
                    );
                  }
                }
                return;
              }
              final currentName = path_helper.basename(filePath!);
              final newName = await FileActionDialogs.showRenameDialog(
                context,
                currentName: currentName,
                title: L10n.of(context).msgc8ce4b36,
                hint: L10n.of(context).msgf139c5cf,
                actionText: L10n.of(context).msgc8ce4b36,
              );
              if (newName != null && newName.isNotEmpty && mounted) {
                try {
                  await context.read<FileManagerProvider>().renameFile(
                    filePath!,
                    newName,
                  );
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(L10n.of(context).e25(e))),
                    );
                  }
                  return;
                }
                context.read<MediaProvider>().loadMedia(forceRefresh: true);
              }
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: Broken.folder_open,
            label: L10n.of(context).msgcd8264f1,
            onTap: () {
              if (filePath!.startsWith('remote://')) {
                context.read<FileManagerProvider>().showRemoteFileInLocation(
                  filePath!,
                );
              } else {
                context.read<FileManagerProvider>().showFileInLocation(
                  filePath!,
                );
              }
              Navigator.popUntil(context, (route) => route.isFirst);
              widget.onNavigateTab?.call(1);
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: Broken.eye,
            label: L10n.of(context).msg2a4cfb07,
            onTap: () {
              context.read<FileManagerProvider>().showOpenWithSheet(
                context,
                filePath!,
              );
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: Broken.box_add,
            label: L10n.of(context).ui_compress,
            onTap: () async {
              final fm = context.read<FileManagerProvider>();
              final currentName = path_helper.basename(filePath!);
              final res = await CreateArchiveDialog.show(
                context,
                initialName: currentName,
                isMultiSelection: false,
              );
              if (res != null) {
                final rootContext = navigatorKey.currentContext ?? context;
                await fm.createArchive(
                  archiveName: res.archiveName,
                  format: res.format,
                  compressionLevel: res.compressionLevel,
                  password: res.password,
                  splitSizeMB: res.splitSizeMB,
                  deleteSource: res.deleteSource,
                  separateArchives: res.separateArchives,
                  targetPaths: [filePath!],
                  context: rootContext,
                );
              }
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: isEncrypted ? Broken.unlock : Broken.lock,
            label: isEncrypted
                ? L10n.of(context).crypt_action_decrypt
                : L10n.of(context).vault_action_encrypt,
            onTap: () {
              if (isEncrypted) {
                _handleDecrypt(context, filePath!);
              } else {
                _handleEncrypt(context, filePath!);
              }
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: Icons.push_pin,
            label: PinService.isPinned(filePath)
                ? L10n.of(context).ui_unpin
                : L10n.of(context).ui_pin_to_top,
            onTap: () {
              context.read<FileManagerProvider>().togglePinPath(filePath!);
            },
          ),
        if (filePath != null)
          ActionItem(
            icon: Broken.folder_favorite,
            label: L10n.of(context).ui_favorite,
            onTap: () {
              _addFavoriteSingle(
                filePath: filePath,
                assetId: assetId,
                name: name,
              );
            },
          ),
        ActionItem(
          icon: Broken.info_circle,
          label: L10n.of(context).ui_properties,
          onTap: () {
            _showPropertiesDialog(
              singleFilePath: filePath,
              singleAssetId: assetId,
            );
          },
        ),
        ActionItem(
          icon: Icons.share_outlined,
          label: L10n.of(context).ui_share,
          onTap: () async {
            String? target = filePath;
            if (assetId != null) {
              final provider = context.read<MediaProvider>();
              final allAssets = [
                ...provider.images,
                ...provider.videos,
                ...provider.screenshots,
              ];
              final match = allAssets.where((a) => a.id == assetId).firstOrNull;
              if (match != null) {
                final f = await match.file;
                target = f?.path;
              }
            }
            if (target != null && FileSystemEntity.isFileSync(target)) {
              // 与多选分享（_handleShare）共用同一入口：JPEG/PNG 会先问
              // 「普通分享 / 安全分享」，其余格式直接普通分享。
              await FolderShareService.sharePaths(context, [target]);
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).msg8bf52387)),
                );
              }
            }
          },
        ),
      ],
    );
  }

  Future<bool> _ensureMasterPassword(BuildContext context) async {
    if (await VaultCryptService.instance.hasMasterPassword()) return true;
    if (!context.mounted) return false;
    final l10n = L10n.of(context);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.crypt_need_master_title),
        content: Text(l10n.crypt_need_master_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.vault_go_set_password),
          ),
        ],
      ),
    );
    if (go != true || !context.mounted) return false;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CryptMountEditScreen()),
    );
    return VaultCryptService.instance.hasMasterPassword();
  }

  Future<void> _handleEncrypt(BuildContext context, String path) async {
    // 加密是「保护方向」操作，不过保险箱会话闸门（闸门只守明文出口）。
    if (!await _ensureMasterPassword(context)) return;
    final mode = await BulkCryptActions.promptEncryptionMode(context);
    if (mode == null) return;
    final ctl = CryptProgressController();
    if (!context.mounted) return;
    // 弹窗推在**根** Navigator，而分类页可能跑在壳内嵌套 Navigator（ShellNavigator）
    // 里 ⇒ 关弹窗必须用句柄走弹窗自己的 context，否则会弹掉分类页、弹窗留在屏上。
    final dialogHandle = ProgressDialogHandle();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        dialogHandle.attach(dialogContext);
        return ValueListenableBuilder<CryptProgressData?>(
          valueListenable: ctl.notifier,
          builder: (_, v, __) => CryptProgressDialog(
            message: L10n.of(context).vault_encrypting,
            progress: v,
          ),
        );
      },
    );
    try {
      if (mode == 'inplace') {
        await VaultCryptService.instance.encryptInPlace(
          sourcePath: path,
          onProgress: ctl.onOverall,
          onFileProgress: ctl.onFile,
        );
      } else {
        await VaultCryptService.instance.encryptToSandbox(
          sourcePath: path,
          onProgress: ctl.onOverall,
          onFileProgress: ctl.onFile,
        );
      }
      if (context.mounted) {
        dialogHandle.close();
        context.read<MediaProvider>().loadMedia(forceRefresh: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_encrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        dialogHandle.close();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_encrypt_failed(e.toString())),
          ),
        );
      }
    } finally {
      ctl.dispose();
    }
  }

  Future<void> _handleDecrypt(BuildContext context, String path) async {
    if (!await requireVaultSessionUnlock(context)) return;
    if (!await _ensureMasterPassword(context)) return;
    final ctl = CryptProgressController();
    if (!context.mounted) return;
    // 弹窗推在**根** Navigator，而分类页可能跑在壳内嵌套 Navigator（ShellNavigator）
    // 里 ⇒ 关弹窗必须用句柄走弹窗自己的 context，否则会弹掉分类页、弹窗留在屏上。
    final dialogHandle = ProgressDialogHandle();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        dialogHandle.attach(dialogContext);
        return ValueListenableBuilder<CryptProgressData?>(
          valueListenable: ctl.notifier,
          builder: (_, v, __) => CryptProgressDialog(
            message: L10n.of(context).vault_decrypting,
            progress: v,
          ),
        );
      },
    );
    try {
      await VaultCryptService.instance.decryptInPlace(
        encryptedPath: path,
        onProgress: ctl.onOverall,
        onFileProgress: ctl.onFile,
      );
      if (context.mounted) {
        dialogHandle.close();
        context.read<MediaProvider>().loadMedia(forceRefresh: true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_decrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        dialogHandle.close();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_decrypt_failed(e.toString())),
          ),
        );
      }
    } finally {
      ctl.dispose();
    }
  }

  Future<void> _addFavoriteSingle({
    String? filePath,
    String? assetId,
    required String name,
  }) async {
    final fm = context.read<FileManagerProvider>();
    String? target = filePath;
    if (target == null && assetId != null) {
      final provider = context.read<MediaProvider>();
      final allAssets = [
        ...provider.images,
        ...provider.videos,
        ...provider.screenshots,
      ];
      final match = allAssets.where((a) => a.id == assetId).firstOrNull;
      if (match != null) {
        final f = await match.file;
        target = f?.path;
      }
    }
    if (target == null || !mounted) return;
    // 与「编辑收藏」同一编辑器（路径/名称/分组），标题「添加收藏」；
    // 先弹窗确认再保存，与浏览页三点菜单行为一致。
    final result = await FileActionDialogs.showFavoriteEditor(
      context,
      existingGroups: fm.getFavoriteGroups(),
      initialPath: target,
      initialName: name,
      title: L10n.of(context).ui_add_favorite,
    );
    if (result == null || !mounted) return; // 用户取消
    if (fm.isFavorite(result.path) && result.path != target) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context).msg_favorite_exists),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    // 路径可被编辑，按最终路径重新判断是否目录。
    final isDirFinal = Directory(result.path).existsSync();
    fm.addFavorite(
      result.path,
      result.name,
      isDirFinal,
      group: (result.group ?? '').isEmpty ? null : result.group,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(L10n.of(context).msg_favorited(result.name)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fm = context.watch<FileManagerProvider>();
    final canPaste =
        (widget.mediaType == MediaType.downloads ||
            widget.mediaType == MediaType.documents ||
            widget.mediaType == MediaType.archives ||
            widget.mediaType == MediaType.apks) &&
        fm.hasClipboard;

    // 多选模式下按返回键仅清除选中，而不是退出类别预览页
    return PopScope(
      canPop: !_isSelectionMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelectionMode) {
          _clearSelection();
        }
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            _isSelectionMode
                ? L10n.of(context).ui_selected_count(
                    _selectedFilePaths.length + _selectedAssetIds.length,
                  )
                : _title,
          ),
          leading: _isSelectionMode
              ? IconButton(
                  icon: const Icon(Broken.close_square),
                  onPressed: _clearSelection,
                )
              : null,
          actions: [
            if (_isSelectionMode)
              Consumer<MediaProvider>(
                builder: (context, provider, child) => IconButton(
                  icon: const Icon(Broken.task_square),
                  tooltip: L10n.of(context).ui_select_all,
                  onPressed: () => _selectAll(provider),
                ),
              )
            else ...[
              if (canPaste)
                IconButton(
                  icon: const Icon(Broken.clipboard),
                  tooltip: L10n.of(context).msg419be096,
                  onPressed: _handlePaste,
                ),
              // 备份进度最小化浮窗按钮（位于排序按钮左侧）；点击重新打开进度页
              ValueListenableBuilder<bool>(
                valueListenable: fm.progressMinimized,
                builder: (ctx, minimized, _) {
                  if (!minimized) return const SizedBox.shrink();
                  return IconButton(
                    icon: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.sync,
                          size: 12,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                    tooltip: L10n.of(context).ui_background,
                    onPressed: () => fm.resumeProgress(),
                  );
                },
              ),
              // 查看与排序综合菜单：排序选项 + 列表/网格视图
              // （「显示播放器控制器」「记住播放位置」已迁至类别设置页）
              Consumer<MediaProvider>(
                builder: (context, provider, child) {
                  return PopupMenuButton<_ViewMenuAction>(
                    icon: const Icon(Icons.sort),
                    tooltip: L10n.of(context).ui_sort_options,
                    onSelected: (action) async {
                      switch (action) {
                        case _ViewMenuAction.sortNewest:
                          provider.setSortOrder(
                            MediaSortOrder.newest,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortOldest:
                          provider.setSortOrder(
                            MediaSortOrder.oldest,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortDateWise:
                          provider.setSortOrder(
                            MediaSortOrder.dateWise,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortNewestGrouped:
                          provider.setSortOrder(
                            MediaSortOrder.newestGrouped,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortOldestGrouped:
                          provider.setSortOrder(
                            MediaSortOrder.oldestGrouped,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortSizeLargest:
                          provider.setSortOrder(
                            MediaSortOrder.sizeLargest,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortSizeSmallest:
                          provider.setSortOrder(
                            MediaSortOrder.sizeSmallest,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortNameAsc:
                          provider.setSortOrder(
                            MediaSortOrder.nameAsc,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.sortNameDesc:
                          provider.setSortOrder(
                            MediaSortOrder.nameDesc,
                            category: _categoryLabel,
                          );
                          break;
                        case _ViewMenuAction.viewList:
                          setState(() => _isGridView = false);
                          await PreferencesService.saveMediaCategoryGridView(
                            widget.mediaType.name,
                            false,
                          );
                          break;
                        case _ViewMenuAction.viewGrid:
                          setState(() => _isGridView = true);
                          await PreferencesService.saveMediaCategoryGridView(
                            widget.mediaType.name,
                            true,
                          );
                          break;
                        case _ViewMenuAction.toggleShowRemoteFiles:
                          final newValue = !_showRemoteFiles;
                          await PreferencesService.saveShowRemoteFilesInCategory(
                            widget.mediaType.name,
                            newValue,
                          );
                          setState(() {
                            _showRemoteFiles = newValue;
                            // 关闭远程显示时自动切回本地范围，避免列表被远程过滤器清空
                            if (!newValue) _scopeFilter = _ScopeFilter.local;
                          });
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortNewest,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.newest,
                        child: Text(L10n.of(context).msg5093bc80),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortOldest,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.oldest,
                        child: Text(L10n.of(context).ui_oldest_first),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortDateWise,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.dateWise,
                        child: Text(L10n.of(context).msgbc74b5a8),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortNewestGrouped,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.newestGrouped,
                        child: Text(L10n.of(context).msgef7ae768),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortOldestGrouped,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.oldestGrouped,
                        child: Text(L10n.of(context).msgb8140039),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortSizeLargest,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.sizeLargest,
                        child: Text(L10n.of(context).msg2e2a26bb),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortSizeSmallest,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.sizeSmallest,
                        child: Text(L10n.of(context).ui_size_small),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortNameAsc,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.nameAsc,
                        child: Text(L10n.of(context).ui_name_asc),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.sortNameDesc,
                        checked:
                            provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.nameDesc,
                        child: Text(L10n.of(context).za),
                      ),
                      const PopupMenuDivider(),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.viewList,
                        checked: !_isGridView,
                        child: Row(
                          children: [
                            const Icon(Broken.row_vertical, size: 18),
                            const SizedBox(width: 8),
                            Text(L10n.of(context).msg829cb1dd),
                          ],
                        ),
                      ),
                      CheckedPopupMenuItem(
                        value: _ViewMenuAction.viewGrid,
                        checked: _isGridView,
                        child: Row(
                          children: [
                            const Icon(Broken.element_3, size: 18),
                            const SizedBox(width: 8),
                            Text(L10n.of(context).ui_grid_view),
                          ],
                        ),
                      ),
                      if (_supportsRemoteSync) ...[
                        const PopupMenuDivider(),
                        // 修复：原先同时叠了「左侧 ✓（checked）」「Row 里的
                        // toggle_on/off 图标」「随状态翻转的 显示/隐藏 标题」三种
                        // 互相打架的信号，用户无法判断点下去是隐藏还是显示。
                        // 改为与排序/视图菜单项一致的单一信号：固定标题 +
                        // checked ✓（✓ = 当前正在显示远程文件）。不再画 toggle 图标，
                        // 标题也不再翻转，避免「状态」与「下一步动作」语义混淆。
                        CheckedPopupMenuItem(
                          value: _ViewMenuAction.toggleShowRemoteFiles,
                          checked: _showRemoteFiles,
                          child: Text(L10n.of(context).ui_show_remote_files),
                        ),
                      ],
                    ],
                  );
                },
              ),
              Consumer<MediaProvider>(
                builder: (context, provider, child) {
                  final refreshing = provider.isLoading;
                  return IconButton(
                    icon: const Icon(Icons.refresh),
                    // 刷新进行中禁用并置灰，避免狂点刷新重复触发全量扫描/并发重建导致闪退
                    onPressed: refreshing
                        ? null
                        : () async {
                            await provider.loadMedia(forceRefresh: true);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    L10n.of(context).ui_refresh_done,
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                    tooltip: L10n.of(context).ui_refresh,
                  );
                },
              ),
              if (_supportsRemoteSync) _buildBackupButton(theme),
              // 检测新增文件并触发自动备份（进入类别且媒体加载完成后执行一次）
              if (_autoSyncEnabled)
                Consumer<MediaProvider>(
                  builder: (context, provider, child) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      // 守卫：防止每次重建重复触发自动备份
                      if (_autoSyncTriggered) return;
                      final currentCount = _collectCategoryFiles().length;
                      if (provider.isLoaded && currentCount > 0) {
                        _autoSyncTriggered = true;
                        _maybeAutoSync();
                      }
                    });
                    return const SizedBox.shrink();
                  },
                ),
              // 类别设置按钮（右侧最末）：进入当前分类的「类别设置」页
              IconButton(
                icon: const Icon(Broken.setting_2),
                tooltip: L10n.of(context).ui_category_settings_title,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MediaCategorySettingsScreen(
                        mediaType: widget.mediaType,
                      ),
                    ),
                  ).then((_) {
                    // 设置页可能改过「显示播放器控制器」，返回后刷新
                    if (!mounted) return;
                    setState(() {
                      _showResumeAudio =
                          PreferencesService.getShowResumeAudio();
                      _showResumeVideo =
                          PreferencesService.getShowResumeVideo();
                    });
                  });
                },
              ),
            ],
          ],
        ),
        body: Column(
          children: [
            // 「本地 / 远程」切换只在允许显示远程文件时有意义；
            // 隐藏远程文件后列表固定为本地，没必要再占一行。
            if (widget.album == null &&
                widget.folderPath == null &&
                _supportsRemoteSync &&
                _showRemoteFiles)
              _buildScopeToggle(theme),
            // 「全部项目 / 文件夹」是独立的查看模式，与远程显示开关无关：
            // 隐藏远程文件后仍必须保留，否则停在文件夹视图时用户切不回来。
            if (widget.album == null &&
                widget.folderPath == null &&
                _supportsFolderView)
              _buildFoldersToggle(theme),
            // 「继续播放 / 正在播放」控制器：放回列表顶部（用户反馈 2026-11-15：
            // 放到底部会干扰列表滑动；悬浮可拖拽方案备选，暂不启用）。
            if (widget.album == null &&
                widget.mediaType == MediaType.audios &&
                _showResumeAudio)
              _buildResumePlayerButton(theme),
            if (widget.album == null &&
                widget.mediaType == MediaType.videos &&
                _showResumeVideo)
              _buildResumeVideoButton(theme),
            Expanded(
              child: Consumer<MediaProvider>(
                builder: (context, provider, child) {
                  if (widget.album == null &&
                      _showFoldersMode &&
                      widget.folderPath == null) {
                    final folders = widget.mediaType == MediaType.images
                        ? provider.imageFolders
                        : widget.mediaType == MediaType.videos
                        ? provider.videoFolders
                        : provider.audioFolders;
                    if (folders.isEmpty) {
                      // 系统索引仍在查询（冷启动 MediaStore 慢）→ 显示 shimmer；
                      // 不能在加载中就把文件夹模式切回文件视图，否则数据到达后
                      // 仍停留在空文件列表（「音频点进去时灵时不灵」的表现之一）
                      if (!provider.isLoaded) {
                        return _buildShimmerLoading();
                      }
                      // 已加载完成却没有可分组文件夹 → 自动切回文件视图
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _showFoldersMode) {
                          setState(() => _showFoldersMode = false);
                        }
                      });
                    } else {
                      final entries = folders.entries
                          .where((e) => e.value.isNotEmpty)
                          .where((e) {
                            final isRemote = e.key.startsWith('remote://');
                            // 隐藏远程文件时无条件只保留本地文件夹，避免
                            // _scopeFilter 仍停在 remote 导致出现空白网格。
                            if (!_showRemoteFiles) return !isRemote;
                            return _scopeFilter == _ScopeFilter.remote
                                ? isRemote
                                : !isRemote;
                          })
                          .toList();
                      // 过滤后一个文件夹都不剩（例如原本全是远程目录）：
                      // 显示空状态而不是空白网格，分段条仍可切回「全部项目」。
                      if (entries.isEmpty) {
                        if (!provider.isLoaded) return _buildShimmerLoading();
                        return _buildEmptyState(theme);
                      }
                      entries.sort((a, b) {
                        final cmp = b.value.length.compareTo(a.value.length);
                        if (cmp != 0) return cmp;
                        // 同数量按名称拼音首字母序（中文不再按码点乱序）
                        final ka = FileUtils.pinyinSortKey(
                          path_helper.basename(a.key),
                        ).toLowerCase();
                        final kb = FileUtils.pinyinSortKey(
                          path_helper.basename(b.key),
                        ).toLowerCase();
                        return FileUtils.compareNaturalKeys(ka, kb);
                      });
                      // 文件夹视图同样叠加快滚滑块（与文件视图行为一致）
                      return Stack(
                        children: [
                          GridView.builder(
                            controller: _categoryScrollController,
                            padding: EdgeInsets.fromLTRB(
                              12,
                              12,
                              12,
                              12 + MediaQuery.paddingOf(context).bottom,
                            ),
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: kCategoryThumbAspectRatio,
                                ),
                            itemCount: entries.length,
                            itemBuilder: (context, index) {
                              final entry = entries[index];
                              final dir = entry.key;
                              final items = entry.value;
                              final samplePath = _sampleItemPath(items.first);
                              return _MediaFolderTile(
                                folderPath: dir,
                                count: items.length,
                                mediaType: widget.mediaType,
                                samplePath: samplePath,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    _slideRoute(
                                      MediaCategoryScreen(
                                        mediaType: widget.mediaType,
                                        folderPath: dir,
                                        onNavigateTab: widget.onNavigateTab,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          FastScrollThumb(
                            controller: _categoryScrollController,
                            active: true,
                          ),
                        ],
                      );
                    }
                  }

                  if (widget.album != null) {
                    if (_loadingAlbum) {
                      return _buildShimmerLoading();
                    }
                    final displayAssets = List<AssetEntity>.from(_albumAssets);
                    if (provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.newest ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.newestGrouped ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.dateWise) {
                      displayAssets.sort(
                        (a, b) => b.createDateTime.compareTo(a.createDateTime),
                      );
                    } else if (provider.getSortOrderForCategory(
                              _categoryLabel,
                            ) ==
                            MediaSortOrder.oldest ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.oldestGrouped) {
                      displayAssets.sort(
                        (a, b) => a.createDateTime.compareTo(b.createDateTime),
                      );
                    } else if (provider.sortOrder ==
                            MediaSortOrder.sizeLargest ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.sizeSmallest) {
                      final isSmallest =
                          provider.getSortOrderForCategory(_categoryLabel) ==
                          MediaSortOrder.sizeSmallest;
                      displayAssets.sort((a, b) {
                        final aRes = a.width * a.height;
                        final bRes = b.width * b.height;
                        return isSmallest
                            ? aRes.compareTo(bRes)
                            : bRes.compareTo(aRes);
                      });
                    }

                    final isDateWise =
                        provider.getSortOrderForCategory(_categoryLabel) ==
                        MediaSortOrder.dateWise;
                    final isGrouped =
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.newestGrouped ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.oldestGrouped ||
                        provider.getSortOrderForCategory(_categoryLabel) ==
                            MediaSortOrder.dateWise;

                    if (widget.mediaType == MediaType.images) {
                      return _buildImageGrid(
                        displayAssets,
                        theme,
                        isDateWise,
                        isGrouped,
                        _isGridView,
                      );
                    } else {
                      return _buildVideoGrid(
                        displayAssets,
                        theme,
                        isDateWise,
                        isGrouped,
                        _isGridView,
                      );
                    }
                  }

                  final isDateWise =
                      provider.getSortOrderForCategory(_categoryLabel) ==
                      MediaSortOrder.dateWise;
                  final isGrouped =
                      provider.getSortOrderForCategory(_categoryLabel) ==
                          MediaSortOrder.newestGrouped ||
                      provider.getSortOrderForCategory(_categoryLabel) ==
                          MediaSortOrder.oldestGrouped ||
                      provider.getSortOrderForCategory(_categoryLabel) ==
                          MediaSortOrder.dateWise;

                  // 优先显示已加载的数据（缓存或实时），只有数据为空且未完成加载时才显示 shimmer
                  Widget? content;
                  switch (widget.mediaType) {
                    case MediaType.images:
                      // 打开某个文件夹时，截图也归属该文件夹（扫描时截图按父目录合并进了图片文件夹分组，
                      // 因此文件夹列表里能看到「截图」夹）。但 provider.images 已把截图排除到 provider.screenshots，
                      // 若此处仅按 provider.images 过滤，点进「截图」夹会是空的。故下钻时把同目录的截图一并纳入。
                      final list = widget.folderPath != null
                          ? <dynamic>[
                              ...provider.images.where(
                                (f) => _belongsToFolder(
                                  f.path,
                                  widget.folderPath!,
                                ),
                              ),
                              ...provider.screenshots.where(
                                (f) => _belongsToFolder(
                                  f.path,
                                  widget.folderPath!,
                                ),
                              ),
                            ]
                          : provider.images;
                      final filtered = _filterByScope(
                        list,
                        (dynamic f) => (f as FileSystemEntity).path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildImageGrid(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.videos:
                      final list = widget.folderPath != null
                          ? provider.videos
                                .where(
                                  (f) => _belongsToFolder(
                                    f.path,
                                    widget.folderPath!,
                                  ),
                                )
                                .toList()
                          : provider.videos;
                      final filtered = _filterByScope(
                        list,
                        (dynamic f) => (f as FileSystemEntity).path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildVideoGrid(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.audios:
                      final list = widget.folderPath != null
                          ? provider.audios.where((s) {
                              if (s.data.isNotEmpty) {
                                return _belongsToFolder(
                                  s.data,
                                  widget.folderPath!,
                                );
                              }
                              // data 为空（该设备 on_audio_query 特例）：归入「未分类音频」虚拟文件夹
                              return widget.folderPath ==
                                  MediaProvider.unknownAudioFolder;
                            }).toList()
                          : provider.audios;
                      final filtered = _filterByScope(list, (s) => s.data);
                      content = filtered.isNotEmpty
                          ? _buildAudioList(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.screenshots:
                      final filtered = _filterByScope(
                        provider.screenshots,
                        (dynamic f) => (f as FileSystemEntity).path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildImageGrid(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.archives:
                      final filtered = _filterByScope(
                        provider.archives,
                        (f) => f.path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildGenericFileList(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.downloads:
                      final filtered = _filterByScope(
                        provider.downloads,
                        (f) => f.path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildGenericFileList(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    case MediaType.apks:
                      final filtered = _filterByScope(
                        provider.apks,
                        (f) => f.path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildGenericFileList(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                      break;
                    default:
                      final filtered = _filterByScope(
                        provider.documents,
                        (f) => f.path,
                      );
                      content = filtered.isNotEmpty
                          ? _buildDocumentList(
                              filtered,
                              theme,
                              isDateWise,
                              isGrouped,
                              _isGridView,
                            )
                          : null;
                  }

                  if (content != null) {
                    // 主列表统一叠加快滚滑块：grid/list/分组视图都经由 content
                    // 收口，一处接入覆盖全部类别视图（文件夹视图单独处理）。
                    return Stack(
                      children: [
                        content,
                        FastScrollThumb(
                          controller: _categoryScrollController,
                          active: true,
                        ),
                      ],
                    );
                  }

                  // 数据为空时，根据加载状态决定显示 shimmer / 加载失败 / 空状态
                  if (!provider.isLoaded) {
                    if (provider.isLoading) {
                      return _buildShimmerLoading();
                    }
                    // 扫描失败或权限缺失（此前为无限 shimmer，表现为
                    // 「类别显示缓存数量但无法打开浏览」的静默失败）→ 显示失败原因与重试入口
                    return _buildLoadFailedState(theme);
                  }

                  // 非媒体类别（文档/压缩包/下载/安装包）的全盘递归扫描已后台化，
                  // 扫描未完成且列表为空（无磁盘缓存可用）时显示 shimmer 而非空状态
                  if (_isNonMediaScanType &&
                      !provider.nonMediaScanDone &&
                      _nonMediaListFor(provider).isEmpty) {
                    return _buildShimmerLoading();
                  }

                  // 数据为空且已完成加载 → 显示空状态提示（原逻辑会走到这里）
                  return _buildEmptyState(theme);
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: _isSelectionMode
            ? _buildSelectionBar()
            : _buildScanBanner(theme),
      ),
    );
  }

  /// 非媒体类别扫描期间底部提示条：告知正在扫描默认目录、已加载内容可
  /// 正常操作。非模态设计（不遮挡列表交互），扫描完成自动消失。
  Widget? _buildScanBanner(ThemeData theme) {
    if (!_isNonMediaScanType) return null;
    return Consumer<MediaProvider>(
      builder: (context, provider, _) {
        // 正在扫描 或 尚未完成（含缓存恢复阶段）都显示提示条
        if (provider.nonMediaScanDone && !provider.nonMediaScanning) {
          return const SizedBox.shrink();
        }
        return SafeArea(
          top: false,
          child: Material(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.5,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      L10n.of(context).ui_scanning_category,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  /// 多选底栏：与浏览页同一 [MultiSelectActionBar]（纯图标：全选/反选/
  /// 退出多选/更多，LiquidGlass 胶囊样式）。复制/剪切/删除/重命名等动作
  /// 收进「更多」弹窗，与浏览页多选操作逻辑一致。
  ///
  /// 定位与浏览页同一条公式（2026-12-19）：垫「底栏注入高度 −
  /// kLiquidNavTopGap」的空白，底沿精确贴在 4-tab 胶囊顶部零间距紧贴；
  /// 分类页的 4-tab 只要不关导航栏就始终显示（无论常驻开关），故
  /// attached 只看 bottomNavBarEnabled。
  Widget _buildSelectionBar() {
    final fm = context.read<FileManagerProvider>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MultiSelectActionBar(
          provider: fm,
          attached: fm.bottomNavBarEnabled,
          onSelectAll: () => _selectAll(context.read<MediaProvider>()),
          onInvertSelection: _invertSelection,
          onExitSelection: _clearSelection,
          onMore: _showMultiSelectActionDialog,
        ),
        SizedBox(
          // −1px 与浏览页同源：操作栏下沿伸进 4-tab 顶部 1px 消除接缝抗锯齿
          // 黑线（4-tab 在外层 Scaffold 后绘制、盖在上面），详见
          // directory_screen bottomNavigationBar 同款注释。
          height: (MediaQuery.paddingOf(context).bottom -
                  kLiquidNavTopGap -
                  1)
              .clamp(0.0, double.infinity),
        ),
      ],
    );
  }

  /// 将当前选中的媒体项解析为真实文件路径列表（含把 assetId 对应的媒体文件
  /// 解析为本地文件），供「更多」弹窗中需要文件路径的操作（压缩/收藏/置顶/打开方式）使用。
  Future<List<String>> _resolveSelectedFilePaths() async {
    final result = <String>[..._selectedFilePaths];
    if (_selectedAssetIds.isNotEmpty) {
      final provider = context.read<MediaProvider>();
      final allAssets = [
        ...provider.images,
        ...provider.videos,
        ...provider.screenshots,
      ];
      for (final id in _selectedAssetIds) {
        final match = allAssets.where((a) => a.id == id).firstOrNull;
        if (match != null) {
          final f = await match.file;
          if (f != null) result.add(f.path);
        }
      }
    }
    return result;
  }

  Future<void> _onSelectionActionSelected(String action) async {
    final l10n = L10n.of(context);
    final fm = context.read<FileManagerProvider>();

    if (action == 'extract') {
      final archivePath = _selectedFilePaths.firstWhere(
        (p) => FileUtils.isArchive(p),
        orElse: () => '',
      );
      if (archivePath.isNotEmpty) {
        await fm.extractArchiveDirectly(context, archivePath);
      }
    } else if (action == 'archive') {
      final paths = await _resolveSelectedFilePaths();
      if (paths.isEmpty) return;
      final initialName = paths.length == 1
          ? path_helper.basename(paths.first)
          : 'archive';
      final res = await CreateArchiveDialog.show(
        context,
        initialName: initialName,
        isMultiSelection: paths.length > 1,
      );
      if (res != null) {
        // 用根 navigator 的 context，避免 createArchive 内退出选择模式后
        // 本 widget context 失效导致进度弹窗挂载失败。
        final rootContext = navigatorKey.currentContext ?? context;
        await fm.createArchive(
          archiveName: res.archiveName,
          format: res.format,
          compressionLevel: res.compressionLevel,
          password: res.password,
          splitSizeMB: res.splitSizeMB,
          deleteSource: res.deleteSource,
          separateArchives: res.separateArchives,
          targetPaths: paths,
          context: rootContext,
        );
      }
    } else if (action == 'paste') {
      await _handlePaste();
      _clearSelection();
    } else if (action == 'share') {
      await _handleShare();
    } else if (action == 'favorite') {
      final paths = await _resolveSelectedFilePaths();
      if (paths.isEmpty) return;
      // 单选与「编辑收藏」同一编辑器（路径/名称/分组），标题「添加收藏」；
      // 多选没有单一名称/路径可编辑，保持「选择分组」批量加收藏。
      if (paths.length == 1) {
        final path = paths.first;
        final result = await FileActionDialogs.showFavoriteEditor(
          context,
          existingGroups: fm.getFavoriteGroups(),
          initialPath: path,
          initialName: path_helper.basename(path),
          title: l10n.ui_add_favorite,
        );
        if (result == null) return;
        if (fm.isFavorite(result.path) && result.path != path) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l10n.msg_favorite_exists),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }
        final isRemote = result.path.startsWith('remote://');
        fm.addFavorite(
          result.path,
          result.name,
          isRemote ? true : Directory(result.path).existsSync(),
          isRemote: isRemote,
          connectionId: isRemote
              ? FileManagerProvider.connectionForRemotePath(result.path)?.id
              : null,
          group: (result.group ?? '').isEmpty ? null : result.group,
        );
        _clearSelection();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.msg_favorited(result.name)),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }
      final group = await FileActionDialogs.showFavoriteGroupPicker(
        context,
        existingGroups: fm.getFavoriteGroups(),
      );
      if (group == null) return;
      for (final p in paths) {
        final isRemote = p.startsWith('remote://');
        final connId = isRemote
            ? FileManagerProvider.connectionForRemotePath(p)?.id
            : null;
        final isDir = isRemote ? true : Directory(p).existsSync();
        fm.addFavorite(
          p,
          path_helper.basename(p),
          isDir,
          isRemote: isRemote,
          connectionId: connId,
          group: group.isEmpty ? null : group,
        );
      }
      _clearSelection();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.msg_favorited(path_helper.basename(paths.first)),
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else if (action == 'pin_to_top') {
      final paths = await _resolveSelectedFilePaths();
      if (paths.isEmpty) return;
      final allPinned = paths.every((p) => PinService.isPinned(p));
      for (final p in paths) {
        if (allPinned) {
          await PinService.unpin(p);
        } else {
          await PinService.pin(p);
        }
      }
      fm.refreshDirectoryView();
      // 分类页列表由 provider 的媒体集合 + 本地 _filterByScope 计算，
      // 不会因浏览目录刷新而重排，需显式重建才能把置顶项移到前面。
      if (mounted) setState(() {});
      _clearSelection();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              allPinned ? l10n.msga9b87614 : l10n.ui_pinned_selected,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else if (action == 'open_with') {
      final paths = await _resolveSelectedFilePaths();
      if (paths.isEmpty) return;
      if (paths.length == 1) {
        await fm.showOpenWithSheet(context, paths.first);
      } else {
        for (final p in paths) {
          await fm.openWithSystemChooser(p);
        }
      }
      _clearSelection();
    } else if (action == 'properties') {
      await _showPropertiesDialog();
    }
  }

  /// 加载占位（shimmer 骨架屏）。
  ///
  /// 这里只按当前视图模式构造占位体；动画控制器由 [_CategoryShimmerLoading]
  /// 自己持有 —— 占位体在树上时才存在 ticker，数据到达、占位体被移除后立即
  /// 销毁。原先的页面级 controller 在 `initState` 就 `..repeat()` 且**永不
  /// stop**，数据加载完成后依然每帧唤醒渲染管线（分类页是首屏常驻 tab，
  /// IndexedStack 保活 ⇒ 整机帧调度长期无法进入空闲，白耗 CPU/电量）。
  Widget _buildShimmerLoading() =>
      _CategoryShimmerLoading(isGridView: _isGridView);

  DateTime _getItemDateTime(dynamic item) {
    if (item is AssetEntity) {
      return item.createDateTime;
    } else if (item is SongModel) {
      // 直接读取 MediaStore 已索引的修改时间（秒级），避免对全量音频逐个
      // 同步 statSync 文件系统——大存储/多文件设备上分组构建会同步打满主线程
      // 导致 ANR/闪退（「音频类别来回切换+频繁刷新即崩」的根因）。
      final secs = item.dateModified ?? item.dateAdded ?? 0;
      return DateTime.fromMillisecondsSinceEpoch(secs * 1000);
    } else if (item is FileSystemEntity) {
      return _fileModifiedOf(item);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// 音频条目显示用修改时间：优先 MediaStore 的 dateModified，其次 dateAdded，
  /// 均为 0/空时返回 null（由调用方显示「未知」）。零文件系统 I/O。
  DateTime? _songModified(SongModel s) {
    final secs = s.dateModified ?? s.dateAdded ?? 0;
    if (secs <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(secs * 1000);
  }

  /// 取文件/目录大小：优先使用系统 MediaStore 索引缓存的字节数（零 I/O），
  /// 其次 remote:// 缓存，最后是异步预取的本地兜底缓存。
  ///
  /// 旧实现在缓存未命中时直接 `entity.statSync()` —— build 阶段每个可见条目
  /// 都可能触发一次 fstatat，大存储/多文件设备上滚动列表会持续打满主 isolate
  /// 并触发 Input dispatching timed out（issue #91 的栈顶就是 fstatat）。
  /// 现在 build 阶段零同步 I/O：未命中先返回 0，同时后台 `stat()` 补缓存，
  /// 完成后再局部 setState 刷新。
  int _fileSizeOf(FileSystemEntity entity) {
    final p = entity.path;
    if (MediaProvider.isRemotePath(p)) {
      return MediaProvider.getCachedRemoteFileSize(p);
    }
    // 命中系统索引缓存（含 0 字节文件）→ 零 I/O。
    // 直接用 MediaProvider.instance 取 Map，避免每个条目都做一次
    // InheritedWidget 查找（旧实现每项一次 Provider.of）。
    final cached = MediaProvider.instance?.nonMediaSizes[p];
    if (cached != null) return cached;
    final fallback = _fallbackSizes[p];
    if (fallback != null) return fallback;
    _scheduleFallbackStat(entity);
    return 0;
  }

  /// 取文件/目录修改时间：优先使用系统 MediaStore 索引缓存的修改时间(ms)，
  /// 其次 remote:// 缓存，最后是异步预取的本地兜底缓存。不再在 build 中 statSync。
  DateTime _fileModifiedOf(FileSystemEntity entity) {
    final p = entity.path;
    if (MediaProvider.isRemotePath(p)) {
      return MediaProvider.getCachedRemoteFileModified(p) ?? DateTime.now();
    }
    final cached = MediaProvider.instance?.nonMediaDates[p];
    if (cached != null && cached > 0) {
      return DateTime.fromMillisecondsSinceEpoch(cached);
    }
    final fallback = _fallbackDates[p];
    if (fallback != null) return fallback;
    _scheduleFallbackStat(entity);
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  // 分类页本地文件元数据兜底缓存：只在 MediaProvider 索引缓存未命中时使用。
  // 由异步 stat() 填充，build 阶段只读 Map，不做任何文件系统 I/O。
  final Map<String, int> _fallbackSizes = <String, int>{};
  final Map<String, DateTime> _fallbackDates = <String, DateTime>{};
  final Set<String> _fallbackStatPending = <String>{};

  // 并发上限：大存储设备上未索引的自定义文档/安装包可能有几千个，
  // 旧实现每个条目都立刻发起一次 entity.stat()，形成无上限并发 I/O +
  // 每个完成都触发一次 setState 的风暴。改为固定并发队列 + 合并刷新。
  static const int _kFallbackStatConcurrency = 8;
  final Queue<FileSystemEntity> _fallbackStatQueue = Queue<FileSystemEntity>();
  int _fallbackStatActive = 0;

  Timer? _fallbackRefreshTimer;

  /// stat 完成后的刷新节流：120ms 内的多次完成合并成一次 setState。
  void _scheduleFallbackRefresh() {
    if (!mounted) return;
    if (_fallbackRefreshTimer != null) return;
    _fallbackRefreshTimer = Timer(const Duration(milliseconds: 120), () {
      _fallbackRefreshTimer = null;
      if (mounted) setState(() {});
    });
  }

  void _scheduleFallbackStat(FileSystemEntity entity) {
    final p = entity.path;
    if (_fallbackStatPending.contains(p)) return;
    if (_fallbackSizes.containsKey(p) && _fallbackDates.containsKey(p)) return;
    _fallbackStatPending.add(p);
    _fallbackStatQueue.addLast(entity);
    _pumpFallbackStatQueue();
  }

  void _pumpFallbackStatQueue() {
    while (_fallbackStatActive < _kFallbackStatConcurrency &&
        _fallbackStatQueue.isNotEmpty) {
      final entity = _fallbackStatQueue.removeFirst();
      _fallbackStatActive++;
      _runFallbackStat(entity);
    }
  }

  Future<void> _runFallbackStat(FileSystemEntity entity) async {
    final p = entity.path;
    try {
      final stat = await entity.stat();
      if (!mounted) return;
      _fallbackSizes[p] = stat.size;
      _fallbackDates[p] = stat.modified;
    } catch (_) {
      // 读不到就记住 0 / 纪元值，避免滚动时反复重试造成新的 I/O 风暴。
      if (!mounted) return;
      _fallbackSizes[p] = 0;
      _fallbackDates[p] = DateTime.fromMillisecondsSinceEpoch(0);
    } finally {
      _fallbackStatPending.remove(p);
      _fallbackStatActive--;
    }
    if (!mounted) return;
    // 简单上限，避免长期浏览海量文件时 Map 无限增长；清掉旧条目但保留当前项。
    if (_fallbackSizes.length > 2000) {
      final size = _fallbackSizes[p];
      final date = _fallbackDates[p];
      _fallbackSizes.clear();
      _fallbackDates.clear();
      if (size != null) _fallbackSizes[p] = size;
      if (date != null) _fallbackDates[p] = date;
    }
    _scheduleFallbackRefresh();
    _pumpFallbackStatQueue();
  }

  // _groupByMonth 结果缓存：分组是 O(n)（含逐项日期解析），
  // 而该页有大量 setState，任意一次都会触发 build 重新分组。以「源列表引用 +
  // locale」为失效条件；列表由 provider 整体替换，原地修改不存在。
  Object? _groupCacheSource;
  String? _groupCacheLocale;
  Object? _groupCacheResult;

  Map<String, List<T>> _groupByMonth<T>(
    List<T> items,
    DateTime Function(T) getDate,
  ) {
    final l10n = L10n.of(context);
    final locale = l10n.localeName;
    if (identical(_groupCacheSource, items) &&
        _groupCacheLocale == locale &&
        _groupCacheResult is Map<String, List<T>>) {
      return _groupCacheResult as Map<String, List<T>>;
    }
    final groups = <String, List<T>>{};
    // 月份分组标题只与 (年, 月) 有关：循环外取一次 l10n，并按年月缓存格式化
    // 结果，避免数万条逐项做 InheritedWidget 查找 + 两次日期格式化。
    final monthHeaderCache = <int, String>{};
    for (final item in items) {
      final date = getDate(item);
      final ym = date.year * 12 + date.month;
      final monthKey = monthHeaderCache[ym] ??= l10n.ui_month_group_header(
        date.year,
        date.month,
      );
      groups.putIfAbsent(monthKey, () => []).add(item);
    }
    _groupCacheSource = items;
    _groupCacheLocale = locale;
    _groupCacheResult = groups;
    return groups;
  }

  Widget _buildGroupedView<T>({
    required List<T> items,
    required ThemeData theme,
    required bool isGrid,
    required bool isDateWise,
    required Widget Function(T item, bool isDateWise) itemTileBuilder,
  }) {
    if (items.isEmpty) return _buildEmptyState(theme);

    final grouped = _groupByMonth(items, _getItemDateTime);
    final entries = grouped.entries.toList();

    return CustomScrollView(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        for (final entry in entries) ...[
          // Month Header（点击可折叠/展开该月）
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 8,
              ),
              child: InkWell(
                onTap: () {
                  setState(() {
                    final k = entry.key;
                    if (_collapsedMonthGroups.contains(k)) {
                      _collapsedMonthGroups.remove(k);
                    } else {
                      _collapsedMonthGroups.add(k);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.35,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                        ),
                      ),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _collapsedMonthGroups.contains(entry.key)
                          ? -0.25
                          : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Broken.arrow_down_2,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Divider(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.3,
                        ),
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Group Items (Grid or List) —— 该月被折叠时不渲染
          if (!_collapsedMonthGroups.contains(entry.key) && isGrid)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  // 4:3 横向瓦片：与列表缩略图比例一致，正方形会裁掉画面两侧。
                  childAspectRatio: kCategoryThumbAspectRatio,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final item = entry.value[index];
                  return itemTileBuilder(item, isDateWise);
                }, childCount: entry.value.length),
              ),
            )
          else if (!_collapsedMonthGroups.contains(entry.key))
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = entry.value[index];
                return itemTileBuilder(item, isDateWise);
              }, childCount: entry.value.length),
            ),
          // Spacing / line after month of files
          SliverToBoxAdapter(
            child: entry.key == entries.last.key
                ? SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom)
                : Column(
                    children: [
                      const SizedBox(height: 12),
                      Divider(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.15,
                        ),
                        thickness: 1.5,
                        indent: 16,
                        endIndent: 16,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  /// 图片缩略图组件：本地路径直接显示，远程路径按需下载到缓存后显示。
  /// 解决此前远程图片用 `Image.file(File(remote://...))` 导致缩略图不显示的问题。
  Widget _RemoteAwareImageTile({
    required String path,
    required List<dynamic> images,
    required bool isSelectionMode,
    required VoidCallback onToggle,
    VoidCallback? onLongPress,
  }) {
    if (!path.startsWith('remote://')) {
      // 本地图片：沿用原先直接 File 读取
      return GestureDetector(
        onTap: () async {
          if (isSelectionMode) {
            onToggle();
          } else {
            // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
            final proceed = await context
                .read<FileManagerProvider>()
                .ensureOpenWithChoice(context, path);
            if (!proceed || !mounted) return;
            Navigator.push(
              context,
              _slideRoute(
                ImageViewerScreen(imagePath: path, siblingItems: images),
              ),
            );
          }
        },
        onLongPress: onLongPress ?? onToggle,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: FileUtils.isSvg(path)
              ? SvgPicture.file(
                  File(path),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  placeholderBuilder: (context) => Container(
                    color: Colors.grey.withValues(alpha: 0.1),
                    child: const Center(
                      child: Icon(Broken.image, size: 24, color: Colors.grey),
                    ),
                  ),
                )
              : Image(
                  image: imageProviderForFile(File(path), cacheWidth: 300),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey.withValues(alpha: 0.1),
                    child: const Center(
                      child: Icon(Broken.image, size: 24, color: Colors.grey),
                    ),
                  ),
                ),
        ),
      );
    }
    // 远程图片：按需下载到缓存后显示
    return _RemoteImageThumb(
      path: path,
      onTap: () {
        if (isSelectionMode) {
          onToggle();
        } else {
          Navigator.push(
            context,
            _slideRoute(
              ImageViewerScreen(imagePath: path, siblingItems: images),
            ),
          );
        }
      },
      onLongPress: onLongPress ?? onToggle,
    );
  }

  Widget _buildImageTile(
    dynamic item,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    List<dynamic> images,
  ) {
    final isAsset = item is AssetEntity;
    final id = isAsset ? item.id : item.path;
    final path = isAsset ? '' : item.path;
    final title = isAsset
        ? (item.title ?? 'Image_$id')
        : path_helper.basename(path);
    // 本地媒体缩略图开关：控制本地和远程缩略图总开关
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );
    final showRemoteThumb = PreferencesService.getRemoteMediaThumbnailPreview();
    final isRemote = path.startsWith('remote://');
    final showThumb = showMediaPreviews && (!isRemote || showRemoteThumb);

    return Stack(
      key: ValueKey(id),
      fit: StackFit.expand,
      children: [
        if (isAsset && showThumb)
          SwipeSelectItemWrapper(
            onSwipeSelect: () => _swipeSelect(null, item.id),
            child: _CachedImageTile(
            asset: item,
            onTap: () async {
              if (_isSelectionMode) {
                _toggleSelection(null, item.id);
              } else {
                final file = await item.file;
                if (file != null && mounted) {
                  // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
                  final proceed = await context
                      .read<FileManagerProvider>()
                      .ensureOpenWithChoice(context, file.path);
                  if (!proceed || !mounted) return;
                  Navigator.push(
                    context,
                    _slideRoute(
                      ImageViewerScreen(
                        imagePath: file.path,
                        siblingItems: images,
                        initialAssetId: item.id,
                      ),
                    ),
                  );
                }
              }
            },
            onLongPress: () =>
                _handleItemLongPress(name: title, assetId: item.id),
            ),
          )
        else if (!isAsset && showThumb)
          SwipeSelectItemWrapper(
            onSwipeSelect: () => _swipeSelect(path, null),
            child: _RemoteAwareImageTile(
              path: path,
              images: images,
              isSelectionMode: _isSelectionMode,
              onToggle: () => _toggleSelection(path, null),
              onLongPress: () =>
                  _handleItemLongPress(name: title, filePath: path),
            ),
          )
        else
          SwipeSelectItemWrapper(
            onSwipeSelect: () =>
                _swipeSelect(isAsset ? null : path, isAsset ? item.id : null),
            child: GestureDetector(
            onTap: () async {
              if (_isSelectionMode) {
                if (isAsset) {
                  _toggleSelection(null, item.id);
                } else {
                  _toggleSelection(path, null);
                }
                return;
              }
              if (isAsset) {
                final f = await item.file;
                if (f != null && mounted) {
                  // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
                  final proceed = await context
                      .read<FileManagerProvider>()
                      .ensureOpenWithChoice(context, f.path);
                  if (!proceed || !mounted) return;
                  Navigator.push(
                    context,
                    _slideRoute(
                      ImageViewerScreen(
                        imagePath: f.path,
                        siblingItems: images,
                        initialAssetId: item.id,
                      ),
                    ),
                  );
                }
              } else if (path.isNotEmpty) {
                // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
                final proceed = await context
                    .read<FileManagerProvider>()
                    .ensureOpenWithChoice(context, path);
                if (!proceed || !mounted) return;
                Navigator.push(
                  context,
                  _slideRoute(
                    ImageViewerScreen(imagePath: path, siblingItems: images),
                  ),
                );
              }
            },
            onLongPress: () => isAsset
                ? _handleItemLongPress(name: title, assetId: item.id)
                : _handleItemLongPress(name: title, filePath: path),
            child: Container(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              child: Center(
                child: FileTypeIcon(
                  icon: Broken.image,
                  label: _videoImageLabel(title, video: false),
                  color: theme.colorScheme.onPrimaryContainer,
                  iconScale: 32 / 28,
                ),
              ),
            ),
          ),
          ),
        if (showDate)
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                dateStr.split(',').first,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (_showCloudBadge(path))
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Broken.cloud, color: Colors.white, size: 12),
            ),
          ),
        if (_isSelectionMode || isSelected)
          Positioned(
            top: 6,
            right: 6,
            child: Icon(
              isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
              color: isSelected
                  ? theme.colorScheme.primary
                  : Colors.white.withValues(alpha: 0.8),
              size: 24,
            ),
          )
        else
          Positioned(
            top: 4,
            right: 4,
            child: InkWell(
              onTap: () async {
                if (isAsset) {
                  final f = await item.file;
                  if (f != null) {
                    _showSingleItemOptions(
                      name: title,
                      filePath: f.path,
                      assetId: item.id,
                    );
                  }
                } else {
                  _showSingleItemOptions(name: title, filePath: path);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_vert,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildImageGrid(
    List<dynamic> images,
    ThemeData theme,
    bool isDateWise,
    bool isGrouped,
    bool isGridView,
  ) {
    // 记录当前显示顺序（长按范围填充按此索引定位）
    _rememberVisibleOrder(images);
    if (images.isEmpty) return _buildEmptyState(theme);
    if (isGrouped) {
      return _buildGroupedView<dynamic>(
        items: images,
        theme: theme,
        isGrid: isGridView,
        isDateWise: isDateWise,
        itemTileBuilder: (item, showDate) {
          final isSelected = item is AssetEntity
              ? _selectedAssetIds.contains(item.id)
              : _selectedFilePaths.contains(item.path);
          DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
          if (item is AssetEntity) {
            date = item.createDateTime;
          } else if (item is FileSystemEntity) {
            date = _fileModifiedOf(item);
          }
          final dateStr = FileUtils.formatDate(date);
          return _SelectedFrame(
            selected: isSelected,
            isList: !isGridView,
            theme: theme,
            child: isGridView
                ? _buildImageTile(
                    item,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    images,
                  )
                : _buildImageListTile(
                    item,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    images,
                  ),
          );
        },
      );
    }
    if (isGridView) {
      return GridView.builder(
        controller: _categoryScrollController,
        padding: EdgeInsets.fromLTRB(
          6,
          6,
          6,
          6 + MediaQuery.paddingOf(context).bottom,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: kCategoryThumbAspectRatio, // 长方形瓦片，避免正方形裁切挤压
        ),
        itemCount: images.length,
        itemBuilder: (context, index) {
          final item = images[index];
          final isSelected = item is AssetEntity
              ? _selectedAssetIds.contains(item.id)
              : _selectedFilePaths.contains(item.path);
          DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
          if (item is AssetEntity) {
            date = item.createDateTime;
          } else if (item is FileSystemEntity) {
            date = _fileModifiedOf(item);
          }
          final dateStr = FileUtils.formatDate(date);
          return _SelectedFrame(
            selected: isSelected,
            isList: false,
            theme: theme,
            child: _buildImageTile(
              item,
              theme,
              isSelected,
              isDateWise,
              dateStr,
              images,
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final item = images[index];
        final isSelected = item is AssetEntity
            ? _selectedAssetIds.contains(item.id)
            : _selectedFilePaths.contains(item.path);
        DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
        if (item is AssetEntity) {
          date = item.createDateTime;
        } else if (item is FileSystemEntity) {
          date = _fileModifiedOf(item);
        }
        final dateStr = FileUtils.formatDate(date);
        return _SelectedFrame(
          selected: isSelected,
          isList: true,
          theme: theme,
          child: _buildImageListTile(
            item,
            theme,
            isSelected,
            isDateWise,
            dateStr,
            images,
          ),
        );
      },
    );
  }

  /// 图片的列表视图 tile：缩略图 + 标题 + 日期
  Widget _buildImageListTile(
    dynamic item,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    List<dynamic> images,
  ) {
    final isAsset = item is AssetEntity;
    final id = isAsset ? item.id : item.path;
    final path = isAsset ? '' : item.path;
    final title = isAsset
        ? (item.title ?? 'Image_$id')
        : path_helper.basename(path);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () =>
          _swipeSelect(isAsset ? null : path, isAsset ? id : null),
      child: ListTile(
      key: ValueKey(id),
      onTap: () async {
        if (_isSelectionMode) {
          _toggleSelection(isAsset ? null : path, isAsset ? id : null);
        } else {
          if (isAsset) {
            final file = await item.file;
            if (file != null && mounted) {
              // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
              final proceed = await context
                  .read<FileManagerProvider>()
                  .ensureOpenWithChoice(context, file.path);
              if (!proceed || !mounted) return;
              Navigator.push(
                context,
                _slideRoute(
                  ImageViewerScreen(
                    imagePath: file.path,
                    siblingItems: images,
                    initialAssetId: item.id,
                  ),
                ),
              );
            }
          } else {
            // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
            final proceed = await context
                .read<FileManagerProvider>()
                .ensureOpenWithChoice(context, path);
            if (!proceed || !mounted) return;
            Navigator.push(
              context,
              _slideRoute(
                ImageViewerScreen(imagePath: path, siblingItems: images),
              ),
            );
          }
        }
      },
      onLongPress: () => _handleItemLongPress(
        name: title,
        filePath: isAsset ? null : path,
        assetId: isAsset ? id : null,
      ),
      leading: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: kCategoryListThumbWidth,
              height: kCategoryListThumbHeight,
              child: isAsset
                  ? _CachedImageTile(
                      asset: item,
                      onTap: () {},
                      onLongPress: () {},
                    )
                  : FileUtils.isSvg(path)
                  ? SvgPicture.file(
                      File(path),
                      fit: BoxFit.cover,
                      placeholderBuilder: (context) => Container(
                        color: Colors.grey.withValues(alpha: 0.1),
                        child: Center(
                          child: FileTypeIcon(
                            icon: Broken.image,
                            label: FileUtils.getImageTypeLabel(path),
                            color: Colors.grey,
                            iconScale: 20 / 28,
                          ),
                        ),
                      ),
                    )
                  : Image(
                      image: imageProviderForFile(File(path), cacheWidth: 120),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.withValues(alpha: 0.1),
                        child: Center(
                          child: FileTypeIcon(
                            icon: Broken.image,
                            label: FileUtils.getImageTypeLabel(path),
                            color: Colors.grey,
                            iconScale: 20 / 28,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(6),
                    topLeft: Radius.circular(8),
                  ),
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
          if (_isSelectionMode || isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Icon(
                isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.8),
                size: 20,
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: categoryNameLines(context),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      subtitle: showDate
          ? Text(
              dateStr,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            )
          : null,
      trailing: _isSelectionMode
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () async {
                if (isAsset) {
                  final f = await item.file;
                  if (f != null) {
                    _showSingleItemOptions(
                      name: title,
                      filePath: f.path,
                      assetId: item.id,
                    );
                  }
                } else {
                  _showSingleItemOptions(name: title, filePath: path);
                }
              },
            ),
      ),
    );
  }

  Widget _RemoteVideoTile({
    required String remotePath,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
  }) {
    return _RemoteVideoTileWidget(
      remotePath: remotePath,
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }

  Widget _buildVideoTile(
    dynamic item,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    List<dynamic> videoList,
  ) {
    final isAsset = item is AssetEntity;
    final id = isAsset ? item.id : item.path;
    final path = isAsset ? '' : item.path;
    final title = isAsset
        ? (item.title ?? 'Video_$id')
        : path_helper.basename(path);
    // 本地媒体缩略图开关：控制本地和远程缩略图总开关
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );
    // 远程媒体缩略图开关：仅控制远程文件缩略图
    final showRemoteThumb = PreferencesService.getRemoteMediaThumbnailPreview();
    // 是否为远程文件
    final isRemote = path.startsWith('remote://');
    // 缩略图总开关开启 且（本地文件 或 远程开关开启）才显示缩略图
    final showThumb = showMediaPreviews && (!isRemote || showRemoteThumb);

    return Stack(
      key: ValueKey(id),
      fit: StackFit.expand,
      children: [
        if (isAsset && showThumb)
          SwipeSelectItemWrapper(
            onSwipeSelect: () => _swipeSelect(null, item.id),
            child: _CachedVideoTile(
            asset: item,
            onTap: () async {
              if (_isSelectionMode) {
                _toggleSelection(null, item.id);
              } else {
                final file = await item.file;
                if (file != null && mounted) {
                  // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
                  final proceed = await context
                      .read<FileManagerProvider>()
                      .ensureOpenWithChoice(context, file.path);
                  if (!proceed || !mounted) return;
                  Navigator.push(
                    context,
                    _slideRoute(
                      VideoPlayerScreen(
                        videoPath: file.path,
                        playlist: videoList,
                        initialIndex: videoList.indexOf(item),
                      ),
                    ),
                  ).then((_) {
                    if (mounted) setState(() {});
                  });
                }
              }
            },
            onLongPress: () =>
                _handleItemLongPress(name: title, assetId: item.id),
            ),
          )
        else if (isRemote && showThumb)
          SwipeSelectItemWrapper(
            onSwipeSelect: () => _swipeSelect(path, null),
            child: _RemoteVideoTile(
              remotePath: path,
              onTap: () {
                if (_isSelectionMode) {
                  _toggleSelection(path, null);
                } else {
                  Navigator.push(
                    context,
                    _slideRoute(
                      VideoPlayerScreen(
                        videoPath: path,
                        playlist: videoList,
                        initialIndex: videoList.indexOf(item),
                      ),
                    ),
                  ).then((_) {
                    if (mounted) setState(() {});
                  });
                }
              },
              onLongPress: () =>
                  _handleItemLongPress(name: title, filePath: path),
            ),
          )
        else
          SwipeSelectItemWrapper(
            onSwipeSelect: () => _swipeSelect(path, null),
            child: GestureDetector(
            onTap: () async {
              if (_isSelectionMode) {
                _toggleSelection(path, null);
              } else {
                // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
                final proceed = await context
                    .read<FileManagerProvider>()
                    .ensureOpenWithChoice(context, path);
                if (!proceed || !mounted) return;
                Navigator.push(
                  context,
                  _slideRoute(
                    VideoPlayerScreen(
                      videoPath: path,
                      playlist: videoList,
                      initialIndex: videoList.indexOf(item),
                    ),
                  ),
                ).then((_) {
                  if (mounted) setState(() {});
                });
              }
            },
            onLongPress: () =>
                _handleItemLongPress(name: title, filePath: path),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _LocalVideoTile(
                filePath: path,
                title: title,
                theme: theme,
              ),
            ),
          ),
          ),
        if (showDate)
          Positioned(
            bottom: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                dateStr.split(',').first,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        if (_showCloudBadge(path))
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Broken.cloud, color: Colors.white, size: 12),
            ),
          ),
        if (_isSelectionMode || isSelected)
          Positioned(
            top: 6,
            right: 6,
            child: Icon(
              isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
              color: isSelected
                  ? theme.colorScheme.primary
                  : Colors.white.withValues(alpha: 0.8),
              size: 24,
            ),
          )
        else
          Positioned(
            top: 4,
            right: 4,
            child: InkWell(
              onTap: () async {
                if (isAsset) {
                  final f = await item.file;
                  if (f != null) {
                    _showSingleItemOptions(
                      name: title,
                      filePath: f.path,
                      assetId: item.id,
                    );
                  }
                } else {
                  _showSingleItemOptions(name: title, filePath: path);
                }
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_vert,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideoGrid(
    List<dynamic> videos,
    ThemeData theme,
    bool isDateWise,
    bool isGrouped,
    bool isGridView,
  ) {
    // 记录当前显示顺序（长按范围填充按此索引定位）
    _rememberVisibleOrder(videos);
    if (videos.isEmpty) return _buildEmptyState(theme);
    if (isGrouped) {
      return _buildGroupedView<dynamic>(
        items: videos,
        theme: theme,
        isGrid: isGridView,
        isDateWise: isDateWise,
        itemTileBuilder: (item, showDate) {
          final isSelected = item is AssetEntity
              ? _selectedAssetIds.contains(item.id)
              : _selectedFilePaths.contains(item.path);
          DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
          if (item is AssetEntity) {
            date = item.createDateTime;
          } else if (item is FileSystemEntity) {
            date = _fileModifiedOf(item);
          }
          final dateStr = FileUtils.formatDate(date);
          return _SelectedFrame(
            selected: isSelected,
            isList: !isGridView,
            theme: theme,
            child: isGridView
                ? _buildVideoTile(
                    item,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    videos,
                  )
                : _buildVideoListTile(
                    item,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    videos,
                  ),
          );
        },
      );
    }
    if (isGridView) {
      return GridView.builder(
        controller: _categoryScrollController,
        padding: EdgeInsets.fromLTRB(
          6,
          6,
          6,
          6 + MediaQuery.paddingOf(context).bottom,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: kCategoryThumbAspectRatio, // 长方形瓦片，避免正方形裁切挤压
        ),
        itemCount: videos.length,
        itemBuilder: (context, index) {
          final item = videos[index];
          final isSelected = item is AssetEntity
              ? _selectedAssetIds.contains(item.id)
              : _selectedFilePaths.contains(item.path);
          DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
          if (item is AssetEntity) {
            date = item.createDateTime;
          } else if (item is FileSystemEntity) {
            date = _fileModifiedOf(item);
          }
          final dateStr = FileUtils.formatDate(date);
          return _SelectedFrame(
            selected: isSelected,
            isList: false,
            theme: theme,
            child: _buildVideoTile(
              item,
              theme,
              isSelected,
              isDateWise,
              dateStr,
              videos,
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final item = videos[index];
        final isSelected = item is AssetEntity
            ? _selectedAssetIds.contains(item.id)
            : _selectedFilePaths.contains(item.path);
        DateTime date = DateTime.fromMillisecondsSinceEpoch(0);
        if (item is AssetEntity) {
          date = item.createDateTime;
        } else if (item is FileSystemEntity) {
          date = _fileModifiedOf(item);
        }
        final dateStr = FileUtils.formatDate(date);
        return _SelectedFrame(
          selected: isSelected,
          isList: true,
          theme: theme,
          child: _buildVideoListTile(
            item,
            theme,
            isSelected,
            isDateWise,
            dateStr,
            videos,
          ),
        );
      },
    );
  }

  /// 视频的列表视图 tile：缩略图 + 标题 + 日期
  Widget _buildVideoListTile(
    dynamic item,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    List<dynamic> videoList,
  ) {
    final isAsset = item is AssetEntity;
    final id = isAsset ? item.id : item.path;
    final path = isAsset ? '' : item.path;
    final title = isAsset
        ? (item.title ?? 'Video_$id')
        : path_helper.basename(path);
    // 本地媒体缩略图开关：控制本地和远程缩略图总开关
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );
    // 远程媒体缩略图开关：仅控制远程文件缩略图
    final showRemoteThumb = PreferencesService.getRemoteMediaThumbnailPreview();
    final isRemote = path.startsWith('remote://');
    final showThumb = showMediaPreviews && (!isRemote || showRemoteThumb);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () =>
          _swipeSelect(isAsset ? null : path, isAsset ? id : null),
      child: ListTile(
      key: ValueKey(id),
      onTap: () async {
        if (_isSelectionMode) {
          _toggleSelection(isAsset ? null : path, isAsset ? id : null);
        } else {
          if (isAsset) {
            final file = await item.file;
            if (file != null && mounted) {
              // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
              final proceed = await context
                  .read<FileManagerProvider>()
                  .ensureOpenWithChoice(context, file.path);
              if (!proceed || !mounted) return;
              Navigator.push(
                context,
                _slideRoute(
                  VideoPlayerScreen(
                    videoPath: file.path,
                    playlist: videoList,
                    initialIndex: videoList.indexOf(item),
                  ),
                ),
              ).then((_) {
                if (mounted) setState(() {});
              });
            }
          } else {
            // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
            final proceed = await context
                .read<FileManagerProvider>()
                .ensureOpenWithChoice(context, path);
            if (!proceed || !mounted) return;
            Navigator.push(
              context,
              _slideRoute(
                VideoPlayerScreen(
                  videoPath: path,
                  playlist: videoList,
                  initialIndex: videoList.indexOf(item),
                ),
              ),
            ).then((_) {
              if (mounted) setState(() {});
            });
          }
        }
      },
      onLongPress: () => _handleItemLongPress(
        name: title,
        filePath: isAsset ? null : path,
        assetId: isAsset ? id : null,
      ),
      leading: Stack(
        children: [
          // 缩略图受开关控制：本地开关关闭时不显示任何缩略图；
          // 本地开关开启时，远程文件还需远程开关开启
          if (isAsset && showThumb)
            _VideoListThumbnail(asset: item)
          else if (isRemote && showThumb)
            _VideoListThumbnail(remotePath: path)
          else if (!isRemote && showThumb)
            _VideoListThumbnail(filePath: path)
          else
            FileTypeIcon(
              icon: Broken.video,
              label: _videoImageLabel(title, video: true),
              color: theme.colorScheme.primary,
              iconScale: 40 / 28,
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(6),
                    topLeft: Radius.circular(8),
                  ),
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
          if (_isSelectionMode || isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Icon(
                isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.8),
                size: 20,
              ),
            ),
        ],
      ),
      title: Text(
        title,
        maxLines: categoryNameLines(context),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: showDate
          ? Text(
              dateStr,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            )
          : null,
      trailing: _isSelectionMode
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () async {
                if (isAsset) {
                  final f = await item.file;
                  if (f != null) {
                    _showSingleItemOptions(
                      name: title,
                      filePath: f.path,
                      assetId: item.id,
                    );
                  }
                } else {
                  _showSingleItemOptions(name: title, filePath: path);
                }
              },
            ),
      ),
    );
  }

  Widget _buildAudioTile(
    SongModel audio,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    int index,
    List<SongModel> audios,
  ) {
    final path = audio.data;
    // 本地媒体缩略图开关：控制本地音频封面显示
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );
    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: ListTile(
      key: ValueKey(path),
      onTap: () async {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
          final proceed = await context
              .read<FileManagerProvider>()
              .ensureOpenWithChoice(context, path);
          if (!proceed || !mounted) return;
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  AudioPlayerScreen(
                    audioPath: path,
                    title: audio.title,
                    artist: _isUnknownArtist(audio.artist)
                        ? L10n.of(context).msg5e32276d
                        : audio.artist!,
                    allSongs: audios,
                    initialIndex: index,
                  ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) =>
                      SlideTransition(
                        position:
                            Tween<Offset>(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                        child: child,
                      ),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          ).then((_) {
            // 返回类别页时刷新按钮状态，确保显示最新的 lastPlayed
            if (mounted) setState(() {});
          });
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: audio.title, filePath: path),
      leading: Stack(
        children: [
          Container(
            width: kCategoryListThumbWidth,
            height: kCategoryListThumbHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: theme.colorScheme.primaryContainer,
            ),
            child: showMediaPreviews
                ? _AudioListArtwork(
                    audioId: audio.id,
                    audioPath: audio.data,
                    fill: false,
                    placeholder: Icon(
                      Broken.music,
                      size: 22,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  )
                : Icon(
                    Broken.music,
                    size: 22,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
          ),
          Positioned(
            left: 2,
            right: 2,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 1),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.9,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
              ),
              child: Text(
                FileUtils.getAudioTypeLabel(path),
                style: TextStyle(
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onPrimaryContainer,
                  letterSpacing: 0.2,
                  height: 1.0,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
            ),
          ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(6),
                    topLeft: Radius.circular(10),
                  ),
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
          if (_isSelectionMode || isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSelected
                      ? Broken.tick_square
                      : Icons.check_box_outline_blank,
                  color: isSelected ? theme.colorScheme.primary : Colors.grey,
                  size: 20,
                ),
              ),
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
        ],
      ),
      title: Text(
        audio.title,
        maxLines: categoryNameLines(context),
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        showDate
            ? '${_isUnknownArtist(audio.artist) ? L10n.of(context).msg5e32276d : audio.artist!} \u2022 $dateStr'
            : _isUnknownArtist(audio.artist)
            ? L10n.of(context).msg5e32276d
            : audio.artist!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          fontSize: 11,
        ),
      ),
      trailing: _isSelectionMode
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () =>
                  _showSingleItemOptions(name: audio.title, filePath: path),
            ),
      ),
    );
  }

  Widget _buildAudioList(
    List<SongModel> audios,
    ThemeData theme,
    bool isDateWise,
    bool isGrouped,
    bool isGridView,
  ) {
    // 记录当前显示顺序（长按范围填充按此索引定位）
    _rememberVisibleOrder(audios);
    if (audios.isEmpty) return _buildEmptyState(theme);
    if (isGrouped) {
      return _buildGroupedView<SongModel>(
        items: audios,
        theme: theme,
        isGrid: isGridView,
        isDateWise: isDateWise,
        itemTileBuilder: (audio, showDate) {
          final path = audio.data;
          final isSelected = _selectedFilePaths.contains(path);
          final modified = _songModified(audio);
          final dateStr = modified != null
              ? FileUtils.formatDate(modified)
              : L10n.of(context).msg424a0110;
          final index = audios.indexOf(audio);
          return _SelectedFrame(
            selected: isSelected,
            isList: !isGridView,
            theme: theme,
            child: isGridView
                ? _buildAudioGridTile(
                    audio,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    index,
                    audios,
                  )
                : _buildAudioTile(
                    audio,
                    theme,
                    isSelected,
                    showDate,
                    dateStr,
                    index,
                    audios,
                  ),
          );
        },
      );
    }
    if (isGridView) {
      return GridView.builder(
        controller: _categoryScrollController,
        padding: EdgeInsets.fromLTRB(
          6,
          6,
          6,
          6 + MediaQuery.paddingOf(context).bottom,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: kCategoryThumbAspectRatio, // 长方形瓦片，避免正方形裁切挤压
        ),
        itemCount: audios.length,
        itemBuilder: (context, index) {
          final audio = audios[index];
          final path = audio.data;
          final isSelected = _selectedFilePaths.contains(path);
          final modified = _songModified(audio);
          final dateStr = modified != null
              ? FileUtils.formatDate(modified)
              : L10n.of(context).msg424a0110;
          return _SelectedFrame(
            selected: isSelected,
            isList: false,
            theme: theme,
            child: _buildAudioGridTile(
              audio,
              theme,
              isSelected,
              isDateWise,
              dateStr,
              index,
              audios,
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: audios.length,
      itemBuilder: (context, index) {
        final audio = audios[index];
        final path = audio.data;
        final isSelected = _selectedFilePaths.contains(path);
        final modified = _songModified(audio);
        final dateStr = modified != null
            ? FileUtils.formatDate(modified)
            : L10n.of(context).msg424a0110;
        return _SelectedFrame(
          selected: isSelected,
          isList: true,
          theme: theme,
          child: _buildAudioTile(
            audio,
            theme,
            isSelected,
            isDateWise,
            dateStr,
            index,
            audios,
          ),
        );
      },
    );
  }

  /// 音频的网格视图 tile：图标 + 标题 + 艺术家
  Widget _buildAudioGridTile(
    SongModel audio,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    String dateStr,
    int index,
    List<SongModel> audios,
  ) {
    final path = audio.data;
    final title = audio.title;
    final artist = _isUnknownArtist(audio.artist)
        ? L10n.of(context).msg5e32276d
        : audio.artist!;
    // 与分类页列表 / 浏览页一致：本地媒体缩略图开关控制内嵌封面显示。
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );

    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: GestureDetector(
      key: ValueKey(path),
      onTap: () async {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          // 「打开方式」闸门：无默认时先弹统一弹窗（本应用默认勾选）
          final proceed = await context
              .read<FileManagerProvider>()
              .ensureOpenWithChoice(context, path);
          if (!proceed || !mounted) return;
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  AudioPlayerScreen(
                    audioPath: path,
                    title: title,
                    artist: _isUnknownArtist(audio.artist)
                        ? L10n.of(context).msg5e32276d
                        : audio.artist!,
                    allSongs: audios,
                    initialIndex: index,
                  ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) =>
                      SlideTransition(
                        position:
                            Tween<Offset>(
                              begin: const Offset(0, 1),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                        child: child,
                      ),
              transitionDuration: const Duration(milliseconds: 400),
            ),
          ).then((_) {
            if (mounted) setState(() {});
          });
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: audio.title, filePath: path),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 底层：无封面时的占位背景 + 音乐图标。
          // 瓦片为 4:3 横向（较矮），底部「格式 / 文件名 / 艺术家」三行文字
          // 占用固定高度约 46px；用 LayoutBuilder 把图标严格限制在文字区之上
          // 的封面区内居中，避免按百分比定位时图标底边压到格式标签造成重叠。
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // padding 6 + 格式9 + 间距3 + 标题11 + 间距3 + 艺术家10 ≈ 46
                const textZoneHeight = 46.0;
                final artHeight = (constraints.maxHeight - textZoneHeight)
                    .clamp(0.0, double.infinity)
                    .toDouble();
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: artHeight,
                    child: Center(
                      child: Icon(
                        Broken.music,
                        size: 28,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // 封面铺满整张卡片（与图片/视频网格同款布局，细长瓦片下不会溢出），
          // 与分类页列表同源：id 优先，取不到按文件路径解析内嵌封面。
          if (showMediaPreviews)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _AudioListArtwork(
                  audioId: audio.id,
                  audioPath: path,
                  fill: true,
                  placeholder: const SizedBox.shrink(),
                ),
              ),
            ),
          // 文字信息浮在卡片底部，渐变遮罩保证可读性；标题固定单行避免挤出边界。
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    theme.colorScheme.surface.withValues(alpha: 0.92),
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    FileUtils.getAudioTypeLabel(path),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                      letterSpacing: 0.3,
                      height: 1.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showDate)
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  dateStr.split(',').first,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (_isSelectionMode || isSelected)
            Positioned(
              top: 6,
              right: 6,
              child: Icon(
                isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.8),
                size: 24,
              ),
            )
          else
            Positioned(
              top: 4,
              right: 4,
              child: InkWell(
                onTap: () =>
                    _showSingleItemOptions(name: title, filePath: path),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_vert,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _buildDocumentTile(
    FileSystemEntity doc,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    int size,
    DateTime modified,
  ) {
    final path = doc.path;
    final name = path.split('/').last;
    final ext = name.contains('.')
        ? name.substring(name.lastIndexOf('.')).toLowerCase()
        : '';
    final icon = _docIcon(ext);
    final color = _docColor(ext);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: ListTile(
      key: ValueKey(path),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          context.read<FileManagerProvider>().openFile(context, path);
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: name, filePath: path),
      leading: Stack(
        children: [
          Container(
            width: kCategoryListThumbWidth,
            height: kCategoryListThumbHeight,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: FileTypeIcon(
                icon: icon,
                label: FileUtils.getDocumentTypeLabel(path),
                color: color,
                iconScale: 1.0,
              ),
            ),
          ),
          if (_isSelectionMode || isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSelected
                      ? Broken.tick_square
                      : Icons.check_box_outline_blank,
                  color: isSelected ? theme.colorScheme.primary : Colors.grey,
                  size: 20,
                ),
              ),
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
        ],
      ),
      title: Text(
        name,
        maxLines: categoryNameLines(context),
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        showDate
            ? '${FileUtils.formatBytes(size, 1)} • ${FileUtils.formatDate(modified)}'
            : FileUtils.formatBytes(size, 1),
        style: TextStyle(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          fontSize: 11,
        ),
      ),
      trailing: _isSelectionMode
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () =>
                  _showSingleItemOptions(name: name, filePath: path),
            ),
      ),
    );
  }

  Widget _buildDocumentList(
    List<FileSystemEntity> documents,
    ThemeData theme,
    bool isDateWise,
    bool isGrouped,
    bool isGridView,
  ) {
    // 记录当前显示顺序（长按范围填充按此索引定位）
    _rememberVisibleOrder(documents);
    if (documents.isEmpty) return _buildEmptyState(theme);
    if (isGrouped) {
      return _buildGroupedView<FileSystemEntity>(
        items: documents,
        theme: theme,
        isGrid: isGridView,
        isDateWise: isDateWise,
        itemTileBuilder: (doc, showDate) {
          final isSelected = _selectedFilePaths.contains(doc.path);
          final size = _fileSizeOf(doc);
          final modified = _fileModifiedOf(doc);
          return _SelectedFrame(
            selected: isSelected,
            isList: !isGridView,
            theme: theme,
            child: isGridView
                ? _buildDocumentGridTile(
                    doc,
                    theme,
                    isSelected,
                    showDate,
                    size,
                    modified,
                  )
                : _buildDocumentTile(
                    doc,
                    theme,
                    isSelected,
                    showDate,
                    size,
                    modified,
                  ),
          );
        },
      );
    }
    if (isGridView) {
      return GridView.builder(
        controller: _categoryScrollController,
        padding: EdgeInsets.fromLTRB(
          6,
          6,
          6,
          6 + MediaQuery.paddingOf(context).bottom,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: kCategoryThumbAspectRatio, // 长方形瓦片，避免正方形裁切挤压
        ),
        itemCount: documents.length,
        itemBuilder: (context, index) {
          final doc = documents[index];
          final isSelected = _selectedFilePaths.contains(doc.path);
          final size = _fileSizeOf(doc);
          final modified = _fileModifiedOf(doc);
          return _SelectedFrame(
            selected: isSelected,
            isList: false,
            theme: theme,
            child: _buildDocumentGridTile(
              doc,
              theme,
              isSelected,
              isDateWise,
              size,
              modified,
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: documents.length,
      itemBuilder: (context, index) {
        final doc = documents[index];
        final isSelected = _selectedFilePaths.contains(doc.path);
        final size = _fileSizeOf(doc);
        final modified = _fileModifiedOf(doc);
        return _SelectedFrame(
          selected: isSelected,
          isList: true,
          theme: theme,
          child: _buildDocumentTile(
            doc,
            theme,
            isSelected,
            isDateWise,
            size,
            modified,
          ),
        );
      },
    );
  }

  /// 文档的网格视图 tile：图标 + 文件名 + 大小
  Widget _buildDocumentGridTile(
    FileSystemEntity doc,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    int size,
    DateTime modified,
  ) {
    final path = doc.path;
    final name = path.split('/').last;
    final ext = name.contains('.')
        ? name.substring(name.lastIndexOf('.')).toLowerCase()
        : '';
    final icon = _docIcon(ext);
    final color = _docColor(ext);
    final dateStr = FileUtils.formatDate(modified);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: GestureDetector(
      key: ValueKey(path),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          context.read<FileManagerProvider>().openFile(context, path);
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: name, filePath: path),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.15)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: FileTypeIcon(
                      icon: icon,
                      label: FileUtils.getDocumentTypeLabel(path),
                      color: color,
                      iconScale: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    name,
                    maxLines: categoryNameLines(context, fallback: 2),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  FileUtils.formatBytes(size, 2),
                  style: TextStyle(
                    fontSize: 10,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                if (showDate)
                  Text(
                    dateStr.split(',').first,
                    style: TextStyle(
                      fontSize: 9,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
          if (_isSelectionMode || isSelected)
            Positioned(
              top: 6,
              right: 6,
              child: Icon(
                isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.8),
                size: 24,
              ),
            )
          else
            Positioned(
              top: 4,
              right: 4,
              child: InkWell(
                onTap: () => _showSingleItemOptions(name: name, filePath: path),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_vert,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 12),
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _buildGenericFileTile(
    FileSystemEntity file,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    int size,
    DateTime modified,
  ) {
    final path = file.path;
    final name = path.split('/').last;
    final iconColor = FileUtils.getColorForFile(name, context);
    final isApk = FileUtils.canExtractApkIcon(name);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: ListTile(
      key: ValueKey(path),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          context.read<FileManagerProvider>().openFile(context, path);
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: name, filePath: path),
      leading: Stack(
        children: [
          Container(
            width: kCategoryListThumbWidth,
            height: kCategoryListThumbHeight,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: isApk
                ? _ApkThumbnail(path: path, iconColor: iconColor)
                : FileUtils.isSvg(path)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SvgPicture.file(
                      File(path),
                      fit: BoxFit.cover,
                      placeholderBuilder: (context) => Icon(
                        FileUtils.getIconForFile(name),
                        color: iconColor,
                        size: 22,
                      ),
                    ),
                  )
                : FileUtils.isArchive(path)
                ? ArchiveTypeIcon(
                    label: FileUtils.getArchiveTypeLabel(path),
                    color: iconColor,
                    iconScale: 1.0,
                  )
                : FileUtils.isDocument(path)
                ? Center(
                    child: FileTypeIcon(
                      icon: FileUtils.getIconForFile(name),
                      label: FileUtils.getDocumentTypeLabel(path),
                      color: iconColor,
                      iconScale: 1.0,
                    ),
                  )
                : Icon(
                    FileUtils.getIconForFile(name),
                    color: iconColor,
                    size: 22,
                  ),
          ),
          if (_isSelectionMode || isSelected)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSelected
                      ? Broken.tick_square
                      : Icons.check_box_outline_blank,
                  color: isSelected ? theme.colorScheme.primary : Colors.grey,
                  size: 20,
                ),
              ),
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 10),
              ),
            ),
        ],
      ),
      title: Text(
        name,
        maxLines: categoryNameLines(context),
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              showDate
                  ? '${FileUtils.formatBytes(size, 1)} • ${FileUtils.formatDate(modified)}'
                  : FileUtils.formatBytes(size, 1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ),
          // 安装包：附加「已安装 / 未安装」标识（列表行内没有图标下方的空间）。
          if (!path.startsWith('remote://') &&
              !path.startsWith('cryptremote://') &&
              FileUtils.isInstallPackage(path)) ...[
            const SizedBox(width: 6),
            InstallStatusBadge(
              path: path,
              size: size,
              modifiedMs: modified.millisecondsSinceEpoch,
              compact: true,
            ),
          ],
        ],
      ),
      trailing: _isSelectionMode
          ? null
          : IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () =>
                  _showSingleItemOptions(name: name, filePath: path),
            ),
      ),
    );
  }

  Widget _buildGenericFileList(
    List<FileSystemEntity> files,
    ThemeData theme,
    bool isDateWise,
    bool isGrouped,
    bool isGridView,
  ) {
    // 记录当前显示顺序（长按范围填充按此索引定位）
    _rememberVisibleOrder(files);
    if (files.isEmpty) return _buildEmptyState(theme);
    if (isGrouped) {
      return _buildGroupedView<FileSystemEntity>(
        items: files,
        theme: theme,
        isGrid: isGridView,
        isDateWise: isDateWise,
        itemTileBuilder: (file, showDate) {
          final isSelected = _selectedFilePaths.contains(file.path);
          final size = _fileSizeOf(file);
          final modified = _fileModifiedOf(file);
          return _SelectedFrame(
            selected: isSelected,
            isList: !isGridView,
            theme: theme,
            child: isGridView
                ? _buildGenericFileGridTile(
                    file,
                    theme,
                    isSelected,
                    showDate,
                    size,
                    modified,
                  )
                : _buildGenericFileTile(
                    file,
                    theme,
                    isSelected,
                    showDate,
                    size,
                    modified,
                  ),
          );
        },
      );
    }
    if (isGridView) {
      return GridView.builder(
        controller: _categoryScrollController,
        padding: EdgeInsets.fromLTRB(
          6,
          6,
          6,
          6 + MediaQuery.paddingOf(context).bottom,
        ),
        physics: const BouncingScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: kCategoryThumbAspectRatio, // 长方形瓦片，避免正方形裁切挤压
        ),
        itemCount: files.length,
        itemBuilder: (context, index) {
          final file = files[index];
          final isSelected = _selectedFilePaths.contains(file.path);
          final size = _fileSizeOf(file);
          final modified = _fileModifiedOf(file);
          return _SelectedFrame(
            selected: isSelected,
            isList: false,
            theme: theme,
            child: _buildGenericFileGridTile(
              file,
              theme,
              isSelected,
              isDateWise,
              size,
              modified,
            ),
          );
        },
      );
    }
    return ListView.builder(
      controller: _categoryScrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        final isSelected = _selectedFilePaths.contains(file.path);
        final size = _fileSizeOf(file);
        final modified = _fileModifiedOf(file);
        return _SelectedFrame(
          selected: isSelected,
          isList: true,
          theme: theme,
          child: _buildGenericFileTile(
            file,
            theme,
            isSelected,
            isDateWise,
            size,
            modified,
          ),
        );
      },
    );
  }

  /// 通用文件（压缩包/下载/安装包）的网格视图 tile：图标 + 文件名 + 大小
  Widget _buildGenericFileGridTile(
    FileSystemEntity file,
    ThemeData theme,
    bool isSelected,
    bool showDate,
    int size,
    DateTime modified,
  ) {
    final path = file.path;
    final name = path.split('/').last;
    final iconColor = FileUtils.getColorForFile(name, context);
    final isApk = FileUtils.canExtractApkIcon(name);
    final dateStr = FileUtils.formatDate(modified);

    return SwipeSelectItemWrapper(
      onSwipeSelect: () => _swipeSelect(path, null),
      child: GestureDetector(
      key: ValueKey(path),
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(path, null);
        } else {
          context.read<FileManagerProvider>().openFile(context, path);
        }
      },
      onLongPress: () =>
          _handleItemLongPress(name: name, filePath: path),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: iconColor.withValues(alpha: 0.15)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isApk
                        ? _ApkThumbnail(path: path, iconColor: iconColor)
                        : FileUtils.isArchive(path)
                        ? ArchiveTypeIcon(
                            label: FileUtils.getArchiveTypeLabel(path),
                            color: iconColor,
                            iconScale: 1.0,
                          )
                        : Icon(
                            FileUtils.getIconForFile(name),
                            color: iconColor,
                            size: 22,
                          ),
                  ),
                ),
                // 安装包：图标正下方显示「已安装 / 未安装」标识。
                if (!path.startsWith('remote://') &&
                    !path.startsWith('cryptremote://') &&
                    FileUtils.isInstallPackage(path)) ...[
                  const SizedBox(height: 3),
                  InstallStatusBadge(
                    path: path,
                    size: size,
                    modifiedMs: modified.millisecondsSinceEpoch,
                    maxWidth: 44,
                  ),
                ],
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    name,
                    maxLines: categoryNameLines(context, fallback: 2),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  FileUtils.formatBytes(size, 2),
                  style: TextStyle(
                    fontSize: 10,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                if (showDate)
                  Text(
                    dateStr.split(',').first,
                    style: TextStyle(
                      fontSize: 9,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
          if (_isSelectionMode || isSelected)
            Positioned(
              top: 6,
              right: 6,
              child: Icon(
                isSelected ? Broken.tick_square : Icons.check_box_outline_blank,
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.white.withValues(alpha: 0.8),
                size: 24,
              ),
            )
          else
            Positioned(
              top: 4,
              right: 4,
              child: InkWell(
                onTap: () => _showSingleItemOptions(name: name, filePath: path),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.more_vert,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          if (_showCloudBadge(path))
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Broken.cloud, color: Colors.white, size: 12),
              ),
            ),
        ],
      ),
      ),
    );
  }

  IconData _docIcon(String ext) {
    switch (ext) {
      case '.pdf':
        return Broken.document;
      case '.doc':
      case '.docx':
      case '.xls':
      case '.xlsx':
        return Broken.document_text;
      case '.ppt':
      case '.pptx':
        return Broken.presention_chart;
      case '.txt':
        return Icons.description;
      default:
        return Broken.document;
    }
  }

  Color _docColor(String ext) {
    switch (ext) {
      case '.pdf':
        return Colors.redAccent;
      case '.doc':
      case '.docx':
        return Colors.blueAccent;
      case '.xls':
      case '.xlsx':
        return Colors.green;
      case '.ppt':
      case '.pptx':
        return Colors.orangeAccent;
      case '.txt':
        return Colors.blue.shade700;
      default:
        return Colors.teal;
    }
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _emptyIcon,
            size: 72,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            L10n.of(context).ui_not_found_title(_title.toLowerCase()),
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// 媒体扫描失败/权限缺失时的占位视图：说明 + 重试按钮。
  /// 替代此前「未加载完成 → 无限 shimmer」的静默失败表现。
  Widget _buildLoadFailedState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Broken.info_circle,
            size: 72,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              L10n.of(context).ui_media_load_failed,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () async {
              // 重试前先确认/补授「所有文件访问」权限（部分 ROM 会静默回收），
              // 再强制全量重新扫描。provider 提前捕获，避免 async gap 后使用 context。
              final mediaProvider = context.read<MediaProvider>();
              try {
                final granted =
                    await Permission.manageExternalStorage.isGranted;
                if (!granted) {
                  await Permission.manageExternalStorage.request();
                }
              } catch (_) {}
              await mediaProvider.loadMedia(forceRefresh: true);
            },
            icon: const Icon(Broken.refresh, size: 18),
            label: Text(L10n.of(context).ui_retry),
          ),
        ],
      ),
    );
  }

  PageRoute _slideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 250),
    );
  }

  Widget _buildScopeToggle(ThemeData theme) {
    final isLocal = _scopeFilter == _ScopeFilter.local;
    final outlineColor = theme.colorScheme.outline.withValues(alpha: 0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // 本地按钮 + 添加本地路径
          Flexible(
            flex: 1,
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: isLocal
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isLocal ? theme.colorScheme.primary : outlineColor,
                  width: isLocal ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () =>
                          setState(() => _scopeFilter = _ScopeFilter.local),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Broken.folder_open,
                              size: 16,
                              color: isLocal
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              L10n.of(context).ui_local,
                              style: TextStyle(
                                color: isLocal
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurfaceVariant,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildAddButton(
                    icon: Broken.add_square,
                    color: isLocal
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                    onTap: _addLocalPath,
                    tooltip: L10n.of(context).ui_add_custom_path,
                  ),
                ],
              ),
            ),
          ),
          // 远程按钮 + 添加远程路径
          Flexible(
            flex: 1,
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: !isLocal
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.4,
                      ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: !isLocal ? theme.colorScheme.primary : outlineColor,
                  width: !isLocal ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      // 远程保护开启且未解锁时，先验证 PIN 再切换到远程范围
                      onTap: () async {
                        if (_scopeFilter == _ScopeFilter.remote) return;
                        if (!await RemoteGuardService.guard(context)) return;
                        if (mounted) {
                          setState(() => _scopeFilter = _ScopeFilter.remote);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Broken.cloud,
                              size: 16,
                              color: !isLocal
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              L10n.of(context).ui_remote,
                              style: TextStyle(
                                color: !isLocal
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurfaceVariant,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildAddButton(
                    icon: Broken.add_square,
                    color: !isLocal
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                    onTap: _addRemotePath,
                    tooltip: L10n.of(context).ui_add_remote_path,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 作用域切换条右侧的「+」小按钮，用于快速添加本地/远程扫描路径。
  Widget _buildAddButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 34,
        height: 40,
        child: Material(
          color: Colors.transparent,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(12),
            ),
            child: Center(child: Icon(icon, size: 16, color: color)),
          ),
        ),
      ),
    );
  }

  /// 备份按钮（本地 → 远程）：仅图标，位于 AppBar 右上角。
  /// 弹出菜单显示在右上角（offset 不偏移，自然右对齐）。
  Widget _buildBackupButton(ThemeData theme) {
    return PopupMenuButton<_SyncMenuAction>(
      key: _syncMenuKey,
      icon: const Icon(Icons.backup_outlined),
      tooltip: L10n.of(context).ui_backup,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      onSelected: (action) async {
        if (action == _SyncMenuAction.toggleAuto) {
          final newValue = !_autoSyncEnabled;
          await CategorySyncService.setAutoSyncEnabled(
            _categoryLabel,
            newValue,
          );
          if (mounted) setState(() => _autoSyncEnabled = newValue);
          _reopenSyncMenu();
          return;
        }
        if (action == _SyncMenuAction.backupNow) {
          await _runSyncNow();
        }
      },
      itemBuilder: (context) => [
        _syncMenuItem(
          _SyncMenuAction.toggleAuto,
          _autoSyncEnabled ? Icons.toggle_on : Icons.toggle_off,
          L10n.of(context).ui_auto_backup,
        ),
        const PopupMenuDivider(),
        _syncMenuItem(
          _SyncMenuAction.backupNow,
          Icons.backup_outlined,
          L10n.of(context).ui_backup_now,
        ),
      ],
    );
  }

  Widget _buildFoldersToggle(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        height: 30,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.25,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () {
                  setState(() => _showFoldersMode = false);
                  PreferencesService.savePreferFoldersInMedia(
                    widget.mediaType.name,
                    false,
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: !_showFoldersMode
                        ? theme.colorScheme.secondaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    L10n.of(context).msgb19671d6,
                    style: TextStyle(
                      color: !_showFoldersMode
                          ? theme.colorScheme.onSecondaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: () {
                  setState(() => _showFoldersMode = true);
                  PreferencesService.savePreferFoldersInMedia(
                    widget.mediaType.name,
                    true,
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _showFoldersMode
                        ? theme.colorScheme.secondaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    L10n.of(context).msg1f4c1042,
                    style: TextStyle(
                      color: _showFoldersMode
                          ? theme.colorScheme.onSecondaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 迷你播放器「续播」按钮的文件存在性缓存：position 流每次 tick 都会重建
  // 按钮，旧实现每次 build 都同步 existsSync（播放期间持续在 UI 线程做 IO）。
  // 5 秒 TTL 内复用结果，文件被删最多晚 5 秒隐藏按钮。
  final Map<String, (bool, int)> _resumeExistsCache = {};
  bool _resumeFileExists(String path) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final hit = _resumeExistsCache[path];
    if (hit != null && now - hit.$2 < 5000) return hit.$1;
    final ok = File(path).existsSync();
    _resumeExistsCache[path] = (ok, now);
    return ok;
  }

  Widget _buildResumePlayerButton(ThemeData theme) {
    final handler = getAudioHandler();
    final lastPlayed = PreferencesService.getLastPlayedAudio();

    String formatDuration(Duration d) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      final s = d.inSeconds % 60;
      if (h > 0) {
        return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      }
      return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: StreamBuilder<PlaybackState>(
        stream: handler.playbackState,
        builder: (context, playingSnapshot) {
          final isPlaying = playingSnapshot.data?.playing ?? false;
          return StreamBuilder<MediaItem?>(
            stream: handler.mediaItem,
            builder: (context, itemSnapshot) {
              // 优先使用后台播放器的当前曲目，确保切歌后按钮立即同步。
              // ⚠️ 但**视频**后台播放（videoSession）时 handler 里挂的是视频，
              // 音频卡片必须忽略它、退回 lastPlayedAudio —— 否则从视频播放页退出
              // 进音频类别页，卡片会显示视频的播放记录（用户反馈 2026-09-27）。
              final audioSessionActive =
                  handler.hasActivePlayer && !handler.videoSession;
              final activeItem = audioSessionActive
                  ? (itemSnapshot.data ?? handler.currentMediaItem)
                  : null;
              final Map<String, String>? info;
              if (activeItem != null) {
                info = {
                  'path': activeItem.id,
                  'title': activeItem.title,
                  'artist': activeItem.artist ?? '',
                };
              } else if (lastPlayed != null &&
                  FileUtils.isAudio(lastPlayed['path'] ?? '')) {
                // 兜底：历史版本可能已把视频路径写进 lastPlayedAudio，
                // 这里按扩展名挡掉，避免旧记录继续串显在音频卡片上。
                info = lastPlayed;
              } else {
                return const SizedBox.shrink();
              }

              // 检查文件是否还存在（带 TTL 缓存，避免每次 tick 同步 IO）
              if (!_resumeFileExists(info['path']!)) {
                return const SizedBox.shrink();
              }

              final path = info['path']!;
              final title = info['title']!;
              final artist = info['artist']!;
              final isCurrentTrack = handler.isPlayingPath(path);
              // 仅在后台播放器活跃时使用流中的 position/duration，否则用 0 避免残留旧值
              final position = audioSessionActive
                  ? (playingSnapshot.data?.updatePosition ?? Duration.zero)
                  : Duration.zero;
              final duration = audioSessionActive
                  ? (itemSnapshot.data?.duration ?? Duration.zero)
                  : Duration.zero;
              final savedMs = PreferencesService.getPlaybackPosition(path);
              final savedPosition = savedMs != null
                  ? Duration(milliseconds: savedMs)
                  : Duration.zero;

              String subtitle;
              if (isCurrentTrack && isPlaying && duration > Duration.zero) {
                subtitle =
                    '${formatDuration(position)} / ${formatDuration(duration)}';
              } else if (isCurrentTrack &&
                  !isPlaying &&
                  duration > Duration.zero) {
                subtitle =
                    '${formatDuration(position)} / ${formatDuration(duration)} · ${L10n.of(context).ui_resume_playback}';
              } else if (savedPosition.inSeconds > 0) {
                subtitle =
                    '${L10n.of(context).ui_resume_playback} · ${formatDuration(savedPosition)}';
              } else {
                subtitle = _isUnknownArtist(artist)
                    ? L10n.of(context).msg5e32276d
                    : artist;
              }

              final progress = duration.inMilliseconds > 0
                  ? (position.inMilliseconds / duration.inMilliseconds).clamp(
                      0.0,
                      1.0,
                    )
                  : 0.0;

              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RoundedRectProgressPainter(
                        progress: progress,
                        strokeWidth: 3,
                        radius: 16,
                        color: theme.colorScheme.primary,
                        backgroundColor: theme.colorScheme.onSurface.withValues(
                          alpha: 0.1,
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(13),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => _openAudioPlayerFromResume(
                        path,
                        title,
                        artist,
                        startPaused: true,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 40,
                              height: 40,
                              child: Material(
                                color: theme.colorScheme.primary,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _toggleResumePlayback(
                                    path,
                                    title,
                                    artist,
                                  ),
                                  child: Icon(
                                    isCurrentTrack && isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: theme.colorScheme.onPrimary,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // 顶部蓝色小标题（继续播放/正在播放）已移除：
                                  // 与第三行副标题「继续播放 · 时长」重复，
                                  // 且压高了卡片（用户反馈 2026-11-15）。
                                  Text(
                                    title,
                                    maxLines: categoryNameLines(context),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.4,
                              ),
                              size: 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildResumeVideoButton(ThemeData theme) {
    final lastPlayed = PreferencesService.getLastPlayedVideo();
    if (lastPlayed == null) return const SizedBox.shrink();

    final path = lastPlayed['path']!;
    final title = lastPlayed['title'] ?? '';
    if (!_resumeFileExists(path)) return const SizedBox.shrink();

    final savedMs = PreferencesService.getVideoPlaybackPosition(path);
    final savedPosition = savedMs != null
        ? Duration(milliseconds: savedMs)
        : Duration.zero;

    String formatDuration(Duration d) {
      final h = d.inHours;
      final m = d.inMinutes % 60;
      final s = d.inSeconds % 60;
      if (h > 0) {
        return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
      }
      return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }

    // 无播放记录时不显示副标题行（原实现回退成 title，会让标题显示两遍）。
    final subtitle = savedPosition.inSeconds > 0
        ? '${L10n.of(context).ui_resume_playback} · ${formatDuration(savedPosition)}'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(13),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => _openVideoPlayerFromResume(path, startPaused: true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Material(
                    color: theme.colorScheme.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () =>
                          _openVideoPlayerFromResume(path, startPaused: false),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: theme.colorScheme.onPrimary,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 顶部蓝色「继续播放」小标题已移除：与副标题重复且压高卡片
                      // （与音频卡片同款调整，用户反馈 2026-11-15）。
                      Text(
                          title,
                          maxLines: categoryNameLines(context),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openVideoPlayerFromResume(String path, {bool startPaused = false}) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            VideoPlayerScreen(videoPath: path, startPaused: startPaused),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _openAudioPlayerFromResume(
    String path,
    String title,
    String artist, {
    bool startPaused = false,
  }) {
    final handler = getAudioHandler();
    final isSamePlaying =
        handler.isPlayingPath(path) && handler.hasActivePlayer;

    if (!isSamePlaying && handler.hasActivePlayer) {
      // 正在播放其他歌曲，先停止后台播放器，避免与新播放器同时出声
      handler.stop();
    }

    final provider = context.read<MediaProvider>();
    // ⚠️ 不能直接把 `provider.audios` 整表当队列：它是**全盘并集**（本地扫描
    // 结果 + 自定义路径里扫出来的远程服务器文件）。用一个本地路径去 resume 时，
    // 队列里会混进远程音频 —— 用户反馈「播的是本地歌，播放队列里莫名出现远程
    // 文件」。远程项要建流才能播，混在本地队列里点了就是「没反应 / 跳到别处」。
    // 这里按「与当前曲目同侧」过滤：本地曲目只留本地项，远程曲目只留远程项。
    final wantRemote = MediaProvider.isRemotePath(path);
    final audios = provider.audios
        .where((s) => MediaProvider.isRemotePath(s.data) == wantRemote)
        .toList();
    final index = audios.indexWhere((s) => s.data == path);

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            AudioPlayerScreen(
              audioPath: path,
              title: title,
              artist: artist,
              allSongs: index >= 0 ? audios : null,
              initialIndex: index >= 0 ? index : 0,
              existingPlayer: isSamePlaying ? handler.currentPlayer : null,
              startPaused: startPaused,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    ).then((_) {
      // 返回类别页时刷新按钮状态，确保显示最新的 lastPlayed
      if (mounted) setState(() {});
    });
  }

  Future<void> _toggleResumePlayback(
    String path,
    String title,
    String artist,
  ) async {
    final handler = getAudioHandler();
    final isCurrentTrack = handler.isPlayingPath(path);

    if (!handler.hasActivePlayer || !isCurrentTrack) {
      // 没有播放器或播放的不是当前歌曲：打开播放器并开始播放
      _openAudioPlayerFromResume(path, title, artist, startPaused: false);
      return;
    }

    if (handler.playbackState.value.playing) {
      await handler.pause();
    } else {
      await handler.play();
    }
  }
}

class _RoundedRectProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final double radius;
  final Color color;
  final Color backgroundColor;

  _RoundedRectProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.radius,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final path = Path()..addRRect(rrect);

    // 绘制背景轨道
    canvas.drawPath(path, bgPaint);

    // 根据进度绘制前景
    if (progress > 0) {
      final metrics = path.computeMetrics().first;
      final drawLength = metrics.length * progress;
      final extractedPath = metrics.extractPath(0, drawLength);
      canvas.drawPath(extractedPath, fgPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoundedRectProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

/// 类别页加载占位（骨架屏）的动画宿主。
///
/// **ticker 生命周期 == 占位体的生命期**：只有占位体真的挂在 widget 树上时
/// 才会有 AnimationController 在跑；数据到达后占位体被移除 → `dispose()` →
/// ticker 立即释放，页面里不残留任何持续动画。这是「加载完成后仍在每帧重绘」
/// 这类隐性耗电问题的根治方式（不要把它改回页面级 controller + 常驻 repeat）。
///
/// `SingleTickerProviderStateMixin` 还会让 ticker 跟随 `TickerMode`：被
/// Offstage/非当前路由遮挡时自动静音，不需要额外处理。
class _CategoryShimmerLoading extends StatefulWidget {
  /// 与当前列表/网格视图模式一致，避免加载完成的瞬间视觉跳变。
  final bool isGridView;

  const _CategoryShimmerLoading({required this.isGridView});

  @override
  State<_CategoryShimmerLoading> createState() =>
      _CategoryShimmerLoadingState();
}

class _CategoryShimmerLoadingState extends State<_CategoryShimmerLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark
        ? const Color(0xFF1E1E2E)
        : const Color(0xFFE0E0E0);
    final highlightColor = isDark
        ? const Color(0xFF2A2A3E)
        : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        // 列表视图：保持与实际列表一致的视觉占位，避免启动时闪烁网格背景
        if (!widget.isGridView) {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: 18,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    // 缩略图占位（4:3，与列表缩略图一致）
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ShaderMask(
                        shaderCallback: (rect) => LinearGradient(
                          colors: [baseColor, highlightColor, baseColor],
                          stops: [0.0, _controller.value, 1.0],
                        ).createShader(rect),
                        child: const SizedBox(
                          width: kCategoryListThumbWidth,
                          height: kCategoryListThumbHeight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 标题 + 副标题占位
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: ShaderMask(
                              shaderCallback: (rect) => LinearGradient(
                                colors: [baseColor, highlightColor, baseColor],
                                stops: [0.0, _controller.value, 1.0],
                              ).createShader(rect),
                              child: const SizedBox(
                                height: 12,
                                width: double.infinity,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: ShaderMask(
                              shaderCallback: (rect) => LinearGradient(
                                colors: [baseColor, highlightColor, baseColor],
                                stops: [0.0, _controller.value, 1.0],
                              ).createShader(rect),
                              child: SizedBox(
                                height: 10,
                                width: MediaQuery.of(context).size.width * 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }
        // 网格视图：3 列方块占位
        return GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            childAspectRatio: kCategoryThumbAspectRatio,
          ),
          itemCount: 24,
          itemBuilder: (context, index) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ShaderMask(
                shaderCallback: (rect) => LinearGradient(
                  colors: [baseColor, highlightColor, baseColor],
                  stops: [0.0, _controller.value, 1.0],
                ).createShader(rect),
                child: Container(color: baseColor),
              ),
            );
          },
        );
      },
    );
  }
}

class _ThumbnailShimmerPlaceholder extends StatefulWidget {
  const _ThumbnailShimmerPlaceholder({super.key});

  @override
  State<_ThumbnailShimmerPlaceholder> createState() =>
      _ThumbnailShimmerPlaceholderState();
}

class _ThumbnailShimmerPlaceholderState
    extends State<_ThumbnailShimmerPlaceholder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark
        ? const Color(0xFF1E1E2E)
        : const Color(0xFFE0E0E0);
    final highlightColor = isDark
        ? const Color(0xFF2A2A3E)
        : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => ShaderMask(
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [baseColor, highlightColor, baseColor],
          stops: [0.0, _controller.value, 1.0],
        ).createShader(rect),
        child: Container(color: baseColor),
      ),
    );
  }
}

/// 远程图片缩略图：按需下载到本地缓存后显示，避免 `Image.file(remote://...)` 失败。
class _RemoteImageThumb extends StatefulWidget {
  final String path;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _RemoteImageThumb({
    required this.path,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_RemoteImageThumb> createState() => _RemoteImageThumbState();
}

class _RemoteImageThumbState extends State<_RemoteImageThumb> {
  File? _cached;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final local = await FileManagerProvider.downloadRemoteFileToCache(
      widget.path,
    );
    // 存在性只在下载完成时异步确认一次；build 里不再每次 existsSync
    // （滚动重建高频触发同步 IO）。缓存文件此后被清理由 errorBuilder 兜底。
    final file = local == null ? null : File(local);
    final exists = file != null && await file.exists();
    if (mounted) {
      setState(() {
        _cached = exists ? file : null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _loading
            ? Container(
                color: Colors.grey.withValues(alpha: 0.1),
                child: const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.grey,
                    ),
                  ),
                ),
              )
            : (_cached != null
                  ? (FileUtils.isSvg(widget.path)
                        ? SvgPicture.file(
                            _cached!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          )
                        : Image(
                            image: imageProviderForFile(
                              _cached!,
                              cacheWidth: 300,
                            ),
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (c, e, s) => Container(
                              color: Colors.grey.withValues(alpha: 0.1),
                              child: const Center(
                                child: Icon(
                                  Broken.image,
                                  size: 24,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ))
                  : Container(
                      color: Colors.grey.withValues(alpha: 0.1),
                      child: const Center(
                        child: Icon(Broken.image, size: 24, color: Colors.grey),
                      ),
                    )),
      ),
    );
  }
}

class _CachedImageTile extends StatefulWidget {
  final AssetEntity asset;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _CachedImageTile({
    required this.asset,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_CachedImageTile> createState() => _CachedImageTileState();
}

class _CachedImageTileState extends State<_CachedImageTile> {
  Uint8List? _thumbnail;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    if (ThumbnailCache.hasCached(widget.asset.id)) {
      if (mounted) {
        setState(() {
          _thumbnail = ThumbnailCache.getCached(widget.asset.id);
          _loaded = true;
        });
      }
      return;
    }
    final data = await ThumbnailCache.get(widget.asset);
    if (mounted) {
      setState(() {
        _thumbnail = data;
        _loaded = true;
      });
    }
  }

  @override
  void didUpdateWidget(covariant _CachedImageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id) {
      _loaded = false;
      _thumbnail = null;
      _loadThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.asset.title ?? '';
    final isSvg = FileUtils.isSvg(title);
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: isSvg
              ? FutureBuilder<File?>(
                  future: widget.asset.file,
                  builder: (context, snapshot) {
                    if (snapshot.hasData && snapshot.data != null) {
                      return SvgPicture.file(
                        snapshot.data!,
                        key: const ValueKey('svg'),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        placeholderBuilder: (context) =>
                            const _ThumbnailShimmerPlaceholder(
                              key: ValueKey('shimmer'),
                            ),
                      );
                    }
                    return const _ThumbnailShimmerPlaceholder(
                      key: ValueKey('shimmer'),
                    );
                  },
                )
              : _loaded && _thumbnail != null
              ? Image.memory(
                  _thumbnail!,
                  key: const ValueKey('img'),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  gaplessPlayback: true,
                  // 缩略图字节可能回退为原图（MediaThumbnailService 兜底），
                  // 限制解码尺寸避免全尺寸解码导致 Java Bitmap OOM（issue #54）
                  cacheWidth: 512,
                  cacheHeight: 512,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey.withValues(alpha: 0.1),
                    child: const Center(
                      child: Icon(Broken.image, size: 24, color: Colors.grey),
                    ),
                  ),
                )
              : const _ThumbnailShimmerPlaceholder(key: ValueKey('shimmer')),
        ),
      ),
    );
  }
}

/// 远程视频缩略图瓦片，通过 ThumbnailCache 加载远程视频缩略图。
class _RemoteVideoTileWidget extends StatefulWidget {
  final String remotePath;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _RemoteVideoTileWidget({
    required this.remotePath,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_RemoteVideoTileWidget> createState() => _RemoteVideoTileWidgetState();
}

class _RemoteVideoTileWidgetState extends State<_RemoteVideoTileWidget> {
  Uint8List? _thumbnail;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    final data = await ThumbnailCache.getForRemoteVideo(widget.remotePath);
    if (mounted) {
      setState(() {
        _thumbnail = data;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _loaded && _thumbnail != null
                  ? Image.memory(
                      _thumbnail!,
                      key: const ValueKey('remote_vid'),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                      cacheWidth: 512,
                      cacheHeight: 512,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.withValues(alpha: 0.1),
                        child: const Center(
                          child: Icon(
                            Broken.video,
                            size: 24,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    )
                  : const _ThumbnailShimmerPlaceholder(
                      key: ValueKey('shimmer'),
                    ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 视频列表视图缩略图组件（支持本地 asset 和远程视频）
/// 在列表模式下复用网格视图的缩略图加载逻辑，以小尺寸方形渲染
class _VideoListThumbnail extends StatefulWidget {
  final AssetEntity? asset;
  final String? remotePath;
  final String? filePath;
  /// 4:3 缩略图宽高（列表视图不再使用正方形 40×40）。
  final double width;
  final double height;

  const _VideoListThumbnail({
    this.asset,
    this.remotePath,
    this.filePath,
    this.width = kCategoryListThumbWidth,
    this.height = kCategoryListThumbHeight,
  });

  @override
  State<_VideoListThumbnail> createState() => _VideoListThumbnailState();
}

class _VideoListThumbnailState extends State<_VideoListThumbnail> {
  Uint8List? _thumbnail;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    try {
      if (widget.asset != null) {
        if (ThumbnailCache.hasCached(widget.asset!.id)) {
          if (mounted) {
            setState(() {
              _thumbnail = ThumbnailCache.getCached(widget.asset!.id);
              _loaded = true;
            });
          }
          return;
        }
        final data = await ThumbnailCache.get(widget.asset!);
        if (mounted) {
          setState(() {
            _thumbnail = data;
            _loaded = true;
          });
        }
      } else if (widget.remotePath != null) {
        final data = await ThumbnailCache.getForRemoteVideo(widget.remotePath!);
        if (mounted) {
          setState(() {
            _thumbnail = data;
            _loaded = true;
          });
        }
      } else if (widget.filePath != null && widget.filePath!.isNotEmpty) {
        // 本地视频文件：复用原生 MediaMetadataRetriever 生成首帧缩略图
        final data = await MediaThumbnailService.generateVideoThumbnail(
          widget.filePath!,
        );
        if (mounted) {
          setState(() {
            _thumbnail = data;
            _loaded = true;
          });
        }
      } else {
        if (mounted) setState(() => _loaded = true);
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  void didUpdateWidget(covariant _VideoListThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newAssetId = widget.asset?.id;
    final oldAssetId = oldWidget.asset?.id;
    final newRemote = widget.remotePath;
    final oldRemote = oldWidget.remotePath;
    final newFile = widget.filePath;
    final oldFile = oldWidget.filePath;
    if (newAssetId != oldAssetId ||
        newRemote != oldRemote ||
        newFile != oldFile) {
      _loaded = false;
      _thumbnail = null;
      _loadThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_thumbnail != null)
              Image.memory(
                _thumbnail!,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                gaplessPlayback: true,
                cacheWidth: 512,
                cacheHeight: 512,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.3,
                  ),
                  child: Center(
                    child: Icon(
                      Broken.video,
                      size: 20,
                      color: theme.colorScheme.onPrimaryContainer.withValues(
                        alpha: 0.6,
                      ),
                    ),
                  ),
                ),
              )
            else if (_loaded)
              Container(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.3,
                ),
                child: Center(
                  child: Icon(
                    Broken.video,
                    size: 20,
                    color: theme.colorScheme.onPrimaryContainer.withValues(
                      alpha: 0.6,
                    ),
                  ),
                ),
              )
            else
              Container(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.3,
                ),
                child: const Center(
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  ),
                ),
              ),
            // 播放图标遮罩
            Center(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 缩略图是否近似全黑（MediaStore 常返回视频开头黑帧）。
/// 缩到 32×32 后抽样亮度，超过 4% 像素明显亮于黑场就视为有效画面。
Future<bool> _isNearlyBlack(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 32,
      targetHeight: 32,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    frame.image.dispose();
    codec.dispose();
    if (data == null) return false;
    final rgba = data.buffer.asUint8List();
    var bright = 0;
    final total = rgba.length ~/ 4;
    for (var i = 0; i + 2 < rgba.length; i += 4) {
      final lum = (rgba[i] * 299 + rgba[i + 1] * 587 + rgba[i + 2] * 114) ~/ 1000;
      if (lum > 28) bright++;
    }
    if (total == 0) return false;
    return bright * 100 < total * 4;
  } catch (_) {
    return false;
  }
}

class _CachedVideoTile extends StatefulWidget {
  final AssetEntity asset;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _CachedVideoTile({
    required this.asset,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  State<_CachedVideoTile> createState() => _CachedVideoTileState();
}

class _CachedVideoTileState extends State<_CachedVideoTile> {
  Uint8List? _thumbnail;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    final cached = ThumbnailCache.hasCached(widget.asset.id)
        ? ThumbnailCache.getCached(widget.asset.id)
        : await ThumbnailCache.get(widget.asset);
    var result = cached;

    // MediaStore 视频缩略图常取开头黑帧：抽样检测为近黑时，改走原生通道
    // （内嵌封面优先 + 多时间点取帧，见 MainActivity.decodeVideoFrame）。
    if (cached != null && cached.isNotEmpty && await _isNearlyBlack(cached)) {
      try {
        final file = await widget.asset.file;
        if (file != null && file.path.isNotEmpty) {
          final native = await MediaThumbnailService.generateVideoThumbnail(
            file.path,
          );
          if (native != null &&
              native.isNotEmpty &&
              !await _isNearlyBlack(native)) {
            result = native;
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _thumbnail = result;
        _loaded = true;
      });
    }
  }

  String _formatDuration(int seconds) {
    final d = Duration(seconds: seconds);
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void didUpdateWidget(covariant _CachedVideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id != widget.asset.id) {
      _loaded = false;
      _thumbnail = null;
      _loadThumbnail();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _loaded && _thumbnail != null
                  ? Image.memory(
                      _thumbnail!,
                      key: const ValueKey('vid'),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                      cacheWidth: 512,
                      cacheHeight: 512,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.withValues(alpha: 0.1),
                        child: const Center(
                          child: Icon(
                            Broken.video,
                            size: 24,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    )
                  : const _ThumbnailShimmerPlaceholder(
                      key: ValueKey('shimmer'),
                    ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            Positioned(
              bottom: 4,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _formatDuration(widget.asset.duration),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 本地视频文件（FileSystemEntity）缩略图：通过原生 MediaMetadataRetriever 生成首帧，
/// 与 Web 共享 / 文件网格一致的视频缩略图方案。带内存缓存与占位回退。
class _LocalVideoTile extends StatefulWidget {
  final String filePath;
  final String title;
  final ThemeData theme;

  const _LocalVideoTile({
    required this.filePath,
    required this.title,
    required this.theme,
  });

  @override
  State<_LocalVideoTile> createState() => _LocalVideoTileState();
}

class _LocalVideoTileState extends State<_LocalVideoTile> {
  Uint8List? _thumb;

  // 内存缓存，避免滚动复用/重建时重复调用原生缩略图生成。
  //
  // 旧实现是只进不出的 `static Map<String, Uint8List>`：滑过的每个视频都把一份
  // 缩略图字节永久留在内存里，几千个视频就是几百 MB（issue #52/#53/#58 的
  // 1.2 GB 内存高压）。现改为有上限的 LRU，低内存时还会被整体清空。
  // （ThumbByteCache 见 services/thumb_byte_cache.dart）

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cached = ThumbByteCache.get(widget.filePath);
    if (cached != null) {
      if (mounted)
        setState(() {
          _thumb = cached;
        });
      return;
    }
    try {
      final bytes = await MediaThumbnailService.generateVideoThumbnail(
        widget.filePath,
      );
      if (bytes != null && bytes.isNotEmpty) {
        ThumbByteCache.put(widget.filePath, bytes);
        if (mounted)
          setState(() {
            _thumb = bytes;
          });
        return;
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_thumb != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _thumb!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            cacheWidth: 512,
            cacheHeight: 512,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Colors.grey.withValues(alpha: 0.1),
              child: const Center(
                child: Icon(Broken.video, size: 24, color: Colors.grey),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.5),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black.withValues(alpha: 0.55),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      );
    }

    // 回退：未生成到缩略图时显示占位图标 + 文件名（与旧版一致）。
    return Container(
      color: widget.theme.colorScheme.surfaceVariant,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FileTypeIcon(
            icon: Broken.video,
            label: _videoImageLabel(widget.title, video: true),
            color: widget.theme.colorScheme.primary,
            iconScale: 1.0,
          ),
          const SizedBox(height: 6),
          Text(
            widget.title,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
            maxLines: categoryNameLines(context, fallback: 2),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// 选中项高亮：主色边框 + 浅色底色，应用于各分类网格/列表 tile，使选中状态更醒目。
class _SelectedFrame extends StatelessWidget {
  final bool selected;
  final bool isList;
  final ThemeData theme;
  final Widget child;

  const _SelectedFrame({
    required this.selected,
    required this.isList,
    required this.theme,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!selected) return child;
    final primary = theme.colorScheme.primary;
    if (isList) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: 0.14),
          border: Border.all(color: primary, width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: child,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: primary, width: 3),
                borderRadius: BorderRadius.circular(10),
                color: primary.withValues(alpha: 0.16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FolderGridItem extends StatefulWidget {
  final AssetPathEntity album;
  final VoidCallback onTap;

  const FolderGridItem({super.key, required this.album, required this.onTap});

  @override
  State<FolderGridItem> createState() => _FolderGridItemState();
}

class _FolderGridItemState extends State<FolderGridItem> {
  AssetEntity? _firstAsset;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final count = await widget.album.assetCountAsync;
      if (count > 0) {
        final assets = await widget.album.getAssetListPaged(page: 0, size: 1);
        if (assets.isNotEmpty && mounted) {
          setState(() {
            _firstAsset = assets.first;
            _count = count;
          });
          return;
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.3,
            ),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_firstAsset != null)
                _CachedImageTile(
                  asset: _firstAsset!,
                  onTap: widget.onTap,
                  onLongPress: () {},
                )
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.surfaceContainerHighest,
                        theme.colorScheme.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    Broken.folder_2,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                    size: 40,
                  ),
                ),
              // Gradient Overlay
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
              ),
              // Content
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.album.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: categoryNameLines(context),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_count ${L10n.of(context).items}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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

/// 分类页「文件夹」视图的文件夹封面缩略图（按媒体类型渲染）。
class _MediaFolderCover extends StatelessWidget {
  final MediaType mediaType;
  final String samplePath;

  const _MediaFolderCover({required this.mediaType, required this.samplePath});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (mediaType == MediaType.audios) {
      // 音频无封面，显示音乐图标
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.surfaceContainerHighest,
              theme.colorScheme.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Icon(
            Broken.music,
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
            size: 40,
          ),
        ),
      );
    }
    if (mediaType == MediaType.videos) {
      return FutureBuilder<Uint8List?>(
        future: MediaThumbnailService.generateVideoThumbnail(samplePath),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.data != null) {
            return Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              cacheWidth: 512,
              cacheHeight: 512,
            );
          }
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.surfaceContainerHighest,
                  theme.colorScheme.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Icon(
                Broken.video,
                color: theme.colorScheme.primary.withValues(alpha: 0.5),
                size: 40,
              ),
            ),
          );
        },
      );
    }
    // 图片：直接读取本地文件
    if (FileUtils.isSvg(samplePath)) {
      return SvgPicture.file(
        File(samplePath),
        fit: BoxFit.cover,
        placeholderBuilder: (context) =>
            Container(color: Colors.grey.withValues(alpha: 0.1)),
      );
    }
    return Image(
      image: imageProviderForFile(File(samplePath), cacheWidth: 200),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: Colors.grey.withValues(alpha: 0.1),
        child: Center(
          child: Icon(
            Broken.image,
            color: theme.colorScheme.primary.withValues(alpha: 0.5),
            size: 40,
          ),
        ),
      ),
    );
  }
}

/// 分类页「文件夹」视图的文件夹卡片：封面 + 文件夹名 + 数量。
class _MediaFolderTile extends StatelessWidget {
  final String folderPath;
  final int count;
  final MediaType mediaType;
  final String? samplePath;
  final VoidCallback onTap;

  const _MediaFolderTile({
    required this.folderPath,
    required this.count,
    required this.mediaType,
    this.samplePath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = _MediaCategoryScreenState._folderDisplayName(folderPath);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.3,
            ),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (samplePath != null)
                _MediaFolderCover(mediaType: mediaType, samplePath: samplePath!)
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.surfaceContainerHighest,
                        theme.colorScheme.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(
                    Broken.folder_2,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                    size: 40,
                  ),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.4, 1.0],
                    ),
                  ),
                ),
              ),
              if (folderPath.startsWith('remote://') ||
                  CategorySyncService.hasSyncedFileUnder(folderPath))
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Broken.cloud,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: categoryNameLines(context),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count ${L10n.of(context).items}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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

class _ApkThumbnail extends StatefulWidget {
  final String path;
  final Color iconColor;

  const _ApkThumbnail({required this.path, required this.iconColor});

  @override
  State<_ApkThumbnail> createState() => _ApkThumbnailState();
}

class _ApkThumbnailState extends State<_ApkThumbnail> {
  static final Map<String, Uint8List?> _apkIconCache = {};
  Uint8List? _apkIcon;

  @override
  void initState() {
    super.initState();
    _loadApkIcon();
  }

  Future<void> _loadApkIcon() async {
    final path = widget.path;
    if (_apkIconCache.containsKey(path)) {
      final cachedIcon = _apkIconCache[path];
      if (mounted && cachedIcon != null) {
        setState(() {
          _apkIcon = cachedIcon;
        });
      }
      return;
    }
    try {
      final iconBytes = await AppManagerService.getApkIcon(path);
      _apkIconCache[path] = iconBytes;
      if (mounted && iconBytes != null) {
        setState(() {
          _apkIcon = iconBytes;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_apkIcon != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          _apkIcon!,
          fit: BoxFit.cover,
          width: 44,
          height: 44,
          cacheWidth: 132,
          cacheHeight: 132,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Icons.android_rounded,
            label: FileUtils.getInstallPackageTypeLabel(widget.path),
            color: widget.iconColor,
            iconScale: 22 / 28,
          ),
        ),
      );
    }
    return FileTypeIcon(
      icon: Icons.android_rounded,
      label: FileUtils.getInstallPackageTypeLabel(widget.path),
      color: widget.iconColor,
      iconScale: 22 / 28,
    );
  }
}

/// 从文件名/标题推导图片或视频的格式标签（无扩展名时回退为 IMG/VID）。
String _videoImageLabel(String src, {required bool video}) {
  // effectiveExtension：忽略 IM 追加的序号后缀，`clip.mp4.1` → `mp4`（标签才不会被推成 1/VID）。
  final ext = FileUtils.effectiveExtension(src);
  if (ext.isEmpty) return video ? 'VID' : 'IMG';
  return video
      ? FileUtils.getVideoTypeLabel('x.$ext')
      : FileUtils.getImageTypeLabel('x.$ext');
}


/// 音频分类列表的封面瓦片。
///
/// 与播放页 / 后台通知共用 [AudioArtworkCache]：先走 MediaStore id，
/// 拿不到（空数组 / null）再按真实文件路径读内嵌封面。
/// 此前直接用 QueryArtworkWidget 只认 id：Android 17 上 queryArtwork 返回
/// 空数组、且媒体库未收录的文件根本没有可用 id ⇒ 列表封面全部丢失，
/// 而后台因有 path 兜底仍正常（issue #110 追复）。
class _AudioListArtwork extends StatefulWidget {
  final int audioId;
  final String audioPath;
  final Widget placeholder;
  // true=网格视图铺满卡片；false=列表视图 48×36 缩略图。
  final bool fill;

  const _AudioListArtwork({
    required this.audioId,
    required this.audioPath,
    required this.placeholder,
    required this.fill,
  });

  @override
  State<_AudioListArtwork> createState() => _AudioListArtworkState();
}

class _AudioListArtworkState extends State<_AudioListArtwork> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _AudioListArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioId != widget.audioId ||
        oldWidget.audioPath != widget.audioPath) {
      _bytes = null;
      _load();
    }
  }

  Future<void> _load() async {
    Uint8List? data = await AudioArtworkCache.getArtwork(widget.audioId);
    if ((data == null || data.isEmpty) && widget.audioPath.isNotEmpty) {
      data = await AudioArtworkCache.getArtworkByPath(widget.audioPath);
    }
    if (!mounted || (data == null || data.isEmpty)) return;
    setState(() => _bytes = data);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null || bytes.isEmpty) return widget.placeholder;
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      width: widget.fill ? null : kCategoryListThumbWidth,
      height: widget.fill ? null : kCategoryListThumbHeight,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => widget.placeholder,
    );
  }
}
