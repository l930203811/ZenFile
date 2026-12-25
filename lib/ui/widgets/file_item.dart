import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/network_connection_model.dart';
import '../../services/heif_image_provider.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../models/file_item_model.dart';
import '../../core/utils.dart';
import '../../core/restricted_path_variant.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../services/pin_service.dart';
import '../../services/app_manager_service.dart';
import '../../services/preferences_service.dart';
import '../../services/media_thumbnail_service.dart';
import '../../services/zip_thumbnail_service.dart';
import '../screens/audio_player/audio_artwork_widget.dart';
import '../../providers/media_provider.dart';
import '../../providers/file_manager_provider.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'browse_item_menu.dart';
import 'archive_type_icon.dart';
import 'file_type_icon.dart';
import 'unknown_file_icon.dart';
import 'remote_cloud_badge.dart';
import 'install_status_badge.dart';
import 'liquid_pressable.dart';

// SVG 缩略图缓存
class FileItem extends StatelessWidget {
  final FileItemModel file;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onIconTap;
  final Function(String) onAction;
  final bool isSelected;
  final double iconScale;
  final double itemPaddingMultiplier;
  final bool showShowInLocationOption;
  final bool showOpenWithOption;
  // 是否渲染右上角「更多操作」按钮。文件选择器（InternalFilePickerScreen）
  // 复用本组件时传 false —— 选择器没有重命名/删除/设为首页这些操作。
  final bool showActionMenu;
  final NetworkConnectionModel? connection;

  const FileItem({
    super.key,
    required this.file,
    required this.onTap,
    this.onLongPress,
    this.onIconTap,
    required this.onAction,
    this.isSelected = false,
    this.iconScale = 1.0,
    this.itemPaddingMultiplier = 1.0,
    this.showShowInLocationOption = false,
    this.showOpenWithOption = false,
    this.showActionMenu = true,
    this.connection,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPath = file.displayPath;
    final iconColor = FileUtils.getColorForFile(displayPath, context);
    // showActionMenu=false（文件选择器复用本组件）时与用户设置
    // hideActionMenuButtons 等价：不渲染「更多」按钮，改显示右侧信息区。
    final hideActionMenu =
        !showActionMenu ||
        context.select<FileManagerProvider, bool>(
          (p) => p.hideActionMenuButtons,
        );

    final isHighlighted = context.select<FileManagerProvider, bool>(
      (p) =>
          p.forceHighlightedPaths.contains(file.path) ||
          (p.enableFolderHighlight && p.highlightedPaths.contains(file.path)),
    );

    final cardMargin = EdgeInsets.symmetric(
      horizontal: (16 * itemPaddingMultiplier).clamp(4.0, 32.0),
      vertical: (4 * itemPaddingMultiplier).clamp(-4.0, 16.0),
    );

    final child = Card(
      margin: cardMargin,
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
          : theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.dividerColor.withValues(alpha: 0.1),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.all(
                (12.0 * itemPaddingMultiplier).clamp(4.0, 24.0),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: onIconTap ?? onLongPress,
                        child: Stack(
                          children: [
                            Container(
                              // 与分类页列表缩略图统一 4:3 比例（48×36），
                              // 避免正方形裁掉画面两侧。
                              width: 48 * iconScale,
                              height: 36 * iconScale,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : iconColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: MediaThumbnail(
                                  file: file,
                                  iconScale: iconScale,
                                  isSelected: isSelected,
                                  iconColor: iconColor,
                                  connection: connection,
                                ),
                              ),
                            ),
                            if (file.isRemote &&
                                context.select<FileManagerProvider, bool>(
                                  (p) => p.effectiveShowRemoteCloudBadge,
                                ))
                              RemoteCloudBadge(
                                size: 12 * (1 + (iconScale - 1) * 0.3),
                              ),
                            if (file.isEncrypted)
                              Positioned(
                                left: 0,
                                top: 0,
                                child: Container(
                                  padding: EdgeInsets.all(
                                    2 * (1 + (iconScale - 1) * 0.3),
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(12),
                                      bottomRight: Radius.circular(8),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.lock,
                                    size: 10 * (1 + (iconScale - 1) * 0.3),
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // 安装包：图标正下方显示「已安装 / 未安装」标识。
                      // 加密文件读不到包内容、远程文件无法本地解析，故都跳过。
                      if (!file.isEncrypted &&
                          !file.isRemote &&
                          FileUtils.isInstallPackage(displayPath)) ...[
                        const SizedBox(height: 4),
                        InstallStatusBadge(
                          path: file.path,
                          size: file.size,
                          modifiedMs: file.modified.millisecondsSinceEpoch,
                          scale: iconScale,
                          maxWidth: 48 * iconScale,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (PinService.isPinned(file.path)) ...[
                              Icon(
                                Icons.push_pin_rounded,
                                size: 14 * (1 + (iconScale - 1) * 0.3),
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Expanded(
                              child: Text(
                                file.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15 * (1 + (iconScale - 1) * 0.3),
                                ),
                                maxLines:
                                    context.select<FileManagerProvider, bool>(
                                      (p) => p.adaptiveMultiLineNames,
                                    )
                                    ? 3
                                    : 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // issue #83：只依赖这两个显示设置（select），不再整
                        // provider Consumer——选中/进度等任何 notifyListeners
                        // 都会让滚动中的全部可见项重建，低端机明显掉帧。
                        Builder(
                          builder: (context) {
                            final hideTimeAndDate = context
                                .select<FileManagerProvider, bool>(
                                  (p) => p.hideTimeAndDate,
                                );
                            final use24Hour = context
                                .select<FileManagerProvider, bool>(
                                  (p) => p.use24HourFormat,
                                );
                            return Row(
                              children: [
                                if (!hideTimeAndDate) ...[
                                  Expanded(
                                    child: Text(
                                      FileUtils.formatDateShort(
                                        file.modified,
                                        use24Hour: use24Hour,
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .textTheme
                                                .bodySmall
                                                ?.color
                                                ?.withValues(alpha: 0.6),
                                          ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                // 双窗口窄面板下日期(Expanded) + 文件大小会挤到
                                // 右上角三点菜单上；给大小加弹性收缩与省略号，
                                // 避免文字溢出预留区与菜单重叠。
                                Flexible(
                                  child: Text(
                                    FileUtils.formatBytes(file.size, 2),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.textTheme.bodySmall?.color
                                          ?.withValues(alpha: 0.6),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  if (!hideActionMenu)
                    const SizedBox(width: 32)
                  else
                    _TrailingInfoWidget(
                      isFolder: file.isDirectory,
                      item: file,
                      iconScale: iconScale,
                    ),
                ],
              ),
            ),
            if (!hideActionMenu)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.more_vert, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: () {
                    BrowseItemMenu.showFileMenu(
                      context,
                      file: file,
                      onAction: onAction,
                      showInLocation: showShowInLocationOption,
                      openWith: showOpenWithOption,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );

    return LiquidPressable(
      pressScale: 1.02,
      child: Stack(
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 500),
                opacity: isHighlighted ? 1.0 : 0.0,
                child: Container(
                  margin: cardMargin,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MediaThumbnail extends StatefulWidget {
  final FileItemModel file;
  final double iconScale;
  final bool isSelected;
  final Color iconColor;
  final NetworkConnectionModel? connection;

  const MediaThumbnail({
    required this.file,
    required this.iconScale,
    required this.isSelected,
    required this.iconColor,
    this.connection,
  });

  @override
  State<MediaThumbnail> createState() => _MediaThumbnailState();
}

class _MediaThumbnailState extends State<MediaThumbnail> {
  static final Map<String, Uint8List?> _apkIconCache = {};

  // 图标缓存上限：APK 图标每张几 KB~几十 KB，条目数封顶防止极端场景
  // （几万个 APK 的目录）内存无限增长；超限时丢弃最早写入的条目。
  static void _apkIconCachePut(String path, Uint8List? bytes) {
    if (!_apkIconCache.containsKey(path) && _apkIconCache.length >= 500) {
      _apkIconCache.remove(_apkIconCache.keys.first);
    }
    _apkIconCache[path] = bytes;
  }

  /// 受限目录文件在 app 进程里可实读的路径（见 resolveReadablePath）。
  /// 异步解析，解析完成后 setState 让图片缩略图用变体路径重建。
  String _readablePath = '';
  Future<String> _readablePathFuture = Future.value('');

  /// 准备可实读路径：零宽通道/普通路径立即放行，干净受限路径异步探测变体。
  void _prepareReadablePath() {
    _readablePath = '';
    final future = resolveReadablePath(widget.file.path);
    _readablePathFuture = future;
    future.then((resolved) {
      // 文件快速切换时丢弃旧 future 的结果，避免覆盖新路径。
      if (!mounted || _readablePathFuture != future) return;
      if (resolved != _readablePath) {
        setState(() => _readablePath = resolved);
      }
    });
  }

  /// 图标/缩略图实际读取用的路径（干净受限路径会被换成可实读变体）。
  String get _readPath =>
      _readablePath.isEmpty ? widget.file.path : _readablePath;

  Uint8List? _videoThumb;
  Uint8List? _audioThumb;
  Uint8List? _apkIcon;
  Uint8List? _remoteThumb; // 远程文件缩略图
  Uint8List? _zipThumb; // zip:// 条目缩略图（图片/SVG 原始字节；视频走 _videoThumb）

  /// 远程缩略图取消令牌：widget 滚出可视区域 dispose 时 cancel，队列里
  /// 未执行的任务直接摘掉、已在下载的任务在检查点退出。这是「从上到下
  /// 依次显示」的关键——快速滚动时上面不可见的项立即取消，带宽全部让给
  /// 当前可见项。每次 [_loadRemoteThumbnail] 前新建一个，dispose 时统一 cancel。
  CancelToken? _remoteThumbToken;

  /// 用于图标/类型判断的显示路径（远程加密时用解密后的真实文件名）。
  String get _displayPath => widget.file.displayPath;

  @override
  void initState() {
    super.initState();
    // 延迟到第一帧后执行，以便获取 context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prepareReadablePath();
      // zip:// 条目优先走 zip 缩略图链路（虚拟路径不是真实文件，常规链路拿不到内容）
      if (widget.file.path.startsWith('zip://')) {
        _loadZipThumbnail();
        return;
      }
      // 远程文件优先处理
      if (widget.file.isRemote &&
          PreferencesService.getRemoteMediaThumbnailPreview()) {
        _loadRemoteThumbnail();
        return;
      }
      if (FileUtils.isVideo(_displayPath)) {
        _loadVideoThumb();
      } else if (FileUtils.isAudio(_displayPath)) {
        _loadAudioThumb();
      } else if (FileUtils.canExtractApkIcon(_displayPath)) {
        _loadApkIcon();
      } else if (FileUtils.isSvg(_displayPath)) {
        // SVG 本地文件无需预加载，SvgPicture.file 会直接渲染
        // 但远程 SVG 需要在 _loadRemoteThumbnail 中下载字节
      }
    });
  }

  @override
  void didUpdateWidget(covariant MediaThumbnail oldWidget) {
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
      _prepareReadablePath();
      // zip:// 条目优先走 zip 缩略图链路（虚拟路径不是真实文件，常规链路拿不到内容）
      if (widget.file.path.startsWith('zip://')) {
        _loadZipThumbnail();
        return;
      }
      // 远程文件优先处理
      if (widget.file.isRemote &&
          PreferencesService.getRemoteMediaThumbnailPreview()) {
        _loadRemoteThumbnail();
        return;
      }
      if (FileUtils.isVideo(_displayPath)) {
        _loadVideoThumb();
      } else if (FileUtils.isAudio(_displayPath)) {
        _loadAudioThumb();
      } else if (FileUtils.canExtractApkIcon(_displayPath)) {
        _loadApkIcon();
      } else if (FileUtils.isSvg(_displayPath)) {
        // SVG 本地文件无需预加载，SvgPicture.file 会直接渲染
      }
    }
  }

  @override
  void dispose() {
    // widget 滚出可视区域被销毁时取消进行中的远程缩略图下载：
    // 队列里未执行的任务直接摘掉、已在下载的任务在检查点退出。
    // 这是「从上到下依次显示」的关键——快速滚动时上面不可见的项立即取消，
    // 带宽全部让给当前可见项。
    _remoteThumbToken?.cancel();
    super.dispose();
  }

  /// 加载远程文件缩略图
  Future<void> _loadRemoteThumbnail() async {
    if (!mounted) return;
    // 尊重「远程媒体缩略图」开关：关闭后不再发起任何远程缩略图下载
    if (!PreferencesService.getRemoteMediaThumbnailPreview()) return;
    // 新建取消令牌：widget dispose 时 cancel；本次调用期间所有下载 / 提取
    // 断点都会检查这个令牌。
    final token = CancelToken();
    _remoteThumbToken = token;
    try {
      final remoteSource = widget.file.remoteSource;
      if (remoteSource == null) return;
      // 远程加密条目 [path] 是密文虚拟路径（cryptremote://…），远程客户端只认后端密文全路径，
      // 故下载必须用 [remoteSource.path]（与 provider 里 download/copy 的统一写法保持一致）。
      final dlPath = remoteSource.path;

      // 从 widget 树获取 remoteClient
      final provider = context.read<FileManagerProvider>();
      final activeTab = provider.activeTab;
      if (activeTab.remoteClient == null) return;

      final client = activeTab.remoteClient!;

      // 构造缩略图缓存路径（已迁移至 .nomedia 下，避免被媒体库索引）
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

      try {
        final isVideo = FileUtils.isVideo(_displayPath);
        final isAudio = FileUtils.isAudio(_displayPath);

        // 视频缩略图：走统一入口（头部探测 + 可选完整下载兜底），列表 / 网格 /
        // 紧凑三处视图共用同一套逻辑，避免行为漂移。
        if (isVideo) {
          final thumbBytes =
              await MediaThumbnailService.generateRemoteVideoThumbnail(
                client: client,
                remotePath: dlPath,
                fileSize: widget.file.size,
                ext: ext,
                connection: widget.connection,
                token: token,
              );
          // 提取完成后可能已被取消：不写缓存、不 setState，保持占位图标。
          if (token.isCancelled) return;
          if (thumbBytes != null && thumbBytes.isNotEmpty) {
            await thumbFile.writeAsBytes(thumbBytes, flush: true);
            if (mounted) setState(() => _videoThumb = thumbBytes);
          }
          return;
        }

        // 图片/SVG 完整下载；音频只取头部（内嵌封面通常在前几 KB~几 MB）。
        await MediaThumbnailService.downloadThumbnailFile(
          client: client,
          remotePath: dlPath,
          localPath: tempPath,
          fileSize: widget.file.size,
          useRange: isAudio,
          token: token,
        );
        if (token.isCancelled) return;

        // SVG 文件：读取字节内容用于 SvgPicture.memory 渲染
        if (ext == '.svg') {
          final bytes = await File(tempPath).readAsBytes();
          if (mounted && bytes.isNotEmpty) {
            setState(() => _remoteThumb = bytes);
          }
          return;
        }

        // 图片：压缩为最长边 512px 的缩略图缓存。
        // 原图直存会让缓存膨胀到原图大小且二次打开读取/解码慢；
        // 解码失败（HEIC/超大/损坏）时自动回退原图直存，功能不降级。
        if ([
          '.jpg',
          '.jpeg',
          '.png',
          '.gif',
          '.webp',
          '.bmp',
          '.heic',
        ].contains(ext)) {
          // 超大图片（>8MB）不自动下载缩略图：完整下载原图太慢，会占住
          // 全局队列把整屏缩略图拖到超时。列表保留占位图标，点击预览时才
          // 完整下载原图。
          if (widget.file.size > MediaThumbnailService.kRemoteThumbMaxBytes) {
            return;
          }
          final bytes = await MediaThumbnailService.makeImageThumbBytes(
            tempPath,
            thumbPath,
          );
          if (mounted && bytes.isNotEmpty) {
            setState(() => _remoteThumb = bytes);
          }
          return;
        } else if (isAudio) {
          // 音频缩略图：通过原生 MediaMetadataRetriever 提取内嵌封面
          final thumbBytes = await MediaThumbnailService.generateAudioThumbnail(
            tempPath,
          );
          if (thumbBytes != null && thumbBytes.isNotEmpty) {
            await thumbFile.writeAsBytes(thumbBytes, flush: true);
            if (mounted) setState(() => _audioThumb = thumbBytes);
          }
        }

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
        }
      } finally {
        // 清理临时文件
        try {
          await File(tempPath).delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('远程缩略图加载失败: $e');
    }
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
      // 变体路径解析可能尚未完成，等它结束后再取可实读路径。
      await _readablePathFuture;
      final iconBytes = await AppManagerService.getApkIcon(_readPath);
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
    final path = widget.file.path;
    try {
      final mediaProvider = context.read<MediaProvider>();
      // O(1) 路径查表（此前 where().firstOrNull 每项全表扫描，O(n²)）
      final match = mediaProvider.audioByPath(path);
      if (match != null) {
        final artwork = await OnAudioQuery().queryArtwork(
          match.id,
          ArtworkType.AUDIO,
          size: 200,
          quality: 60,
        );
        if (mounted && artwork != null && artwork.isNotEmpty) {
          setState(() {
            _audioThumb = artwork;
          });
          return;
        }
      }
    } catch (_) {}

    // 兜底：媒体库没有封面（未收录媒体库 / 该文件被系统按路径匹配不到 / FLAC、OGG
    // 等 queryArtwork 取不到内嵌图）时，直接按文件路径解析内嵌封面（PICTURE 块 /
    // ID3 APIC），与分类页 _AudioListArtwork 同源。文件选择器聚合视图里的音频尤其
    // 依赖这条链路——那些文件可能根本不在媒体库里。
    if (!mounted || path.isEmpty || path.startsWith('remote://')) return;
    try {
      final embedded = await AudioArtworkCache.getArtworkByPath(path);
      if (mounted && embedded != null && embedded.isNotEmpty) {
        setState(() => _audioThumb = embedded);
      }
    } catch (_) {}
  }

  Future<void> _loadVideoThumb() async {
    // mediaProvider.videos 返回的是 File（文件系统扫描），不是 AssetEntity，
    // 无法用 ThumbnailCache.get(asset) 获取缩略图。直接走路径匹配 + 原生生成。
    await _loadVideoThumbFromFile();
  }

  /// 直接从视频文件路径生成缩略图
  /// 不依赖系统媒体库/相册（相册只收录 DCIM/Movies 等目录，下载目录、NAS 挂载
  /// 目录等不在相册中的视频通过此回退生成缩略图）。
  Future<void> _loadVideoThumbFromFile() async {
    if (!mounted) return;
    try {
      final cleanPath = widget.file.path;
      // 变体路径解析可能尚未完成，等它结束后再取可实读路径。
      await _readablePathFuture;
      final readPath = _readPath;
      final file = File(readPath);
      if (!await file.exists()) return;

      // 原生通道优先：它先读视频容器内嵌封面（MP4 covr / MKV EBML 附件），
      // 没有封面才回退取帧。系统相册缩略图（photo_manager/MediaStore）不认
      // 内嵌封面，过去先取它会 early-return，导致浏览页始终显示首帧而不是
      // v3.9.1 已修好的元数据海报（分类页走的正是原生通道）。
      final thumbBytes = await MediaThumbnailService.generateVideoThumbnail(
        readPath,
      );
      if (mounted && thumbBytes != null && thumbBytes.isNotEmpty) {
        setState(() => _videoThumb = thumbBytes);
        return;
      }

      // 回退：原生解码失败（受限路径/损坏容器）再用系统相册缩略图。
      // 共享 AssetEntity 查询（全局一次、按路径命中），避免每个瓦片各自
      // getAssetListRange 打满 native 媒体线程。
      final matchedAsset = await MediaProvider.getVideoAssetByPath(cleanPath);
      if (matchedAsset != null) {
        final thumbData = await MediaProvider.runBoundedThumb(
          () => matchedAsset.thumbnailDataWithSize(
            const ThumbnailSize.square(300),
            quality: 80,
          ),
        );
        if (mounted && thumbData != null && thumbData.isNotEmpty) {
          setState(() => _videoThumb = thumbData);
        }
      }
    } catch (_) {}
  }

  /// 无缩略图时的兜底图标：图标在上、格式标签在下（与压缩包/文档一致的参考设计）。
  /// 安装包用安卓机器人图标；图片/视频/音频用各自类型图标并标注格式。
  Widget _noThumbIcon() {
    final path = _displayPath;
    final color = widget.iconColor;
    final scale = widget.iconScale;
    if (FileUtils.isInstallPackage(path)) {
      return FileTypeIcon(
        icon: Icons.android_rounded,
        label: FileUtils.getInstallPackageTypeLabel(path),
        color: color,
        iconScale: scale,
      );
    }
    if (FileUtils.isVideo(path)) {
      return FileTypeIcon(
        icon: Broken.video,
        label: FileUtils.getVideoTypeLabel(path),
        color: color,
        iconScale: scale,
      );
    }
    if (FileUtils.isAudio(path)) {
      return FileTypeIcon(
        icon: Broken.music,
        label: FileUtils.getAudioTypeLabel(path),
        color: color,
        iconScale: scale,
      );
    }
    if (FileUtils.isImage(path)) {
      return FileTypeIcon(
        icon: Broken.image,
        label: FileUtils.getImageTypeLabel(path),
        color: color,
        iconScale: scale,
      );
    }
    // 未知格式：灰色文件图标 + 中间问号
    return UnknownFileIcon(size: 28 * scale);
  }

  @override
  Widget build(BuildContext context) {
    final showMediaPreviews =
        context.select<FileManagerProvider, bool>((p) => p.showMediaPreviews) &&
        // 远程文件额外受「远程媒体缩略图」开关控制
        (!widget.file.isRemote ||
            PreferencesService.getRemoteMediaThumbnailPreview());
    final isImg = FileUtils.isImage(_displayPath);
    final isVid = FileUtils.isVideo(_displayPath);
    final isAud = FileUtils.isAudio(_displayPath);
    final isApk = FileUtils.canExtractApkIcon(_displayPath);
    // 受限目录（Shizuku/root 通道）返回干净路径，app 进程实读会被 FUSE 拦截；
    // 用可实读变体路径渲染缩略图，普通路径/零宽通道原样。
    final readPath = _readPath;

    if (widget.isSelected) {
      return Icon(
        Broken.tick_circle,
        color: Theme.of(context).colorScheme.onPrimary,
        size: 28 * widget.iconScale,
      );
    }

    // 压缩包：显示带格式标签的自定义图标
    if (FileUtils.isArchive(_displayPath)) {
      return ArchiveTypeIcon(
        label: FileUtils.getArchiveTypeLabel(_displayPath),
        color: widget.iconColor,
        iconScale: widget.iconScale,
      );
    }

    // 文档：显示带格式标签的自定义图标
    if (FileUtils.isDocument(_displayPath)) {
      return FileTypeIcon(
        icon: FileUtils.getIconForFile(_displayPath),
        label: FileUtils.getDocumentTypeLabel(_displayPath),
        color: widget.iconColor,
        iconScale: widget.iconScale,
      );
    }

    if (!showMediaPreviews) {
      if (isImg) {
        return FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: widget.iconScale,
        );
      }
      return _noThumbIcon();
    }

    if (isApk && _apkIcon != null) {
      return Image.memory(
        _apkIcon!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 160,
        cacheHeight: 160,
        errorBuilder: (context, error, stackTrace) => _noThumbIcon(),
      );
    }

    if (isImg && widget.file.size > 16) {
      // zip:// 条目：图片用解压出的缩略图字节，SVG 用原始字节渲染
      if (_zipThumb != null) {
        if (FileUtils.isSvg(_displayPath)) {
          return SvgPicture.memory(
            _zipThumb!,
            fit: BoxFit.cover,
            placeholderBuilder: (context) => FileTypeIcon(
              icon: Broken.image,
              label: FileUtils.getImageTypeLabel(_displayPath),
              color: widget.iconColor,
              iconScale: widget.iconScale,
            ),
          );
        }
        return Image.memory(
          _zipThumb!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 160,
          cacheHeight: 160,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          ),
        );
      }
      // SVG 需要特殊处理（支持本地和远程）
      if (FileUtils.isSvg(_displayPath)) {
        // 远程 SVG 使用已下载的缓存字节
        if (widget.file.isRemote && _remoteThumb != null) {
          return SvgPicture.memory(
            _remoteThumb!,
            fit: BoxFit.cover,
            placeholderBuilder: (context) => FileTypeIcon(
              icon: Broken.image,
              label: FileUtils.getImageTypeLabel(_displayPath),
              color: widget.iconColor,
              iconScale: widget.iconScale,
            ),
          );
        }
        // zip:// 虚拟路径不是真实文件，SvgPicture.file 内部 File.readAsBytesSync
        // 会抛 PathNotFoundException（#112 崩溃报告：zip 内 svg 加载）。
        // _zipThumb 尚未解出 / 解压失败时先占位，解压成功后 setState 自动重渲染。
        if (readPath.startsWith('zip://')) {
          return FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          );
        }
        return SvgPicture.file(
          File(readPath),
          fit: BoxFit.cover,
          placeholderBuilder: (context) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          ),
        );
      }
      if (_displayPath.toLowerCase().endsWith('.avif')) {
        return AvifImage.file(
          File(readPath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          ),
        );
      }
      // 远程图片优先使用已下载的缩略图缓存
      if (widget.file.isRemote && _remoteThumb != null) {
        return Image.memory(
          _remoteThumb!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: 160,
          cacheHeight: 160,
          errorBuilder: (context, error, stackTrace) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          ),
        );
      }
      return Image(
        image: imageProviderForFile(File(readPath), cacheWidth: 160),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: widget.iconScale,
        ),
      );
    }

    // SVG 文件（当 isImg 返回 false 时的兜底处理）
    if (FileUtils.isSvg(_displayPath)) {
      if (widget.file.isRemote && _remoteThumb != null) {
        return SvgPicture.memory(
          _remoteThumb!,
          fit: BoxFit.cover,
          placeholderBuilder: (context) => FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          ),
        );
      }
      // zip:// 虚拟路径不是真实文件，SvgPicture.file 会抛
      // PathNotFoundException（#112 崩溃报告），占位等待 _zipThumb。
      if (readPath.startsWith('zip://')) {
        return FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: widget.iconScale,
        );
      }
      return SvgPicture.file(
        File(readPath),
        fit: BoxFit.cover,
        placeholderBuilder: (context) => FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: widget.iconScale,
        ),
      );
    }

    if (isVid && _videoThumb != null) {
      // 完整显示视频缩略图，不在中心叠加视频图标（观感更干净）
      return Image.memory(
        _videoThumb!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 160,
        cacheHeight: 160,
        errorBuilder: (context, error, stackTrace) => Icon(
          Broken.video,
          color: widget.iconColor,
          size: 28 * widget.iconScale,
        ),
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
            cacheWidth: 160,
            cacheHeight: 160,
            errorBuilder: (context, error, stackTrace) => Icon(
              Broken.music,
              color: widget.iconColor,
              size: 28 * widget.iconScale,
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Broken.music,
                color: Colors.white,
                size: 16 * widget.iconScale,
              ),
            ),
          ),
        ],
      );
    }

    // 远程文件缩略图（图片类型）
    if (_remoteThumb != null) {
      return Image.memory(
        _remoteThumb!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 160,
        cacheHeight: 160,
        errorBuilder: (context, error, stackTrace) => Icon(
          FileUtils.isVideo(_displayPath) ? Broken.video : Broken.image,
          color: widget.iconColor,
          size: 28 * widget.iconScale,
        ),
      );
    }

    return _noThumbIcon();
  }
}

class _TrailingInfoWidget extends StatelessWidget {
  final bool isFolder;
  final FileItemModel item;
  final double iconScale;

  const _TrailingInfoWidget({
    required this.isFolder,
    required this.item,
    required this.iconScale,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // issue #83：只 select 依赖的 3 个设置，不整 provider watch——
    // 常见路径（未隐藏操作按钮）直接 shrink，选中/进度等通知不再
    // 触发每个列表项的这层重建。
    final settings = context.select(
      (FileManagerProvider p) => (
        hideMenu: p.hideActionMenuButtons,
        option: p.trailingInfoType,
        use24: p.use24HourFormat,
      ),
    );
    if (!settings.hideMenu) return const SizedBox.shrink();

    final option = settings.option;
    if (option == 'none') return const SizedBox.shrink();
    final provider = context.read<FileManagerProvider>();

    if (option == 'dateTime') {
      return Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: Text(
          FileUtils.formatDate(item.modified, use24Hour: settings.use24),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.5),
            fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
          ),
        ),
      );
    }

    if (option == 'sizeAndCount') {
      if (!isFolder) {
        return Padding(
          padding: const EdgeInsets.only(left: 8.0),
          child: Text(
            FileUtils.formatBytes(item.size, 1),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.5),
              fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
            ),
          ),
        );
      } else {
        return FutureBuilder<int>(
          future: provider.getFolderItemCount(item.path),
          builder: (context, snapshot) {
            final count = snapshot.data;
            String label = '...';
            if (count != null && count >= 0) {
              label = count == 1 ? '1 项' : '{count} 项';
            }
            return Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withValues(
                    alpha: 0.5,
                  ),
                  fontSize: 12.0 * (1 + (iconScale - 1) * 0.3),
                ),
              ),
            );
          },
        );
      }
    }

    return const SizedBox.shrink();
  }
}
