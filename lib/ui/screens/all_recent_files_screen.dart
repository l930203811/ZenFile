import 'dart:io';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import '../../providers/media_provider.dart';
import '../../models/file_item_model.dart';
import '../widgets/file_item.dart';
import '../widgets/folder_item.dart';
import '../widgets/file_action_dialogs.dart';
import '../widgets/selection_action_bar.dart' show PropertiesModalDialog;
import '../widgets/multi_select_action_bar.dart';
import '../widgets/multi_select_action_dialog.dart';
import '../widgets/swipe_select_item_wrapper.dart';
import '../widgets/browse_item_menu.dart';
import '../widgets/liquid_bottom_bar.dart';
import '../widgets/progress_overlay.dart';
import '../widgets/create_archive_dialog.dart';
import '../widgets/bulk_crypt_actions.dart';
import '../../services/crypt/vault_crypt_service.dart';
import '../screens/vault_session_unlock_dialog.dart';
import '../screens/crypt_mount_edit_screen.dart';
import '../../services/folder_share_service.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'app_clone_manager_screen.dart';
import '../widgets/crypt_progress_dialog.dart';

class AllRecentFilesScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;
  const AllRecentFilesScreen({super.key, this.onNavigateTab});

  @override
  State<AllRecentFilesScreen> createState() => _AllRecentFilesScreenState();
}

class _AllRecentFilesScreenState extends State<AllRecentFilesScreen> {
  List<FileItemModel> _recentFiles = [];
  bool _isLoading = true;

  /// MT 式左右滑范围填充的锚点路径（与浏览页 provider._rangeAnchorPath 同语义，
  /// 但本页列表来自 _recentFiles 而非 provider.currentFiles，故自持锚点）。
  String? _rangeAnchorPath;

  /// 全量扫描是否仍在后台 isolate 中进行（列表底部显示「加载中」小尾巴）。
  bool _backgroundScanning = false;
  Isolate? _scanIsolate;
  ReceivePort? _scanPort;

  /// 缓存的 Provider 引用（监听注册成功后才赋值）。
  ///
  /// ⚠️ `dispose()` 里**绝不能**走 `context.read<...>()`：此时 Element 已
  /// defunct（`_widget == null`），provider 找不到祖先会去求值
  /// `context.widget.runtimeType` 抛 `ProviderNotFoundException`，而该求值本身
  /// 先炸成「Null check operator used on a null value」（provider 6.1.5
  /// `provider.dart:377`）。本页原先用 try/catch 把这个异常吞掉了，所以没留取证
  /// 报告，但注销行为实际上一直是**没生效**的（监听器泄漏）。
  FileManagerProvider? _fileManagerProvider;

  bool get _isSelectionMode {
    try {
      return context.read<FileManagerProvider>().selectedPaths.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Set<String> get _selectedPaths {
    try {
      return context.read<FileManagerProvider>().selectedPaths;
    } catch (_) {
      return {};
    }
  }

  @override
  void initState() {
    super.initState();
    // 清除可能残留的全局选择状态
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // dispose 有可能先于本回调执行（进页面立刻返回）→ 必须先判 mounted，
      // 否则会在已销毁的 State 上注册监听：既泄漏监听器，之后也注销不掉。
      if (!mounted) return;
      try {
        final provider = context.read<FileManagerProvider>();
        _fileManagerProvider = provider;
        provider.clearSelection();
        // 监听选择状态变化，当选择被清除（操作完成）后刷新列表
        provider.addListener(_onProviderChanged);
      } catch (_) {}
    });
    _loadRecentFiles();
  }

  bool _wasSelectionMode = false;

  void _onProviderChanged() {
    if (!mounted) return;
    final provider = _fileManagerProvider;
    if (provider == null) return;
    final isSelection = provider.selectedPaths.isNotEmpty;
    // 当从选择模式退出时（操作完成），刷新最近文件列表
    if (_wasSelectionMode && !isSelection) {
      _loadRecentFiles();
    }
    _wasSelectionMode = isSelection;
  }

  @override
  void dispose() {
    // 用缓存引用注销（dispose 时 context 已失效，context.read 会抛 NPE）。
    // 未注册成功时为 null，removeListener 自然跳过。
    _cancelBackgroundScan();
    _fileManagerProvider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  /// 终止后台全量扫描（重进页面 / 刷新 / 离开页面时调用）。
  void _cancelBackgroundScan() {
    _scanIsolate?.kill(priority: Isolate.immediate);
    _scanIsolate = null;
    _scanPort?.close();
    _scanPort = null;
    _backgroundScanning = false;
  }

  /// 渐进式加载（Issue #83 用户反馈：Mi 9T 上打开「最近文件」要数分钟，像卡死）。
  ///
  /// * **第一阶段（快速批次）**：直接复用 MediaProvider 已扫好的分类清单
  ///   （下载/文档/压缩包/安装包/音频），分块 stat 后立即上屏 —— 用户马上
  ///   看到与「最近」最相关的内容；
  /// * **第二阶段（后台全量）**：完整扫描放到独立 isolate 中执行，按批次
  ///   流式回传结果，每批到达即合并刷新列表 —— 旧实现把「全量枚举 + 全量
  ///   stat」都跑在主 isolate 且一次性 await 到底，老设备上数分钟白屏。
  Future<void> _loadRecentFiles() async {
    _cancelBackgroundScan();
    if (!mounted) return;
    setState(() => _isLoading = _recentFiles.isEmpty);

    // —— 第一阶段：分类清单快速批次 ——
    try {
      final quick = await _scanQuickBatch();
      if (mounted && quick.isNotEmpty) {
        setState(() {
          _recentFiles = quick;
          _isLoading = false;
          _backgroundScanning = true;
        });
      }
    } catch (_) {}

    if (!mounted) return;

    // —— 第二阶段：全量扫描（isolate 内，流式批次回传）——
    await _startFullScanInBackground();
  }

  /// 第一阶段：从 MediaProvider 分类清单构建快速批次（仅文件，分块 stat）。
  Future<List<FileItemModel>> _scanQuickBatch() async {
    final mediaProvider = context.read<MediaProvider>();
    final paths = <String>[];
    void addPath(String path) {
      if (path.isNotEmpty && !p.basename(path).startsWith('.')) {
        paths.add(path);
      }
    }

    for (final e in mediaProvider.downloads) {
      addPath(e.path);
    }
    for (final e in mediaProvider.documents) {
      addPath(e.path);
    }
    for (final e in mediaProvider.archives) {
      addPath(e.path);
    }
    for (final e in mediaProvider.apks) {
      addPath(e.path);
    }
    for (final song in mediaProvider.audios) {
      addPath(song.data);
    }

    final seen = <String>{};
    final unique = <String>[];
    for (final path in paths) {
      if (seen.add(path)) unique.add(path);
    }

    final items = <FileItemModel>[];
    const chunkSize = 64;
    for (var i = 0; i < unique.length; i += chunkSize) {
      final end = (i + chunkSize).clamp(0, unique.length);
      for (final path in unique.sublist(i, end)) {
        try {
          final f = File(path);
          final stat = await f.stat();
          items.add(FileItemModel(
            entity: f,
            name: p.basename(path),
            path: path,
            isDirectory: false,
            size: stat.size,
            modified: stat.modified,
          ));
        } catch (_) {}
      }
      // 分块让出事件循环，避免几千次 stat 把 UI 线程饿死。
      await Future<void>.delayed(Duration.zero);
    }

    items.sort((a, b) => b.modified.compareTo(a.modified));
    return items;
  }

  /// 第二阶段：全量扫描放到独立 isolate，按批次流式回传。
  ///
  /// 待扫路径（根目录一级列表）在主 isolate 计算 —— 一次 `list()` 很轻；
  /// 枚举展开、隐藏过滤、逐文件 stat 全部在 isolate 内执行。
  Future<void> _startFullScanInBackground() async {
    final mediaProvider = context.read<MediaProvider>();

    // 各分类清单里的文件路径一并交给 isolate 去重（与旧实现语义一致）。
    final extraPaths = <String>[
      ...mediaProvider.downloads.map((e) => e.path),
      ...mediaProvider.documents.map((e) => e.path),
      ...mediaProvider.archives.map((e) => e.path),
      ...mediaProvider.apks.map((e) => e.path),
      ...mediaProvider.audios.map((s) => s.data).where((d) => d.isNotEmpty),
    ];

    final pathsToScan = <String>[];
    try {
      final rootDir = Directory('/storage/emulated/0');
      if (await rootDir.exists()) {
        final rootEntities = await rootDir.list(recursive: false).toList();
        for (final entity in rootEntities) {
          if (entity is Directory) {
            final name = p.basename(entity.path);
            if (!name.startsWith('.') && name != 'Android') {
              pathsToScan.add(entity.path);
            }
          }
        }
        pathsToScan.addAll([
          '/storage/emulated/0/Android/media',
          '/storage/emulated/0/Download',
          '/storage/emulated/0/Documents',
        ]);
      }
    } catch (_) {}

    final port = ReceivePort();
    try {
      final isolate = await Isolate.spawn(_recentFullScanIsolateEntry, {
        'send': port.sendPort,
        'paths': pathsToScan,
        'extra': extraPaths,
      });
      _scanIsolate = isolate;
      _scanPort = port;
    } catch (_) {
      port.close();
      if (mounted) {
        setState(() => _backgroundScanning = false);
      }
      return;
    }

    await for (final msg in port) {
      if (!mounted) break;
      if (msg == null) {
        // 全量扫描完成
        setState(() => _backgroundScanning = false);
        break;
      }
      final batch = (msg as List).cast<FileItemModel>();
      final byPath = <String, FileItemModel>{
        for (final f in _recentFiles) f.path: f,
      };
      for (final f in batch) {
        byPath[f.path] = f;
      }
      final merged = byPath.values.toList()
        ..sort((a, b) => b.modified.compareTo(a.modified));
      setState(() {
        _recentFiles = merged;
        _isLoading = false;
      });
    }

    _scanPort?.close();
    _scanPort = null;
    _scanIsolate = null;
    // isolate 异常中断时兜底关掉「加载中」尾巴。
    if (mounted && _backgroundScanning) {
      setState(() => _backgroundScanning = false);
    }
  }

  void _toggleSelection(String path) {
    final provider = context.read<FileManagerProvider>();
    provider.toggleSelection(path);
    setState(() {});
  }

  /// 左右滑多选（MT 式范围填充，与浏览页 provider.longPressSelect 同语义）：
  /// - 已勾选项再次横滑 → 取消勾选；
  /// - 非多选态 → 选中并记录锚点；
  /// - 多选态 → 选中锚点与当前项之间的全部条目；锚点失效时以首个已选中项为锚点。
  void _swipeSelect(String path) {
    final provider = context.read<FileManagerProvider>();
    final selected = provider.selectedPaths;
    final idx = _recentFiles.indexWhere((f) => f.path == path);
    if (idx < 0) {
      _rangeAnchorPath = path;
      _toggleSelection(path);
      return;
    }
    if (selected.contains(path)) {
      selected.remove(path);
      if (selected.isEmpty || _rangeAnchorPath == path) {
        _rangeAnchorPath = null;
      }
      provider.notifyListeners();
      setState(() {});
      return;
    }
    if (selected.isEmpty) {
      selected.add(path);
      _rangeAnchorPath = path;
      provider.notifyListeners();
      setState(() {});
      return;
    }
    var anchorIdx = -1;
    final anchor = _rangeAnchorPath;
    if (anchor != null && selected.contains(anchor)) {
      anchorIdx = _recentFiles.indexWhere((f) => f.path == anchor);
    }
    if (anchorIdx < 0) {
      for (var i = 0; i < _recentFiles.length; i++) {
        if (selected.contains(_recentFiles[i].path)) {
          anchorIdx = i;
          break;
        }
      }
    }
    if (anchorIdx < 0) {
      _rangeAnchorPath = path;
      _toggleSelection(path);
      return;
    }
    final lo = anchorIdx < idx ? anchorIdx : idx;
    final hi = anchorIdx < idx ? idx : anchorIdx;
    for (var i = lo; i <= hi; i++) {
      selected.add(_recentFiles[i].path);
    }
    _rangeAnchorPath = path;
    provider.notifyListeners();
    setState(() {});
  }

  /// 全选「最近」列表（不复用 provider.selectAll，那是浏览页 currentFiles）。
  void _selectAll() {
    final provider = context.read<FileManagerProvider>();
    provider.selectedPaths
      ..clear()
      ..addAll(_recentFiles.map((e) => e.path));
    provider.notifyListeners();
    setState(() {});
  }

  /// 反选「最近」列表。
  void _invertSelection() {
    final provider = context.read<FileManagerProvider>();
    final all = _recentFiles.map((e) => e.path).toSet();
    final next = all.difference(provider.selectedPaths);
    provider.selectedPaths
      ..clear()
      ..addAll(next);
    provider.notifyListeners();
    setState(() {});
  }

  void _clearSelection() {
    _rangeAnchorPath = null;
    final provider = context.read<FileManagerProvider>();
    provider.clearSelection();
    setState(() {});
  }

  /// 长按分流（与浏览页 / 分类页一致）：
  /// - 已选中项长按 → 居中多选动作弹窗；
  /// - 未选中项长按 → 单文件居中三点菜单（与右侧 ⋮ 同款）。
  void _handleItemLongPress(FileItemModel item) {
    final provider = context.read<FileManagerProvider>();
    if (provider.selectedPaths.contains(item.path)) {
      _showMultiSelectActionDialog();
      return;
    }
    _showItemMenu(item);
  }

  void _showItemMenu(FileItemModel item) {
    if (item.isDirectory) {
      BrowseItemMenu.showFolderMenu(
        context,
        folder: item,
        onAction: (action) => _handleAction(context, action, item.path),
      );
    } else {
      BrowseItemMenu.showFileMenu(
        context,
        file: item,
        showInLocation: true,
        onAction: (action) => _handleAction(context, action, item.path),
      );
    }
  }

  void _showMultiSelectActionDialog() {
    final provider = context.read<FileManagerProvider>();
    MultiSelectActionDialog.show(
      context,
      provider,
      title: L10n.of(context).selectedcount(provider.selectedPaths.length),
    );
  }

  void _handleAction(BuildContext context, String action, String path) async {
    final provider = context.read<FileManagerProvider>();
    switch (action) {
      case 'show_in_location':
        provider.showFileInLocation(path);
        Navigator.pop(context);
        widget.onNavigateTab?.call(1);
        break;
      case 'open_with':
        provider.showOpenWithSheet(context, path);
        break;
      case 'share':
        await FolderShareService.sharePaths(context, [path]);
        break;
      case 'copy':
        provider.copyFile(path);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).msg4fb42e6e)));
        break;
      case 'cut':
        provider.cutFile(path);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).msge5212c58)));
        break;
      case 'archive':
        final res = await CreateArchiveDialog.show(
          context,
          initialName: p.basename(path),
          isMultiSelection: false,
        );
        if (res != null) {
          await provider.createArchive(
            archiveName: res.archiveName,
            format: res.format,
            compressionLevel: res.compressionLevel,
            password: res.password,
            splitSizeMB: res.splitSizeMB,
            deleteSource: res.deleteSource,
            separateArchives: res.separateArchives,
            targetPaths: [path],
            context: context,
          );
        }
        break;
      case 'extract':
        await provider.extractArchiveDirectly(context, path);
        break;
      case 'rename':
        final currentName = p.basename(path);
        final newName = await FileActionDialogs.showRenameDialog(
          context,
          currentName: currentName,
          title: L10n.of(context).msgc8ce4b36,
          hint: L10n.of(context).msgf139c5cf,
          actionText: L10n.of(context).msgc8ce4b36,
          sourcePath: path,
        );
        if (newName != null && newName.isNotEmpty) {
          try {
            await provider.renameFile(path, newName);
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(L10n.of(context).e25(e))));
            }
            return;
          }
          _loadRecentFiles();
        }
        break;
      case 'delete':
        final (confirm, toTrash) = await FileActionDialogs.showDeleteConfirmDialog(
          context,
          content: L10n.of(context).msgee14ee27,
          items: FileActionDialogs.itemsFromPaths([path]),
        );
        if (confirm) {
          try {
            await provider.deleteFile(path, toTrash: toTrash);
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(L10n.of(context).e17(e))));
            }
          }
        }
        break;
      case 'favorite':
        final name = p.basename(path);
        final isRemote = provider.currIsRemote;
        final connectionId = provider.activeTab.remoteConnection?.id;
        final isDir = isRemote ? true : Directory(path).existsSync();
        provider.addFavorite(
          path,
          name,
          isDir,
          isRemote: isRemote,
          connectionId: connectionId,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).msg_favorited(name)),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
      case 'properties':
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (ctx) => PropertiesModalDialog(
              selectedPaths: [path],
              provider: provider,
            ),
          );
        }
        break;
      case 'encrypt':
        await _handleEncrypt(context, path);
        break;
      case 'decrypt':
        await _handleDecrypt(context, path);
        break;
      case 'app_clone':
        // APK 长按菜单「克隆应用」：改包名重打包生成可共存安装的克隆安装包
        if (context.mounted) {
          await AppCloneFlow.cloneApk(context, path);
        }
        break;
    }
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
    // 弹窗推在**根** Navigator，而「最近页」跑在壳内嵌套 Navigator（ShellNavigator）
    // 里 ⇒ 关弹窗必须用句柄走弹窗自己的 context，否则会弹掉本页、弹窗留在屏上。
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
        _loadRecentFiles();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_encrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        dialogHandle.close();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_encrypt_failed(e.toString()))),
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
    // 弹窗推在**根** Navigator，而「最近页」跑在壳内嵌套 Navigator（ShellNavigator）
    // 里 ⇒ 关弹窗必须用句柄走弹窗自己的 context，否则会弹掉本页、弹窗留在屏上。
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
        _loadRecentFiles();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_decrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        dialogHandle.close();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_decrypt_failed(e.toString()))),
        );
      }
    } finally {
      ctl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<FileManagerProvider>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Broken.close_square),
                onPressed: _clearSelection,
              )
            : IconButton(
                icon: const Icon(Broken.arrow_left),
                onPressed: () => Navigator.pop(context),
              ),
        title: Text(
          _isSelectionMode
              ? L10n.of(context).selectedcount(_selectedPaths.length)
              : L10n.of(context).msg54355dd8,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: _isSelectionMode
            ? null
            : [
                IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  tooltip: L10n.of(context).ui_refresh,
                  onPressed: () {
                    setState(() => _isLoading = true);
                    _loadRecentFiles();
                  },
                ),
              ],
      ),
      // 与浏览页统一：纯图标多选栏（全选/反选/退出/更多）紧贴 4-tab；
      // 更多按钮弹居中 MultiSelectActionDialog。
      bottomNavigationBar: _isSelectionMode
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MultiSelectActionBar(
                  provider: provider,
                  attached: provider.bottomNavBarEnabled &&
                      provider.persistentTabBar,
                  onSelectAll: _selectAll,
                  onInvertSelection: _invertSelection,
                  onExitSelection: _clearSelection,
                  onMore: _showMultiSelectActionDialog,
                ),
                SizedBox(
                  // −1px 与浏览页同源：操作栏下沿伸进 4-tab 顶部 1px，
                  // 消除接缝处抗锯齿黑线（4-tab 后绘制、盖在上面）。
                  height: (MediaQuery.paddingOf(context).bottom -
                          kLiquidNavTopGap -
                          1)
                      .clamp(0.0, double.infinity),
                ),
              ],
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _recentFiles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Broken.document_filter,
                        size: 64,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      L10n.of(context).msg47809e5d,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      L10n.of(context).msg7a7e6c25,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withAlpha(127),
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              physics: const BouncingScrollPhysics(),
              // 壳内页面：extendBody 后 4-tab 悬浮在内容上，底部留白 = 底栏总高。
              padding: EdgeInsets.only(
                top: 8,
                bottom: MediaQuery.paddingOf(context).bottom + 24,
              ),
              itemCount:
                  _recentFiles.length + (_backgroundScanning ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _recentFiles.length) {
                  // 后台全量扫描进行中：列表尾部「加载中」小尾巴。
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final item = _recentFiles[index];
                final isItemSelected = _selectedPaths.contains(item.path);

                final Widget row;
                if (item.isDirectory) {
                  row = FolderItem(
                    folder: item,
                    isSelected: isItemSelected,
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleSelection(item.path);
                      } else {
                        provider.loadDirectory(item.path);
                      }
                    },
                    onLongPress: () => _handleItemLongPress(item),
                    onIconTap: () => _toggleSelection(item.path),
                    onAction: (action) =>
                        _handleAction(context, action, item.path),
                  );
                } else {
                  row = FileItem(
                    file: item,
                    isSelected: isItemSelected,
                    showShowInLocationOption: true,
                    showOpenWithOption: true,
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleSelection(item.path);
                      } else {
                        provider.openFile(context, item.path);
                      }
                    },
                    onLongPress: () => _handleItemLongPress(item),
                    onIconTap: () => _toggleSelection(item.path),
                    onAction: (action) =>
                        _handleAction(context, action, item.path),
                  );
                }
                return SwipeSelectItemWrapper(
                  onSwipeSelect: () => _swipeSelect(item.path),
                  child: row,
                );
              },
            ),
    );
  }
}

/// 全量「最近文件」扫描的 isolate 入口（渐进式加载第二阶段）。
///
/// 枚举语义与旧的主 isolate 实现逐条对齐：
/// * 遍历每个待扫目录的**直接子项**，并对**非隐藏子目录再展开一层**；
/// * 目录本身不进结果（旧实现最终也只保留文件条目）；
/// * 文件名以点开头（隐藏文件）一律剔除。
///
/// 结果按批（每 200 个）经 [SendPort] 流式回传，最后发送 `null` 表示完成。
@pragma('vm:entry-point')
void _recentFullScanIsolateEntry(Map<String, Object?> msg) async {
  final sendPort = msg['send'] as SendPort;
  final pathsToScan = (msg['paths'] as List).cast<String>();
  final extraPaths = (msg['extra'] as List).cast<String>();

  try {
    final seen = <String>{};
    final files = <String>[];

    for (final path in pathsToScan) {
      try {
        final dir = Directory(path);
        if (!await dir.exists()) continue;
        final entities = await dir.list(recursive: false).toList();
        for (final entity in entities) {
          if (!seen.add(entity.path)) continue;
          if (entity is Directory) {
            if (p.basename(entity.path).startsWith('.')) continue;
            try {
              final sub = await entity.list(recursive: false).toList();
              for (final s in sub) {
                if (seen.add(s.path) && s is File) files.add(s.path);
              }
            } catch (_) {}
          } else if (entity is File) {
            files.add(entity.path);
          }
        }
      } catch (_) {}
    }

    for (final path in extraPaths) {
      if (path.isEmpty) continue;
      if (seen.add(path)) files.add(path);
    }

    var batch = <FileItemModel>[];
    for (final path in files) {
      final name = p.basename(path);
      if (name.startsWith('.')) continue;
      try {
        final f = File(path);
        final stat = await f.stat();
        if (stat.type == FileSystemEntityType.notFound) continue;
        batch.add(FileItemModel(
          entity: f,
          name: name,
          path: path,
          isDirectory: false,
          size: stat.size,
          modified: stat.modified,
        ));
      } catch (_) {}
      if (batch.length >= 200) {
        sendPort.send(batch);
        batch = <FileItemModel>[];
        await Future<void>.delayed(Duration.zero);
      }
    }
    if (batch.isNotEmpty) sendPort.send(batch);
  } catch (_) {}
  sendPort.send(null);
}
