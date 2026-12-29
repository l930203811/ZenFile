import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:mime/mime.dart';
import 'icon_fonts/broken_icons.dart';
import 'im_suffix.dart' as im_suffix;
import 'path_alias.dart';

class FileUtils {
  static String formatBytes(int bytes, int decimals) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB", "PB", "EB", "ZB", "YB"];
    var i = 0;
    double b = bytes.toDouble();
    while (b > 1024) {
      b /= 1024;
      i++;
    }
    return '${b.toStringAsFixed(decimals)} ${suffixes[i]}';
  }

  /// 紧凑文件大小（双窗口分屏使用）：去掉单位与数字间的空格，并去掉 KB/MB 中的 B，
  /// 例如 117.6 KB → 117.6K、68.1 MB → 68.1M，进一步节省水平空间。
  static String formatBytesCompact(int bytes, int decimals) {
    if (bytes <= 0) return "0B";
    const suffixes = ["B", "K", "M", "G", "T", "P", "E", "Z", "Y"];
    var i = 0;
    double b = bytes.toDouble();
    while (b > 1024) {
      b /= 1024;
      i++;
    }
    return '${b.toStringAsFixed(decimals)}${suffixes[i]}';
  }

  /// 全局时间/日期格式偏好（由设置页写入，文件列表等所有格式化函数读取）。
  /// 默认 24 小时制 + yyyy-MM-dd，与历史行为一致。
  static bool use24HourFormat = true;
  static String datePattern = 'yyyy-MM-dd';

  // DateFormat 构造要解析模式串，列表每次重建 × 每个可见项都 new 一个是
  // 纯浪费；模式只来自有限几种用户设置，按模式缓存实例复用。
  static final Map<String, DateFormat> _dateFormatCache = {};
  static DateFormat _cachedFormat(String pattern) =>
      _dateFormatCache.putIfAbsent(pattern, () => DateFormat(pattern));

  static String formatDate(DateTime date, {bool? use24Hour}) {
    final use24 = use24Hour ?? FileUtils.use24HourFormat;
    final timePattern = use24 ? 'HH:mm' : 'hh:mm a';
    return _cachedFormat('${FileUtils.datePattern}  $timePattern').format(date);
  }

  /// 仅日期（不含时间），跟随用户设置的日期格式。
  static String formatDateOnly(DateTime date) {
    return _cachedFormat(FileUtils.datePattern).format(date);
  }

  /// 紧凑日期（对标 MT 管理器）：今年内「yy-MM-dd HH:mm」（两位年份），
  /// 跨年「yy-MM-dd」（省时间）。比 yyyy-MM-dd HH:mm 短 2~6 字符，
  /// 让日期+时间+文件大小在同一行都能完整显示。日期部分跟随用户
  /// 设置的日期格式（yyyy→yy 缩短）。
  static String formatDateShort(DateTime date, {bool? use24Hour}) {
    final use24 = use24Hour ?? FileUtils.use24HourFormat;
    final timePattern = use24 ? 'HH:mm' : 'hh:mm a';
    final now = DateTime.now();
    final dp = FileUtils.datePattern.replaceAll('yyyy', 'yy');
    if (date.year == now.year) {
      return _cachedFormat('$dp $timePattern').format(date);
    }
    return _cachedFormat(dp).format(date);
  }

  /// 超紧凑日期（双窗口分屏使用）：今年内省略年份只保留「MM-dd HH:mm」，
  /// 跨年仍显示「yy-MM-dd」。在窄 pane 下仍能保证日期+时间+大小完整显示。
  /// 月日部分跟随用户设置的日期格式顺序。
  static String formatDateCompact(DateTime date, {bool? use24Hour}) {
    final use24 = use24Hour ?? FileUtils.use24HourFormat;
    final timePattern = use24 ? 'HH:mm' : 'hh:mm a';
    final now = DateTime.now();
    if (date.year == now.year) {
      return _cachedFormat('${_compactMdPattern()} $timePattern').format(date);
    }
    return _cachedFormat(FileUtils.datePattern.replaceAll('yyyy', 'yy')).format(date);
  }

  /// 超紧凑日期今年部分的月日模式（按用户日期格式的月日顺序）。
  static String _compactMdPattern() {
    switch (FileUtils.datePattern) {
      case 'dd/MM/yyyy':
        return 'dd/MM';
      case 'MM/dd/yyyy':
        return 'MM/dd';
      default:
        return 'MM-dd';
    }
  }

  /// 判断艺术家字符串是否为未知（null、空、或 "unknown"/"<unknown>" 等变体）。
  /// 音频插件 on_audio_query 在缺少元数据时会返回此类占位符。
  static bool isUnknownArtist(String? artist) {
    if (artist == null || artist.isEmpty) return true;
    final normalized = artist.replaceAll('<', '').replaceAll('>', '').trim().toLowerCase();
    return normalized == 'unknown' || normalized.isEmpty;
  }

  static bool isArchive(String path) {
    final lower = stripImAppendedSuffix(path).toLowerCase();
    return lower.endsWith('.zip') ||
        lower.endsWith('.tar') ||
        lower.endsWith('.tar.gz') ||
        lower.endsWith('.tgz') ||
        lower.endsWith('.tar.bz2') ||
        lower.endsWith('.tbz2') ||
        lower.endsWith('.tar.lz4') ||
        lower.endsWith('.tlz4') ||
        lower.endsWith('.lz4') ||
        lower.endsWith('.tar.zst') ||
        lower.endsWith('.tzst') ||
        lower.endsWith('.zst') ||
        lower.endsWith('.zstd') ||
        lower.endsWith('.gz') ||
        lower.endsWith('.bz2') ||
        lower.endsWith('.7z') ||
        lower.endsWith('.rar') ||
        lower.endsWith('.001') ||
        // Java 归档（jar/war/aar/ear）本质都是 ZIP，交给压缩包内浏览通道，
        // 避免落进文本编辑器被整文件 readAsBytes + 全量解码卡死（issue #84）。
        lower.endsWith('.jar') ||
        lower.endsWith('.war') ||
        lower.endsWith('.aar') ||
        lower.endsWith('.ear');
  }

  // ── zip:// 虚拟路径（压缩包内浏览）──────────────────────────────────
  //
  // 格式：`zip://{zip绝对路径}|{internalDir}`。
  // internalDir 归一化：无前导 `/`、以 `/` 结尾；压缩包根 = 空字符串
  //（即 `zip:///a/b.zip|`）。取**第一个** `|` 分割——与 cryptremote:// 用
  // `|` 分隔连接 id 与服务端路径是同一权衡：压缩包绝对路径几乎不可能含 `|`，
  // 而内部目录名理论上可含 `|`，必须保证内部目录整体留在第二个段里。

  /// 构造 zip:// 虚拟路径。
  ///
  /// [internalDir] 允许传任意形态（带/不带前导与尾随 `/`），统一归一化；
  /// 压缩包根传空串。
  static String buildZipVirtualPath(String zipPath, String internalDir) {
    var dir = internalDir.replaceAll('\\', '/');
    while (dir.startsWith('/')) {
      dir = dir.substring(1);
    }
    if (dir.isNotEmpty && !dir.endsWith('/')) {
      dir = '$dir/';
    }
    return 'zip://$zipPath|$dir';
  }

  /// 解析 zip:// 虚拟路径，返回 `(zipPath, internalDir)`（internalDir 已归一化）。
  ///
  /// 容错：路径里没有 `|` 时（如对 `zip:///a/b.zip` 做 p.dirname 的产物），
  /// 视为压缩包根，整个尾部当 zipPath。调用方无需再判空。
  static (String, String) parseZipVirtualPath(String virtualPath) {
    final rest = virtualPath.substring('zip://'.length);
    final sep = rest.indexOf('|');
    if (sep < 0) return (rest, '');
    final dir = rest.substring(sep + 1).replaceAll('\\', '/');
    var normalized = dir;
    while (normalized.startsWith('/')) {
      normalized = normalized.substring(1);
    }
    if (normalized.isNotEmpty && !normalized.endsWith('/')) {
      normalized = '$normalized/';
    }
    return (rest.substring(0, sep), normalized);
  }

  /// zip:// 虚拟路径条目的显示名：目录先去尾斜杠再取末段（`p.basename` 对
  /// `zip://...|dir/` 会返回空串，重命名/对话框等 UI 需要真实名字）。
  /// 非 zip:// 路径返回 null，调用方自行回退到 p.basename。
  static String? zipEntryDisplayName(String virtualPath) {
    if (!virtualPath.startsWith('zip://')) return null;
    var name = virtualPath.endsWith('/')
        ? virtualPath.substring(0, virtualPath.length - 1)
        : virtualPath;
    final sep = name.indexOf('|');
    if (sep >= 0) name = name.substring(sep + 1);
    if (name.isEmpty || name == '/') return null;
    while (name.endsWith('/')) {
      name = name.substring(0, name.length - 1);
    }
    final segments = name.split('/');
    return segments.isEmpty ? null : segments.last;
  }

  /// 返回压缩包格式的简短标签（大写），用于图标显示。
  /// 例如 .zip → "ZIP"，.7z → "7Z"，.tar.gz → "TAR.GZ"
  static String getArchiveTypeLabel(String path) {
    final lower = stripImAppendedSuffix(path).toLowerCase();
    if (lower.endsWith('.tar.gz') || lower.endsWith('.tgz')) return 'GZ';
    if (lower.endsWith('.tar.bz2') || lower.endsWith('.tbz2')) return 'BZ2';
    if (lower.endsWith('.tar.lz4') || lower.endsWith('.tlz4')) return 'LZ4';
    if (lower.endsWith('.tar.zst') || lower.endsWith('.tzst')) return 'ZST';
    // 单扩展名
    final ext = effectiveExtension(path);
    switch (ext) {
      case 'zip': return 'ZIP';
      case '7z': return '7Z';
      case 'rar': return 'RAR';
      case 'tar': return 'TAR';
      case 'gz': return 'GZ';
      case 'bz2': return 'BZ2';
      case 'xz': return 'XZ';
      case 'zst':
      case 'zstd': return 'ZST';
      case 'lz4': return 'LZ4';
      case 'iso': return 'ISO';
      case 'cab': return 'CAB';
      case '001': return '001';
      default: return ext.toUpperCase();
    }
  }

  static bool isTextOrCode(String path) {
    // IM 追加后缀（`note.txt.1`）先归一化：否则扩展名判定与 MIME 嗅探都会失配。
    final normalized = stripImAppendedSuffix(path);
    final lower = normalized.toLowerCase();

    // 「内容是文本、MIME 却像音视频」的格式（.m3u / .srt / .lrc …）：它们点开
    // 走的就是内置文本编辑器，类型系统必须一视同仁地算文本——否则图标会是
    // 音符、颜色是音频色、还会被算进音频分类（GitHub issue #43 的同类后遗）。
    if (isTextDespiteMediaMime(path)) return true;

    // Fallback for files without extension (e.g. hosts)
    final filename = _lastSegment(normalized);
    if (!filename.contains('.') && filename.isNotEmpty) {
      return true;
    }

    const exts = [
      '.txt', '.md', '.json', '.xml', '.py', '.js', '.ts', '.dart', '.html', '.css',
      '.scss', '.java', '.kt', '.cpp', '.c', '.h', '.hpp', '.cs', '.php', '.rb', '.go',
      '.rs', '.swift', '.sql', '.yaml', '.yml', '.ini', '.cfg', '.conf', '.sh', '.bat',
      '.ps1', '.cmd', '.env', '.log', '.csv', '.tsv', '.properties', '.gradle', '.pom', '.err'
    ];
    for (final ext in exts) {
      if (lower.endsWith(ext)) return true;
    }
    final mime = lookupMimeType(normalized);
    return mime != null && mime.startsWith('text/');
  }

  /// 内容确定是纯文本、但 MIME 会被 mime 库误判成 `audio/*` / `application/*`
  /// 的扩展名（播放列表 / 字幕 / 歌词 / cuesheet）。
  ///
  /// 典型陷阱：`.m3u` → `audio/x-mpegurl`。若只按 MIME 分派，点开一个播放
  /// 列表会掉进音频播放器；而「打开方式 → 本应用打开」这条路也因为
  /// `_tryOpenBuiltInDirectly` 已经「成功打开」而不再弹类型选择器 ⇒ 用户
  /// 再也点不进内置文本编辑器，只能先把后缀改成 `.txt` 再改回来
  /// （GitHub issue #43）。
  ///
  /// ⚠️ 调用方必须在 image / video / audio 的 MIME 分支**之前**判它，
  /// 否则等于没判。
  static const List<String> textDespiteMediaMimeExtensions = <String>[
    // 播放列表（MIME 多为 audio/* 或 application/*）
    '.m3u',
    '.m3u8',
    '.pls',
    '.asx',
    '.ram',
    '.xspf',
    '.wpl',
    // 字幕 / 歌词 / cuesheet
    '.srt',
    '.vtt',
    '.sbv',
    '.ass',
    '.ssa',
    '.lrc',
    '.lrcx', // 酷我逐字歌词：纯文本，MIME 库不识别，需与 .lrc 一视同仁
    '.cue',
  ];

  /// 是否为「内容是文本、MIME 却像音视频」的格式。已忽略 IM 追加后缀。
  static bool isTextDespiteMediaMime(String path) {
    final lower = stripImAppendedSuffix(path).toLowerCase();
    return textDespiteMediaMimeExtensions.any((ext) => lower.endsWith(ext));
  }

  /// 是否值得在文件菜单里给出「用文本编辑器打开」入口。
  ///
  /// 压缩包与图音视排除——它们有更强的专用查看器，再挂一个文本入口只是噪音。
  /// 其余一律给：内置编辑器本来就声明「任何文件都能当文本看」，而用户要的
  /// 正是「不用把 .m3u 改成 .txt 也能编辑」（GitHub issue #43）。
  ///
  /// ⚠️ `isTextDespiteMediaMime` 必须排在 `isAudio` 等之前：`.m3u` 的 MIME 是
  /// `audio/x-mpegurl`，先判媒体类会把它误杀。
  static bool canOpenAsText(String path) {
    if (isArchive(path)) return false;
    if (isTextDespiteMediaMime(path)) return true;
    if (isImage(path) || isVideo(path) || isAudio(path)) return false;
    return true;
  }

  static bool isImage(String path) {
    // `photo.jpg.1` → `photo.jpg`：不加这一步，MIME 嗅探与后缀判断都会失配。
    final normalized = stripImAppendedSuffix(path);
    final lower = normalized.toLowerCase();

    if (lower.endsWith('.3ds') ||
        lower.endsWith('.svg') ||
        lower.endsWith('.psd') ||
        lower.endsWith('.tiff') ||
        lower.endsWith('.tif') ||
        lower.endsWith('.xcf')) {
      return false;
    }
    final mimeType = lookupMimeType(normalized);
    if (mimeType != null && mimeType.startsWith('image/')) {
      final lowerMime = mimeType.toLowerCase();
      if (lowerMime.contains('x-3ds') ||
          lowerMime.contains('svg') ||
          lowerMime.contains('photoshop') ||
          lowerMime.contains('tiff') ||
          lowerMime.contains('xcf') ||
          lowerMime.contains('gimp')) {
        return false;
      }
      return true;
    }
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp') ||
        lower.endsWith('.avif') ||
        lower.endsWith('.jxl') ||
        lower.endsWith('.heic') ||
        lower.endsWith('.heif') ||
        lower.endsWith('.ico') ||
        lower.endsWith('.raw');
  }

  /// 是否为 SVG。`isImage` 刻意把 SVG 排除在外，所以各处都需要单独判一次；
  /// 已忽略 IM 追加后缀（`icon.svg.1` → true）。
  static bool isSvg(String path) => effectiveExtensionWithDot(path) == '.svg';

  // ---- 网格视图图标/缩略图框统一口径（GitHub issue #116）----
  // 文件夹（FolderGridItem）与文件缩略图（FileGridItem）必须共用同一尺寸，
  // 否则同一网格里参差不齐。宽度铺满卡片（double.infinity，随格宽自适应），
  // 高度统一由这里给出并收窄（原 76dp → 64dp），把纵向空间让给下方的
  // 文件名与日期；仍随「查看和排序 → 图标大小」滑块 iconScale 等比缩放。
  /// 网格项图标/缩略图框高度（dp）。宽度铺满卡片内宽。
  static double gridIconBoxHeight(double iconScale) => 64.0 * iconScale;

  /// 框内图标相对 28dp 基准的放大系数（≈1.58×）：宽扁框里图标保持
  /// 上轮放大量级，视觉饱满不显小。
  static double gridIconScale(double iconScale) => iconScale * (76.0 / 48.0);

  // ---- 拖放同盘/跨盘判定（2026-12-19）----
  // 不依赖挂载点 IO（云电脑/真机均无稳定接口），按已知存储卷根路径 + 路径别名
  // 归一化判断：同一根路径（内部存储 /storage/emulated/0、各 SD 卡 /storage/XXXX-XXXX）
  // 视为同盘；其他情况（含本地 ↔ 远程）一律按跨盘处理，避免误删源。
  static String _normalizedLocalPath(String path) =>
      mapAliasToStandard(path) ?? path;

  static String _trimTrailingSeparator(String path) =>
      path.length > 1 && path.endsWith('/')
          ? path.substring(0, path.length - 1)
          : path;

  static String _volumeRootOf(String path, List<String> roots) {
    final normalized = _normalizedLocalPath(
      _trimTrailingSeparator(path),
    );
    final sortedRoots = roots
        .map(_trimTrailingSeparator)
        .where((r) => r.isNotEmpty)
        .toList()
        ..sort((a, b) => b.length.compareTo(a.length));
    for (final root in sortedRoots) {
      final mappedRoot = _normalizedLocalPath(root);
      if (normalized == mappedRoot ||
          normalized.startsWith('$mappedRoot/')) {
        return mappedRoot;
      }
    }
    // 未知卷：内部存储固定按 /storage/emulated/0 收敛（emulated 是中间层，
    // 不能当卷根），其余按 /storage/<卷> 区分不同的 SD 卡。
    if (normalized == '/storage/emulated' ||
        normalized.startsWith('/storage/emulated/')) {
      return '/storage/emulated/0';
    }
    final storageMatch = RegExp(r'^/storage/[^/]+').firstMatch(normalized);
    if (storageMatch != null) return storageMatch.group(0)!;
    return normalized.split('/').take(2).join('/');
  }

  /// 拖放源与目标是否位于同一存储卷。调用方只应对「本地 ↔ 本地」调用此方法。
  static bool isSameStorageVolume(
    String sourcePath,
    String targetPath, {
    Iterable<String>? volumeRoots,
  }) {
    final roots = volumeRoots?.toList() ?? const <String>[];
    return _volumeRootOf(sourcePath, roots) ==
        _volumeRootOf(targetPath, roots);
  }

  static bool isVideo(String path) {
    final normalized = stripImAppendedSuffix(path);
    final mimeType = lookupMimeType(normalized);
    if (mimeType != null && mimeType.startsWith('video/')) return true;
    final lower = normalized.toLowerCase();
    // 与分类页（media_provider._videoExtensions）保持一致，避免浏览页把
    // rmvb/rm/wmv/3gp/m4v/asf/f4v 等误判为未知格式。
    return lower.endsWith('.mp4') ||
        lower.endsWith('.ts') ||
        lower.endsWith('.mts') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.flv') ||
        lower.endsWith('.wmv') ||
        lower.endsWith('.3gp') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.rmvb') ||
        lower.endsWith('.rm') ||
        lower.endsWith('.asf') ||
        lower.endsWith('.f4v');
  }

  static bool isAudio(String path) {
    // 「内容是文本、MIME 却像音视频」的格式必须先排除：`.m3u` 的 MIME 是
    // `audio/x-mpegurl`，不排除就会带着一串下游一起歪——列表图标变成音符 +
    // 音频色、对文本文件做音频封面提取、还被算进音频分类/过滤
    // （GitHub issue #43 的同类：MIME 误判渗进 UI 各层）。
    if (isTextDespiteMediaMime(path)) return false;
    final normalized = stripImAppendedSuffix(path);
    final mimeType = lookupMimeType(normalized);
    if (mimeType != null && mimeType.startsWith('audio/')) return true;
    final lower = normalized.toLowerCase();
    // 与分类页（media_provider._audioExtensions）保持一致，补齐 amr/mid/midi。
    return lower.endsWith('.mp3') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.ogg') ||
        lower.endsWith('.flac') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.wma') ||
        lower.endsWith('.opus') ||
        lower.endsWith('.amr') ||
        lower.endsWith('.mid') ||
        lower.endsWith('.midi');
  }

  /// 判断是否为文档文件（非图片/视频/音频/压缩包/APK）
  static bool isDocument(String path) {
    if (isImage(path) || isVideo(path) || isAudio(path) || isArchive(path)) return false;
    // 播放列表 / 字幕 / 歌词：内容是纯文本，归入文档（与「点开用文本编辑器打开」一致）。
    // 必须写在 isAudio 排除之后——isAudio 已对这些扩展名返回 false。
    if (isTextDespiteMediaMime(path)) return true;
    final ext = effectiveExtension(path);
    const docExts = [
      'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx',
      'txt', 'md', 'json', 'xml', 'html', 'htm', 'csv',
      'log', 'yaml', 'yml', 'ini', 'cfg', 'conf', 'properties',
      'py', 'js', 'ts', 'dart', 'java', 'kt', 'cpp', 'c', 'h',
      'hpp', 'cs', 'php', 'rb', 'go', 'rs', 'swift', 'sql',
      'sh', 'bat', 'cmd', 'ps1', 'env', 'gradle',
    ];
    return docExts.contains(ext);
  }

  // ── 扩展名归一化：IM 追加的序号后缀（`.apk.1`） ────────────────────────
  //
  // QQ / 微信 / TIM 等在目标目录已存在同名文件时，会把新文件重命名成
  // 「原名.序号」——典型就是 `app.apk` 被传成 `app.apk.1`。此时
  // `p.extension()` / `endsWith('.apk')` 全部失效：图标、分类、缩略图、
  // 打开方式、安装入口统统识别不了（`.apk.1` 还会被当成 zip bundle 去解压安装）。
  //
  // 这里统一剥掉「末尾纯数字、且点号前已有扩展名」的追加段（`.1` … `.9999`）：
  //   - `app.apk.1` → `app.apk`、`movie.mp4.2` → `movie.mp4`
  //   - **保留** `.001` 这类前导零（zip 分卷的真实扩展名）
  //   - **不剥** `README.1`：点号前没有扩展名，可能是用户真实文件名，不猜
  //   - `archive.tar.gz` 末尾不是数字，天然不受影响

  /// 文件名是否带 IM 追加的序号后缀（如 `app.apk.1`）。
  ///
  /// 实现在 `im_suffix.dart`（纯字符串逻辑、无 Flutter 依赖），此处仅转发，
  /// 保证应用层与纯逻辑模块共用同一套规则、不出现两份实现。
  static bool hasImAppendedSuffix(String name) =>
      im_suffix.hasImAppendedSuffix(name);

  /// 去掉 IM 追加的序号后缀；无该后缀时原样返回（支持完整路径，只处理最后一段）。
  static String stripImAppendedSuffix(String path) =>
      im_suffix.stripImAppendedSuffix(path);

  /// 路径最后一段（同时兼容 `/` 与 `\` 分隔符）。
  static String _lastSegment(String path) => im_suffix.lastPathSegment(path);

  /// 取文件名扩展名（含点，小写），无扩展名返回空串。
  ///
  /// 已自动忽略 IM 追加的序号后缀：`app.apk.1` → `.apk`。
  /// 前导点不算扩展名（`.nomedia` → 空串）。
  static String effectiveExtensionWithDot(String path) =>
      im_suffix.effectiveExtensionWithDot(path);

  /// 取文件名扩展名（不含点，小写），无扩展名返回空串。`app.apk.1` → `apk`
  static String effectiveExtension(String path) =>
      im_suffix.effectiveExtension(path);

  /// 取文件名扩展名（含点，小写），无扩展名返回空串。
  static String _extOf(String name) => effectiveExtensionWithDot(name);

  /// 分类同步用：文档扩展名集合（与 MediaProvider 扫描一致）。
  static const List<String> syncDocumentExtensions = [
    '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx',
    '.txt', '.csv', '.odt', '.ods', '.odp', '.rtf', '.epub',
  ];
  static const List<String> syncArchiveExtensions = ['.zip', '.tar', '.gz', '.bz2', '.rar', '.7z'];
  static const List<String> syncApkExtensions = ['.apk', '.xapk', '.apks', '.aab'];

  static bool isSyncDocumentFile(String name) => syncDocumentExtensions.contains(_extOf(name));
  static bool isSyncArchiveFile(String name) => syncArchiveExtensions.contains(_extOf(name));
  static bool isSyncApkFile(String name) => syncApkExtensions.contains(_extOf(name));

  /// 返回某类别（中文标签）的「文件名过滤器」，用于远程→本地同步时只下载该类别识别的文件。
  /// 与 MediaProvider 的扫描过滤保持一致。
  static bool Function(String name) categoryFileFilter(String categoryLabel) {
    switch (categoryLabel) {
      case '图片':
      case '截图':
        return (name) => isSvg(name) || isImage(name);
      case '视频':
        return isVideo;
      case '音频':
        return isAudio;
      case '文档':
        return isSyncDocumentFile;
      case '压缩包':
        return isSyncArchiveFile;
      case '安装包':
        return isSyncApkFile;
      case '下载':
      default:
        return (_) => true;
    }
  }

  /// 返回图片格式的简短标签（大写），用于图标显示。
  /// 例如 .jpg → "JPG"，.png → "PNG"
  static String getImageTypeLabel(String path) {
    final lower = stripImAppendedSuffix(path).toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'JPG';
    if (lower.endsWith('.png')) return 'PNG';
    if (lower.endsWith('.webp')) return 'WEBP';
    if (lower.endsWith('.gif')) return 'GIF';
    if (lower.endsWith('.bmp')) return 'BMP';
    if (lower.endsWith('.avif')) return 'AVIF';
    if (lower.endsWith('.heic')) return 'HEIC';
    if (lower.endsWith('.heif')) return 'HEIF';
    // 兜底：取扩展名大写
    final ext = effectiveExtension(path);
    return ext.length <= 4 ? ext.toUpperCase() : ext.substring(0, 4).toUpperCase();
  }

  /// 返回文档格式的简短标签（大写），用于图标显示。
  /// 例如 .pdf → "PDF"，.docx → "DOCX"
  static String getDocumentTypeLabel(String path) {
    final ext = effectiveExtension(path);
    return ext.length <= 4 ? ext.toUpperCase() : ext.substring(0, 4).toUpperCase();
  }

  /// 安装包类扩展名（含 bundle）。与 [syncApkExtensions] 的差别是多了 `.apkm`。
  static const List<String> installPackageExtensions = [
    '.apk', '.xapk', '.apks', '.apkm', '.aab',
  ];

  /// 判断是否为安装包（Android 应用包）。已忽略 IM 追加后缀（`app.apk.1`）。
  static bool isInstallPackage(String path) =>
      installPackageExtensions.contains(effectiveExtensionWithDot(path));

  /// 返回安装包格式的简短标签（大写），用于图标显示。
  /// 例如 .apk → "APK"，.apks → "APKS"，.xapk → "XAPK"
  static String getInstallPackageTypeLabel(String path) {
    final ext = effectiveExtension(path);
    const labels = {
      'apk': 'APK',
      'xapk': 'XAPK',
      'apks': 'APKS',
      'apkm': 'APKM',
      'aab': 'AAB',
    };
    return labels[ext] ?? (ext.length <= 4 ? ext.toUpperCase() : ext.substring(0, 4).toUpperCase());
  }

  /// 可尝试从包内提取**原始应用图标**的安装包扩展名。
  ///
  /// 与 [installPackageExtensions] 的差别：**刻意不含 `.aab`**——AAB 是提交到应用
  /// 商店的上传格式，PackageManager 解析不出 launcher icon，纳入只会白跑一次原生调用。
  static const List<String> apkIconExtensions = ['.apk', '.xapk', '.apks', '.apkm'];

  /// 是否应尝试从安装包中提取并渲染原始应用图标（列表项/网格/分类页共用）。
  ///
  /// ⚠️ 必须走 [effectiveExtensionWithDot]：IM（QQ / 微信）把重名文件改名成
  /// `app.apk.1` 后 `endsWith('.apk')` 全部失效，图标会退回通用 APK 图标——
  /// 「已识别为安装包、但图标没渲染」就是这么来的（分类判定用同一个归一化，两者必须一致）。
  static bool canExtractApkIcon(String path) =>
      apkIconExtensions.contains(effectiveExtensionWithDot(path));

  /// 返回视频格式的简短标签（大写），用于图标显示。
  /// 例如 .mp4 → "MP4"，.mkv → "MKV"
  static String getVideoTypeLabel(String path) {
    final ext = effectiveExtension(path);
    const labels = {
      'mp4': 'MP4',
      'mkv': 'MKV',
      'webm': 'WEBM',
      'avi': 'AVI',
      'mov': 'MOV',
      'flv': 'FLV',
      'ts': 'TS',
      'mts': 'MTS',
      'm4v': 'M4V',
      '3gp': '3GP',
      'wmv': 'WMV',
    };
    return labels[ext] ?? (ext.length <= 4 ? ext.toUpperCase() : ext.substring(0, 4).toUpperCase());
  }

  /// 返回音频格式的简短标签（大写），用于图标显示。
  /// 例如 .mp3 → "MP3"，.flac → "FLAC"
  static String getAudioTypeLabel(String path) {
    final ext = effectiveExtension(path);
    const labels = {
      'mp3': 'MP3',
      'wav': 'WAV',
      'm4a': 'M4A',
      'ogg': 'OGG',
      'oga': 'OGA',
      'flac': 'FLAC',
      'aac': 'AAC',
      'wma': 'WMA',
      'opus': 'OPUS',
      'amr': 'AMR',
    };
    return labels[ext] ?? (ext.length <= 4 ? ext.toUpperCase() : ext.substring(0, 4).toUpperCase());
  }

  static IconData getIconForFile(String path) {
    final ext = effectiveExtension(path);
    if (isArchive(path)) return Broken.box;
    if (isImage(path)) return Broken.image;
    if (isVideo(path)) return Broken.video;
    if (isAudio(path)) return Broken.music;
    
    // 文档格式
    switch (ext) {
      case 'pdf': return Broken.document;
      case 'doc': case 'docx': return Broken.document;
      case 'xls': case 'xlsx': return Icons.table_chart;
      case 'ppt': case 'pptx': return Icons.slideshow;
      case 'txt': return Icons.description_outlined;
      case 'md': return Icons.article_outlined;
      case 'json': return Icons.data_object;
      case 'xml': return Icons.code;
      case 'html': case 'htm': return Icons.web;
      case 'csv': return Icons.table_chart;
      case 'log': return Icons.receipt_long;
      case 'db': case 'sqlite': case 'sqlite3': return Icons.storage;
      case 'apk': case 'aab': return Icons.android_rounded;
      case 'sh': case 'bat': case 'cmd': return Icons.terminal;
      case 'py': case 'js': case 'ts': case 'dart': case 'java': case 'kt': case 'cpp': case 'c': case 'h': case 'hpp': case 'cs': case 'php': case 'rb': case 'go': case 'rs': case 'swift': return Icons.code;
      case 'sql': return Icons.storage_outlined;
      case 'yaml': case 'yml': return Icons.settings;
      case 'exe': case 'msi': return Icons.settings_applications;
      case 'zip': case 'rar': case '7z': return Broken.box;
    }
    
    if (isTextOrCode(path)) return Icons.description_outlined;
    
    // 未知格式
    return Icons.insert_drive_file_outlined;
  }
  
  static Color getColorForFile(String path, BuildContext context) {
    final ext = effectiveExtension(path);
    if (isImage(path)) return Colors.purple;
    if (isVideo(path)) return Colors.red.shade700;
    if (isAudio(path)) return Colors.teal.shade700;
    
    switch (ext) {
      case 'pdf': return Colors.red.shade700;
      case 'doc': case 'docx': return Colors.blue.shade700;
      case 'xls': case 'xlsx': return Colors.green.shade700;
      case 'ppt': case 'pptx': return Colors.orange.shade700;
      case 'txt': return Colors.blue.shade700;
      case 'md': return Colors.grey.shade700;
      case 'json': return Colors.amber.shade700;
      case 'xml': return Colors.orange.shade600;
      case 'html': case 'htm': return Colors.orange;
      case 'csv': return Colors.green.shade600;
      case 'db': case 'sqlite': case 'sqlite3': return Colors.indigo;
      case 'apk': case 'aab': return Colors.green;
      case 'sh': case 'bat': case 'cmd': return Colors.grey.shade700;
      case 'py': case 'js': case 'ts': case 'dart': case 'java': case 'kt': case 'cpp': case 'c': case 'h': case 'hpp': case 'cs': case 'php': case 'rb': case 'go': case 'rs': case 'swift': return Colors.cyan.shade700;
      case 'sql': return Colors.blue.shade600;
      case 'yaml': case 'yml': return Colors.pink.shade600;
      case 'exe': case 'msi': return Colors.blue.shade800;
      case 'log': return Colors.grey;
      // 压缩包格式 - 不同格式不同颜色
      case 'zip': return Colors.orange.shade700;
      case 'rar': return Colors.red.shade700;
      case '7z': return Colors.purple.shade700;
      case 'tar': return Colors.brown.shade700;
      case 'gz': return Colors.green.shade700;
      case 'bz2': return Colors.blue.shade700;
      case 'xz': return Colors.cyan.shade700;
      case 'iso': return Colors.grey.shade700;
      case 'cab': return Colors.indigo.shade700;
      case 'deb': return Colors.orange.shade600;
      case 'rpm': return Colors.red.shade600;
      case 'dmg': return Colors.blueGrey.shade700;
      case 'wim': return Colors.teal.shade600;
    }
    
    if (isTextOrCode(path)) return Colors.blue.shade700;
    
    // 未知格式
    return Colors.grey.shade500;
  }

  static IconData getFolderIcon(String option) {
    switch (option) {
      case 'solid': return Icons.folder;
      case 'rounded': return Icons.folder_rounded;
      case 'special': return Icons.folder_special_rounded;
      case 'snippet': return Icons.snippet_folder_rounded;
      case 'outlined': return Icons.folder_outlined;
      case 'broken':
      default:
        return Broken.folder;
    }
  }

  static int compareNatural(String a, String b) =>
      compareNaturalLower(a, b, a.toLowerCase(), b.toLowerCase());

  /// 名称排序键（中文按拼音首字母混排 A-Z）：
  /// 含汉字的名字把每个汉字替换为其拼音首字母（无声调、原样保留非汉字字符），
  /// 不含汉字直接返回原名（零开销快路径）。键经 [compareNaturalKeys] 比较，
  /// 中文名即可与英文/数字统一按 A-Z（或 Z-A）排序，而不是旧实现的
  /// 「按 UTF-16 码点排、全部中文堆在英文后面且互为乱序」。
  ///
  /// 实现走 lpinyin 的 getShortPinyin（纯 Dart 内置字典，无声调输出）；
  /// 字典外生僻字它会抛 PinyinException——捕获后回退原名（该名退回码点序，
  /// 不影响其余项）。CJK 扩展区字符在字典中基本缺失，同样走该兜底。
  static String pinyinSortKey(String name) {
    var hasCjk = false;
    for (var i = 0; i < name.length; i++) {
      final c = name.codeUnitAt(i);
      if ((c >= 0x3400 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF)) {
        hasCjk = true;
        break;
      }
    }
    if (!hasCjk) return name;
    try {
      return PinyinHelper.getShortPinyin(name);
    } catch (_) {
      return name;
    }
  }

  /// 对 [pinyinSortKey] 产出的排序键做自然序比较（数字段按数值、其余按码点）。
  /// 键已是小写无声调形态，直接复用 [compareNaturalLower] 的零分配实现。
  static int compareNaturalKeys(String keyA, String keyB) =>
      compareNaturalLower(keyA, keyB, keyA, keyB);

  /// 与 [compareNatural] 完全同语义，但小写串由调用方预计算传入：
  /// 大目录排序时省掉 O(n log n) 次 toLowerCase 字符串分配。
  /// 数字段按「有效位数 → 逐位比较」定序，不再构造 BigInt/substring
  /// （旧实现每次比较都 parse BigInt，数千文件目录排序是主线程卡顿热点）。
  static int compareNaturalLower(String a, String b, String aLower, String bLower) {
    int i = 0;
    int j = 0;

    while (i < aLower.length && j < bLower.length) {
      final int charA = aLower.codeUnitAt(i);
      final int charB = bLower.codeUnitAt(j);

      if (_isDigit(charA) && _isDigit(charB)) {
        final int startA = i;
        while (i < aLower.length && _isDigit(aLower.codeUnitAt(i))) {
          i++;
        }
        final int startB = j;
        while (j < bLower.length && _isDigit(bLower.codeUnitAt(j))) {
          j++;
        }
        final cmp = _compareDigitRuns(aLower, startA, i, bLower, startB, j);
        if (cmp != 0) return cmp;
      } else {
        if (charA != charB) {
          return charA.compareTo(charB);
        }
        i++;
        j++;
      }
    }

    if (i < aLower.length) return 1;
    if (j < bLower.length) return -1;
    return a.compareTo(b);
  }

  /// 数值比较两段纯数字串 [startA, endA) / [startB, endB)，零分配。
  /// 数值相等时按原始长度定序（前导零少的在前），与旧 BigInt 实现一致；
  /// 数值与原始长度都相等返回 0，由调用方继续比较后续字符。
  static int _compareDigitRuns(
      String a, int startA, int endA, String b, int startB, int endB) {
    var sa = startA;
    var sb = startB;
    while (sa < endA - 1 && a.codeUnitAt(sa) == 0x30) {
      sa++;
    }
    while (sb < endB - 1 && b.codeUnitAt(sb) == 0x30) {
      sb++;
    }
    final lenA = endA - sa;
    final lenB = endB - sb;
    if (lenA != lenB) return lenA.compareTo(lenB);
    for (var k = 0; k < lenA; k++) {
      final d = a.codeUnitAt(sa + k) - b.codeUnitAt(sb + k);
      if (d != 0) return d;
    }
    return (endA - startA).compareTo(endB - startB);
  }

  static bool _isDigit(int codeUnit) {
    return codeUnit >= 48 && codeUnit <= 57;
  }
}

/// 在 [existing]（目标目录里已有的条目名）中为 [desired] 找一个不冲突的名字。
///
/// `a.txt` → `a (1).txt` → `a (2).txt` ……（与本地 `_getUniquePath` 同风格）。
/// 远程目录无法用「路径是否存在」探测（每个文件一次请求太贵），只能拿目录列表
/// 里的名字集合来判重，故抽成本函数供本地/远程各粘贴链路共用并单测。
///
/// 目录（无扩展名）同样适用：`Movies` → `Movies (1)`。
String uniqueNameAgainst(Set<String> existing, String desired) {
  if (!existing.contains(desired)) return desired;
  final dot = desired.lastIndexOf('.');
  // 前导点（`.nomedia`）不算扩展名；`a.txt` / `Movies` 均按 base+ext 拆分。
  final hasExt = dot > 0 && dot < desired.length - 1;
  final base = hasExt ? desired.substring(0, dot) : desired;
  final ext = hasExt ? desired.substring(dot) : '';
  var counter = 1;
  while (true) {
    final candidate = '$base ($counter)$ext';
    if (!existing.contains(candidate)) return candidate;
    counter++;
  }
}
