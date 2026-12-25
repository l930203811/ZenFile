import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_avif/flutter_avif.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/heif_image_provider.dart';
import '../screens/app_clone_manager_screen.dart';
import '../../providers/media_provider.dart';
import '../../models/file_item_model.dart';
import '../../models/folder_tab_model.dart';
import '../../models/drag_payload.dart';
import '../../models/file_filter_type.dart';
import '../../models/network_connection_model.dart';
import '../../core/icon_fonts/broken_icons.dart';
import 'drag_drop_action_dialog.dart';
import 'cut_destination_sheet.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../services/app_manager_service.dart';
import '../../core/utils.dart';
import '../../services/remote/remote_error_localizer.dart';
import 'file_grid_item.dart';
import 'folder_grid_item.dart';
import 'drag_drop_handler.dart';
import 'archive_type_icon.dart';
import 'file_type_icon.dart';
import 'clipboard_menu_sheet.dart';
import 'clipboard_fab.dart';
import 'unknown_file_icon.dart';
import 'restricted_folder_banner.dart';
import 'file_operation_progress_dialog.dart';
import 'file_action_dialogs.dart';
import 'browse_item_menu.dart';
import 'remote_cloud_badge.dart';
import 'install_status_badge.dart';
import 'create_archive_dialog.dart';
import 'batch_rename_dialog.dart';
import 'bulk_crypt_actions.dart';
import '../widgets/selection_action_bar.dart';
import '../../services/crypt/crypt.dart';
import '../screens/crypt_mount_edit_screen.dart';
import '../screens/vault_session_unlock_dialog.dart';
import '../../services/folder_share_service.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'split_window_toggle.dart';
import '../../services/remote/remote_client.dart';
import '../../services/media_thumbnail_service.dart';
import '../../services/zip_thumbnail_service.dart';
import '../../services/preferences_service.dart';
import '../../services/webdav_debug_log.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'crypt_progress_dialog.dart';

class PaneBrowser extends StatefulWidget {
  final int tabIndex;

  /// 所属的 pane 序号（0 = 左，1 = 右），仅双窗口多标签模式下有意义，
  /// 用于点击时通知 provider 该 pane 获得焦点。
  final int paneIndex;
  const PaneBrowser({super.key, required this.tabIndex, this.paneIndex = 0});

  @override
  State<PaneBrowser> createState() => _PaneBrowserState();
}

class _PaneBrowserState extends State<PaneBrowser> {
  final ScrollController _scrollController = ScrollController();
  // 本 pane 的悬浮边界：指向本 PaneBrowser 根节点 RenderBox。
  // 双窗口各占屏幕一半，clamp 到它即可保证按钮无法越过中缝进入另一窗口。
  final GlobalKey _clipboardBoundaryKey = GlobalKey();

  // 顶栏手势累计位移（onDragUpdate 累加，onDragEnd 判定后清零）：
  // 左右拖超过阈值 → swapPanes 互换两窗位置；下拖 → 上下分屏，上拖 → 左右分屏。
  // 拖动过程中同步更新 provider.splitDragPreview，让整个双窗口区域跟手位移，
  // 松手后 AnimatedSlide 缓动回弹（详见 directory_screen 的布局分支）。
  double _topBarDragDx = 0;
  double _topBarDragDy = 0;

  void _onTopBarHorizontalDragStart(DragStartDetails d) {
    final provider = context.read<FileManagerProvider>();
    provider.setSplitDragFollow(true);
    // 抑制 home 的单指滑切页：同一指针的 move/up 仍会进 home 的 Listener。
    provider.setSplitTopBarInteracting(true);
  }

  void _onTopBarHorizontalDragUpdate(DragUpdateDetails d) {
    _topBarDragDx += d.delta.dx;
    final provider = context.read<FileManagerProvider>();
    if (!provider.enableSplitScreen) return;
    final w = MediaQuery.of(context).size.width;
    if (w <= 0) return;
    final fx = (_topBarDragDx / w).clamp(-0.35, 0.35).toDouble();
    provider.setSplitDragPreview(widget.paneIndex, Offset(fx, 0));
  }

  void _onTopBarHorizontalDragEnd(DragEndDetails d) {
    final dx = _topBarDragDx;
    _topBarDragDx = 0;
    _topBarDragDy = 0;
    final provider = context.read<FileManagerProvider>();
    provider.setSplitDragFollow(false); // → AnimatedSlide 缓动回弹
    provider.setSplitDragPreview(widget.paneIndex, Offset.zero);
    provider.setSplitTopBarInteracting(false);
    if (!provider.enableSplitScreen) return;
    final velocity = d.primaryVelocity ?? 0;
    if (dx.abs() > 60 || velocity.abs() > 400) {
      provider.swapPanes();
    }
  }

  void _onTopBarVerticalDragStart(DragStartDetails d) {
    final provider = context.read<FileManagerProvider>();
    provider.setSplitDragFollow(true);
    provider.setSplitTopBarInteracting(true);
  }

  void _onTopBarVerticalDragUpdate(DragUpdateDetails d) {
    _topBarDragDy += d.delta.dy;
    final provider = context.read<FileManagerProvider>();
    if (!provider.enableSplitScreen) return;
    final h = MediaQuery.of(context).size.height;
    if (h <= 0) return;
    final fy = (_topBarDragDy / h).clamp(-0.35, 0.35).toDouble();
    provider.setSplitDragPreview(widget.paneIndex, Offset(0, fy));
  }

  void _onTopBarVerticalDragEnd(DragEndDetails d) {
    final dy = _topBarDragDy;
    _topBarDragDx = 0;
    _topBarDragDy = 0;
    final provider = context.read<FileManagerProvider>();
    provider.setSplitDragFollow(false);
    provider.setSplitDragPreview(widget.paneIndex, Offset.zero);
    provider.setSplitTopBarInteracting(false);
    if (!provider.enableSplitScreen) return;
    final velocity = d.primaryVelocity ?? 0;
    if (dy > 60 || velocity > 400) {
      provider.setSplitVertical(true); // 下拖 → 上半区/下半区
    } else if (dy < -60 || velocity < -400) {
      provider.setSplitVertical(false); // 上拖 → 左右分屏
    }
  }

  /// 手势被取消（如被系统手势/其他识别器抢走）：复位拖拽状态，
  /// 确保切页抑制标志不会卡在 true 导致顶栏外滑动永远不切页。
  void _onTopBarDragCancel() {
    _topBarDragDx = 0;
    _topBarDragDy = 0;
    final provider = context.read<FileManagerProvider>();
    provider.setSplitDragFollow(false);
    provider.setSplitDragPreview(widget.paneIndex, Offset.zero);
    provider.setSplitTopBarInteracting(false);
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _activatePane(FileManagerProvider provider) {
    if (provider.isSplitMultiTabActive) {
      // 双窗口多标签：把当前 pane 设为焦点 pane，由 provider 同步激活的标签页。
      if (provider.activePaneIndex != widget.paneIndex ||
          provider.activeTabIndex != widget.tabIndex) {
        provider.setActivePane(widget.paneIndex);
      }
      return;
    }
    if (provider.activeTabIndex != widget.tabIndex) {
      provider.setActiveTab(widget.tabIndex);
    }
  }

  String _clipboardLabel(FileManagerProvider provider, BuildContext context) {
    final prefix = provider.isCut
        ? L10n.of(context).ui_cut
        : L10n.of(context).ui_copy;
    if (provider.isRemoteClipboard) {
      final items = provider.remoteClipboardItems;
      if (items.isEmpty) return prefix;
      final name = p.basename(items.first.path);
      return items.length > 1
          ? '$prefix: $name +${items.length - 1}'
          : '$prefix: $name';
    }
    final paths = provider.clipboardPaths;
    if (paths.isEmpty) return prefix;
    final name = p.basename(paths.first);
    return paths.length > 1
        ? '$prefix: $name +${paths.length - 1}'
        : '$prefix: $name';
  }

  /// 打开剪贴板面板（双窗口）。
  ///
  /// UI、按钮语义（清除 / 粘贴 / 粘贴并清除）与条目图标全部统一在
  /// [showClipboardMenuSheet] 里，这里只负责把「粘贴到本 pane 所属 tab」这件事
  /// 交出去，避免单窗口与双窗口两份实现再次漂移。
  void _showClipboardMenu(FileManagerProvider provider) {
    _activatePane(provider);
    showClipboardMenuSheet(
      context,
      provider: provider,
      onPaste: (taskIndex, {required bool clearAfterPaste}) =>
          provider.pasteClipboardTask(
            context,
            taskIndex: taskIndex,
            clearAfterPaste: clearAfterPaste,
            targetTabIndex: widget.tabIndex,
          ),
    );
  }

  void _openFolder(FileManagerProvider provider, String path) {
    _activatePane(provider);
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(
        provider.tabs[widget.tabIndex].currentPath,
        _scrollController.offset,
      );
    }
    // 必须使用 loadDirectoryForTab，否则双窗口下点击非 active pane 的文件夹
    // 会加载到全局 activeTab 对应的面板，导致两个 pane 路径/内容错乱。
    provider.loadDirectoryForTab(widget.tabIndex, path).then((_) {
      if (_scrollController.hasClients) {
        final savedOffset = provider.getSavedScrollOffset(path);
        _scrollController.jumpTo(savedOffset);
      }
    });
  }

  /// 桌面端（Windows/Linux/macOS）：采用与资源管理器一致的鼠标交互。
  static final bool _isDesktop =
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  /// 列表项单击行为：桌面端单击 = 选中（双击才打开），移动端保持单击直接打开。
  void _handleItemTap(
    FileManagerProvider provider,
    bool isSelectionMode,
    String path,
    VoidCallback openAction,
  ) {
    // 取证：列表项的 onTap **真的执行了**吗？
    // 与全局探针的「点击#N」对齐 ⇒ 能把「手势被吞（回调没跑）」与
    // 「回调跑了但效果没出来」彻底分开。
    WebdavDebugLog.logAlways('[tap] 浏览项 onTap 执行');
    _activatePane(provider);
    if (isSelectionMode || _isDesktop) {
      provider.toggleSelection(path);
    } else {
      openAction();
    }
  }

  /// 列表项的**稳定 key**（按路径 + 来源）。
  ///
  /// ## 为什么必须有它（2026-11-28）
  ///
  /// SliverList 没有 key 时，Flutter **按下标**匹配子项：目录内容一变
  /// （provider 一次通知就够），同一下标上的控件就被换成另一个文件/文件夹，
  /// 类型不同则 Element 被销毁重建 ⇒ **正在飞行的手势被 dispose ⇒ onTap 永不触发**
  /// ⇒ 用户看到「点文件夹没反应」。
  ///
  /// 按路径给 key 后，Element 跟着「这个条目」走，列表刷新/排序/增删都不会
  /// 再把在飞手势弄丢。加 `isRemote` 前缀是为了避免远程路径与本地路径撞 key。
  static String _browseItemKey(FileItemModel item) =>
      'browse:${item.isRemote ? 'r' : 'l'}:${item.path}';

  /// 桌面端为条目附加「双击打开 + 右键上下文菜单」。
  Widget _wrapDesktopMouse(
    BuildContext context,
    FileManagerProvider provider,
    FileItemModel item,
    Widget child,
  ) {
    if (!_isDesktop) return child;
    return GestureDetector(
      key: ValueKey<String>(_browseItemKey(item)),
      onDoubleTap: () {
        _activatePane(provider);
        if (item.isDirectory) {
          _openFolder(provider, item.path);
        } else {
          provider.openFile(context, item.path);
        }
      },
      onSecondaryTapUp: (details) {
        _showDesktopContextMenu(
          context,
          provider,
          details.globalPosition,
          item,
        );
      },
      child: child,
    );
  }

  /// 桌面端右键菜单：打开 / 复制 / 剪切 / 重命名 / 删除 / 粘贴 / 全选 / 刷新。
  Future<void> _showDesktopContextMenu(
    BuildContext context,
    FileManagerProvider provider,
    Offset position,
    FileItemModel? item,
  ) async {
    _activatePane(provider);
    final l10n = L10n.of(context);
    // Windows 语义：右键未选中的条目时，先选中它（清除其他选择）。
    if (item != null && !provider.selectedPaths.contains(item.path)) {
      provider.clearSelection();
      provider.toggleSelection(item.path);
    }
    final isMulti =
        item != null &&
        provider.selectedPaths.contains(item.path) &&
        provider.selectedPaths.length > 1;

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (item != null)
          PopupMenuItem(value: 'open', height: 40, child: Text(l10n.ui_open)),
        if (item != null)
          PopupMenuItem(value: 'copy', height: 40, child: Text(l10n.ui_copy)),
        if (item != null)
          PopupMenuItem(value: 'cut', height: 40, child: Text(l10n.ui_cut)),
        if (item != null)
          PopupMenuItem(
            value: 'rename',
            height: 40,
            child: Text(l10n.msgc8ce4b36),
          ),
        if (item != null)
          PopupMenuItem(
            value: 'delete',
            height: 40,
            child: Text(l10n.ui_delete),
          ),
        PopupMenuItem(value: 'paste', height: 40, child: Text(l10n.ui_paste)),
        PopupMenuItem(
          value: 'select_all',
          height: 40,
          child: Text(l10n.ui_select_all),
        ),
        PopupMenuItem(
          value: 'refresh',
          height: 40,
          child: Text(l10n.ui_refresh),
        ),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'open':
        if (item == null) break;
        if (item.isDirectory) {
          _openFolder(provider, item.path);
        } else {
          provider.openFile(context, item.path);
        }
        break;
      case 'copy':
        if (item == null) break;
        await handleCopyWithDestination(
          context,
          provider,
          paths: isMulti ? provider.selectedPaths.toList() : [item.path],
          defaultCopy: () async => isMulti
              ? provider.copySelected()
              : provider.copyFile(item.path),
        );
        break;
      case 'cut':
        if (item == null) break;
        await handleCutWithDestination(
          context,
          provider,
          paths: isMulti ? provider.selectedPaths.toList() : [item.path],
          defaultCut: () async => isMulti
              ? provider.cutSelected()
              : provider.cutFile(item.path),
        );
        break;
      case 'rename':
        if (item != null) _handleAction(context, 'rename', item.path);
        break;
      case 'delete':
        if (item != null) _handleAction(context, 'delete', item.path);
        break;
      case 'paste':
        await provider.pasteFile(context);
        break;
      case 'select_all':
        provider.selectAll();
        break;
      case 'refresh':
        provider.refreshDirectoryView();
        break;
    }
  }

  void _goBack(FileManagerProvider provider) async {
    _activatePane(provider);
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(
        provider.tabs[widget.tabIndex].currentPath,
        _scrollController.offset,
      );
    }
    final prevPath = p.posix.dirname(
      provider.tabs[widget.tabIndex].currentPath,
    );
    final handled = await provider.goBack();
    if (handled && _scrollController.hasClients) {
      final savedOffset = provider.getSavedScrollOffset(prevPath);
      _scrollController.jumpTo(savedOffset);
    }
  }

  /// 当前 pane 的 tab 是否可向上（用于显示 `...` 父目录项）。
  bool _canGoUp(FileManagerProvider provider, FolderTab tab) {
    if (tab.isRemote) return true;
    return tab.currentPath.isNotEmpty && tab.currentPath != provider.rootPath;
  }

  /// 构造「返回父目录」的虚拟文件夹项。
  FileItemModel _parentDirectoryItem(
    FileManagerProvider provider,
    FolderTab tab,
  ) {
    // zip://（压缩包内浏览）路径不能直接 p.dirname —— 会切坏虚拟路径
    //（丢 `|` 后的内部目录/破坏尾斜杠），必须走 provider 的 zip 感知父路径。
    final parentPath = provider.navigationParentPath(tab.currentPath);
    return FileItemModel(
      entity: Directory(parentPath),
      name: '...',
      path: parentPath,
      isDirectory: true,
      size: 0,
      modified: DateTime.now(),
    );
  }

  void _goUp(FileManagerProvider provider, FolderTab tab) {
    _activatePane(provider);
    // zip:// 感知的父路径：zip 内逐级向上，压缩包根的上一级 = zip 所在真实目录。
    final parentPath = provider.navigationParentPath(tab.currentPath);
    if (parentPath == tab.currentPath) return;
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(tab.currentPath, _scrollController.offset);
    }
    provider.loadDirectoryForTab(widget.tabIndex, parentPath).then((_) {
      if (_scrollController.hasClients) {
        final savedOffset = provider.getSavedScrollOffset(parentPath);
        _scrollController.jumpTo(savedOffset);
      }
    });
  }

  Widget _buildParentDirectoryItem(
    BuildContext context,
    FileManagerProvider provider,
    FolderTab tab, {
    required bool isGrid,
  }) {
    final folder = _parentDirectoryItem(provider, tab);
    // 多选态下点击父目录项 = 先退出多选，再返回上级。
    void onTap() {
      if (tab.selectedPaths.isNotEmpty) provider.clearSelection();
      _goUp(provider, tab);
    }

    // 父目录项包 DragDropHandler：拖放悬停 `...` 时导航到父目录（MT 式先走位），
    // 松手由 pane-level 落到本 pane 当前目录。与单窗口 directory_screen 对齐。
    final Widget tile;
    if (isGrid) {
      tile = FolderGridItem(
        folder: folder,
        isSelected: false,
        iconScale: provider.iconScale,
        itemPaddingMultiplier: provider.itemPaddingMultiplier,
        onTap: onTap,
        onLongPress: null,
        onIconTap: null,
        onAction: (_) {},
      );
    } else {
      tile = _buildCompactFolderItem(
        context,
        provider,
        folder,
        false,
        false,
        tab.remoteConnection,
        isParentItem: true,
        onTapOverride: onTap,
      );
    }
    return DragDropHandler(
      key: ValueKey('parent_nav_${folder.path}_pane${widget.tabIndex}'),
      path: folder.path,
      isDirectory: true,
      parentNavPath: folder.path,
      tabIndex: widget.tabIndex,
      enabled: provider.enableDragDrop,
      child: tile,
    );
  }

  void _handleAction(BuildContext context, String action, String path) async {
    final provider = context.read<FileManagerProvider>();
    _activatePane(provider);
    // zip://（压缩包内浏览）v2：放行写操作（copy/cut/delete/rename/extract），
    // 由 provider 层的 zip 重写链路处理；其余动作（archive/encrypt/...）仍拦截。
    if (path.startsWith('zip://') &&
        !const [
          'extract',
          'copy',
          'cut',
          'delete',
          'rename',
        ].contains(action)) {
      return;
    }
    switch (action) {
      case 'archive':
        final res = await CreateArchiveDialog.show(
          context,
          initialName: p.posix.basename(path),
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
        // zip:// 条目（压缩包内浏览）：解压到 zip 所在真实父目录并刷新；
        // 普通压缩包仍走原直接解压对话框。
        if (path.startsWith('zip://')) {
          await provider.extractZipEntriesToParent([path]);
          break;
        }
        await provider.extractArchiveDirectly(context, path);
        break;
      case 'encrypt':
        // 远程条目：走**原地**加密（下载 → 加密文件名与内容 → 回写 → 删原明文）。
        // 旧实现一律落到本地加密链路，远程路径必然抛「未找到对应的加密挂载点」。
        if (provider.activeTab.isRemote ||
            path.startsWith('remote://') ||
            path.startsWith('cryptremote://')) {
          await BulkCryptActions.encryptRemoteInPlace(context, provider, [
            path,
          ]);
        } else {
          await _handleEncrypt(context, provider, path);
        }
        break;
      case 'decrypt':
        // 远程密文：解密到本地 + 明文回写替换远程原密文
        if (provider.activeTab.isCryptRemote ||
            provider.activeTab.isRemote ||
            path.startsWith('cryptremote://')) {
          await BulkCryptActions.decryptRemoteInPlace(context, provider, [
            path,
          ]);
        } else {
          await _handleDecrypt(context, provider, path);
        }
        break;
      case 'open_with':
        // 与单窗口 directory_screen 的 _handleAction 保持一致
        await provider.showOpenWithSheet(context, path);
        break;
      case 'copy':
        await handleCopyWithDestination(
          context,
          provider,
          paths: [path],
          defaultCopy: () async => provider.copyFile(path),
        );
        break;
      case 'cut':
        await handleCutWithDestination(
          context,
          provider,
          paths: [path],
          defaultCut: () async => provider.cutFile(path),
        );
        break;
      case 'rename':
        final isMulti =
            provider.selectedPaths.isNotEmpty &&
            provider.selectedPaths.contains(path);
        if (isMulti && provider.selectedPaths.length > 1) {
          await BatchRenameDialog.show(context, provider);
        } else {
          // zip:// 条目（目录带尾斜杠）用虚拟路径感知的显示名，p.basename 会拿到空串
          final currentName =
              FileUtils.zipEntryDisplayName(path) ?? p.posix.basename(path);
          final newName = await FileActionDialogs.showRenameDialog(
            context,
            currentName: currentName,
            title: L10n.of(context).msgc8ce4b36,
            hint: L10n.of(context).msgf139c5cf,
            actionText: L10n.of(context).msgc8ce4b36,
            sourcePath: path,
          );
          if (newName != null && newName.isNotEmpty) {
            await provider.renameFile(path, newName, context);
            if (isMulti) {
              provider.clearSelection();
            }
          }
        }
        break;
      case 'delete':
        final isMulti =
            provider.selectedPaths.isNotEmpty &&
            provider.selectedPaths.contains(path);
        final (
          confirm,
          toTrash,
        ) = await FileActionDialogs.showDeleteConfirmDialog(
          context,
          content: isMulti
              ? L10n.of(context).count1(provider.selectedPaths.length)
              : L10n.of(context).msgee14ee27,
          items: FileActionDialogs.itemsFromPaths(
            isMulti ? provider.selectedPaths : [path],
          ),
          // 远程 / 加密远程标签页里的条目是纯服务器路径（无 remote:// 前缀，
          // 路径自动判定不了），按所在 pane 的标签页状态显式传入：
          // 这些删除不经过回收站，弹窗勾选框灰色禁用。
          recycleBinSupported:
              !(provider.tabs[widget.tabIndex].isRemote ||
                  provider.tabs[widget.tabIndex].isCryptRemote),
        );
        if (confirm) {
          try {
            if (isMulti) {
              await provider.deleteSelected(toTrash: toTrash);
            } else {
              await provider.deleteFile(path, toTrash: toTrash);
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    // 远程链路优先给用户看得懂的连接类文案（如「与服务器的连接已
                    // 断开，正在尝试重新连接。」）；本地保持原有失败提示。
                    provider.currIsRemote
                        ? localizeRemoteError(e, L10n.of(context))
                        : L10n.of(context).msg_delete_failed(e),
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        }
        break;
      case 'set_as_home':
        await provider.setAsHomeDirectory(path);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).ui_set_as_home),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
      case 'clear_home':
        await provider.clearHomeDirectory();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).ui_cancel_set_as_home),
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
      case 'app_clone':
        // APK 长按菜单「克隆应用」：改包名重打包生成可共存安装的克隆安装包
        if (context.mounted) {
          await AppCloneFlow.cloneApk(context, path);
        }
        break;
      case 'share':
        await FolderShareService.sharePaths(context, [path]);
        break;
      case 'pin_to_top':
      case 'unpin':
        await provider.togglePinPath(path);
        break;
      case 'favorite':
        final isRemote = provider.currIsRemote;
        final connectionId = provider.activeTab.remoteConnection?.id;
        // 远程根目录预填已保存的远程客户端名称（与 directory_screen 一致）
        final conn = provider.activeTab.remoteConnection;
        final baseName = p.posix.basename(path);
        final name = isRemote && (baseName.isEmpty || baseName == '/')
            ? ((conn?.name.isNotEmpty ?? false) ? conn!.name : baseName)
            : baseName;
        final isDir = isRemote ? true : await Directory(path).exists();
        // 与「编辑收藏」同一编辑器（路径/名称/分组），标题「添加收藏」。
        final result = await FileActionDialogs.showFavoriteEditor(
          context,
          existingGroups: provider.getFavoriteGroups(),
          initialPath: path,
          initialName: name,
          title: L10n.of(context).ui_add_favorite,
        );
        if (!context.mounted) break;
        if (result == null) break; // 用户取消
        if (provider.isFavorite(result.path) && result.path != path) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).msg_favorite_exists),
              behavior: SnackBarBehavior.floating,
            ),
          );
          break;
        }
        // addFavorite 返回 false = 同服务器同路径已有收藏，必须提示
        final added = provider.addFavorite(
          result.path,
          result.name,
          isDir,
          isRemote: isRemote,
          connectionId: connectionId,
          group: (result.group ?? '').isEmpty ? null : result.group,
        );
        if (!context.mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(added
                ? L10n.of(context).msg_favorited(result.name)
                : L10n.of(context).msg_favorite_exists),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        break;
    }
  }

  /// 确认「加密设置」中已配置主密码。
  ///
  /// 加解密一律使用加密设置的主密码，与保险箱解锁密码无关，因此这里
  /// 不再要求用户输入任何密码：已配置直接放行；未配置则引导去设置。
  /// 返回 false 表示未配置且用户未完成设置，调用方应中止操作。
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

  /// 处理加密操作
  Future<void> _handleEncrypt(
    BuildContext context,
    FileManagerProvider provider,
    String path,
  ) async {
    // 加密是「保护方向」操作，不过保险箱会话闸门（闸门只守明文出口：解密/预览/导出）。
    if (!await _ensureMasterPassword(context)) return;

    // 选择加密模式
    final mode = await BulkCryptActions.promptEncryptionMode(context);
    if (mode == null) return;

    // 显示进度对话框（双层圆环：外圈整体进度 + 内圈当前文件进度）
    final ctl = CryptProgressController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ValueListenableBuilder<CryptProgressData?>(
        valueListenable: ctl.notifier,
        builder: (_, v, __) => CryptProgressDialog(
          message: L10n.of(context).vault_encrypting,
          progress: v,
        ),
      ),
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
        Navigator.pop(context); // 关闭进度对话框
        // 必须等挂载点刷新完再重载目录，否则浏览页仍按旧挂载点枚举 → 显示密文名
        await provider.refreshCryptMountPoints();
        await provider.loadDirectory(provider.activeTab.currentPath);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_encrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // 关闭进度对话框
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

  /// 处理解密操作
  Future<void> _handleDecrypt(
    BuildContext context,
    FileManagerProvider provider,
    String path,
  ) async {
    // 需求5：解密同样先过保险箱会话闸门
    if (!await requireVaultSessionUnlock(context)) return;
    if (!await _ensureMasterPassword(context)) return;

    // 显示进度对话框（双层圆环：外圈整体进度 + 内圈当前文件进度）
    final ctl = CryptProgressController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ValueListenableBuilder<CryptProgressData?>(
        valueListenable: ctl.notifier,
        builder: (_, v, __) => CryptProgressDialog(
          message: L10n.of(context).vault_decrypting,
          progress: v,
        ),
      ),
    );

    try {
      await VaultCryptService.instance.decryptInPlace(
        encryptedPath: path,
        onProgress: ctl.onOverall,
        onFileProgress: ctl.onFile,
      );
      if (context.mounted) {
        Navigator.pop(context); // 关闭进度对话框
        // 必须等挂载点刷新完再重载目录，否则浏览页仍按旧挂载点枚举 → 显示密文名
        await provider.refreshCryptMountPoints();
        await provider.loadDirectory(provider.activeTab.currentPath);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_decrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // 关闭进度对话框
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<FileManagerProvider>();

    // 双窗口模式下，如果tabIndex超出范围，显示activeTab
    final FolderTab tab = widget.tabIndex < provider.tabs.length
        ? provider.tabs[widget.tabIndex]
        : provider.activeTab;
    final isActive = widget.tabIndex < provider.tabs.length
        ? provider.activeTabIndex == widget.tabIndex
        : true;
    final isSelectionMode = tab.selectedPaths.isNotEmpty;
    // 多选态下也保留父目录项，避免双窗口列表上跳错位误触。
    final showParentDirectory = _canGoUp(provider, tab);
    // 应用全局「按类别过滤」后的显示列表（单/双窗口统一），文件夹始终保留
    final displayFiles = provider.getDisplayFilesForTab(tab);

    // 滚动到高亮文件位置（与 directory_screen 行为一致）：
    // 双窗口下，只有 highlight 命中本 pane 的 tab 时才滚动，避免另一窗口错位跳动。
    if (provider.shouldScrollToHighlight &&
        isActive &&
        _scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        final idx = displayFiles.indexWhere(
          (f) => provider.highlightedPaths.contains(f.path),
        );
        if (idx == -1) return;
        // 计算目标文件中心在内容坐标系中的位置
        double itemCenter;
        if (provider.isGridView) {
          final w = _scrollController.position.viewportDimension;
          // pane 实际宽度 = CustomScrollView 在外层 Expanded 里的宽度；
          // 单窗口时 w 即屏宽，双窗口时为屏宽一半左右。gridDelegate 用的就是它。
          final crossAxisCount = (w / (110 * provider.iconScale)).floor().clamp(
            2,
            10,
          );
          final row = idx ~/ crossAxisCount;
          final itemHeight =
              (150 * provider.iconScale * provider.itemPaddingMultiplier).clamp(
                100.0,
                300.0,
              );
          itemCenter = row * itemHeight + itemHeight / 2;
        } else {
          final itemHeight = (72 * provider.itemPaddingMultiplier).clamp(
            40.0,
            150.0,
          );
          itemCenter = idx * itemHeight + itemHeight / 2;
        }
        final viewport = _scrollController.position.viewportDimension;
        final maxScroll = _scrollController.position.maxScrollExtent;
        final centerOffset = (itemCenter - viewport / 2).clamp(0.0, maxScroll);
        _scrollController.jumpTo(centerOffset);
        provider.resetScrollToHighlight();
      });
    }

    // 顶栏拖拽跟手预览：只有被按住的窗口位移（位移通道按 paneIndex 隔离），
    // 拖动中零时长直跟手指，松手 AnimatedSlide 缓动回弹。另一窗口不受影响。
    return ValueListenableBuilder<Offset>(
      valueListenable:
          provider.splitDragPreviews[widget.paneIndex.clamp(0, 1)],
      builder: (ctx, off, child) => AnimatedSlide(
        offset: off,
        duration: provider.splitDragFollow
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: child!,
      ),
      child: GestureDetector(
        key: _clipboardBoundaryKey,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _activatePane(provider),
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(
            alpha: isActive ? 1.0 : 0.85,
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive
                ? theme.colorScheme.primary.withValues(alpha: 0.3)
                : theme.colorScheme.outline.withValues(alpha: 0.08),
            width: isActive ? 1.0 : 0.5,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.03),
                    blurRadius: 2,
                    spreadRadius: 0,
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Column(
                children: [
                  if (tab.isLoading)
                    LinearProgressIndicator(
                      minHeight: 2.0,
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.1,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    ),

                  // 双窗口顶部状态栏：激活指示器 + 剪贴板内容（折叠/展开）
                  // + 右上角单/双窗口切换按钮（徽标「1」=点按回单窗口）。
                  // 切换按钮常驻 ⇒ 高度恒为 28。
                  if (provider.enableSplitScreen)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      height: 28.0,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? theme.colorScheme.primary.withValues(alpha: 0.28)
                            : theme.colorScheme.surfaceVariant.withValues(
                                alpha: 0.25,
                              ),
                        // 2026-12-09：移除激活窗格顶部的 3.5px 纯主色实线
                        // （用户反馈太突兀）；仅保留上方 0.28 透明度的半高亮
                        // 底色 + 可点击窗格的边框/阴影作为激活态区分。
                        border: const Border(),
                      ),
                      child: Stack(
                        children: [
                          // 底层：进度浮窗按钮 + 文件/文件夹计数（左对齐填充整行）
                          // 整层包顶栏手势：左右拖互换两窗位置、下拖上下分屏、
                          // 上拖左右分屏。剪贴板胶囊/进度按钮在其上层，各自的
                          // 点按与长按拖动不受影响（Stack 命中测试自顶向下，
                          // 命中上层后不再下探本层）。
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onHorizontalDragStart:
                                  _onTopBarHorizontalDragStart,
                              onHorizontalDragUpdate:
                                  _onTopBarHorizontalDragUpdate,
                              onHorizontalDragEnd:
                                  _onTopBarHorizontalDragEnd,
                              onHorizontalDragCancel: _onTopBarDragCancel,
                              onVerticalDragStart: _onTopBarVerticalDragStart,
                              onVerticalDragUpdate: _onTopBarVerticalDragUpdate,
                              onVerticalDragEnd: _onTopBarVerticalDragEnd,
                              onVerticalDragCancel: _onTopBarDragCancel,
                              child: Row(
                              children: [
                                // 左侧：复制/剪切进度最小化浮窗按钮（点击后台后出现，可重新打开进度页）
                                ValueListenableBuilder<bool>(
                                  valueListenable: provider.progressMinimized,
                                  builder: (ctx, minimized, _) {
                                    if (!minimized)
                                      return const SizedBox.shrink();
                                    return GestureDetector(
                                      onTap: () {
                                        // 重新打开复制/剪切进度弹窗
                                        provider
                                                .progressNotifier
                                                .backgroundMode =
                                            false;
                                        provider.progressMinimized.value =
                                            false;
                                        FileOperationProgressDialog.show(
                                          ctx,
                                          provider,
                                        );
                                      },
                                      child: Container(
                                        width: 22,
                                        height: 22,
                                        margin: const EdgeInsets.only(right: 6),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.12),
                                          border: Border.all(
                                            color: theme.colorScheme.primary
                                                .withValues(alpha: 0.45),
                                            width: 0.5,
                                          ),
                                        ),
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                      Color
                                                    >(
                                                      theme.colorScheme.primary,
                                                    ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.sync,
                                              size: 9,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                // 中间：文件/文件夹计数（常驻显示，计数开关已移除）
                                // 2026-12-10：图标已表意，去掉「文件夹：/文件：」文字标题，
                                // 把空间全部让给数字，避免低 dpi 设备 + 千位计数被 ellipsis
                                // 截断。数字用 tabularFigures 等宽，位数变化时宽度稳定。
                                // 布局：文件夹数靠左（2026-12-15 去掉前导 10px 间隔，
                                // 大位数计数不易截断），文件数居中，切换按钮靠右
                                // （两个 Spacer 均分，计数不再贴着切换按钮）。
                                ...[
                                  Icon(
                                    Broken.folder,
                                    size: 12,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${tab.currentFiles.where((e) => e.isDirectory).length}',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.75),
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Broken.document,
                                    size: 12,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.65),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${tab.currentFiles.where((e) => !e.isDirectory).length}',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.75),
                                    ),
                                  ),
                                  const Spacer(),
                                ],
                                // 右上角：单/双窗口切换（双窗模式显「1」=切回单窗）。
                                const SizedBox(width: 8),
                                SplitWindowToggle(
                                  isDual: true,
                                  color: theme.colorScheme.primary,
                                  background: theme.colorScheme.surface,
                                  tooltip: L10n.of(context).ui_single_window,
                                  onTap: () => provider.toggleSplitScreen(),
                                ),
                              ],
                            ),
                            ),
                          ),
                          // 顶层：剪贴板摘要（右对齐，临时显示，可覆盖计数，不被挤压）
                          // 长按可拖动悬浮，但严格 clamp 在本 pane 区域内，
                          // 不会越过中缝进入另一窗口（scope 按 paneIndex 隔离）。
                          if (provider.hasClipboard)
                            FloatingClipboardChip(
                              scope: widget.paneIndex == 0 ? 'pane0' : 'pane1',
                              boundaryKey: _clipboardBoundaryKey,
                              label: _clipboardLabel(provider, context),
                              isCut: provider.isCut,
                              maxLabelWidth: 80,
                              margin: const EdgeInsets.only(left: 8),
                              onTap: () => _showClipboardMenu(provider),
                            ),
                        ],
                      ),
                    ),
                  if (provider.filterType != FileFilterType.all)
                    _buildActiveFilterBanner(context, provider),

                  // --- Pane Body ---
                  Expanded(
                    child: DragTarget<DragPayload>(
                      onWillAccept: (data) {
                        if (data == null || data.paths.isEmpty) return false;
                        final sourceParent = p.posix.dirname(data.paths.first);
                        // 落点优先取悬停传感器声明的目录，未悬停条目时回退到本 pane 当前目录。
                        final target = data.dropDestination ?? tab.currentPath;
                        if (sourceParent == target) return false;
                        if (data.paths.any(
                          (x) =>
                              target == x ||
                              target.startsWith(x + p.posix.separator),
                        ))
                          return false;
                        return true;
                      },
                      onAccept: (data) async {
                        if (!data.hasMoved) return;
                        _activatePane(provider);
                        final targetTabIndex = widget.tabIndex;
                        final target =
                            data.dropDestination ?? tab.currentPath;
                        // 悬停导航可能尚未完成（计时器未到）就已松手：先把本 pane
                        // 落到目标目录，保证「松手即移动到所见目录」稳定生效。
                        if (tab.currentPath != target) {
                          await provider.loadDirectoryForTab(
                            targetTabIndex,
                            target,
                            showLoading: false,
                            recordHistory: false,
                          );
                          _activatePane(provider);
                          if (!context.mounted) return;
                        }
                        if (provider.showDragDropDialog) {
                          DragDropActionDialog.show(
                            context: context,
                            sourcePaths: data.paths,
                            initialTargetPath: target,
                            isRemote: data.isRemote,
                            remoteItems: data.remoteItems,
                            connection: data.connection,
                          );
                        } else {
                          // 2026-12-19：无需确认时，同盘直接移动、跨盘直接复制。
                          // 远程参与时一律按跨盘复制处理，避免误删源端文件。
                          final sameVolume = !data.isRemote &&
                              !tab.isRemote &&
                              data.paths.every(
                                (src) => FileUtils.isSameStorageVolume(
                                  src,
                                  target,
                                  volumeRoots: provider.storageVolumes
                                      .map((v) => v.path),
                                ),
                              );
                          if (data.isRemote &&
                              data.remoteItems != null &&
                              data.connection != null) {
                            provider.setRemoteClipboard(
                              data.remoteItems!,
                              isCut: sameVolume,
                              connection: data.connection!,
                            );
                          } else {
                            provider.setClipboard(
                              data.paths,
                              isCut: sameVolume,
                            );
                          }
                          await provider.pasteFileToTab(
                            context,
                            targetTabIndex,
                            clearAfterPaste: true,
                          );
                        }
                        provider.clearSelection();
                      },
                      builder: (context, candidateData, rejectedData) {
                        return (tab.isLoading && tab.currentFiles.isEmpty)
                            ? const Center(child: CircularProgressIndicator())
                            : tab.needsPermission
                            ? RestrictedFolderBanner(
                                onEnableRoot: () {
                                  _activatePane(provider);
                                  provider.enableRootMode();
                                },
                                onEnableShizuku: () {
                                  _activatePane(provider);
                                  provider.enableShizukuMode();
                                },
                                onGoBack: () => _goBack(provider),
                                isRootAvailable: tab.isRootAvailable,
                              )
                            : CustomScrollView(
                                controller: _scrollController,
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                slivers: [
                                  CupertinoSliverRefreshControl(
                                    onRefresh: () =>
                                        provider.loadDirectoryForTab(
                                          widget.tabIndex,
                                          tab.currentPath,
                                          showLoading: false,
                                          clearCache: true,
                                          forceRefresh: true,
                                        ),
                                  ),
                                  if (displayFiles.isEmpty &&
                                      !showParentDirectory)
                                    SliverFillRemaining(
                                      hasScrollBody: false,
                                      child: Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 24,
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(
                                                  16,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme
                                                      .colorScheme
                                                      .primary
                                                      .withValues(alpha: 0.08),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Broken.folder_open,
                                                  size: 48,
                                                  color: theme
                                                      .colorScheme
                                                      .primary
                                                      .withValues(alpha: 0.6),
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                L10n.of(context).msge9691076,
                                                style: theme
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: theme
                                                          .colorScheme
                                                          .onSurface,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    SliverPadding(
                                      padding: EdgeInsets.only(
                                        bottom: 80,
                                        left: provider.isGridView ? 8 : 0,
                                        right: provider.isGridView ? 8 : 0,
                                        top: 0,
                                      ),
                                      sliver: provider.isGridView
                                          ? SliverLayoutBuilder(
                                              builder: (context, constraints) {
                                                final paneWidth =
                                                    constraints.crossAxisExtent;
                                                return SliverGrid(
                                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                                    crossAxisCount:
                                                        (paneWidth /
                                                                (110 *
                                                                    provider
                                                                        .iconScale))
                                                            .floor()
                                                            .clamp(2, 10),
                                                    mainAxisSpacing:
                                                        (12 *
                                                                provider
                                                                    .itemPaddingMultiplier)
                                                            .clamp(4.0, 24.0),
                                                    crossAxisSpacing:
                                                        (12 *
                                                                provider
                                                                    .itemPaddingMultiplier)
                                                            .clamp(4.0, 24.0),
                                                    childAspectRatio:
                                                        0.75 /
                                                        provider.iconScale
                                                            .clamp(0.7, 1.5),
                                                  ),
                                                  delegate: SliverChildBuilderDelegate(
                                                    (context, index) {
                                                      if (showParentDirectory &&
                                                          index == 0) {
                                                        return _buildParentDirectoryItem(
                                                          context,
                                                          provider,
                                                          tab,
                                                          isGrid: true,
                                                        );
                                                      }
                                                      final item =
                                                          displayFiles[index -
                                                              (showParentDirectory
                                                                  ? 1
                                                                  : 0)];
                                                      final isSelected = tab
                                                          .selectedPaths
                                                          .contains(item.path);
                                                      if (item.isDirectory) {
                                                        // 勾选图标点按：切换单项选中（多选入口已改为左右滑）
                                                        final itemCheckboxTap =
                                                            () {
                                                          WebdavDebugLog.logAlways(
                                                            '[tap] 浏览项勾选图标点按 grid-item',
                                                          );
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          provider
                                                              .toggleSelection(
                                                                item.path,
                                                              );
                                                        };
                                                        // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                        // 多选态把锚点与当前项之间的全部条目加入选中。
                                                        final itemSwipeSelect =
                                                            () {
                                                          WebdavDebugLog.logAlways(
                                                            '[tap] 浏览项滑动选择 grid-item '
                                                            'dragDrop=${provider.enableDragDrop}',
                                                          );
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          provider
                                                              .longPressSelect(
                                                                item.path,
                                                              );
                                                        };
                                                        // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                        final itemMenu = () {
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          if (item.isDirectory) {
                                                            BrowseItemMenu
                                                                .showFolderMenu(
                                                              context,
                                                              folder: item,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                      context,
                                                                      action,
                                                                      item
                                                                          .path),
                                                            );
                                                          } else {
                                                            BrowseItemMenu
                                                                .showFileMenu(
                                                              context,
                                                              file: item,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                      context,
                                                                      action,
                                                                      item
                                                                          .path),
                                                            );
                                                          }
                                                        };
                                                        return _wrapDesktopMouse(
                                                          context,
                                                          provider,
                                                          item,
                                                          DragDropHandler(
                                                            // ⚠️ **稳定 key：按路径，而不是按下标**（2026-11-28 修复）
                                                            //
                                                            // SliverList 没有 key 时，Flutter **按下标**匹配子项：
                                                            // 目录内容一变（provider 一次通知就够），
                                                            // 同一下标上的控件就被**换成另一个文件/文件夹**——
                                                            // 类型不同则 Element 被销毁重建，
                                                            // **正在飞行的手势随之被 dispose ⇒ onTap 永不触发**
                                                            // ⇒ 用户看到「点文件夹没反应」。
                                                            //
                                                            // 按路径给 key 后，Element 跟着「这个条目」走，
                                                            // 列表刷新/排序/增删都不会再把在飞手势弄丢。
                                                            key:
                                                                ValueKey<
                                                                  String
                                                                >(
                                                                  _browseItemKey(
                                                                    item,
                                                                  ),
                                                                ),
                                                            path: item.path,
                                                            isDirectory: true,
                                                            onSwipeSelect:
                                                                itemSwipeSelect,
                                                            onItemMenu:
                                                                itemMenu,
                                                            isRemote:
                                                                item.isRemote,
                                                            remoteItems:
                                                                item.remoteSource !=
                                                                    null
                                                                ? [
                                                                    item.remoteSource!,
                                                                  ]
                                                                : null,
                                                            connection:
                                                                item.isRemote
                                                                ? tab.remoteConnection
                                                                : null,
                                                            tabIndex:
                                                                widget.tabIndex,
                                                            child: FolderGridItem(
                                                              key:
                                                                  ValueKey<
                                                                    String
                                                                  >(
                                                                    _browseItemKey(
                                                                      item,
                                                                    ),
                                                                  ),
                                                              folder: item,
                                                              isSelected:
                                                                  isSelected,
                                                              iconScale: provider
                                                                  .iconScale,
                                                              itemPaddingMultiplier:
                                                                  provider
                                                                      .itemPaddingMultiplier,
                                                              onTap: () => _handleItemTap(
                                                                provider,
                                                                isSelectionMode,
                                                                item.path,
                                                                () =>
                                                                    _openFolder(
                                                                      provider,
                                                                      item.path,
                                                                    ),
                                                              ),
                                                              onLongPress:
                                                                  provider
                                                                      .enableDragDrop
                                                                  ? null
                                                                  : itemMenu,
                                                              onIconTap:
                                                                  itemCheckboxTap,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                    context,
                                                                    action,
                                                                    item.path,
                                                                  ),
                                                            ),
                                                          ),
                                                        );
                                                      } else {
                                                        // 勾选图标点按：切换单项选中（多选入口已改为左右滑）
                                                        final itemCheckboxTap =
                                                            () {
                                                          WebdavDebugLog.logAlways(
                                                            '[tap] 浏览项勾选图标点按 grid-item',
                                                          );
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          provider
                                                              .toggleSelection(
                                                                item.path,
                                                              );
                                                        };
                                                        // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                        // 多选态把锚点与当前项之间的全部条目加入选中。
                                                        final itemSwipeSelect =
                                                            () {
                                                          WebdavDebugLog.logAlways(
                                                            '[tap] 浏览项滑动选择 grid-item '
                                                            'dragDrop=${provider.enableDragDrop}',
                                                          );
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          provider
                                                              .longPressSelect(
                                                                item.path,
                                                              );
                                                        };
                                                        // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                        final itemMenu = () {
                                                          _activatePane(
                                                            provider,
                                                          );
                                                          if (item.isDirectory) {
                                                            BrowseItemMenu
                                                                .showFolderMenu(
                                                              context,
                                                              folder: item,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                      context,
                                                                      action,
                                                                      item
                                                                          .path),
                                                            );
                                                          } else {
                                                            BrowseItemMenu
                                                                .showFileMenu(
                                                              context,
                                                              file: item,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                      context,
                                                                      action,
                                                                      item
                                                                          .path),
                                                            );
                                                          }
                                                        };
                                                        return _wrapDesktopMouse(
                                                          context,
                                                          provider,
                                                          item,
                                                          DragDropHandler(
                                                            key:
                                                                ValueKey<
                                                                  String
                                                                >(
                                                                  _browseItemKey(
                                                                    item,
                                                                  ),
                                                                ),
                                                            path: item.path,
                                                            isDirectory: false,
                                                            onSwipeSelect:
                                                                itemSwipeSelect,
                                                            onItemMenu:
                                                                itemMenu,
                                                            isRemote:
                                                                item.isRemote,
                                                            remoteItems:
                                                                item.remoteSource !=
                                                                    null
                                                                ? [
                                                                    item.remoteSource!,
                                                                  ]
                                                                : null,
                                                            connection:
                                                                item.isRemote
                                                                ? tab.remoteConnection
                                                                : null,
                                                            child: FileGridItem(
                                                              key:
                                                                  ValueKey<
                                                                    String
                                                                  >(
                                                                    _browseItemKey(
                                                                      item,
                                                                    ),
                                                                  ),
                                                              file: item,
                                                              isSelected:
                                                                  isSelected,
                                                              iconScale: provider
                                                                  .iconScale,
                                                              itemPaddingMultiplier:
                                                                  provider
                                                                      .itemPaddingMultiplier,
                                                              onTap: () => _handleItemTap(
                                                                provider,
                                                                isSelectionMode,
                                                                item.path,
                                                                () => provider
                                                                    .openFile(
                                                                      context,
                                                                      item.path,
                                                                    ),
                                                              ),
                                                              onLongPress:
                                                                  provider
                                                                      .enableDragDrop
                                                                  ? null
                                                                  : itemMenu,
                                                              onIconTap:
                                                                  itemCheckboxTap,
                                                              onAction: (action) =>
                                                                  _handleAction(
                                                                    context,
                                                                    action,
                                                                    item.path,
                                                                  ),
                                                            ),
                                                          ),
                                                        );
                                                      }
                                                    },
                                                    childCount:
                                                        displayFiles.length +
                                                        (showParentDirectory
                                                            ? 1
                                                            : 0),
                                                  ),
                                                );
                                              },
                                            )
                                          : SliverList(
                                              delegate: SliverChildBuilderDelegate(
                                                (context, index) {
                                                  if (showParentDirectory &&
                                                      index == 0) {
                                                    return _buildParentDirectoryItem(
                                                      context,
                                                      provider,
                                                      tab,
                                                      isGrid: false,
                                                    );
                                                  }
                                                  final item =
                                                      displayFiles[index -
                                                          (showParentDirectory
                                                              ? 1
                                                              : 0)];
                                                  final isSelected = tab
                                                      .selectedPaths
                                                      .contains(item.path);
                                                  if (item.isDirectory) {
                                                    return _buildCompactFolderItem(
                                                      context,
                                                      provider,
                                                      item,
                                                      isSelected,
                                                      isSelectionMode,
                                                      tab.remoteConnection,
                                                    );
                                                  } else {
                                                    return _buildCompactFileItem(
                                                      context,
                                                      provider,
                                                      item,
                                                      isSelected,
                                                      isSelectionMode,
                                                      tab.remoteConnection,
                                                      tab.remoteClient,
                                                    );
                                                  }
                                                },
                                                childCount:
                                                    displayFiles.length +
                                                    (showParentDirectory
                                                        ? 1
                                                        : 0),
                                              ),
                                            ),
                                    ),
                                ],
                              );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildCompactFolderItem(
    BuildContext context,
    FileManagerProvider provider,
    FileItemModel folder,
    bool isSelected,
    bool isSelectionMode,
    NetworkConnectionModel? remoteConnection, {
    bool isParentItem = false,
    VoidCallback? onTapOverride,
  }) {
    final theme = Theme.of(context);
    final isHighlighted =
        !isParentItem &&
        (provider.forceHighlightedPaths.contains(folder.path) ||
            (provider.enableFolderHighlight &&
                provider.highlightedPaths.contains(folder.path)));

    // 勾选图标点按：切换单项选中（多选入口已改为左右滑）。
    final itemCheckboxTap = isParentItem
        ? null
        : () {
            _activatePane(provider);
            provider.toggleSelection(folder.path);
          };
    // 左右滑触发多选（MT 管理器式）：非多选态选中本项；多选态范围填充。
    final itemSwipeSelect = isParentItem
        ? null
        : () {
            WebdavDebugLog.logAlways(
              '[tap] 浏览项滑动选择 compact-folder',
            );
            _activatePane(provider);
            provider.longPressSelect(folder.path);
          };
    // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
    final itemMenu = isParentItem
        ? null
        : () {
            _activatePane(provider);
            BrowseItemMenu.showFolderMenu(
              context,
              folder: folder,
              onAction: (action) =>
                  _handleAction(context, action, folder.path),
            );
          };

    return _wrapDesktopMouse(
      context,
      provider,
      folder,
      DragDropHandler(
        key: ValueKey<String>(_browseItemKey(folder)),
        path: folder.path,
        isDirectory: true,
        onSwipeSelect: itemSwipeSelect,
        onItemMenu: itemMenu,
        isRemote: folder.isRemote,
        remoteItems: folder.remoteSource != null
            ? [folder.remoteSource!]
            : null,
        connection: folder.isRemote ? remoteConnection : null,
        tabIndex: widget.tabIndex,
        child: InkWell(
          onTap:
              onTapOverride ??
              () => _handleItemTap(
                provider,
                isSelectionMode,
                folder.path,
                () => _openFolder(provider, folder.path),
              ),
          onLongPress: provider.enableDragDrop ? null : itemMenu,
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.4,
                        )
                      : isHighlighted
                      ? theme.colorScheme.primary.withValues(alpha: 0.05)
                      : Colors.transparent,
                  border: isHighlighted
                      ? Border(
                          left: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 3,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: itemCheckboxTap,
                      child: Stack(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.primary.withValues(
                                      alpha: 0.1,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              isSelected
                                  ? Broken.tick_circle
                                  : FileUtils.getFolderIcon(
                                      provider.folderIconOption,
                                    ),
                              color: isSelected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.primary,
                              size: 16,
                            ),
                          ),
                          if (folder.isRemote &&
                              provider.effectiveShowRemoteCloudBadge)
                            RemoteCloudBadge(size: 9),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Padding(
                        // 右侧为三点按钮预留 20px，避免文字与按钮重叠
                        padding: const EdgeInsets.only(right: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              folder.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              maxLines: provider.adaptiveMultiLineNames ? 3 : 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            // issue #83：只 select 本信息行依赖的 5 个显示设置
                            // （record 相等比较），不再整 provider Consumer，
                            // 无关 notifyListeners 不重建滚动中的全部可见项。
                            Builder(
                              builder: (context) {
                                final settings = context.select(
                                  (FileManagerProvider p) => (
                                    filter: p.filterType,
                                    hideDate: p.hideTimeAndDate,
                                    count: p.showFolderContentsCount,
                                    size: p.showFolderSizes,
                                    use24: p.use24HourFormat,
                                  ),
                                );
                                final provider = context
                                    .read<FileManagerProvider>();
                                final activeFilter = settings.filter;
                                if (activeFilter != FileFilterType.all) {
                                  return FutureBuilder<int>(
                                    future: provider.getMatchingFileCount(
                                      folder.path,
                                      activeFilter,
                                    ),
                                    builder: (context, snapshot) {
                                      final count = snapshot.data ?? 0;
                                      final name = provider.getFilterTypeName(
                                        activeFilter,
                                        count,
                                      );
                                      return Text(
                                        '$count $name',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 10.5,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      );
                                    },
                                  );
                                } else {
                                  final showCount =
                                      provider.showFolderContentsCount;
                                  final showSize = provider.showFolderSizes;
                                  final showDate = !provider.hideTimeAndDate;

                                  if (!showCount && !showSize && !showDate) {
                                    return const SizedBox.shrink();
                                  }

                                  return FutureBuilder<List<int>>(
                                    future: Future.wait([
                                      showCount
                                          ? provider.getFolderItemCount(
                                              folder.path,
                                              isRemote: folder.isRemote,
                                            )
                                          : Future.value(-1),
                                      showSize
                                          ? provider.getFolderSize(
                                              folder.path,
                                              isRemote: folder.isRemote,
                                            )
                                          : Future.value(-1),
                                    ]),
                                    builder: (context, snapshot) {
                                      final data = snapshot.data;
                                      final count =
                                          (data != null && data[0] != -1)
                                          ? data[0]
                                          : null;
                                      final size =
                                          (data != null && data[1] != -1)
                                          ? data[1]
                                          : null;

                                      final parts = <String>[];
                                      if (count != null) {
                                        parts.add(
                                          count == 1
                                              ? L10n.of(context).msg32a1bd25
                                              : L10n.of(context).count4(count),
                                        );
                                      }
                                      if (size != null) {
                                        parts.add(
                                          FileUtils.formatBytes(size, 1),
                                        );
                                      }
                                      if (showDate) {
                                        parts.add(
                                          FileUtils.formatDateCompact(
                                            folder.modified,
                                            use24Hour: provider.use24HourFormat,
                                          ),
                                        );
                                      }

                                      if (parts.isEmpty) {
                                        return const SizedBox.shrink();
                                      }

                                      return Text(
                                        parts.join(' • '),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .textTheme
                                                  .bodySmall
                                                  ?.color
                                                  ?.withValues(alpha: 0.55),
                                              fontSize: 10.5,
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      );
                                    },
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 注意：此处位于 SliverChildBuilderDelegate 的条目构建器内，
              // context 即 SliverList 自身的 context，provider 禁止在此调用
              // context.select（会触发 SliverWithKeepAliveWidget 断言红屏）。
              // 顶层 build 已用 context.watch 整体监听，provider 任何变更都会
              // 重建整个列表，因此这里直接 read 读取当前值即可。
              if (!context.read<FileManagerProvider>().hideActionMenuButtons)
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.more_vert, size: 13),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    onPressed: () {
                      _activatePane(provider);
                      BrowseItemMenu.showFolderMenu(
                        context,
                        folder: folder,
                        onAction: (action) =>
                            _handleAction(context, action, folder.path),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactFileItem(
    BuildContext context,
    FileManagerProvider provider,
    FileItemModel file,
    bool isSelected,
    bool isSelectionMode,
    NetworkConnectionModel? remoteConnection,
    RemoteClient? remoteClient,
  ) {
    final theme = Theme.of(context);
    final isHighlighted =
        provider.forceHighlightedPaths.contains(file.path) ||
        (provider.enableFolderHighlight &&
            provider.highlightedPaths.contains(file.path));
    final displayPath = file.displayPath;
    final iconColor = FileUtils.getColorForFile(displayPath, context);

    // 勾选图标点按：切换单项选中（多选入口已改为左右滑）。
    final itemCheckboxTap = () {
      _activatePane(provider);
      provider.toggleSelection(file.path);
    };
    // 左右滑触发多选（MT 管理器式）：非多选态选中本项；多选态范围填充。
    final itemSwipeSelect = () {
      WebdavDebugLog.logAlways(
        '[tap] 浏览项滑动选择 compact-file',
      );
      _activatePane(provider);
      provider.longPressSelect(file.path);
    };
    // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
    final itemMenu = () {
      _activatePane(provider);
      BrowseItemMenu.showFileMenu(
        context,
        file: file,
        onAction: (action) => _handleAction(context, action, file.path),
      );
    };

    return _wrapDesktopMouse(
      context,
      provider,
      file,
      DragDropHandler(
        key: ValueKey<String>(_browseItemKey(file)),
        path: file.path,
        isDirectory: false,
        onSwipeSelect: itemSwipeSelect,
        onItemMenu: itemMenu,
        isRemote: file.isRemote,
        remoteItems: file.remoteSource != null ? [file.remoteSource!] : null,
        connection: file.isRemote ? remoteConnection : null,
        child: InkWell(
          onTap: () => _handleItemTap(
            provider,
            isSelectionMode,
            file.path,
            () => provider.openFile(context, file.path),
          ),
          onLongPress: provider.enableDragDrop ? null : itemMenu,
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.4,
                        )
                      : isHighlighted
                      ? theme.colorScheme.primary.withValues(alpha: 0.05)
                      : Colors.transparent,
                  border: isHighlighted
                      ? Border(
                          left: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 3,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: itemCheckboxTap,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.colorScheme.primary
                              : iconColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: _CompactMediaThumbnail(
                            file: file,
                            isSelected: isSelected,
                            iconColor: iconColor,
                            remoteClient: remoteClient,
                            connection: file.isRemote ? remoteConnection : null,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Padding(
                        // 右侧为三点按钮预留 20px，避免文字与按钮重叠
                        padding: const EdgeInsets.only(right: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              file.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                              maxLines: provider.adaptiveMultiLineNames ? 3 : 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: [
                                if (!provider.hideTimeAndDate) ...[
                                  Expanded(
                                    child: Text(
                                      FileUtils.formatDateCompact(
                                        file.modified,
                                        use24Hour: provider.use24HourFormat,
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                                ?.withValues(alpha: 0.55),
                                            fontSize: 9,
                                            letterSpacing: -0.2,
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                ],
                                // 双窗口窄面板下「日期 + 文件大小」会顶到右上角
                                // 三点菜单：给大小加弹性收缩与省略号，避免文字
                                // 溢出预留的 20px 与按钮重叠。
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: Text(
                                    FileUtils.formatBytesCompact(file.size, 1),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.textTheme.bodySmall?.color
                                          ?.withValues(alpha: 0.55),
                                      fontSize: 9,
                                      letterSpacing: -0.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // 安装包：在大小后面追加「已安装 / 未安装」标识
                                // （双栏图标只有 24px，放不下图标下方的标识）。
                                if (!file.isEncrypted &&
                                    !file.isRemote &&
                                    FileUtils.isInstallPackage(
                                      displayPath,
                                    )) ...[
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: InstallStatusBadge(
                                      path: file.path,
                                      size: file.size,
                                      modifiedMs:
                                          file.modified.millisecondsSinceEpoch,
                                      compact: true,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 注意：此处位于 SliverChildBuilderDelegate 的条目构建器内，
              // context 即 SliverList 自身的 context，provider 禁止在此调用
              // context.select（会触发 SliverWithKeepAliveWidget 断言红屏）。
              // 顶层 build 已用 context.watch 整体监听，provider 任何变更都会
              // 重建整个列表，因此这里直接 read 读取当前值即可。
              if (!context.read<FileManagerProvider>().hideActionMenuButtons)
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    icon: const Icon(Icons.more_vert, size: 13),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    onPressed: () {
                      _activatePane(provider);
                      BrowseItemMenu.showFileMenu(
                        context,
                        file: file,
                        onAction: (action) =>
                            _handleAction(context, action, file.path),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilterBanner(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    final filter = provider.filterType;
    String label = '';
    IconData icon = Broken.category;
    Color color = theme.colorScheme.primary;

    switch (filter) {
      case FileFilterType.all:
        break;
      case FileFilterType.documents:
        label = L10n.of(context).msg0c36f64f;
        icon = Broken.document;
        color = Colors.blueAccent;
        break;
      case FileFilterType.images:
        label = '仅图片';
        icon = Broken.image;
        color = Colors.purpleAccent;
        break;
      case FileFilterType.audio:
        label = L10n.of(context).msg26b041dd;
        icon = Broken.music;
        color = Colors.greenAccent;
        break;
      case FileFilterType.videos:
        label = '仅视频';
        icon = Broken.video;
        color = Colors.redAccent;
        break;
      case FileFilterType.archives:
        label = L10n.of(context).msge632ba85;
        icon = Broken.archive;
        color = Colors.brown;
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$label Active',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ),
            InkWell(
              onTap: () => provider.toggleHideFoldersInFilter(),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  provider.hideFoldersInFilter
                      ? Broken.folder
                      : Broken.folder_connection,
                  color: color,
                  size: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => provider.setFilterType(FileFilterType.all),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Broken.close_square, color: color, size: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactMediaThumbnail extends StatefulWidget {
  final FileItemModel file;
  final bool isSelected;
  final Color iconColor;
  final RemoteClient? remoteClient;
  final NetworkConnectionModel? connection;

  const _CompactMediaThumbnail({
    required this.file,
    required this.isSelected,
    required this.iconColor,
    this.remoteClient,
    this.connection,
  });

  @override
  State<_CompactMediaThumbnail> createState() => _CompactMediaThumbnailState();
}

class _CompactMediaThumbnailState extends State<_CompactMediaThumbnail> {
  static final Map<String, Uint8List?> _apkIconCache = {};

  // 图标缓存上限：APK 图标每张几 KB~几十 KB，条目数封顶防止极端场景
  // （几万个 APK 的目录）内存无限增长；超限时丢弃最早写入的条目。
  static void _apkIconCachePut(String path, Uint8List? bytes) {
    if (!_apkIconCache.containsKey(path) && _apkIconCache.length >= 500) {
      _apkIconCache.remove(_apkIconCache.keys.first);
    }
    _apkIconCache[path] = bytes;
  }

  Uint8List? _videoThumb;
  Uint8List? _audioThumb;
  Uint8List? _apkIcon;
  Uint8List? _remoteThumb;
  Uint8List? _zipThumb; // zip:// 条目缩略图（图片字节；视频走 _videoThumb）

  /// 远程缩略图取消令牌：widget 滚出可视区域 dispose 时 cancel，队列里
  /// 未执行的任务直接摘掉、已在下载的任务在检查点退出。
  CancelToken? _remoteThumbToken;

  String get _displayPath => widget.file.displayPath;

  @override
  void dispose() {
    // widget 滚出可视区域被销毁时取消进行中的远程缩略图下载，
    // 让带宽全部让给当前可见项（「从上到下依次显示」的关键）。
    _remoteThumbToken?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // 延迟到首帧之后执行，避免缩略图加载中的同步 IO 阻塞 build 阶段。
    // 与 file_grid_item.dart / file_item.dart 的模式保持一致。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // zip:// 条目优先走 zip 缩略图链路（虚拟路径不是真实文件，常规链路拿不到内容）
      if (widget.file.path.startsWith('zip://')) {
        _loadZipThumbnail();
        return;
      }
      // 远程文件优先走远程缩略图加载逻辑（受「远程媒体缩略图」开关控制）
      if (widget.file.isRemote &&
          widget.remoteClient != null &&
          PreferencesService.getRemoteMediaThumbnailPreview()) {
        _loadRemoteThumb();
      } else if (!widget.file.isRemote && FileUtils.isVideo(_displayPath)) {
        _loadVideoThumb();
      } else if (!widget.file.isRemote && FileUtils.isAudio(_displayPath)) {
        _loadAudioThumb();
      } else if (FileUtils.canExtractApkIcon(_displayPath)) {
        _loadApkIcon();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _CompactMediaThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 路径、修改时间或大小任一变化都说明文件内容已变更，必须清掉旧缩略图重新生成。
    // 仅判 path 不够：同名文件被删除重建后 path 不变但内容已变，旧缩略图会错误复用。
    final fileChanged =
        widget.file.path != oldWidget.file.path ||
        widget.file.modified != oldWidget.file.modified ||
        widget.file.size != oldWidget.file.size;
    if (fileChanged) {
      setState(() {
        _videoThumb = null;
        _audioThumb = null;
        _apkIcon = null;
        _remoteThumb = null;
        _zipThumb = null;
      });
      // zip:// 条目优先走 zip 缩略图链路（虚拟路径不是真实文件，常规链路拿不到内容）
      if (widget.file.path.startsWith('zip://')) {
        _loadZipThumbnail();
        return;
      }
      if (widget.file.isRemote &&
          widget.remoteClient != null &&
          PreferencesService.getRemoteMediaThumbnailPreview()) {
        _loadRemoteThumb();
      } else if (!widget.file.isRemote && FileUtils.isVideo(_displayPath)) {
        _loadVideoThumb();
      } else if (!widget.file.isRemote && FileUtils.isAudio(_displayPath)) {
        _loadAudioThumb();
      } else if (FileUtils.canExtractApkIcon(_displayPath)) {
        _loadApkIcon();
      }
    }
  }

  Future<void> _loadRemoteThumb() async {
    if (!mounted) return;
    final client = widget.remoteClient;
    if (client == null) return;
    // 新建取消令牌：widget dispose 时 cancel；本次调用期间所有下载 / 提取
    // 断点都会检查这个令牌。
    final token = CancelToken();
    _remoteThumbToken = token;
    // 远程加密条目 [path] 是密文虚拟路径（cryptremote://…），远程客户端只认后端密文全路径，
    // 故下载必须用 [remoteSource.path]（与 provider 里 download/copy 的统一写法保持一致）。
    final dlPath = widget.file.remoteSource?.path ?? widget.file.path;
    try {
      // 缩略图缓存目录（应用私有 cache/thumbnails/remote）
      final thumbDir = await MediaThumbnailService.getThumbDir();
      // 缓存文件名加入 connection 标识 + modified + size：
      // ① connection 标识区分不同远程连接（路径/修改时间/大小相同也会串图）；
      // ② modified/size 区分同名文件删除重建。
      final thumbName = MediaThumbnailService.remoteThumbName(
        widget.connection?.id,
        widget.file.path,
        widget.file.modified,
        widget.file.size,
      );
      final thumbPath = p.join(thumbDir.path, thumbName);
      final thumbFile = File(thumbPath);

      // 检查缓存
      if (await thumbFile.exists()) {
        final bytes = await thumbFile.readAsBytes();
        if (mounted && bytes.isNotEmpty) {
          if (FileUtils.isVideo(_displayPath)) {
            setState(() => _videoThumb = bytes);
          } else if (FileUtils.isAudio(_displayPath)) {
            setState(() => _audioThumb = bytes);
          } else {
            setState(() => _remoteThumb = bytes);
          }
        }
        return;
      }

      // 下载到临时目录（应用私有 cache/temp，由 MediaThumbnailService 统一管理）
      Directory tempDir = await MediaThumbnailService.getTempDir();

      final ext = FileUtils.effectiveExtensionWithDot(widget.file.name);
      final tempPath = p.join(
        tempDir.path,
        MediaThumbnailService.uniqueTempName(ext),
      );

      // 远程连接已建立
      final isVideo = FileUtils.isVideo(_displayPath);
      final isAudio = FileUtils.isAudio(_displayPath);

      // 视频缩略图：走统一入口（头部探测 + 可选完整下载兜底），列表 / 网格 /
      // 紧凑三处视图共用同一套逻辑，避免行为漂移。
      if (isVideo) {
        final vBytes = await MediaThumbnailService.generateRemoteVideoThumbnail(
          client: client,
          remotePath: dlPath,
          fileSize: widget.file.size,
          ext: ext,
          connection: widget.connection,
          token: token,
        );
        // 提取完成后可能已被取消：不写缓存、不 setState，保持占位图标。
        if (token.isCancelled) return;
        if (vBytes != null && vBytes.length > 20) {
          await thumbFile.writeAsBytes(vBytes);
          if (mounted) setState(() => _videoThumb = vBytes);
        }
        return;
      }

      // 音频只取头部；图片完整下载（统一受串行队列与带宽限速约束）。
      await MediaThumbnailService.downloadThumbnailFile(
        client: client,
        remotePath: dlPath,
        localPath: tempPath,
        fileSize: widget.file.size,
        useRange: isAudio,
        token: token,
      );
      if (token.isCancelled) return;

      // 生成缩略图
      Uint8List? thumbBytes;
      if (isAudio) {
        thumbBytes = await MediaThumbnailService.generateAudioThumbnail(
          tempPath,
        );
        if (thumbBytes != null && thumbBytes.length > 20) {
          await thumbFile.writeAsBytes(thumbBytes);
          if (mounted) setState(() => _audioThumb = thumbBytes);
        }
      } else {
        // 图片：压缩为最长边 512px 的缩略图缓存（解码失败自动回退原图直存）
        final tempFile = File(tempPath);
        if (tempFile.existsSync()) {
          thumbBytes = await MediaThumbnailService.makeImageThumbBytes(
            tempPath,
            thumbPath,
          );
        }
      }

      // 清理临时文件
      try {
        final tempFile = File(tempPath);
        if (tempFile.existsSync()) await tempFile.delete();
      } catch (_) {}

      if (mounted && thumbBytes != null && thumbBytes.isNotEmpty) {
        if (isVideo) {
          setState(() => _videoThumb = thumbBytes);
        } else if (isAudio) {
          setState(() => _audioThumb = thumbBytes);
        } else {
          setState(() => _remoteThumb = thumbBytes);
        }
      }
    } catch (_) {}
  }

  /// 加载 zip:// 条目缩略图（图片/SVG 全支持，视频 ≤50MB）。
  /// 结果写入 [_zipThumb]（图片/SVG）或 [_videoThumb]（视频），失败保持 null。
  Future<void> _loadZipThumbnail() async {
    if (!mounted) return;
    try {
      // 与 build 的显示开关保持一致：媒体预览关闭时跳过解压开销
      if (!context.read<FileManagerProvider>().showMediaPreviews) return;
      final isVid = FileUtils.isVideo(_displayPath);
      final bytes = await ZipThumbnailService.load(
        virtualPath: widget.file.path,
        isVideo: isVid,
        entrySize: widget.file.size,
      );
      if (!mounted || bytes == null || bytes.isEmpty) return;
      setState(() {
        if (isVid) {
          _videoThumb = bytes;
        } else {
          _zipThumb = bytes;
        }
      });
    } catch (_) {}
  }

  Future<void> _loadApkIcon() async {
    final path = widget.file.path;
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
      _apkIconCachePut(path, iconBytes);
      if (mounted && iconBytes != null) {
        setState(() {
          _apkIcon = iconBytes;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadAudioThumb() async {
    if (!mounted) return;
    try {
      final mediaProvider = context.read<MediaProvider>();
      final match = mediaProvider.audios
          .where((s) => s.data == widget.file.path)
          .firstOrNull;
      if (match != null) {
        final artwork = await OnAudioQuery().queryArtwork(
          match.id,
          ArtworkType.AUDIO,
          size: 150,
          quality: 50,
        );
        if (mounted && artwork != null && artwork.isNotEmpty) {
          setState(() {
            _audioThumb = artwork;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadVideoThumb() async {
    if (!mounted) return;
    try {
      // mediaProvider.videos 返回的是 File（文件系统扫描），不是 AssetEntity，
      // 无法用 ThumbnailCache.get(asset)。直接走 PhotoManager 路径匹配 + 原生生成。
      final assetEntities = await PhotoManager.getAssetListRange(
        start: 0,
        end: 1000,
        type: RequestType.video,
      );
      for (final asset in assetEntities) {
        try {
          final assetPath = await asset.originFile.then((f) => f?.path);
          if (assetPath != null &&
              assetPath.toLowerCase() == widget.file.path.toLowerCase()) {
            final thumbData = await asset.thumbnailDataWithSize(
              const ThumbnailSize.square(300),
              quality: 80,
            );
            if (mounted && thumbData != null && thumbData.isNotEmpty) {
              setState(() {
                _videoThumb = thumbData;
              });
              return;
            }
            break;
          }
        } catch (_) {}
      }

      // 回退：文件不在系统相册中（下载目录、NAS 挂载目录等），
      // 直接通过原生 MediaMetadataRetriever 从文件路径生成首帧缩略图。
      final thumbBytes = await MediaThumbnailService.generateVideoThumbnail(
        widget.file.path,
      );
      if (mounted && thumbBytes != null && thumbBytes.isNotEmpty) {
        setState(() {
          _videoThumb = thumbBytes;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final showMediaPreviews = context.select<FileManagerProvider, bool>(
      (p) => p.showMediaPreviews,
    );
    final isImg = FileUtils.isImage(_displayPath);
    final isVid = FileUtils.isVideo(_displayPath);
    final isAud = FileUtils.isAudio(_displayPath);
    final isApk = FileUtils.canExtractApkIcon(_displayPath);

    if (widget.isSelected) {
      return Icon(
        Broken.tick_circle,
        color: Theme.of(context).colorScheme.onPrimary,
        size: 18,
      );
    }

    // 压缩包：显示带格式标签的自定义图标
    if (FileUtils.isArchive(_displayPath)) {
      return ArchiveTypeIcon(
        label: FileUtils.getArchiveTypeLabel(_displayPath),
        color: widget.iconColor,
        iconScale: 18 / 28,
      );
    }

    // 文档：显示带格式标签的自定义图标
    if (FileUtils.isDocument(_displayPath)) {
      return FileTypeIcon(
        icon: FileUtils.getIconForFile(_displayPath),
        label: FileUtils.getDocumentTypeLabel(_displayPath),
        color: widget.iconColor,
        iconScale: 18 / 28,
      );
    }

    if (!showMediaPreviews) {
      // 与单窗口 _noThumbIcon 保持一致：安装包/视频/音频均有类型图标，避免远程等常见格式显示为未知
      if (FileUtils.isInstallPackage(_displayPath)) {
        return FileTypeIcon(
          icon: Icons.android_rounded,
          label: FileUtils.getInstallPackageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isVid) {
        return FileTypeIcon(
          icon: Broken.video,
          label: FileUtils.getVideoTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isAud) {
        return FileTypeIcon(
          icon: Broken.music,
          label: FileUtils.getAudioTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isImg) {
        return FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      return UnknownFileIcon(size: 18);
    }

    // 远程文件缩略图额外受「远程媒体缩略图」开关控制
    final showRemoteThumb =
        !widget.file.isRemote ||
        PreferencesService.getRemoteMediaThumbnailPreview();
    if (!showRemoteThumb) {
      if (FileUtils.isInstallPackage(_displayPath)) {
        return FileTypeIcon(
          icon: Icons.android_rounded,
          label: FileUtils.getInstallPackageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isVid) {
        return FileTypeIcon(
          icon: Broken.video,
          label: FileUtils.getVideoTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isAud) {
        return FileTypeIcon(
          icon: Broken.music,
          label: FileUtils.getAudioTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      if (isImg) {
        return FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        );
      }
      return UnknownFileIcon(size: 18);
    }

    if (isApk && _apkIcon != null) {
      return Image.memory(
        _apkIcon!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 80,
        cacheHeight: 80,
        errorBuilder: (context, error, stackTrace) =>
            Icon(Broken.mobile, color: widget.iconColor, size: 18),
      );
    }

    // 远程文件缩略图（图片/视频/音频）
    if (widget.file.isRemote && _remoteThumb != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _remoteThumb!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: 80,
            cacheHeight: 80,
            errorBuilder: (context, error, stackTrace) =>
                UnknownFileIcon(size: 18),
          ),
        ],
      );
    }

    if (isImg && widget.file.size > 16) {
      // zip:// 条目：用解压出的缩略图字节渲染（SVG 字节也统一走 Image.memory，
      // 解码失败由 errorBuilder 回退类型图标）
      if (_zipThumb != null) {
        return Image.memory(
          _zipThumb!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 80,
          cacheHeight: 80,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: 18 / 28,
          ),
        );
      }
      if (_displayPath.toLowerCase().endsWith('.avif')) {
        return AvifImage.file(
          File(widget.file.path),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: 18 / 28,
          ),
        );
      }
      return Image(
        image: imageProviderForFile(File(widget.file.path), cacheWidth: 80),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: 18 / 28,
        ),
      );
    }

    if (isVid && _videoThumb != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _videoThumb!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: 80,
            cacheHeight: 80,
            errorBuilder: (context, error, stackTrace) =>
                Icon(Broken.video, color: widget.iconColor, size: 18),
          ),
        ],
      );
    }

    if (isAud && _audioThumb != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(
            _audioThumb!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            cacheWidth: 80,
            cacheHeight: 80,
            errorBuilder: (context, error, stackTrace) =>
                Icon(Broken.music, color: widget.iconColor, size: 18),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(Broken.music, color: Colors.white, size: 10),
            ),
          ),
        ],
      );
    }

    return Icon(
      FileUtils.getIconForFile(_displayPath),
      color: widget.iconColor,
      size: 18,
    );
  }
}
