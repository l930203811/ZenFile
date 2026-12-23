import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/utils.dart';
import '../../core/file_name_validation.dart';
import '../../models/file_item_model.dart';
import 'package:provider/provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../providers/media_provider.dart';
import '../../services/root_shizuku_service.dart';
import '../widgets/file_action_dialogs.dart';
import '../widgets/file_item.dart';
import '../widgets/folder_item.dart';
import '../widgets/file_grid_item.dart';
import 'global_search_screen.dart';
import '../widgets/folder_grid_item.dart';
import '../widgets/path_breadcrumb_bar.dart';
import '../widgets/liquid_bottom_bar.dart'
    show kLiquidBarHeight, kLiquidNavBottomGap, kLiquidNavTopGap;
import 'package:zenfile/l10n/generated/app_localizations.dart';

class InternalFilePickerScreen extends StatefulWidget {
  final String rootPath;
  final bool pickDirectory;
  final String? initialPath;

  const InternalFilePickerScreen({super.key, required this.rootPath, this.pickDirectory = false, this.initialPath});

  static Future<List<String>?> show(BuildContext context, {required String rootPath, bool pickDirectory = false, String? initialPath}) {
    return Navigator.push<List<String>>(
      context,
      MaterialPageRoute(builder: (_) => InternalFilePickerScreen(rootPath: rootPath, pickDirectory: pickDirectory, initialPath: initialPath)),
    );
  }

  @override
  State<InternalFilePickerScreen> createState() => _InternalFilePickerScreenState();
}

class _InternalFilePickerScreenState extends State<InternalFilePickerScreen> {
  /// 兜底起始目录：Android 内部存储。
  ///
  /// 被第三方 App 调起时不会走首页那条初始化链路（`DirectoryScreen.initState` 里才会
  /// 调 `provider.init()`），此时 `provider.rootPath` 仍是空串 ⇒ 直接拿它当起始目录会
  /// 打开一个「文件夹为空」的页面，用户必须自己点右上角驱动选择器切到内部存储才能用。
  /// 所以这里统一兜底：起始目录不可用时一律落到内部存储。
  static const String _internalStoragePath = '/storage/emulated/0';

  late String _activeRootPath;
  late String _currentPath;
  bool _isLoading = true;
  List<FileItemModel> _items = [];
  final Set<String> _selectedPaths = {};
  final Map<String, double> _scrollOffsets = {};
  final ScrollController _scrollController = ScrollController();
  final ScrollController _breadcrumbController = ScrollController();

  /// 选择器自己的排序方式：与浏览页共用 FileSortType，但**只作用于本地 _items**，
  /// 不写入 provider（避免污染浏览页/其它 tab 的排序设置）。
  FileSortType _sortType = FileSortType.nameAsc;

  /// 分类筛选：空集合=全部。用稳定 key（不随语言切换变化）。
  static const String _fAll = 'all';
  static const String _fFolders = 'folders';
  static const String _fImages = 'images';
  static const String _fVideos = 'videos';
  static const String _fAudio = 'audio';
  static const String _fDocuments = 'documents';
  final Set<String> _activeFilters = {};

  /// (稳定 key, l10n 标签) 对，chip 渲染用。
  List<({String key, String label})> get _filterOptions {
    final l = L10n.of(context);
    return [
      (key: _fAll, label: l.ui_all),
      (key: _fFolders, label: l.ui_folders),
      (key: _fImages, label: l.ui_images),
      (key: _fVideos, label: l.ui_videos),
      (key: _fAudio, label: l.ui_audio),
      (key: _fDocuments, label: l.ui_documents),
    ];
  }

  static bool _isUsableDir(String? path) =>
      path != null && path.isNotEmpty && Directory(path).existsSync();

  /// 选择器的起始目录：`initialPath` → `rootPath` → 内部存储卷 → 内部存储常量。
  /// 任一为空串或目录已不存在就往下退，绝不让用户停在「文件夹为空」。
  String _resolveStartPath(FileManagerProvider provider) {
    if (_isUsableDir(widget.initialPath)) return widget.initialPath!;
    if (_isUsableDir(widget.rootPath)) return widget.rootPath;
    for (final vol in provider.storageVolumes) {
      if (vol.isInternal && _isUsableDir(vol.path)) return vol.path;
    }
    if (_isUsableDir(_internalStoragePath)) return _internalStoragePath;
    // 极端情况（卷也没枚举出来）：保留原值，由 _loadDirectory 呈现空态。
    return widget.initialPath ?? widget.rootPath;
  }

  @override
  void initState() {
    super.initState();
    final start = _resolveStartPath(context.read<FileManagerProvider>());
    _activeRootPath = start;
    _currentPath = start;
    _scrollController.addListener(() {
      _scrollOffsets[_currentPath] = _scrollController.offset;
    });
    _loadDirectory(_currentPath);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _breadcrumbController.dispose();
    super.dispose();
  }

  Future<void> _loadDirectory(String path) async {
    setState(() => _isLoading = true);

    try {
      final provider = context.read<FileManagerProvider>();
      final isRestricted = provider.isRestrictedPath(path);

      if (isRestricted) {
        final items = await RootShizukuService.listFiles(
          path,
          useRoot: provider.useRootMode,
          showHiddenFiles: provider.showHiddenFiles,
        );

        final folders = <FileItemModel>[];
        final files = <FileItemModel>[];

        for (var item in items) {
          if (item.isDirectory) {
            folders.add(item);
          } else if (!widget.pickDirectory) {
            files.add(item);
          }
        }

        folders.sort((a, b) => FileUtils.compareNatural(a.name, b.name));
        files.sort((a, b) => FileUtils.compareNatural(a.name, b.name));

        if (mounted) {
          setState(() {
            _currentPath = path;
            _items = [...folders, ...files];
            _isLoading = false;
          });

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              final offset = _scrollOffsets[_currentPath] ?? 0.0;
              _scrollController.jumpTo(offset);
            }
          });
        }
        return;
      }

      final dir = Directory(path);
      if (await dir.exists()) {
        _currentPath = path;
        final entities = await dir.list().toList();

        final folders = <FileItemModel>[];
        final files = <FileItemModel>[];

        // 分批 stat（每批 200，批间让出事件循环），避免大目录一次性并发
        // stat 的 IO 回调淹没事件循环导致 UI 卡顿。
        final items = <FileItemModel>[];
        const batch = 200;
        for (var i = 0; i < entities.length; i += batch) {
          final chunk = entities.skip(i).take(batch);
          items.addAll(await Future.wait(
              chunk.map((e) => FileItemModel.fromEntityAsync(e))));
          if (i + batch < entities.length) {
            await Future<void>.delayed(Duration.zero);
          }
        }

        for (var item in items) {
          try {
            if (item.isDirectory) {
              folders.add(item);
            } else if (!widget.pickDirectory) {
              files.add(item);
            }
          } catch (_) {}
        }

        folders.sort((a, b) => FileUtils.compareNatural(a.name, b.name));
        files.sort((a, b) => FileUtils.compareNatural(a.name, b.name));

        if (mounted) {
          setState(() {
            _items = [...folders, ...files];
            _isLoading = false;
          });

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              final offset = _scrollOffsets[_currentPath] ?? 0.0;
              _scrollController.jumpTo(offset);
            }
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Error loading directory: $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _goBack() async {
    if (_currentPath == _activeRootPath || _currentPath == '/' || p.dirname(_currentPath) == _currentPath) {
      return false;
    }
    final parent = p.dirname(_currentPath);
    await _loadDirectory(parent);
    return true;
  }

  Future<void> _createFolder() async {
    final newFolderName = await FileActionDialogs.showTextInputDialog(
      context,
      title: L10n.of(context).msgf3a485df,
      hint: L10n.of(context).msgfba1f416,
      actionText: L10n.of(context).ui_create,
    );
    if (newFolderName != null && newFolderName.isNotEmpty) {
      // 名称合法性：含 '/' 等分隔符时 p.join 会拼出嵌套路径，
      // Directory.create() 会把中间目录一并建出。
      final problem = validateFileName(newFolderName);
      if (problem != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(fileNameProblemText(L10n.of(context), problem)),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      setState(() => _isLoading = true);
      try {
        final provider = context.read<FileManagerProvider>();
        final isRestricted = provider.isRestrictedPath(_currentPath);
        final targetPath = p.join(_currentPath, newFolderName);

        if (isRestricted) {
          await RootShizukuService.createFolder(
            _currentPath,
            newFolderName,
            useRoot: provider.useRootMode
          );
        } else {
          await Directory(targetPath).create();
        }

        await _loadDirectory(_currentPath);
      } catch (e) {
        debugPrint('Error creating folder in picker: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(L10n.of(context).e3(e))),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _toggleSelect(String path) {
    setState(() {
      if (_selectedPaths.contains(path)) {
        _selectedPaths.remove(path);
      } else {
        _selectedPaths.add(path);
      }
    });
  }

  // --- 排序 / 分类筛选（本地，互不写回 provider）---

  /// 按 [FileSortType] 对「文件夹组 / 文件组」分别排序，再拼接。
  /// 与浏览页 provider._sortList 同语义（文件夹恒在前），但只依赖已加载的
  /// FileItemModel 字段，不触碰 provider 的文件夹大小缓存。
  List<FileItemModel> _applySorting(List<FileItemModel> items) {
    final folders = items.where((e) => e.isDirectory).toList();
    final files = items.where((e) => !e.isDirectory).toList();
    switch (_sortType) {
      case FileSortType.nameAsc:
        folders.sort((a, b) => FileUtils.compareNatural(a.name, b.name));
        files.sort((a, b) => FileUtils.compareNatural(a.name, b.name));
        break;
      case FileSortType.nameDesc:
        folders.sort((a, b) => FileUtils.compareNatural(b.name, a.name));
        files.sort((a, b) => FileUtils.compareNatural(b.name, a.name));
        break;
      case FileSortType.dateNewest:
        folders.sort((a, b) => b.modified.compareTo(a.modified));
        files.sort((a, b) => b.modified.compareTo(a.modified));
        break;
      case FileSortType.dateOldest:
        folders.sort((a, b) => a.modified.compareTo(b.modified));
        files.sort((a, b) => a.modified.compareTo(b.modified));
        break;
      case FileSortType.sizeLargest:
        folders.sort((a, b) => b.size.compareTo(a.size));
        files.sort((a, b) => b.size.compareTo(a.size));
        break;
      case FileSortType.sizeSmallest:
        folders.sort((a, b) => a.size.compareTo(b.size));
        files.sort((a, b) => a.size.compareTo(b.size));
        break;
      case FileSortType.type:
        folders.sort((a, b) {
          final ea = p.extension(a.name).toLowerCase();
          final eb = p.extension(b.name).toLowerCase();
          final c = ea.compareTo(eb);
          return c != 0 ? c : FileUtils.compareNatural(a.name, b.name);
        });
        files.sort((a, b) {
          final ea = p.extension(a.name).toLowerCase();
          final eb = p.extension(b.name).toLowerCase();
          final c = ea.compareTo(eb);
          return c != 0 ? c : FileUtils.compareNatural(a.name, b.name);
        });
        break;
    }
    return [...folders, ...files];
  }

  /// 扩展名判定，忽略 IM 追加序号后缀（a.jpg.1 -> .jpg），与全局搜索页一致。
  /// 多个类型筛选同时选中时按「或」匹配（与浏览页分类过滤一致）。
  bool _matchesFilter(FileItemModel item) {
    if (_activeFilters.isEmpty) return true;
    final isFolderFilter = _activeFilters.contains(_fFolders);
    if (item.isDirectory) return isFolderFilter;
    if (isFolderFilter) return false;

    final ext = FileUtils.effectiveExtensionWithDot(item.name);
    var hit = false;
    if (_activeFilters.contains(_fImages)) {
      hit |= ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.heic', '.avif', '.jxl'].contains(ext);
    }
    if (_activeFilters.contains(_fVideos)) {
      hit |= ['.mp4', '.mkv', '.avi', '.mov', '.wmv', '.flv', '.webm', '.ts'].contains(ext);
    }
    if (_activeFilters.contains(_fAudio)) {
      hit |= ['.mp3', '.m4a', '.wav', '.flac', '.aac', '.ogg', '.opus', '.amr'].contains(ext);
    }
    if (_activeFilters.contains(_fDocuments)) {
      hit |= ['.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', '.csv'].contains(ext);
    }
    return hit;
  }

  /// 聚合视图缓存：仅在选中媒体分类时，从 MediaProvider 全量数据跨目录聚合，
  /// 行为与「分类页」一致。key 为已选分类的稳定签名，避免每帧重建（音频可达数千条）。
  String? _aggregateKey;
  List<FileItemModel> _aggregateCache = const [];

  /// 是否为「跨目录聚合」模式：选中了图片/视频/音频/文档中任一（不含「全部」「文件夹」）。
  /// 「文件夹」「全部」仍按当前目录浏览；媒体分类则像分类页那样列出全盘该类别文件。
  bool get _isAggregateMode => _activeFilters.any(
        (k) => k == _fImages || k == _fVideos || k == _fAudio || k == _fDocuments,
      );

  /// 从 FileSystemEntity / SongModel 转 FileItemModel（聚合视图用）。
  /// size/modified 尽力取，取不到给占位值——选择器只关心路径与名称。
  FileItemModel _entityToItem(Object e) {
    if (e is FileItemModel) return e;
    if (e is SongModel) {
      return FileItemModel.fromEntity(File(e.data));
    }
    if (e is FileSystemEntity) {
      return FileItemModel.fromEntity(e);
    }
    // 极端兜底：路径字符串
    return FileItemModel.fromEntity(File(e.toString()));
  }

  /// 按选中的媒体分类从 provider 聚合全盘文件（跨目录），与分类页同源。
  List<FileItemModel> _buildAggregateItems() {
    final key = _activeFilters.toList()..sort();
    final signature = key.join(',');
    if (signature == _aggregateKey) return _aggregateCache;

    final provider = context.read<MediaProvider>();
    final result = <FileItemModel>[];
    final seen = <String>{};
    void addAll(Iterable<Object> src) {
      for (final e in src) {
        final item = _entityToItem(e);
        if (item.isDirectory || item.path.isEmpty) continue;
        if (!seen.add(item.path)) continue; // 去重：自定义路径可能与扫描结果重叠
        result.add(item);
      }
    }

    if (_activeFilters.contains(_fImages)) {
      addAll(provider.images.whereType<Object>());
      addAll(provider.screenshots.whereType<Object>());
    }
    if (_activeFilters.contains(_fVideos)) {
      addAll(provider.videos.whereType<Object>());
    }
    if (_activeFilters.contains(_fAudio)) {
      addAll(provider.audios.whereType<Object>());
    }
    if (_activeFilters.contains(_fDocuments)) {
      addAll(provider.documents.whereType<Object>());
    }

    _aggregateKey = signature;
    _aggregateCache = result;
    return result;
  }

  List<FileItemModel> get _visibleItems {
    if (_isAggregateMode) {
      return _applySorting(_buildAggregateItems());
    }
    return _applySorting(_items.where(_matchesFilter).toList());
  }

  void _toggleFilter(String key) {
    setState(() {
      if (key == _fAll) {
        _activeFilters.clear();
        return;
      }
      if (_activeFilters.contains(key)) {
        _activeFilters.remove(key);
      } else {
        _activeFilters.add(key);
      }
    });
  }

  /// 打开可勾选的搜索页（复用全局搜索），把勾选路径并入选择器已选集合。
  Future<void> _openPickSearch() async {
    final picked = await GlobalSearchScreen.showForPick(
      context,
      searchFolderPath: _currentPath,
      pickDirectory: widget.pickDirectory,
      initialSelectedPaths: _selectedPaths,
    );
    if (picked != null && picked.isNotEmpty && mounted) {
      setState(() => _selectedPaths.addAll(picked));
    }
  }

  /// 排序菜单条目（复用浏览页的 FileSortType 与文案）。
  List<PopupMenuEntry<FileSortType>> _sortMenuItems(BuildContext context) {
    final l = L10n.of(context);
    return [
      PopupMenuItem(value: FileSortType.nameAsc, child: Text(l.ui_name_asc)),
      PopupMenuItem(value: FileSortType.nameDesc, child: Text(l.za)),
      PopupMenuItem(value: FileSortType.dateNewest, child: Text(l.ui_newest)),
      PopupMenuItem(value: FileSortType.dateOldest, child: Text(l.ui_oldest)),
      PopupMenuItem(value: FileSortType.sizeLargest, child: Text(l.msg2e2a26bb)),
      PopupMenuItem(value: FileSortType.sizeSmallest, child: Text(l.ui_size_small)),
      PopupMenuItem(value: FileSortType.type, child: Text(l.ui_type)),
    ];
  }

  void _showStorageVolumeModal(BuildContext context) {
    try {
      HapticFeedback.mediumImpact();
    } catch (_) {}

    final theme = Theme.of(context);
    final provider = context.read<FileManagerProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(top: 4, bottom: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
                      child: Text(
                        L10n.of(context).selectStorageDrive,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...provider.storageVolumes.map((vol) {
                      final isSelected = _activeRootPath == vol.path;
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        color: isSelected ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4) : theme.colorScheme.surfaceVariant.withValues(alpha: 0.3),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              vol.isInternal ? Broken.folder_open : Icons.sd_storage_rounded,
                              color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            vol.isInternal ? L10n.of(context).msg21cefa9b : vol.name,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            vol.path,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: isSelected
                              ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 24)
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _activeRootPath = vol.path;
                              _selectedPaths.clear();
                            });
                            _loadDirectory(vol.path);
                          },
                        ),
                      );
                    }),
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      color: _activeRootPath == '/' ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4) : theme.colorScheme.surfaceVariant.withValues(alpha: 0.3),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: _activeRootPath == '/' ? theme.colorScheme.primary : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _activeRootPath == '/' ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Broken.cpu,
                            color: _activeRootPath == '/' ? theme.colorScheme.onPrimary : theme.colorScheme.primary,
                            size: 24,
                          ),
                        ),
                        title: Text(
                          L10n.of(context).msgd730e478,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        subtitle: Text(
                          '/',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                        trailing: _activeRootPath == '/'
                            ? Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 24)
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _activeRootPath = '/';
                            _selectedPaths.clear();
                          });
                          _loadDirectory('/');
                        },
                      ),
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

  /// 单个条目（列表态）。直接复用「文件浏览器」的 FolderItem / FileItem，
  /// 这样选择器与浏览器外观完全一致（同一套卡片、图标、缩略图、选中样式）。
  /// showActionMenu: false —— 选择器不需要重命名/删除/设为首页等操作。
  Widget _buildListItem(FileItemModel item, {required double iconScale, required double paddingMultiplier}) {
    final isSelected = _selectedPaths.contains(item.path);
    if (item.isDirectory) {
      return FolderItem(
        folder: item,
        isSelected: isSelected,
        iconScale: iconScale,
        itemPaddingMultiplier: paddingMultiplier,
        showActionMenu: false,
        onTap: () => _loadDirectory(item.path),
        onLongPress: () => _toggleSelect(item.path),
        onIconTap: () => _loadDirectory(item.path),
        onAction: (_) {},
      );
    }
    return FileItem(
      file: item,
      isSelected: isSelected,
      iconScale: iconScale,
      itemPaddingMultiplier: paddingMultiplier,
      showActionMenu: false,
      onTap: () => _toggleSelect(item.path),
      onLongPress: () => _toggleSelect(item.path),
      onIconTap: () => _toggleSelect(item.path),
      onAction: (_) {},
    );
  }

  /// 单个条目（网格态），同样复用浏览器的 FolderGridItem / FileGridItem。
  Widget _buildGridItem(FileItemModel item, {required double iconScale, required double paddingMultiplier}) {
    final isSelected = _selectedPaths.contains(item.path);
    if (item.isDirectory) {
      return FolderGridItem(
        folder: item,
        isSelected: isSelected,
        iconScale: iconScale,
        itemPaddingMultiplier: paddingMultiplier,
        showActionMenu: false,
        onTap: () => _loadDirectory(item.path),
        onLongPress: () => _toggleSelect(item.path),
        onIconTap: () => _loadDirectory(item.path),
        onAction: (_) {},
      );
    }
    return FileGridItem(
      file: item,
      isSelected: isSelected,
      iconScale: iconScale,
      itemPaddingMultiplier: paddingMultiplier,
      showActionMenu: false,
      onTap: () => _toggleSelect(item.path),
      onLongPress: () => _toggleSelect(item.path),
      onIconTap: () => _toggleSelect(item.path),
      onAction: (_) {},
    );
  }

  /// 当前路径的面包屑（与浏览页完全同源的分段算法）。
  ({List<String> labels, List<String> targets}) _breadcrumbPaths() {
    return FileManagerProvider.breadcrumbPaths(
      currentPath: _currentPath,
      isRemoteTab: false,
      remoteRoot: '/',
      rootLabel: L10n.of(context).msgc2b9f4b9,
    );
  }

  /// 「导航栏常驻其他页面」开启时底层 4-tab 的总高；关闭时返回 0。
  /// 与 ZenFileBottomNavBar 的 SafeArea + Padding + LiquidBottomBar 高度一致。
  double _persistentNavHeight(BuildContext context) {
    final persistent = context.select<FileManagerProvider, bool>(
      (p) => p.persistentTabBar && p.bottomNavBarEnabled,
    );
    if (!persistent) return 0;
    return MediaQuery.viewPaddingOf(context).bottom +
        kLiquidNavTopGap +
        kLiquidBarHeight +
        kLiquidNavBottomGap;
  }

  /// 顶部第二行：独立的路径面包屑栏（不与顶部栏标题挤在同一行）。
  /// 左侧下拉按钮可切换存储卷，右侧为可横向滚动、点击可跳转的面包屑。
  Widget _buildBreadcrumbRow(BuildContext context) {
    final theme = Theme.of(context);
    final bc = _breadcrumbPaths();
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, top: 6, bottom: 2),
      child: SizedBox(
        height: 22,
        child: Row(
          children: [
            GestureDetector(
              onTap: () => _showStorageVolumeModal(context),
              child: Container(
                height: 22,
                width: 22,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Broken.arrow_down_2,
                  size: 14,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PathBreadcrumbBar(
                labels: bc.labels,
                targets: bc.targets,
                currentPath: _currentPath,
                scrollController: _breadcrumbController,
                onTap: (path) => _loadDirectory(path),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {
    required bool isGrid,
    required double iconScale,
    required double paddingMultiplier,
    required List<FileItemModel> visibleItems,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final filterOptions = _filterOptions;
    // FAB 悬浮在 body 之上，会给列表末尾的条目留出可点区域，
    // 否则最底部的文件/文件夹会被「添加所选」按钮遮挡，无法选中。
    final hasFab = widget.pickDirectory || _selectedPaths.isNotEmpty;
    // 「导航栏常驻其他页面」开启时，底层常驻 4-tab 仍会覆盖在选择器底部：
    // 列表末尾与 FAB 都要额外让出这条底栏的高度，避免被遮挡。
    final navReserve = _persistentNavHeight(context);
    final bottomPadding = hasFab
        ? mediaQuery.padding.bottom + navReserve + 88 // FAB 高 56 + 边距 16 + 缓冲
        : mediaQuery.padding.bottom + navReserve + 8;

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        // 分类筛选条（与全局搜索页同款 chip），空选=全部。
        SliverToBoxAdapter(
          child: SizedBox(
            height: 52,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: filterOptions.length,
              itemBuilder: (ctx, idx) {
                final option = filterOptions[idx];
                final selected = _activeFilters.contains(option.key) ||
                    (option.key == _fAll && _activeFilters.isEmpty);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => _toggleFilter(option.key),
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                            : Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).dividerColor.withValues(alpha: 0.2),
                          width: 1.3,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (selected) ...[
                            Icon(Broken.tick_circle, size: 15, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            option.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            top: 8,
            bottom: bottomPadding,
            left: isGrid ? 16 : 0,
            right: isGrid ? 16 : 0,
          ),
          sliver: isGrid
              ? SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: (mediaQuery.size.width / (110 * iconScale)).floor().clamp(2, 10),
                    mainAxisSpacing: (12 * paddingMultiplier).clamp(4.0, 24.0),
                    crossAxisSpacing: (12 * paddingMultiplier).clamp(4.0, 24.0),
                    childAspectRatio: 0.75,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildGridItem(
                      visibleItems[index],
                      iconScale: iconScale,
                      paddingMultiplier: paddingMultiplier,
                    ),
                    childCount: visibleItems.length,
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildListItem(
                      visibleItems[index],
                      iconScale: iconScale,
                      paddingMultiplier: paddingMultiplier,
                    ),
                    childCount: visibleItems.length,
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // 视图状态与「文件浏览器」共用（网格/列表、图标缩放、条目间距），
    // 选择器因此和浏览器长得一模一样；用户在这里切换视图，浏览器也会跟着切。
    final isGrid = context.select<FileManagerProvider, bool>((p) => p.isGridView);
    final iconScale = context.select<FileManagerProvider, double>((p) => p.iconScale);
    final paddingMultiplier = context.select<FileManagerProvider, double>((p) => p.itemPaddingMultiplier);
    // 「导航栏常驻其他页面」开启时，底层常驻 4-tab 仍覆盖在选择器底部：
    // 不重复渲染底栏，仅把悬浮按钮抬到它上方。
    final navHeight = _persistentNavHeight(context);

    // 每帧只算一次「排序 + 分类过滤」后的列表，空态与 _buildBody 共用。
    final visibleItems = _visibleItems;

    return PopScope(
      canPop: _currentPath == _activeRootPath || _currentPath == '/',
      onPopInvoked: (didPop) async {
        if (didPop) return;
        await _goBack();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Broken.arrow_left_2),
            onPressed: () async {
              if (!await _goBack()) {
                if (context.mounted) Navigator.pop(context, null);
              }
            },
          ),
          // 路径改由顶部第二行独立面包屑栏显示，避免与标题挤在一行被截断。
          title: Text(
            widget.pickDirectory
                ? L10n.of(context).msg33b0b21c
                : L10n.of(context).ui_pick_files_folders,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: L10n.of(context).ui_global_search,
              onPressed: _openPickSearch,
            ),
            PopupMenuButton<FileSortType>(
              icon: const Icon(Icons.sort),
              tooltip: L10n.of(context).msga2946a1a,
              onSelected: (type) {
                if (type != _sortType && mounted) {
                  setState(() => _sortType = type);
                }
              },
              itemBuilder: _sortMenuItems,
            ),
            IconButton(
              icon: Icon(isGrid ? Broken.row_vertical : Broken.element_3),
              tooltip: L10n.of(context).ui_layout_mode,
              onPressed: () {
                HapticFeedback.selectionClick();
                context.read<FileManagerProvider>().setGridView(!isGrid);
              },
            ),
            IconButton(
              icon: const Icon(Broken.folder_add),
              tooltip: L10n.of(context).msgf3a485df,
              onPressed: _createFolder,
            ),
            if (_selectedPaths.isNotEmpty)
              IconButton(
                icon: const Icon(Broken.close_square),
                tooltip: L10n.of(context).msgff3200cc,
                onPressed: () => setState(() => _selectedPaths.clear()),
              ),
          ],
        ),
        body: Column(
          children: [
            _buildBreadcrumbRow(context),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : visibleItems.isEmpty
                      ? Center(child: Text(L10n.of(context).msg4614630a))
                      : _buildBody(
                          context,
                          isGrid: isGrid,
                          iconScale: iconScale,
                          paddingMultiplier: paddingMultiplier,
                          visibleItems: visibleItems,
                        ),
            ),
          ],
        ),
        floatingActionButtonLocation: navHeight > 0
            ? _AbovePersistentNavFabLocation(navHeight)
            : null,
        floatingActionButton: widget.pickDirectory
            ? _selectedPaths.isNotEmpty
                ? FloatingActionButton.extended(
                    onPressed: () => Navigator.pop(context, _selectedPaths.toList()),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    icon: const Icon(Broken.folder_add),
                    label: Text(L10n.of(context).ui_pin_selected(_selectedPaths.length)),
                  )
                : FloatingActionButton.extended(
                    onPressed: () => Navigator.pop(context, [_currentPath]),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    icon: const Icon(Broken.folder_add),
                    label: Text(L10n.of(context).msg5dc1fa7b),
                  )
            : _selectedPaths.isNotEmpty
                ? FloatingActionButton.extended(
                    onPressed: () => Navigator.pop(context, _selectedPaths.toList()),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    icon: const Icon(Broken.add),
                    label: Text(L10n.of(context).ui_add_selected(_selectedPaths.length)),
                  )
                : null,
      ),
    );
  }
}

/// 「导航栏常驻其他页面」开启时，把 FAB 抬到屏幕底部常驻 4-tab 上方，
/// 避免右下角「使用此文件夹」与导航栏重叠。
class _AbovePersistentNavFabLocation extends FloatingActionButtonLocation {
  const _AbovePersistentNavFabLocation(this.navHeight);

  /// 常驻底栏总高（含系统手势条高度）。
  final double navHeight;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    final base = FloatingActionButtonLocation.endFloat.getOffset(scaffoldGeometry);
    const bottomGap = 12.0;
    final dy = scaffoldGeometry.scaffoldSize.height -
        navHeight -
        bottomGap -
        scaffoldGeometry.floatingActionButtonSize.height;
    return Offset(base.dx, dy < 0 ? 0 : dy);
  }
}
