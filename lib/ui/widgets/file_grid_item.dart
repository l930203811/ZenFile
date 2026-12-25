import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/network_connection_model.dart';
import '../../services/heif_image_provider.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../../models/file_item_model.dart';
import '../../core/utils.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../services/pin_service.dart';
import '../../services/app_manager_service.dart';
import '../../services/preferences_service.dart';
import '../../services/media_thumbnail_service.dart';
import '../../services/zip_thumbnail_service.dart';
import '../../providers/media_provider.dart';
import '../../providers/file_manager_provider.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:photo_manager/photo_manager.dart';
import '../screens/audio_player/audio_artwork_widget.dart';
import 'browse_item_menu.dart';
import 'archive_type_icon.dart';
import 'file_type_icon.dart';
import 'unknown_file_icon.dart';
import 'remote_cloud_badge.dart';
import 'install_status_badge.dart';
import 'liquid_pressable.dart';

class FileGridItem extends StatelessWidget {
  final FileItemModel file;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onIconTap;
  final Function(String) onAction;
  final bool isSelected;
  final double iconScale;
  final double itemPaddingMultiplier;
  // 是否渲染右上角「更多操作」按钮。文件选择器（InternalFilePickerScreen）
  // 复用本组件时传 false —— 选择器没有重命名/删除/设为首页这些操作。
  final bool showActionMenu;
  final NetworkConnectionModel? connection;

  const FileGridItem({
    super.key,
    required this.file,
    required this.onTap,
    this.onLongPress,
    this.onIconTap,
    required this.onAction,
    this.isSelected = false,
    this.iconScale = 1.0,
    this.itemPaddingMultiplier = 1.0,
    this.showActionMenu = true,
    this.connection,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPath = file.displayPath;
    final iconColor = FileUtils.getColorForFile(displayPath, context);
    // GitHub issue #116：网格图标/缩略图框与文件夹共用 FileUtils 统一口径；
    // 宽度铺满卡片、高度收窄，给下方文件名/日期留出更多空间。
    final thumbBoxHeight = FileUtils.gridIconBoxHeight(iconScale);
    final thumbIconScale = FileUtils.gridIconScale(iconScale);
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

    final child = Card(
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
          : theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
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
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Align(
              // GitHub issue #116：图标框固定靠卡片顶部，与内容长短无关，
              // 避免标题短的项居中、标题长的项靠顶而参差不齐。
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (8.0 * itemPaddingMultiplier).clamp(2.0, 16.0),
                    vertical: (8.0 * itemPaddingMultiplier).clamp(2.0, 16.0),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: onIconTap ?? onLongPress,
                            child: Stack(
                              children: [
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
                                          topLeft: Radius.circular(16),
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
                                Container(
                                  width: double.infinity,
                                  height: thumbBoxHeight,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : iconColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: _MediaThumbnail(
                                      file: file,
                                      iconScale: thumbIconScale,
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
                              ],
                            ),
                          ),
                          // 安装包：图标正下方显示「已安装 / 未安装」标识。
                          if (!file.isEncrypted &&
                              !file.isRemote &&
                              FileUtils.isInstallPackage(displayPath)) ...[
                            const SizedBox(height: 3),
                            InstallStatusBadge(
                              path: file.path,
                              size: file.size,
                              modifiedMs: file.modified.millisecondsSinceEpoch,
                              scale: iconScale,
                              maxWidth: double.infinity,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (PinService.isPinned(file.path)) ...[
                            Icon(
                              Icons.push_pin_rounded,
                              size: 12 * (1 + (iconScale - 1) * 0.3),
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              file.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5 * (1 + (iconScale - 1) * 0.3),
                              ),
                              textAlign: TextAlign.center,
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
                      Text(
                        FileUtils.formatBytes(file.size, 1),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isSelected)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Broken.tick_circle,
                    size: 16,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              )
            else if (PinService.isPinned(file.path))
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.push_pin_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            if (!isSelected && !hideActionMenu)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.more_vert, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  onPressed: () {
                    BrowseItemMenu.showFileMenu(
                      context,
                      file: file,
                      onAction: onAction,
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
                  margin: const EdgeInsets.all(4.0),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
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

class _MediaThumbnail extends StatefulWidget {
  final FileItemModel file;
  final double iconScale;
  final bool isSelected;
  final Color iconColor;
  final NetworkConnectionModel? connection;

  const _MediaThumbnail({
    required this.file,
    required this.iconScale,
    required this.isSelected,
    required this.iconColor,
    this.connection,
  });

  @override
  State<_MediaThumbnail> createState() => _MediaThumbnailState();
}

class _MediaThumbnailState extends State<_MediaThumbnail> {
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
  Uint8List? _remoteThumb; // 远程文件缩略图
  Uint8List? _zipThumb; // zip:// 条目缩略图（图片/SVG 原始字节；视频走 _videoThumb）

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
    // 延迟到第一帧后执行，以便获取 context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
    });
  }

  @override
  void didUpdateWidget(covariant _MediaThumbnail oldWidget) {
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
    final path = widget.file.path;
    try {
      final mediaProvider = context.read<MediaProvider>();
      // O(1) 路径查表，与列表视图 file_item.dart 保持一致。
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

    // 兜底：媒体库未收录 / 路径匹配不到 / queryArtwork 取不到内嵌图（MP3 APIC、
    // FLAC PICTURE 等）时，直接按文件路径解析内嵌封面，与列表视图同源。
    // 这正是分类页/浏览页列表有封面、网格却没有的根因。
    if (!mounted || path.isEmpty || path.startsWith('remote://')) return;
    try {
      final embedded = await AudioArtworkCache.getArtworkByPath(path);
      if (mounted && embedded != null && embedded.isNotEmpty) {
        setState(() => _audioThumb = embedded);
      }
    } catch (_) {}
  }

  Future<void> _loadVideoThumb() async {
    if (!mounted) return;
    try {
      // 原生通道优先：先读 MP4/MKV 内嵌封面，再回退取帧；系统相册缩略图
      // 不认内嵌封面，先取它会 early-return 导致浏览页丢掉元数据海报。
      final thumbBytes = await MediaThumbnailService.generateVideoThumbnail(
        widget.file.path,
      );
      if (mounted && thumbBytes != null && thumbBytes.isNotEmpty) {
        setState(() {
          _videoThumb = thumbBytes;
        });
        return;
      }

      // 回退：原生失败再用系统相册缩略图（共享查询，避免每瓦片各自查询）。
      final matchedAsset = await MediaProvider.getVideoAssetByPath(
        widget.file.path,
      );
      if (matchedAsset != null) {
        final thumbData = await MediaProvider.runBoundedThumb(
          () => matchedAsset.thumbnailDataWithSize(
            const ThumbnailSize.square(300),
            quality: 80,
          ),
        );
        if (mounted && thumbData != null && thumbData.isNotEmpty) {
          setState(() {
            _videoThumb = thumbData;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadRemoteThumbnail() async {
    if (!mounted) return;
    // 尊重「远程媒体缩略图」开关：关闭后不再发起任何远程缩略图下载
    if (!PreferencesService.getRemoteMediaThumbnailPreview()) return;
    // 新建取消令牌：widget dispose 时 cancel；本次调用期间所有下载 / 提取
    // 断点都会检查这个令牌。
    final token = CancelToken();
    _remoteThumbToken = token;
    try {
      final provider = context.read<FileManagerProvider>();
      final activeTab = provider.activeTab;
      if (activeTab.remoteClient == null) return;
      final client = activeTab.remoteClient!;
      // 远程加密条目 [path] 是密文虚拟路径（cryptremote://…），远程客户端只认后端密文全路径，
      // 故下载必须用 [remoteSource.path]（与 provider 里 download/copy 的统一写法保持一致）。
      final dlPath = widget.file.remoteSource?.path ?? widget.file.path;

      // 缩略图缓存目录（已迁移至 .nomedia 下，避免被媒体库索引）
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

      final tempDir = await getTemporaryDirectory();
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
    } catch (_) {}
  }

  /// 无缩略图时的兜底图标：图标在上、格式标签在下（与压缩包/文档一致的参考设计）。
  /// 安装包用安卓机器人图标；图片/视频/音频用各自类型图标并标注格式（MP4/MP3/JPG 等）。
  /// 仅当缩略图不可用时调用——一旦拿到缩略图，上层已优先返回缩略图。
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
        if (widget.file.path.startsWith('zip://')) {
          return FileTypeIcon(
            icon: Broken.image,
            label: FileUtils.getImageTypeLabel(_displayPath),
            color: widget.iconColor,
            iconScale: widget.iconScale,
          );
        }
        return SvgPicture.file(
          File(widget.file.path),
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
          File(widget.file.path),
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
        image: imageProviderForFile(File(widget.file.path), cacheWidth: 160),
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
      if (widget.file.path.startsWith('zip://')) {
        return FileTypeIcon(
          icon: Broken.image,
          label: FileUtils.getImageTypeLabel(_displayPath),
          color: widget.iconColor,
          iconScale: widget.iconScale,
        );
      }
      return SvgPicture.file(
        File(widget.file.path),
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

    return _noThumbIcon();
  }
}
