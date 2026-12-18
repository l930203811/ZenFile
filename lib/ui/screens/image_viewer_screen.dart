import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:mime/mime.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:koni_jxl_flutter/koni_jxl_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../../providers/media_provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/utils.dart';
import '../../ui/widgets/file_action_dialogs.dart';
import '../../services/image_edit_service.dart';
import '../../services/heif_image_provider.dart';
import '../../services/preferences_service.dart';
import '../../services/image_metadata_service.dart';
import '../../services/folder_share_service.dart';
import '../../services/recycle_bin_service.dart';
import 'image_editor_screen.dart';
import '../navigation/shell_navigator.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

final Uint8List _kTransparentImage = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class ImageViewerScreen extends StatefulWidget {
  final String imagePath;
  final List<String>? siblingPaths;
  final List<AssetEntity>? siblingAssets;
  final List<dynamic>? siblingItems;
  final String? initialAssetId;

  /// 加密文件的流式解密 URL（CryptStreamServer 的 http://127.0.0.1 地址）。
  /// 非空时直接以 NetworkImage 渲染，跳过本地文件扫描/元信息读取（无本地文件）。
  final String? streamUrl;

  /// 与 [siblingPaths] **等长并行**的显示名列表。
  ///
  /// 加密条目的路径是密文（如 `p8k3m9x…`），直接取 basename 会把一串无意义
  /// 字符顶到标题栏；传这里就能显示解密后的真实文件名。
  /// 为空或长度不匹配时回退到从路径取名字。
  final List<String>? siblingNames;

  const ImageViewerScreen({
    super.key,
    required this.imagePath,
    this.siblingPaths,
    this.siblingAssets,
    this.siblingItems,
    this.initialAssetId,
    this.streamUrl,
    this.siblingNames,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  late PageController _pageController;
  List<String> _imageList = [];
  final Map<int, File?> _fileCache = {};
  // 远程图片（remote://）按需下载到本地缓存后的 File，key 为页索引。
  final Map<int, File> _remoteCache = {};
  final Set<int> _remoteLoading = {};
  int _currentIndex = 0;
  bool _showUI = true;
  bool _isZoomed = false;

  // —— 下滑关闭手势状态 ——
  double _swipeDownPx = 0; // 跟手位移（px，恒 ≥0；上滑不跟随、不触发）
  bool _swipeDragging = false; // 手指拖动中（跟手零动画，松手后才回弹/滑出）
  bool _swipeClosing = false; // 已判定关闭，正在播放滑出动画（忽略新手势）
  // 查看态旋转角度（弧度），仅用于预览，不写回文件，瞬时完成。切换图片时重置。
  double _rotation = 0.0;
  // 图片显示模式：0=适应宽度(contained) 1=适应高度 2=原始大小（顶部切换，持久化）
  int _fitMode = 0;
  // —— 无缝浏览模式（issue #109：漫画/长图连续滚动）——
  // 同列表图片纵向拼接、上下连续滑动；开启时整块替换 PhotoViewGallery 翻页视图。
  bool _seamlessMode = false;
  final ScrollController _seamlessController = ScrollController();
  // 条目高 = 屏宽 × (h/w)。未解析到真实宽高比的条目按 1.0（正方形）估算，
  // 头部解析完成后 setState 校正 —— 漫画多为竖版，估算误差可接受。
  final Map<int, double> _seamlessAspect = {};
  final Set<int> _seamlessAspectResolving = {};
  // 无缝模式捏合缩放状态：
  // · _seamlessPointers / _seamlessMultiTouch —— ≥2 指按下时临时关掉列表竖向
  //   滚动；否则第二指按慢一点，列表的竖向拖拽先接管竞技场，缩放再也起不来。
  // · _seamlessZoomed —— 是否处于放大态（只在外层手势结束时更新，绝不在
  //   onInteractionUpdate 里 setState，否则每帧重建 ListView 会打断缩放手势）。
  int _seamlessPointers = 0;
  bool _seamlessMultiTouch = false;
  bool _seamlessZoomed = false;
  double _seamlessLastScale = 1.0;
  // 当前图片原始尺寸（按高度适配模式计算缩放用），切换图片时重置
  Size? _imageSize;
  // 各页 scaleState 控制器：photo_view 在「非缩放态」下会随 scaleBoundaries
  // 变化自动重算 scale，但用户捏合过的页面处于 zoomed 态会**跳过重算**——
  // 切换显示模式时手动 reset() 强制从当前缩放回放到新模式的 initialScale
  // （issue #77：切「原始大小」没反应的原因之一）。
  final Map<int, PhotoViewScaleStateController> _pageScaleStateControllers = {};

  // 顶部信息条
  String? _currentDims;
  String? _currentSizeStr;
  String? _currentFormat;
  String? _currentModified;
  // 右上角拍摄参数（EXIF）：无 EXIF 时为 null，副行不显示。
  ImageMetadata? _currentExif;
  // 拍摄位置（GPS 经纬度坐标文本）：相册 AssetEntity 或 EXIF GPS，无则 null。
  String? _currentLocationText;
  double? _currentLat;
  double? _currentLng;
  final ImageEditService _editService = ImageEditService.instance;

  @override
  void initState() {
    super.initState();
    // 图片查看器是沉浸态页面：壳内导航（「导航栏常驻其他页面」开启）进入时，
    // 始终收起首页的底部 4-tab，避免导航栏与查看器自己的顶栏/操作栏叠在一起。
    // 与视频 / 音频播放器一致；dispose 复位。
    ShellNavigator.setChildImmersive(true);
    _findSiblings();
    _pageController = PageController(initialPage: _currentIndex);
    _preloadAdjacent(_currentIndex);
    _refreshMeta();
    _fitMode = PreferencesService.getImageFitMode();
    // 模式 1 需要「屏高 / 图高」；模式 2 的「原始大小」也要用真实尺寸推导
    // photo_view 的 childSize —— 未解析尺寸时两种模式都会退化成 contained。
    if (_fitMode == 1 || _fitMode == 2) {
      _resolveCurrentImageSize();
    }
    // 恢复持久化的无缝浏览模式（与缩放模式同为「查看方式」偏好）。
    _seamlessMode = PreferencesService.getImageSeamlessMode();
    if (_seamlessMode) {
      // 列表首帧挂上 controller 后定位到当前图 + 预取邻近条目。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_seamlessMode) return;
        final screenW = MediaQuery.sizeOf(context).width;
        if (_seamlessController.hasClients) {
          _seamlessController.jumpTo(_seamlessOffsetFor(_currentIndex, screenW));
        }
        _seamlessController.addListener(_onSeamlessScroll);
        for (var i = _currentIndex - 2; i <= _currentIndex + 2; i++) {
          _ensureSeamlessItemLoaded(i);
          _resolveSeamlessAspect(i);
        }
      });
    }
  }

  Future<void> _findSiblings() async {
    if (widget.streamUrl != null) {
      final provided = widget.siblingPaths;
      if (provided == null || provided.isEmpty) {
        // 调用方没给兄弟列表：加密文件没有本地目录可扫，只能单张展示。
        _imageList = [widget.imagePath];
        _currentIndex = 0;
        return;
      }
      // 加密目录：调用方已把每个加密条目换成流式解密 URL（见 provider 的
      // `_siblingImagePathsInCurrentTab`），这里只需按 imagePath 定好页码。
      _imageList = List<String>.of(provided);
      // ⚠️ 流式 URL 不能过 `p.normalize`（会把 `http://` 压成 `http:/`，还会
      // 对 query 里的 `%2F` 做无意义处理）；URL 一律按**原文**比较即可 ——
      // 同一虚拟路径经 getStreamUrl 生成的 URL 是确定性的。
      final idx = _imageList.indexWhere(
        (e) => e.startsWith('http')
            ? e == widget.imagePath
            : _normPath(e) == _normPath(widget.imagePath),
      );
      _currentIndex = idx == -1 ? 0 : idx;
      return;
    }

    if (widget.siblingItems != null && widget.siblingItems!.isNotEmpty) {
      _currentIndex = widget.siblingItems!.indexWhere((e) {
        if (e is AssetEntity) return e.id == widget.initialAssetId;
        if (e is FileSystemEntity) return e.path == widget.imagePath;
        return false;
      });
      if (_currentIndex == -1) _currentIndex = 0;
      return;
    }

    if (widget.siblingAssets != null && widget.siblingAssets!.isNotEmpty) {
      _currentIndex = widget.siblingAssets!.indexWhere(
        (e) => e.id == widget.initialAssetId,
      );
      if (_currentIndex == -1) _currentIndex = 0;
      return;
    }

    if (widget.siblingPaths != null && widget.siblingPaths!.isNotEmpty) {
      _imageList = widget.siblingPaths!;
      _currentIndex = _imageList.indexOf(widget.imagePath);
      if (_currentIndex == -1) _currentIndex = 0;
      return;
    }

    // 走到这里说明是「浏览页直接打开图片」——调用方没给兄弟列表，只能自己扫目录。
    // ⚠️ 同步先占位成单张：`_imageList` 若在扫描期间保持为空 ⇒ `itemCount = 0`
    //    ⇒ 什么都不渲染，用户看到的就是「等好几秒才出现图片」。
    final currentPath = widget.imagePath;
    _imageList = [currentPath];
    _currentIndex = 0;

    // 闭包**只能捕获局部量**：写成 `widget.imagePath` 会让闭包隐式捕获 `this`，
    // 而 `this` → `State._element` → 整棵挂载中的 Element 树（含 `_CustomZone`
    // 等不可发送对象），`Isolate.run` 会抛
    // `ArgumentError: Illegal argument in isolate message: object is unsendable`，
    // 旧版又用 `catch (_)` 把它吞成「1 of 1 且不能左右滑动」。
    final dirPath = File(currentPath).parent.path;
    List<String>? sorted;
    try {
      // 列目录 + 逐文件读魔数放入 isolate：DCIM 这类几千文件的目录在主
      // isolate 同步执行会形成 IO 风暴，打开图片时明显卡顿。
      sorted = await Isolate.run(
        () => _collectImageSiblings(dirPath, currentPath),
      );
    } catch (_) {
      // isolate 不可用（沙盒/权限/平台差异）：交给主 isolate 兜底，
      // 宁可慢一点，也绝不退化成「1 of 1」。
      sorted = null;
    }
    sorted ??= await _collectImageSiblingsOnMain(dirPath, currentPath);

    await _applyResolvedList(sorted, currentPath);
  }

  /// 用 [sorted] 整体替换列表，并定位到 [currentPath] 对应的那一页。
  ///
  /// ⚠️ 定位失败说明这份列表与当前文件不是同源（比如从「最近 / 收藏 / 搜索结果」
  /// 打开），此时退化成单张 —— 显示错误目录下的图片比不能左右滑更糟。
  Future<void> _applyResolvedList(
    List<String> sorted,
    String currentPath,
  ) async {
    if (!mounted) return;
    _imageList = sorted;
    // 用归一化路径比较：`a/b` 与 `a\b` 指向同一文件，混用会让 indexOf 失配 ⇒
    // 列表里出现重复项且当前页被错定到第 0 张（又一次退化成「1 of N」）。
    final idx = sorted.indexWhere(
      (e) => _normPath(e) == _normPath(currentPath),
    );
    if (idx == -1) {
      _imageList = [currentPath];
      _currentIndex = 0;
    } else {
      _currentIndex = idx;
    }
    setState(() {});
    // ⚠️ 必须等**新列表这一帧 rebuild 之后**才能跳页：此刻 PageView 还只有占位
    // 的那 1 页，直接 `jumpToPage(_currentIndex)` 会被 clamp 回第 0 页 ——
    // 表现就是「明明扫到了 40 多张，却停在 1 of 42」。
    if (_currentIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        } else {
          // 列表先于首帧就绪：用带正确初始页的 controller 替换。
          final old = _pageController;
          _pageController = PageController(initialPage: _currentIndex);
          old.dispose();
        }
      });
    }
  }

  /// 保险箱流式解密的条目只有显示名可用，按扩展名判断是否为 HEIF 家族。
  static bool _isHeifName(String name) {
    final n = name.toLowerCase();
    return n.endsWith('.heic') ||
        n.endsWith('.heif') ||
        n.endsWith('.heix') ||
        n.endsWith('.hevc');
  }

  /// 归一化路径，仅用于「是否同一个文件」的比较（不用于读写）。
  static String _normPath(String path) {
    final n = p.normalize(path);
    return Platform.isWindows ? n.toLowerCase() : n;
  }

  /// 去重（按归一化路径）并按归一化路径排序，保证同目录里同一文件只出现一次。
  static List<String> _dedupeSorted(Iterable<String> paths) {
    final seen = <String>{};
    final out = <String>[];
    for (final path in paths) {
      if (seen.add(_normPath(path))) out.add(path);
    }
    out.sort((a, b) => _normPath(a).compareTo(_normPath(b)));
    return out;
  }

  /// 纯函数（供 isolate 执行）：列出 [dirPath] 下的所有图片文件（按名排序），
  /// 并确保 [currentPath] 在结果中。
  static Future<List<String>> _collectImageSiblings(
    String dirPath,
    String currentPath,
  ) async {
    final images = <String>[];
    for (final f in Directory(dirPath).listSync()) {
      if (f is File && _looksLikeImage(f.path)) images.add(f.path);
    }
    if (File(currentPath).existsSync()) images.add(currentPath);
    return _dedupeSorted(images);
  }

  /// 主 isolate 兜底扫描（isolate 起不来时）：用异步 `list()` 逐条处理，
  /// 每一条都会让出事件循环，不会像 `listSync()` 那样把 UI 顶死。
  static Future<List<String>> _collectImageSiblingsOnMain(
    String dirPath,
    String currentPath,
  ) async {
    final images = <String>[];
    try {
      await for (final f in Directory(dirPath).list(followLinks: false)) {
        if (f is File && _looksLikeImage(f.path)) images.add(f.path);
      }
    } catch (_) {
      // 目录不可读（受限目录/已卸载）：保持空集，由调用方单张兜底
    }
    if (File(currentPath).existsSync()) {
      images.add(currentPath);
    }
    return _dedupeSorted(images);
  }

  /// 是否为图片文件：**先看扩展名/MIME，只有判不出来时才去读文件头 12 字节**。
  ///
  /// 旧写法把 `_isImageByHeaderSync` 放在 `||` 末尾，而 `lookupMimeType` 对
  /// 已知的非图片类型（`video/mp4`、`application/zip`…）返回的是**非 null 且
  /// 不以 image/ 开头** ⇒ 第一个条件为 false ⇒ 继续求值到第三个条件，
  /// 于是目录里**每一个非图片文件都会被 open/read/close 一次**（包括几百 MB
  /// 的视频）。2000 张的目录累计起来就是肉眼可见的打开延迟。
  static bool _looksLikeImage(String path) {
    final mime = lookupMimeType(path);
    if (mime != null) return mime.startsWith('image/');
    // 扩展名判不出来（无扩展名 / 密文名）时才读魔数。
    final lower = path.toLowerCase();
    if (lower.endsWith('.avif') || lower.endsWith('.jxl')) return true;
    // JXL 的 lookupMimeType 在部分平台返回 null，魔数兜底。
    if (File(path).existsSync() && isJxlFile(File(path))) return true;
    return _isImageByHeaderSync(path);
  }

  /// 通过文件魔数判断是否为常见图片格式，用于无扩展名或扩展名被加密的图片。
  static bool _isImageByHeaderSync(String path) {
    RandomAccessFile? raf;
    try {
      final file = File(path);
      if (!file.existsSync()) return false;
      // ⚠️ 只读前 12 字节。此前用 readAsBytesSync() 会把整个文件读进内存，
      // 同级目录里若有几百 MB 的视频（加密目录常见），会瞬间 OOM / 卡死主线程，
      // 表现为「打开图片黑屏」。
      raf = file.openSync(mode: FileMode.read);
      final bytes = raf.readSync(12);
      if (bytes.length < 12) return false;
      // JPEG
      if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return true;
      // PNG
      if (bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47)
        return true;
      // GIF
      if (bytes[0] == 0x47 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x38)
        return true;
      // BMP
      if (bytes[0] == 0x42 && bytes[1] == 0x4D) return true;
      // WebP (RIFF....WEBP)
      if (bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        return true;
      }
      // ISO BMFF (ftyp box 后接 brand)：HEIC/HEIF 与 AVIF 同为 ftyp 容器，
      // 改名 / 无扩展名时靠 brand 区分，否则查看器认不出、显示格式图标。
      final brand = bytes.sublist(4, 12);
      final brandStr = String.fromCharCodes(brand);
      if (brandStr.contains('heic') ||
          brandStr.contains('heix') ||
          brandStr.contains('hevc') ||
          brandStr.contains('mif1') ||
          brandStr.contains('msf1') ||
          brandStr.contains('avif') ||
          brandStr.contains('avis')) {
        return true;
      }
      // JXL 裸 codestream 签名 FF 0A（容器版 brand=jxl 已由 isJxlFile 覆盖）
      if (bytes[0] == 0xFF && bytes[1] == 0x0A) return true;
      return false;
    } catch (_) {
      return false;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  void _preloadAdjacent(int index) {
    if (widget.siblingItems != null || widget.siblingAssets != null) {
      _loadAssetFile(index);
      _loadAssetFile(index - 1);
      _loadAssetFile(index + 1);
    }
    // 远程图片按需下载（本地路径会被 _loadRemoteFile 自动跳过）。
    _loadRemoteFile(index);
    _loadRemoteFile(index - 1);
    _loadRemoteFile(index + 1);
  }

  /// 取指定页索引对应的文件路径（远程或本地）。
  String? _pathAtIndex(int index) {
    if (widget.siblingItems != null &&
        index >= 0 &&
        index < widget.siblingItems!.length) {
      final item = widget.siblingItems![index];
      if (item is FileSystemEntity) return item.path;
    }
    if (_imageList.isNotEmpty && index >= 0 && index < _imageList.length) {
      return _imageList[index];
    }
    return null;
  }

  /// 第 [index] 页的标题。
  ///
  /// 优先取调用方给的显示名（加密条目为**解密后**的真实文件名）；没有则回退到
  /// 路径 basename，并先把流式 URL 还原成原始虚拟路径 —— 否则标题栏会顶出一整
  /// 串 `decrypt.jpg?path=…`。
  String _titleOf(int index) {
    final names = widget.siblingNames;
    if (names != null && index >= 0 && index < names.length) {
      final n = names[index];
      if (n.isNotEmpty) return n;
    }
    final p = _pathAtIndex(index);
    if (p == null) return L10n.of(context).image_fallback_title;
    var raw = p;
    if (raw.startsWith('http://')) {
      try {
        raw = Uri.parse(raw).queryParameters['path'] ?? raw;
      } catch (_) {}
    }
    return raw.split('/').last.split('\\').last;
  }

  /// 远程图片按需下载到本地缓存，完成后刷新显示。
  Future<void> _loadRemoteFile(int index) async {
    final path = _pathAtIndex(index);
    if (path == null || !path.startsWith('remote://')) return;
    if (_remoteCache.containsKey(index) || _remoteLoading.contains(index))
      return;
    _remoteLoading.add(index);
    try {
      final local = await FileManagerProvider.downloadRemoteFileToCache(path);
      if (mounted && local != null) {
        setState(() {
          _remoteCache[index] = File(local);
        });
      }
    } catch (_) {
    } finally {
      _remoteLoading.remove(index);
    }
  }

  Future<void> _loadAssetFile(int index) async {
    final length = widget.siblingItems != null
        ? widget.siblingItems!.length
        : (widget.siblingAssets != null ? widget.siblingAssets!.length : 0);
    if (index < 0 || index >= length) return;
    if (_fileCache.containsKey(index) && _fileCache[index] != null) return;

    if (widget.siblingItems != null) {
      final item = widget.siblingItems![index];
      if (item is AssetEntity) {
        final file = await item.file;
        if (mounted && file != null) {
          setState(() {
            _fileCache[index] = file;
          });
        }
      } else if (item is FileSystemEntity) {
        // 远程路径交由 _loadRemoteFile 处理，这里只缓存本地文件。
        if (!item.path.startsWith('remote://')) {
          setState(() {
            _fileCache[index] = File(item.path);
          });
        }
      }
    } else if (widget.siblingAssets != null) {
      final asset = widget.siblingAssets![index];
      final file = await asset.file;
      if (mounted && file != null) {
        setState(() {
          _fileCache[index] = file;
        });
      }
    }
  }

  /// 切换沉浸式查看：显隐顶部元信息条 / 底部操作按钮，并把「是否显示导航栏」
  /// 上报给壳层 —— 沉浸查看时底部 4-tab 一并收起，唤出操作按钮时再显示。
  /// 下滑关闭是否可用：放大状态（PhotoView 占用手势）或正在滑出时禁用。
  // 无缝模式是纵向滚动列表，下滑关闭手势与其冲突，直接禁用。
  bool get _swipeCloseEnabled => !_isZoomed && !_swipeClosing && !_seamlessMode;

  void _onSwipeDownStart(DragStartDetails _) {
    if (!_swipeCloseEnabled) return;
    _swipeDragging = true;
  }

  void _onSwipeDownUpdate(DragUpdateDetails d) {
    if (!_swipeCloseEnabled) return;
    final dy = _swipeDownPx + d.delta.dy;
    setState(() => _swipeDownPx = dy > 0 ? dy : 0.0); // 上滑：不跟随、不触发
  }

  void _onSwipeDownEnd(DragEndDetails d) {
    if (!_swipeCloseEnabled) return;
    final h = MediaQuery.sizeOf(context).height;
    final flingDown = d.velocity.pixelsPerSecond.dy;
    // 拖过屏幕高度 25% 或向下快甩 ⇒ 播放滑出动画后关闭；否则回弹原位。
    final shouldClose = _swipeDownPx > h * 0.25 || flingDown > 900;
    if (shouldClose) {
      setState(() {
        _swipeDragging = false;
        _swipeClosing = true;
        _swipeDownPx = h; // AnimatedSlide 滑出屏幕
      });
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (mounted) Navigator.pop(context);
      });
      return;
    }
    setState(() {
      _swipeDragging = false;
      _swipeDownPx = 0;
    });
  }

  void _toggleShellUI() {
    setState(() {
      _showUI = !_showUI;
    });
    // 首页导航栏保持收起：查看器有自己的顶栏/底部操作栏，唤出 UI 时也不应
    // 把常驻导航栏带出来（原先这里会随 _showUI 切回 false，导致导航栏常驻）。
  }

  @override
  void dispose() {
    // 离开查看器务必复位壳层沉浸态，否则回到首页后底栏会一直藏着。
    ShellNavigator.setChildImmersive(false);
    _pageController.dispose();
    _seamlessController.dispose();
    for (final c in _pageScaleStateControllers.values) {
      c.dispose();
    }
    _pageScaleStateControllers.clear();
    super.dispose();
  }

  /// 获取当前图片的 File 对象
  File? _getCurrentFile() {
    // 加密/流式场景：**逐页**判断 —— 当前页是流地址（http://）时没有本地文件，
    // 依赖本地文件的操作安全降级为 no-op；但同目录里混有的**明文**图片仍要正常返回
    // File，否则翻到明文页时详情 / 分享 / 删除会全部失效。
    if (widget.streamUrl != null) {
      final p = _pathAtIndex(_currentIndex);
      if (p == null || p.contains('://')) return null;
      return File(p);
    }

    if (widget.siblingItems != null &&
        _currentIndex < widget.siblingItems!.length) {
      final item = widget.siblingItems![_currentIndex];
      if (item is AssetEntity) {
        return _fileCache[_currentIndex];
      } else if (item is FileSystemEntity) {
        if (item.path.startsWith('remote://'))
          return _remoteCache[_currentIndex];
        return File(item.path);
      }
    } else if (widget.siblingAssets != null &&
        _currentIndex < widget.siblingAssets!.length) {
      return _fileCache[_currentIndex];
    } else if (_imageList.isNotEmpty && _currentIndex < _imageList.length) {
      final fp = _imageList[_currentIndex];
      if (fp.startsWith('remote://')) return _remoteCache[_currentIndex];
      return File(fp);
    }
    return null;
  }

  /// 获取当前图片对应的相册 [AssetEntity]（仅相册入口有，文件系统/远程为 null）。
  AssetEntity? _getCurrentAsset() {
    if (widget.siblingItems != null &&
        _currentIndex < widget.siblingItems!.length) {
      final item = widget.siblingItems![_currentIndex];
      if (item is AssetEntity) return item;
    } else if (widget.siblingAssets != null &&
        _currentIndex < widget.siblingAssets!.length) {
      return widget.siblingAssets![_currentIndex];
    }
    return null;
  }

  String _humanSize(int bytes) {
    const suffixes = ['B', 'KB', 'MB', 'GB'];
    var s = bytes.toDouble();
    var i = 0;
    while (s >= 1024 && i < suffixes.length - 1) {
      s /= 1024;
      i++;
    }
    return '${s.toStringAsFixed(1)} ${suffixes[i]}';
  }

  /// 刷新当前图片的尺寸/大小/格式，以及右上角 EXIF 拍摄参数副行。
  /// 解析当前页图片的原始尺寸（按高度适配模式需要）。
  /// 仅对本地文件/已缓存远程文件生效；SVG 与流式解密图保持 contained 适配。
  Future<void> _resolveCurrentImageSize() async {
    File? f;
    final path = _pathAtIndex(_currentIndex);
    if (path != null && !path.startsWith('remote://')) {
      f = File(path);
    } else if (_remoteCache[_currentIndex] != null) {
      f = _remoteCache[_currentIndex];
    }
    if (f == null || !f.existsSync()) return;
    // HEIF 不能交给 engine 整幅解码（issue #61 的 SIGABRT）。原生桥会顺带
    // 返回原始尺寸，这里只要 64px 缩略图就能拿到，开销极小；失败就保持
    // 「适应宽度」，不影响查看。
    if (isHeifFile(f)) {
      try {
        final r = await HeifDecoder.decode(f.path, 64);
        if (r != null && r.width > 0 && r.height > 0 && mounted) {
          setState(() {
            _imageSize = Size(r.width.toDouble(), r.height.toDouble());
          });
        }
      } catch (_) {}
      return;
    }
    // JXL：`image` 包与 engine 都不认识 JXL，走头部解析（只读几百字节，
    // 不解码像素），避免回退到 FileImage 整幅解码失败、尺寸始终为 null。
    if (isJxlFile(f)) {
      try {
        final header = await _readHeaderBytes(f, 1024 * 1024);
        final info = JxlInfo.parse(header);
        if (info.width > 0 && info.height > 0 && mounted) {
          setState(() {
            _imageSize = Size(info.width.toDouble(), info.height.toDouble());
          });
        }
      } catch (_) {}
      return;
    }
    try {
      // 优先用文件头解析尺寸（零解码开销，不重复解码正在显示的图）；
      // AVIF 等 image 包不支持的格式回退到下方 provider 完整解码路径。
      ImageEditInfo? info;
      try {
        final header = await _readHeaderBytes(f, 1024 * 1024);
        info = await _editService.readInfo(header);
      } catch (_) {
        info = null;
      }
      final resolved = info;
      if (resolved != null && mounted) {
        setState(() {
          _imageSize = Size(
            resolved.width.toDouble(),
            resolved.height.toDouble(),
          );
        });
        return;
      }
      // 这条回退会把整幅图解码进内存（只为读尺寸）。几十 MB 的原图足以把
      // 内存峰值推高一截，超大文件干脆跳过：尺寸拿不到时按「适应宽度」显示，
      // 不影响查看。
      try {
        if (await f.length() > 40 * 1024 * 1024) return;
      } catch (_) {}
      // 这里要的是**原始**尺寸，不能降采样；HEIF 已在上方单独走原生桥取尺寸，
      // 走到这里的只会是 Skia 能解的格式，FileImage 不会触发 engine abort。
      final provider = f.path.toLowerCase().endsWith('.avif')
          ? FileAvifImage(f) as ImageProvider
          : FileImage(f) as ImageProvider;
      final completer = Completer<ImageInfo>();
      final listener = ImageStreamListener(
        (info, _) {
          if (!completer.isCompleted) completer.complete(info);
        },
        onError: (e, s) {
          if (!completer.isCompleted) completer.completeError(e);
        },
      );
      final stream = provider.resolve(ImageConfiguration.empty);
      stream.addListener(listener);
      try {
        final info = await completer.future.timeout(const Duration(seconds: 3));
        if (mounted) {
          setState(() {
            _imageSize = Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            );
          });
        }
        info.dispose();
      } finally {
        stream.removeListener(listener);
      }
    } catch (_) {}
  }

  // ===================== 无缝浏览模式（issue #109） =====================

  /// 总页数（与 build 里 totalCount 同一优先级，翻页/无缝两视图共用）。
  int get _totalItemCount =>
      widget.siblingItems?.length ??
      widget.siblingAssets?.length ??
      _imageList.length;

  /// 无缝条目高度：屏宽 × 宽高比(h/w)，未解析按 1.0 估算。
  double _seamlessItemHeight(int index, double screenW) =>
      screenW * (_seamlessAspect[index] ?? 1.0);

  /// 目标页的滚动偏移：其前面所有条目高度之和（未解析项按估算值计入）。
  double _seamlessOffsetFor(int target, double screenW) {
    var off = 0.0;
    for (var i = 0; i < target && i < _totalItemCount; i++) {
      off += _seamlessItemHeight(i, screenW);
    }
    return off;
  }

  /// 滚动偏移反推当前页索引：以「视口顶边落在哪个条目内」计。
  int _seamlessIndexFor(double offset, double screenW) {
    var acc = 0.0;
    final n = _totalItemCount;
    for (var i = 0; i < n; i++) {
      final h = _seamlessItemHeight(i, screenW);
      if (offset < acc + h) return i;
      acc += h;
    }
    return n - 1;
  }

  /// 无缝条目的本地 File（镜像翻页 builder 的取文件逻辑）。
  /// 远程/相册条目可能尚未就位 —— 由 [_ensureSeamlessItemLoaded] 按需加载。
  File? _seamlessFileFor(int index) {
    if (widget.siblingItems != null && index < widget.siblingItems!.length) {
      final item = widget.siblingItems![index];
      if (item is AssetEntity) return _fileCache[index];
      if (item is FileSystemEntity) {
        final path = item.path;
        if (path.startsWith('remote://')) return _remoteCache[index];
        return File(path);
      }
    }
    if (widget.siblingAssets != null &&
        index < widget.siblingAssets!.length) {
      return _fileCache[index];
    }
    final path = _pathAtIndex(index);
    if (path == null) return null;
    // remote://（siblingPaths-only 的远程浏览入口，与翻页 builder 的 else
    // 分支一致）：从下载缓存取 —— 此前漏了这条，下载完成后仍返回 null，
    // 无缝列表永远停在加载占位（黑屏 + 转圈，2026-12-15 用户反馈）。
    if (path.startsWith('remote://')) return _remoteCache[index];
    if (path.startsWith('http')) return null;
    return File(path);
  }

  /// 条目未就位时触发对应加载（远程下载 / 相册原图导出）。
  void _ensureSeamlessItemLoaded(int index) {
    if (index < 0 || index >= _totalItemCount) return;
    final path = _pathAtIndex(index);
    if (path != null && path.startsWith('remote://')) {
      _loadRemoteFile(index);
    }
    if (widget.siblingItems != null || widget.siblingAssets != null) {
      _loadAssetFile(index);
    }
  }

  /// 解析条目真实宽高比（只读头部、不解码像素），成功后校正列表高度。
  /// SVG / AVIF / 流式解密图没有可靠的头尺寸 → 保持 1.0 估算，不影响浏览。
  Future<void> _resolveSeamlessAspect(int index) async {
    if (index < 0 ||
        index >= _totalItemCount ||
        _seamlessAspect.containsKey(index) ||
        _seamlessAspectResolving.contains(index)) {
      return;
    }
    final f = _seamlessFileFor(index);
    if (f == null || !f.existsSync()) return;
    _seamlessAspectResolving.add(index);
    try {
      double? aspect;
      if (isHeifFile(f)) {
        // HEIF 走原生桥取尺寸（64px 缩略图级开销，规避 engine 整幅解码
        // 的 SIGABRT 风险，与 _resolveCurrentImageSize 同策略）。
        final r = await HeifDecoder.decode(f.path, 64);
        if (r != null && r.width > 0 && r.height > 0) {
          aspect = r.height / r.width;
        }
      } else if (isJxlFile(f)) {
        final header = await _readHeaderBytes(f, 1024 * 1024);
        final info = JxlInfo.parse(header);
        if (info.width > 0 && info.height > 0) {
          aspect = info.height / info.width;
        }
      } else {
        final header = await _readHeaderBytes(f, 1024 * 1024);
        final info = await _editService.readInfo(header);
        if (info.width > 0 && info.height > 0) {
          aspect = info.height / info.width;
        }
      }
      if (aspect != null && mounted) {
        setState(() => _seamlessAspect[index] = aspect!);
      }
    } catch (_) {
      // 头部解析失败：保持 1.0 估算，不影响浏览。
    } finally {
      _seamlessAspectResolving.remove(index);
    }
  }

  /// 无缝列表滚动监听：反推当前页 + 邻近预取（远程下载/相册导出/宽高比解析）。
  void _onSeamlessScroll() {
    if (!_seamlessMode || !_seamlessController.hasClients) return;
    final screenW = MediaQuery.sizeOf(context).width;
    final idx = _seamlessIndexFor(_seamlessController.offset, screenW);
    for (var i = idx - 2; i <= idx + 2; i++) {
      _ensureSeamlessItemLoaded(i);
      _resolveSeamlessAspect(i);
    }
    if (idx != _currentIndex) {
      setState(() {
        _currentIndex = idx;
        _rotation = 0.0;
        _imageSize = null;
      });
      if (_fitMode == 1 || _fitMode == 2) _resolveCurrentImageSize();
      _refreshMeta();
    }
  }

  /// 进入 / 退出无缝浏览（右上角菜单第四项，与三种缩放模式互斥）。
  void _toggleSeamlessMode() {
    setState(() {
      _seamlessMode = !_seamlessMode;
      // 切换浏览方式必复位缩放态：否则带着「放大中」的标记切回去，
      // 列表滚动会一直被 NeverScrollableScrollPhysics 冻住。
      _seamlessZoomed = false;
      _seamlessMultiTouch = false;
      _seamlessPointers = 0;
      _seamlessLastScale = 1.0;
    });
    // 持久化：与三种缩放模式一致，退出查看器再进入保持上次的浏览方式。
    PreferencesService.saveImageSeamlessMode(_seamlessMode);
    if (_seamlessMode) {
      _seamlessController.addListener(_onSeamlessScroll);
      // 进入：等列表这一帧挂上 controller 后跳到当前图位置（偏移按已知
      // 宽高比 + 估算值累计，随后随解析结果校正）；同时预取当前附近条目。
      final screenW = MediaQuery.sizeOf(context).width;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_seamlessMode) return;
        if (_seamlessController.hasClients) {
          _seamlessController.jumpTo(
            _seamlessOffsetFor(_currentIndex, screenW),
          );
        }
        for (var i = _currentIndex - 2; i <= _currentIndex + 2; i++) {
          _ensureSeamlessItemLoaded(i);
          _resolveSeamlessAspect(i);
        }
      });
    } else {
      _seamlessController.removeListener(_onSeamlessScroll);
      // 退出：翻页视图对准退出时正在看的这张。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        }
      });
    }
  }

  /// 无缝条目：宽=屏宽、高=屏宽×宽高比，图片按宽度铺满；加载中给转圈占位。
  Widget _buildSeamlessItem(int index, double screenW) {
    Widget content;

    final path = _pathAtIndex(index);
    if (path != null && path.startsWith('http://')) {
      // 保险箱流式解密：HEIF 名走原生桥安全解码，其余直接 NetworkImage。
      content = _isHeifName(_titleOf(index))
          ? _HeifStreamImage(url: path, targetSide: (screenW * 2).round())
          : Image(
              image: NetworkImage(path),
              fit: BoxFit.fitWidth,
              loadingBuilder: (ctx, child, loading) =>
                  loading == null ? child : _seamlessPlaceholder(),
            );
    } else {
      _ensureSeamlessItemLoaded(index);
      _resolveSeamlessAspect(index);
      final f = _seamlessFileFor(index);
      // 用非空局部变量承接有效文件：`valid` 布尔量无法帮 Dart 的流分析
      // 推导出 f 非空（赋值发生在 try/catch 内，提升会被打断）。
      File? img;
      if (f != null) {
        try {
          if (f.existsSync() && f.lengthSync() > 16) img = f;
        } catch (_) {
          img = null;
        }
      }
      if (img == null) {
        content = _seamlessPlaceholder();
      } else if (FileUtils.isSvg(img.path)) {
        content = SvgPicture.file(img, fit: BoxFit.contain);
      } else if (img.path.toLowerCase().endsWith('.avif')) {
        content = Image(image: FileAvifImage(img), fit: BoxFit.contain);
      } else {
        content = Image(
          image: _seamlessProvider(img),
          fit: BoxFit.fitWidth,
          loadingBuilder: (ctx, child, loading) =>
              loading == null ? child : _seamlessPlaceholder(),
        );
      }
    }

    // 捏合缩放（复用 PDF 阅读器同一套手势方案）：
    // 缩放恒用双指（scaleEnabled），放大后单指平移已放大的图（panEnabled）。
    // 倍率只在手势结束时落到 state，避免重建打断进行中的缩放手势。
    final itemHeight = _seamlessItemHeight(index, screenW);
    return SizedBox(
      width: screenW,
      height: itemHeight,
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 5.0,
        scaleEnabled: true,
        panEnabled: _seamlessZoomed,
        onInteractionUpdate: (details) {
          // 仅记录倍率，不触发重建
          _seamlessLastScale = details.scale;
        },
        onInteractionEnd: (_) {
          final zoomed = _seamlessLastScale > 1.02;
          _seamlessLastScale = 1.0;
          if (zoomed != _seamlessZoomed && mounted) {
            setState(() => _seamlessZoomed = zoomed);
          }
        },
        child: content,
      ),
    );
  }

  Widget _seamlessPlaceholder() => const Center(
        child: CircularProgressIndicator(color: Colors.white70),
      );

  /// 无缝条目解码 provider：只按**屏宽**约束降采样（纵向长列表不需要屏高
  /// 上限），单张内存占用远低于翻页模式的等边上限。
  ImageProvider _seamlessProvider(File f) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final double want =
        MediaQuery.sizeOf(context).width * (dpr > 2.0 ? 2.0 : dpr);
    final int side = want.clamp(720.0, _kMaxDecodeSide.toDouble()).round();
    return imageProviderForFile(f, cacheWidth: side, lossless: true);
  }

  /// 无缝浏览列表：纵向连续滚动，图片间无间隙、无翻页动画。
  Widget _buildSeamlessList() {
    final screenW = MediaQuery.sizeOf(context).width;
    return Listener(
      // 双指捏合优先：≥2 指按下立刻关掉列表滚动，指针全部抬起后恢复。
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        _seamlessPointers++;
        if (_seamlessPointers >= 2 && !_seamlessMultiTouch) {
          setState(() => _seamlessMultiTouch = true);
        }
      },
      onPointerUp: (_) => _releaseSeamlessPointer(),
      onPointerCancel: (_) => _releaseSeamlessPointer(),
      child: ListView.builder(
        controller: _seamlessController,
        physics: (_seamlessZoomed || _seamlessMultiTouch)
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(),
        itemCount: _totalItemCount,
        itemBuilder: (context, index) => _buildSeamlessItem(index, screenW),
      ),
    );
  }

  /// 指针抬起/取消：多指状态回落到单指后恢复列表滚动。
  void _releaseSeamlessPointer() {
    if (_seamlessPointers > 0) _seamlessPointers--;
    if (_seamlessPointers < 2 && _seamlessMultiTouch) {
      setState(() => _seamlessMultiTouch = false);
    }
  }

  /// 全屏查看时的解码尺寸上限（长边像素）。
  ///
  /// 为什么必须限制：`FileImage` 是**全尺寸解码**，Android 侧走 engine 的
  /// `ImageGenerator`（底层 `ImageDecoder` / `BitmapFactory`）。一张一亿像素的
  /// 照片要申请约 400 MB 位图，分配失败时 Java 侧抛异常，而 engine 在
  /// `android_image_generator.cc:117` 用
  /// `FML_CHECK(fml::jni::CheckException(env))` 断言 —— 断言失败即 SIGABRT，
  /// Dart 侧连 catch 的机会都没有（issue #60 报的就是这一行）。
  /// 所以只能在**解码前**把目标尺寸压下来，事后 try/catch 兜不住。
  static const int _kMaxDecodeSide = 4096;

  /// 构造查看用的 provider：按屏幕尺寸（含像素比，最多 2 倍）降采样解码，
  /// 既避免超大图整幅解码炸内存，也保证缩放后仍有足够细节。
  /// AVIF 走 flutter_avif 自带解码器（异常可被 Dart 捕获），保持原样。
  ///
  /// HEIC/HEIF 由 [imageProviderForFile] 转交原生桥安全解码：engine 的
  /// AndroidImageGenerator 会**无视**这里的降采样尺寸整幅解码，且 Java 侧
  /// 一抛异常就 FML_CHECK → SIGABRT（issue #60 / #61），ResizeImage 挡不住。
  ImageProvider _viewerProvider(File file, bool isAvif, BuildContext context) {
    if (isAvif) return FileAvifImage(file);
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // 超过 2 倍像素比对人眼已无收益，只是白占内存。
    final double want =
        math.max(size.width, size.height) * (dpr > 2.0 ? 2.0 : dpr);
    final int side = want.clamp(720.0, _kMaxDecodeSide.toDouble()).round();
    // 全屏查看的 HEIC 走 PNG 无损输出，避免 JPEG(88) 二次有损压缩；缩略图
    // 调用点不传 lossless，仍用 JPEG 保滚动性能。
    return imageProviderForFile(
      file,
      cacheWidth: side,
      cacheHeight: side,
      lossless: true,
    );
  }

  /// 当前页位图**解码后**的实际像素尺寸（photo_view 的 childSize 语义）。
  ///
  /// 必须与 [_viewerProvider] 的解码上限同参推导（长边 = side，保比例），
  /// 否则 contained / 原始大小会按错误的基准计算。AVIF 走 [FileAvifImage]
  /// 全尺寸解码，位图即原始尺寸。解析失败返回 null，查看器回退 contained。
  Size? _decodedChildSize(File? imgFile, bool isAvif, BuildContext context) {
    final original = _imageSize;
    if (imgFile == null ||
        original == null ||
        original.width <= 0 ||
        original.height <= 0) {
      return null;
    }
    if (isAvif) return original;
    // AVIF 全尺寸解码、位图即原始尺寸；JXL 与 HEIF 都按同一 side 降采样，
    // 这里的 childSize 必须同步缩小，否则「适应高度 / 原始大小」会按错误的
    // 基准计算缩放（JXL 首次进入查看器时曾表现为图片偏小）。
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final double want =
        math.max(size.width, size.height) * (dpr > 2.0 ? 2.0 : dpr);
    final double side = want.clamp(720.0, _kMaxDecodeSide.toDouble());
    final factor = math.min(
      1.0,
      side / math.max(original.width, original.height),
    );
    return Size(original.width * factor, original.height * factor);
  }

  /// 只读文件前 [length] 字节（不足则读全部），用于头部解析，避免整文件读入。
  static Future<Uint8List> _readHeaderBytes(File file, int length) async {
    final raf = await file.open(mode: FileMode.read);
    try {
      final size = await raf.length();
      final n = size < length ? size : length;
      return await raf.read(n);
    } finally {
      await raf.close();
    }
  }

  Future<void> _refreshMeta() async {
    final file = _getCurrentFile();
    if (file == null || !file.existsSync()) {
      if (mounted) setState(() => _currentDims = null);
      return;
    }
    try {
      // 只读文件头部（1MB）给解码器取尺寸/格式：此前 readAsBytes() 会把
      // 整张 30MB 原图读进内存，翻页时瞬时分配巨大。极少数把 SOF 写在
      // 1MB 之后的畸形 JPEG 走完整读取回退。
      Uint8List headerBytes;
      try {
        headerBytes = await _readHeaderBytes(file, 1024 * 1024);
      } catch (_) {
        headerBytes = await file.readAsBytes();
      }
      ImageEditInfo info;
      try {
        info = await _editService.readInfo(headerBytes);
      } catch (_) {
        // 只有把 SOF 写在 1 MB 之后的畸形图才需要整文件重试。超大文件不再
        // 整读 —— 为了一行尺寸/格式把几十 MB 拉进内存不值得，直接放弃刷新。
        if (await file.length() > 64 * 1024 * 1024) rethrow;
        info = await _editService.readInfo(await file.readAsBytes());
      }
      final size = await file.length();
      // 文件修改时间（顶部条显示）
      String? modified;
      try {
        final stat = await file.stat();
        modified = stat.modified
            .toString()
            .replaceFirst('.000', '')
            .split('.')
            .first;
      } catch (_) {
        modified = null;
      }
      // 轻量 EXIF 读取：取设备/快门/ISO/光圈文本字段 + GPS 坐标，不做直方图/网络反编码。
      ImageMetadata? exif;
      try {
        final meta = await ImageMetadataService.instance.readExifOnly(file);
        // readExifOnly 永远非 null；无 EXIF 时 hasExif=false，副行不显示。
        exif = meta.hasExif ? meta : null;
      } catch (_) {
        exif = null;
      }
      // 位置：相册 AssetEntity 优先（零解析），否则回退 EXIF GPS 坐标。
      double? lat, lng;
      final asset = _getCurrentAsset();
      if (asset != null && asset.latitude != null && asset.longitude != null) {
        lat = asset.latitude;
        lng = asset.longitude;
      }
      if (lat == null && exif != null) {
        lat = exif.latitudeNum;
        lng = exif.longitudeNum;
      }
      String? locText;
      if (lat != null && lng != null) {
        locText =
            '${lat.abs().toStringAsFixed(6)}°${lat >= 0 ? 'N' : 'S'}, ${lng.abs().toStringAsFixed(6)}°${lng >= 0 ? 'E' : 'W'}';
      }
      if (!mounted) return;
      setState(() {
        _currentDims = '${info.width} x ${info.height}';
        _currentFormat = info.format;
        _currentSizeStr = _humanSize(size);
        _currentModified = modified;
        _currentExif = exif;
        _currentLocationText = locText;
        _currentLat = lat;
        _currentLng = lng;
      });
    } catch (_) {
      if (mounted) setState(() => _currentDims = null);
    }
  }

  /// 打开图片编辑器（远程图片先下载到缓存）。
  Future<void> _openEditor() async {
    final l10n = L10n.of(context);
    var file = _getCurrentFile();
    if (file == null) return;
    String localPath = file.path;
    if (localPath.startsWith('remote://')) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.editor_downloading)));
      final cached = await FileManagerProvider.downloadRemoteFileToCache(
        localPath,
      );
      if (cached == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.editor_unsupported),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      localPath = cached;
    }
    if (!mounted) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ImageEditorScreen(imagePath: localPath),
      ),
    );
    if (result == true && mounted) setState(() {});
  }

  /// 顺时针旋转当前图片 90 度并就地保存（覆盖原文件，保留 PNG/JPEG 格式）。
  /// 查看态旋转：仅改变预览角度，不写回文件，瞬时完成、无提示。
  void _rotateImage90() {
    setState(() {
      _rotation += math.pi / 2;
    });
  }

  void _showImageOptions() {
    final l10n = L10n.of(context);
    final file = _getCurrentFile();
    final filePath = file?.path;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final primary = theme.colorScheme.primary;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        file?.path.split('/').last.split('\\').last ?? 'Image',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (filePath != null && FileUtils.isArchive(filePath)) ...[
                ListTile(
                  leading: Icon(Broken.archive, color: primary, size: 22),
                  title: Text(l10n.ui_extract),
                  onTap: () {
                    Navigator.pop(ctx);
                    _extractArchive();
                  },
                ),
              ],
              ListTile(
                leading: Icon(Broken.document_copy, color: primary, size: 22),
                title: Text(l10n.ui_copy),
                onTap: () {
                  Navigator.pop(ctx);
                  _copyToClipboard();
                },
              ),
              ListTile(
                leading: Icon(Broken.scissor, color: primary, size: 22),
                title: Text(l10n.ui_cut),
                onTap: () {
                  Navigator.pop(ctx);
                  _cutToClipboard();
                },
              ),
              if (filePath != null) ...[
                ListTile(
                  leading: Icon(Broken.folder_open, color: primary, size: 22),
                  title: Text(l10n.msgcd8264f1),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showInLocation();
                  },
                ),
                ListTile(
                  leading: Icon(Broken.edit, color: primary, size: 22),
                  title: Text(l10n.msgc8ce4b36),
                  onTap: () {
                    Navigator.pop(ctx);
                    _renameFile();
                  },
                ),
                ListTile(
                  leading: Icon(Broken.eye, color: primary, size: 22),
                  title: Text(l10n.msg2a4cfb07),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openWith();
                  },
                ),
              ],
              ListTile(
                leading: Icon(Broken.info_circle, color: primary, size: 22),
                title: Text(l10n.ui_properties),
                onTap: () {
                  Navigator.pop(ctx);
                  _showImageInfo();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, size: 22),
                title: Text(l10n.ui_share),
                onTap: () {
                  Navigator.pop(ctx);
                  _shareCurrentImage();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _copyToClipboard() {
    final file = _getCurrentFile();
    if (file == null) return;
    final provider = context.read<FileManagerProvider>();
    provider.setClipboard([file.path], isCut: false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${p.basename(file.path)} to clipboard')),
    );
  }

  void _cutToClipboard() {
    final file = _getCurrentFile();
    if (file == null) return;
    final provider = context.read<FileManagerProvider>();
    provider.setClipboard([file.path], isCut: true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cut ${p.basename(file.path)} to clipboard')),
    );
  }

  void _showInLocation() {
    final currentPath = _pathAtIndex(_currentIndex);
    if (currentPath == null) return;
    final fmProvider = context.read<FileManagerProvider>();
    // 后台 Browse 已正确加载目录并高亮（showFileInLocation / showRemoteFileInLocation 负责），
    // 唯一缺失的是首页顶层 Tab 仍停留在「分类」页。先置位 navigateToBrowseTab，
    // 由首页 ValueListenableBuilder 在 pop 回首页后完成「切到浏览 Tab」的顶层切换，
    // 本地与远程路径均适用。
    fmProvider.setNavigateToBrowseTab(true);
    // 一次性弹回首页（关闭图片浏览页及可能的上层路由），与全局搜索/最近文件跳转一致
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (currentPath.startsWith('remote://')) {
      fmProvider.showRemoteFileInLocation(currentPath);
    } else {
      fmProvider.showFileInLocation(currentPath);
    }
  }

  Future<void> _renameFile() async {
    final file = _getCurrentFile();
    if (file == null) return;
    final l10n = L10n.of(context);

    final newName = await FileActionDialogs.showRenameDialog(
      context,
      currentName: p.basename(file.path),
      title: l10n.msgc8ce4b36,
      hint: l10n.msgf139c5cf,
      actionText: l10n.msgc8ce4b36,
    );
    if (newName == null) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    try {
      await context.read<FileManagerProvider>().renameFile(
        file.path,
        trimmed,
        context,
      );
      final newPath = p.join(file.parent.path, trimmed);

      if (widget.siblingItems != null &&
          _currentIndex < widget.siblingItems!.length) {
        final item = widget.siblingItems![_currentIndex];
        if (item is FileSystemEntity) {
          widget.siblingItems![_currentIndex] = File(newPath);
        }
      }
      if (_imageList.isNotEmpty && _currentIndex < _imageList.length) {
        _imageList[_currentIndex] = newPath;
      }

      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _openWith() {
    final file = _getCurrentFile();
    if (file == null) return;
    context.read<FileManagerProvider>().showOpenWithSheet(context, file.path);
  }

  void _extractArchive() {
    final file = _getCurrentFile();
    if (file == null) return;
    context.read<FileManagerProvider>().extractArchiveDirectly(
      context,
      file.path,
    );
  }

  Future<void> _shareCurrentImage() async {
    final file = _getCurrentFile();
    if (file != null && file.existsSync()) {
      // 统一走 FolderShareService：JPEG/PNG 图片会弹出「普通分享 / 安全分享」选择
      await FolderShareService.sharePaths(context, [file.path]);
    }
  }

  /// 删除「正在查看器里展示」的本地图片。
  ///
  /// ⚠️ 查看器用 FileImage 展示当前图片，引擎会持有该文件的句柄。Android
  /// FUSE/MediaProvider（华为畅享 e20 / MLD-AL00 实机，2026-12-09 用户截图）
  /// 在删除被占用的媒体文件时可能 unlink 已成功、却返回
  /// `FileSystemException: Owner died, errno = 130` —— 真机进一步确认：系统
  /// 提示「成功拦截」并把文件移入**相册回收站**（vivo 无此拦截层，直接删除
  /// 成功不报错）。若按异常直接中断，
  /// 后面的 pruneDeletedMediaPaths / 列表移除全被跳过，用户看到红条报错且
  /// 返回列表还残留已删图片（刷新后才消失）。
  /// 对策：① 删前剔除 FileImage 缓存，尽量释放占用句柄；
  /// ② 异常后**先按错误码识别华为的 Owner died(errno=130)**：该错误的语义
  ///    就是 FUSE 拦截了 unlink 并自行转交相册回收站，必须无条件视为删除成功。
  ///    2026-12-09 二次真机反馈：仅用 existsSync 兜底仍失败——华为转移后
  ///    MediaProvider 的存在性缓存没刷新，existsSync 仍报 true → 继续抛错。
  /// ③ 其他异常才用「文件是否仍存在」兜底判定，真权限错误照常抛出。
  Future<void> _deleteDisplayedFile(File file, {required bool toTrash}) async {
    try {
      PaintingBinding.instance.imageCache.evict(FileImage(file));
    } catch (_) {}
    try {
      if (toTrash) {
        await RecycleBinService.moveToTrash(file.path);
      } else {
        await file.delete();
      }
    } catch (e) {
      // EOWNERDEAD / "Owner died"：华为拦截删除并转入相册回收站，删除已生效。
      final ownerDied =
          (e is FileSystemException && e.osError?.errorCode == 130) ||
          e.toString().contains('Owner died');
      final stillThere = !ownerDied && tryExistsSync(file);
      if (stillThere) rethrow;
      debugPrint('[ImageViewer] 删除返回异常但删除已生效（ownerDied=$ownerDied），按成功处理: $e');
    }
  }

  /// existsSync 本身也可能被 FUSE 拒绝，读不到一律视为「文件已不在」。
  bool tryExistsSync(File file) {
    try {
      return file.existsSync();
    } catch (_) {
      return false;
    }
  }

  Future<void> _deleteCurrentImage() async {
    final l10n = L10n.of(context);
    final file = _getCurrentFile();

    // 检查是否为 AssetEntity（相册图片）
    AssetEntity? asset;
    if (widget.siblingItems != null &&
        _currentIndex < widget.siblingItems!.length) {
      final item = widget.siblingItems![_currentIndex];
      if (item is AssetEntity) asset = item;
    } else if (widget.siblingAssets != null &&
        _currentIndex < widget.siblingAssets!.length) {
      asset = widget.siblingAssets![_currentIndex];
    }

    if (file == null && asset == null) return;

    final (
      confirmed,
      toTrash,
    ) = await FileActionDialogs.showDeleteConfirmDialog(
      context,
      content: l10n.msgee14ee27,
      // 名称复用标题栏的 [_titleOf]：加密条目拿的是解密后的真实文件名，
      // 流式 URL 也已还原，与用户此刻看到的界面文字对得上。
      items: DeleteConfirmItems.from([
        DeleteConfirmItem(name: _titleOf(_currentIndex), isDirectory: false),
      ]),
    );

    if (confirmed != true) return;

    try {
      // 判断是否为远程路径
      final currentPath = _pathAtIndex(_currentIndex);
      final isRemote =
          currentPath != null && currentPath.startsWith('remote://');

      if (asset != null) {
        // 相册图片通过 PhotoManager 删除（系统相册语义，不走应用回收站）
        await PhotoManager.editor.deleteWithIds([asset.id]);
      } else if (file != null && file.existsSync()) {
        // 勾选「移入回收站」→ 移入应用回收站；否则直接删除
        await _deleteDisplayedFile(file, toTrash: toTrash == true);
      }
      if (!mounted) return;

      // 本地删除：即时裁剪 provider 列表（无需全量重扫）
      if (!isRemote && currentPath != null) {
        MediaProvider.instance?.pruneDeletedMediaPaths([currentPath]);
      }
      // 远程删除：同步删除远程目录原文件 + 裁剪 provider 列表
      if (isRemote && currentPath != null) {
        await FileManagerProvider.deleteRemotePath(currentPath);
        MediaProvider.instance?.pruneDeletedMediaPaths([currentPath]);
      }

      // 从列表中移除并导航
      final total =
          widget.siblingItems?.length ??
          widget.siblingAssets?.length ??
          _imageList.length;
      if (_imageList.isNotEmpty && _currentIndex < _imageList.length) {
        _imageList.removeAt(_currentIndex);
      }
      // 同步更新 siblingItems，使分类页返回后列表不再残留已删文件
      if (widget.siblingItems != null &&
          _currentIndex < widget.siblingItems!.length) {
        widget.siblingItems!.removeAt(_currentIndex);
      }
      if (total <= 1) {
        Navigator.pop(context);
        return;
      }
      // 调整索引
      final newTotal = total - 1;
      _currentIndex = _currentIndex.clamp(0, newTotal - 1);
      setState(() {});
      // 跳转到新的当前页
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_currentIndex);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showImageInfo() async {
    final l10n = L10n.of(context);
    final file = _getCurrentFile();
    if (file == null) return;

    String fileName = file.path.split('/').last.split('\\').last;
    String filePath = file.path;
    String sizeStr = '-';
    String modifiedStr = '-';

    try {
      if (file.existsSync()) {
        final stat = await file.stat();
        const suffixes = ['B', 'KB', 'MB', 'GB'];
        var s = stat.size.toDouble();
        var i = 0;
        while (s >= 1024 && i < suffixes.length - 1) {
          s /= 1024;
          i++;
        }
        sizeStr = '${s.toStringAsFixed(1)} ${suffixes[i]}';
        modifiedStr = stat.modified.toString().split('.').first;
      }
    } catch (_) {}

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ui_properties),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fileName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 12),
            _infoRow(l10n.ui_path, filePath),
            const SizedBox(height: 8),
            _infoRow(l10n.ui_size, sizeStr),
            const SizedBox(height: 8),
            _infoRow(l10n.img_dimensions, _currentDims ?? '-'),
            const SizedBox(height: 8),
            _infoRow(l10n.msg1303e638, modifiedStr),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.ui_close),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalCount = widget.siblingItems != null
        ? widget.siblingItems!.length
        : (widget.siblingAssets != null
              ? widget.siblingAssets!.length
              : _imageList.length);
    String currentTitle = L10n.of(context).image_fallback_title;
    if (widget.siblingItems != null &&
        _currentIndex < widget.siblingItems!.length) {
      final item = widget.siblingItems![_currentIndex];
      if (item is AssetEntity) {
        currentTitle = item.title ?? L10n.of(context).image_fallback_title;
      } else if (item is FileSystemEntity) {
        currentTitle = item.path.split('/').last.split('\\').last;
      }
    } else if (widget.siblingAssets != null &&
        _currentIndex < widget.siblingAssets!.length) {
      currentTitle =
          widget.siblingAssets![_currentIndex].title ??
          L10n.of(context).image_fallback_title;
    } else if (_imageList.isNotEmpty && _currentIndex < _imageList.length) {
      currentTitle = _titleOf(_currentIndex);
    }

    final screenH = MediaQuery.sizeOf(context).height;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: _showUI
            ? AppBar(
                backgroundColor: Colors.black.withValues(alpha: 0.55),
                elevation: 0,
                leading: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_currentIndex + 1} of $totalCount',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                centerTitle: false,
                titleSpacing: 0,
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: PopupMenuButton<int>(
                      tooltip: L10n.of(context).ui_image_fit_mode,
                      icon: Icon(
                        _fitMode == 1
                            ? Icons.height_rounded
                            : _fitMode == 2
                            ? Icons.crop_original_rounded
                            : Icons.fit_screen_rounded,
                        color: Colors.white,
                      ),
                      color: const Color(0xFF1E1E2E),
                      onSelected: (m) {
                        if (m == 3) {
                          // 无缝浏览：与三种缩放模式互斥（整块替换翻页视图）。
                          _toggleSeamlessMode();
                          return;
                        }
                        if (_seamlessMode) {
                          // 从无缝列表里选了缩放模式：先退出无缝再应用。
                          _toggleSeamlessMode();
                        }
                        setState(() => _fitMode = m);
                        PreferencesService.saveImageFitMode(m);
                        // 模式 1 需要「屏高/图高」，模式 2 需要真实尺寸推导
                        // childSize；未解析时两种模式都会退化成 contained。
                        if (m == 1 || m == 2) _resolveCurrentImageSize();
                        // 用户捏合过的页面处于 zoomed 态，photo_view 会跳过
                        // scaleBoundaries 变化的重算 —— reset 强制回到新模式的
                        // initialScale（带动画）。未缩放过的页面由重算路径处理。
                        _pageScaleStateControllers[_currentIndex]?.reset();
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 0,
                          child: Text(
                            L10n.of(context).ui_image_fit_width,
                            style: TextStyle(
                              color: _fitMode == 0
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 1,
                          child: Text(
                            L10n.of(context).ui_image_fit_height,
                            style: TextStyle(
                              color: _fitMode == 1
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 2,
                          child: Text(
                            L10n.of(context).ui_image_fit_original,
                            style: TextStyle(
                              color: _fitMode == 2
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        // 无缝浏览（issue #109）：开启后右侧打勾标识。
                        PopupMenuItem(
                          value: 3,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  L10n.of(context).ui_image_seamless,
                                  style: TextStyle(
                                    color: _seamlessMode
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (_seamlessMode)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : null,
        body: Stack(
          children: [
            // —— 下滑关闭（微信/Telegram 相册式，替代旧 Dismissible）——
            // 旧实现 Dismissible(direction: vertical) 内部用 **pan** 识别器，
            // 与 PageView 横向翻页在竞技场里不分轴，横滑稍带竖向分量就会误触发
            // 关闭；判定阈值又低（0.2）+ 关闭动画快，观感就是"黑屏闪退"。
            // 现改为显式 VerticalDrag：按轴分离（横滑归翻页）、只认**下滑**方向，
            // 图片跟手位移 + 轻微缩小，拖过屏幕高度 25% 或快甩才滑出关闭，
            // 否则回弹；上滑与放大状态（_isZoomed）下完全不响应。
            AnimatedSlide(
              offset: Offset(0, _swipeDownPx / screenH),
              duration: _swipeDragging
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: AnimatedScale(
                duration: _swipeDragging
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                scale: _swipeDownPx <= 0 || _swipeClosing
                    ? 1.0
                    : (1.0 - 0.15 * (_swipeDownPx / screenH)).clamp(0.85, 1.0),
                child: GestureDetector(
                  onTap: () {
                    _toggleShellUI();
                  },
                  onVerticalDragStart: _swipeCloseEnabled
                      ? _onSwipeDownStart
                      : null,
                  onVerticalDragUpdate: _swipeCloseEnabled
                      ? _onSwipeDownUpdate
                      : null,
                  onVerticalDragEnd: _swipeCloseEnabled
                      ? _onSwipeDownEnd
                      : null,
                  // 无缝模式：整列表纵向拼接滚动（替代 PhotoViewGallery 翻页）。
                  child: _seamlessMode
                      ? _buildSeamlessList()
                      : PhotoViewGallery.builder(
                    scrollPhysics: _isZoomed
                        ? const NeverScrollableScrollPhysics()
                        : const BouncingScrollPhysics(),
                    pageController: _pageController,
                    itemCount: totalCount,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                        _rotation = 0.0; // 切换图片重置查看态旋转
                        _imageSize = null;
                      });
                      if (_fitMode == 1 || _fitMode == 2) {
                        _resolveCurrentImageSize();
                      }
                      _preloadAdjacent(index);
                      _refreshMeta();
                    },
                    scaleStateChangedCallback: (state) {
                      setState(() {
                        _isZoomed = state != PhotoViewScaleState.initial;
                      });
                    },
                    builder: (context, index) {
                      File? imgFile;
                      Uint8List? thumbData;
                      String tagKey = 'img_$index';

                      // 加密图片：按**页索引**取各自的流式解密 URL 渲染。
                      // ⚠️ 不能整段统一用 widget.streamUrl：那样 N 页会渲染同一张，
                      //    左右滑过去画面纹丝不动（看着像翻页其实没翻）。
                      final cryptPath = _pathAtIndex(index);
                      if (cryptPath != null &&
                          cryptPath.startsWith('http://')) {
                        // 保险箱流式解密出来的 HEIC 同样不能交给 NetworkImage：
                        // engine 还是会走 AndroidImageGenerator → 可能 SIGABRT。
                        // 先落成本地临时文件，再走原生安全解码。
                        final bool streamHeif = _isHeifName(_titleOf(index));
                        return PhotoViewGalleryPageOptions.customChild(
                          child: Transform.rotate(
                            angle: _rotation,
                            child: streamHeif
                                ? _HeifStreamImage(
                                    url: cryptPath,
                                    targetSide: _kMaxDecodeSide,
                                  )
                                : Image(
                                    image: NetworkImage(cryptPath),
                                    fit: BoxFit.contain,
                                    loadingBuilder: (ctx, child, loading) {
                                      if (loading == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white70,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          initialScale: PhotoViewComputedScale.contained,
                          minScale: PhotoViewComputedScale.contained,
                          maxScale: PhotoViewComputedScale.covered * 4,
                          // hero tag 必须逐页唯一：固定值会让所有页共用同一个 tag。
                          heroAttributes: PhotoViewHeroAttributes(
                            tag: cryptPath,
                          ),
                          onTapUp: (context, details, controllerValue) {
                            _toggleShellUI();
                          },
                        );
                      }

                      if (widget.siblingItems != null) {
                        final item = widget.siblingItems![index];
                        if (item is AssetEntity) {
                          tagKey = item.id;
                          imgFile = _fileCache[index];
                          thumbData = ThumbnailCache.getCached(item.id);
                        } else if (item is FileSystemEntity) {
                          tagKey = item.path;
                          if (item.path.startsWith('remote://')) {
                            imgFile = _remoteCache[index];
                            if (imgFile == null) _loadRemoteFile(index);
                          } else {
                            imgFile = File(item.path);
                          }
                        }
                      } else if (widget.siblingAssets != null) {
                        final asset = widget.siblingAssets![index];
                        tagKey = asset.id;
                        imgFile = _fileCache[index];
                        thumbData = ThumbnailCache.getCached(asset.id);
                      } else {
                        final path = _imageList[index];
                        tagKey = path;
                        if (path.startsWith('remote://')) {
                          imgFile = _remoteCache[index];
                          if (imgFile == null) _loadRemoteFile(index);
                        } else {
                          imgFile = File(path);
                        }
                      }

                      // 远程图片下载中：显示加载指示，避免空白。
                      if (imgFile == null &&
                          _pathAtIndex(index)?.startsWith('remote://') ==
                              true) {
                        return PhotoViewGalleryPageOptions.customChild(
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white70,
                            ),
                          ),
                          heroAttributes: PhotoViewHeroAttributes(tag: tagKey),
                        );
                      }

                      final bool isValidFile =
                          imgFile != null &&
                          imgFile.existsSync() &&
                          imgFile.lengthSync() > 16;
                      final bool isAvif =
                          imgFile != null &&
                          imgFile.path.toLowerCase().endsWith('.avif');
                      final bool isSvg =
                          imgFile != null && FileUtils.isSvg(imgFile.path);

                      if (isSvg) {
                        return PhotoViewGalleryPageOptions.customChild(
                          child: SvgPicture.file(imgFile, fit: BoxFit.contain),
                          initialScale: PhotoViewComputedScale.contained,
                          minScale: PhotoViewComputedScale.contained,
                          maxScale: PhotoViewComputedScale.covered * 4,
                          heroAttributes: PhotoViewHeroAttributes(tag: tagKey),
                        );
                      }

                      final ImageProvider provider = isValidFile
                          ? _viewerProvider(imgFile, isAvif, context)
                          : (thumbData != null
                                ? MemoryImage(thumbData)
                                : MemoryImage(_kTransparentImage));

                      // 显示模式：0=适应宽度(contained) 1=适应高度(屏高/图高) 2=原始大小(1.0)
                      //
                      // childSize 必须传**位图解码后的实际尺寸**：photo_view 的
                      // contained / 原始大小都以 childSize 为基准计算；旧实现不传，
                      // photo_view 退回视口尺寸 ⇒ contained == 1.0 == 「原始大小」，
                      // 三种模式全部塌缩成「适应窗口」（issue #77「切原始大小没
                      // 反应」的根因）。尺寸未解析 / 缩略图兜底时为 null，回退
                      // contained（与旧行为一致）。
                      final Size? childSize = isValidFile
                          ? _decodedChildSize(imgFile, isAvif, context)
                          : null;
                      final double? fitScale = _fitMode == 0
                          ? null
                          : (_fitMode == 2
                                ? 1.0
                                : (childSize != null && childSize.height > 0
                                      ? MediaQuery.sizeOf(context).height /
                                            childSize.height
                                      : null));
                      // 模式 2 的下限放宽到 min(1.0, contained)：大图允许捏合缩小
                      // 回适应窗口（旧实现 minScale 锁死 1.0 无法缩小）；小图的
                      // contained > 1，取 1.0 避免「打开就小于下限」。
                      // photo_view 的 minScale 形参是 dynamic（数值或
                      // PhotoViewComputedScale 符号常量均可），这里保持同型。
                      final dynamic minScale;
                      if (childSize == null) {
                        minScale = fitScale ?? PhotoViewComputedScale.contained;
                      } else {
                        final viewport = MediaQuery.sizeOf(context);
                        final contained = math.min(
                          viewport.width / childSize.width,
                          viewport.height / childSize.height,
                        );
                        minScale = _fitMode == 2
                            ? math.min(1.0, contained)
                            : contained;
                      }
                      return PhotoViewGalleryPageOptions.customChild(
                        child: Transform.rotate(
                          angle: _rotation,
                          child: Image(image: provider, fit: BoxFit.contain),
                        ),
                        childSize: childSize,
                        initialScale:
                            fitScale ?? PhotoViewComputedScale.contained,
                        minScale: minScale,
                        maxScale: PhotoViewComputedScale.covered * 4,
                        heroAttributes: PhotoViewHeroAttributes(tag: tagKey),
                        scaleStateController: _pageScaleStateControllers
                            .putIfAbsent(
                              index,
                              PhotoViewScaleStateController.new,
                            ),
                        onTapUp: (context, details, controllerValue) {
                          _toggleShellUI();
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            if (_showUI) ...[
              // 顶部元信息条（EXIF + 尺寸 / 大小 / 格式）
              Positioned(left: 0, right: 0, top: 0, child: _buildTopMetaBar()),
              // 底部操作按钮栏：分享 · 旋转 · 编辑 · 删除 · 更多（三点）
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildBottomActionBar(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 右上角 EXIF 副行：光圈 · 快门 · ISO · 设备，无相关字段时自动跳过。
  String _buildExifSubtitle(ImageMetadata exif) {
    final parts = <String>[];
    if (exif.aperture != null && exif.aperture!.isNotEmpty) {
      // service 返回形如 "F:2.8"，统一为 "f/2.8"。
      final v = exif.aperture!.startsWith('F:')
          ? exif.aperture!.substring(2)
          : exif.aperture!;
      parts.add('f/$v');
    }
    if (exif.shutter != null && exif.shutter!.isNotEmpty) {
      // service 返回形如 "S:1/100" 或 "S:2.0s"，去掉前缀并补 s。
      final v = exif.shutter!.startsWith('S:')
          ? exif.shutter!.substring(2)
          : exif.shutter!;
      parts.add(v.endsWith('s') ? v : '$v');
    }
    if (exif.iso != null && exif.iso!.isNotEmpty) {
      parts.add('ISO${exif.iso}');
    }
    if (exif.device != null && exif.device!.isNotEmpty) {
      parts.add(exif.device!);
    }
    return parts.join('  ·  ');
  }

  /// 点击位置信息，用 geo: URI 唤起系统地图查看拍摄坐标（离线可用，无需 API key）。
  Future<void> _openLocationInMap() async {
    final lat = _currentLat;
    final lng = _currentLng;
    if (lat == null || lng == null) return;
    final q = '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
    final uri = Uri.parse('geo:$q?q=$q');
    try {
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    } catch (_) {
      // 无地图 App 时静默忽略。
    }
  }

  /// 顶部元信息条：显示 EXIF 拍摄参数（如有）+ 尺寸 / 大小 / 格式。
  Widget _buildTopMetaBar() {
    final l10n = L10n.of(context);
    final dims = _currentDims ?? '…';
    final size = _currentSizeStr ?? '…';
    final fmt = _currentFormat ?? '…';
    final modified = _currentModified ?? '…';
    final exifSubtitle = _currentExif != null
        ? _buildExifSubtitle(_currentExif!)
        : '';
    // 仅当存在实际拍摄参数字段（光圈/快门/ISO/设备…）才显示标题，
    // 避免「有 EXIF 块但无参数字段」的图片误显示拍摄参数标题。
    final hasExif = exifSubtitle.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 尺寸/大小（左，自适应占满剩余空间） + 格式/时间（右，wrap content，整体右移）。
            // 右侧列内部左对齐，使"格式"和"时间"对齐；整体不 Expanded，靠左侧 Expanded 推到右边，
            // 避免英文 Dimensions/Format/Time 标签过长时挤压左侧尺寸值。
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoLine(l10n.img_dimensions, dims),
                      const SizedBox(height: 4),
                      _infoLine(l10n.ui_size, size),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoLine(l10n.img_info_format, fmt),
                    const SizedBox(height: 4),
                    _infoLine(l10n.img_info_file_time, modified),
                  ],
                ),
              ],
            ),
            // 拍摄参数最下方：有则显示，无则不显示（切换图片时不突兀）。
            if (hasExif) ...[
              const SizedBox(height: 6),
              _infoLine(l10n.img_info_camera_params, exifSubtitle),
            ],
            // 拍摄位置（GPS）：有则显示，点击用 geo: 唤起地图查看，无则不显示。
            if (_currentLocationText != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: _openLocationInMap,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _infoLine(
                        l10n.img_info_shoot_location,
                        _currentLocationText!,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 顶部信息条的单行：标签在左、值在右。
  Widget _infoLine(String label, String value) {
    return RichText(
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// 底部操作按钮栏：分享 · 旋转 · 编辑 · 删除 · 更多（三点），从左到右。
  Widget _buildBottomActionBar() {
    final l10n = L10n.of(context);
    final items = <Widget>[
      _ActionBarButton(
        icon: Icons.share_outlined,
        label: l10n.ui_share,
        onTap: _shareCurrentImage,
      ),
      _ActionBarButton(
        icon: Icons.rotate_right_rounded,
        label: l10n.img_rotate,
        onTap: _rotateImage90,
      ),
      _ActionBarButton(
        icon: Broken.edit_2,
        label: l10n.menu_edit_image,
        onTap: _openEditor,
      ),
      _ActionBarButton(
        icon: Broken.trash,
        label: l10n.ui_delete,
        color: Colors.redAccent,
        onTap: _deleteCurrentImage,
      ),
      _ActionBarButton(
        icon: Broken.more,
        label: l10n.ui_more,
        onTap: _showImageOptions,
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.75), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      child: SafeArea(
        top: false,
        child: Row(children: [for (final item in items) Expanded(child: item)]),
      ),
    );
  }
}

/// 底部操作栏单个按钮（图标在上、文字在下）。
class _ActionBarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionBarButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: tint, size: 24),
            const SizedBox(height: 4),
            AutoSizeText(
              label,
              minFontSize: 8,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tint,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 保险箱流式解密的 HEIC 图片（issue #61 的同类路径）。
///
/// 解密流是 `http://127.0.0.1/...`，直接 `NetworkImage` 会把 HEIF 字节喂给
/// engine 的 AndroidImageGenerator，Java 解码一抛异常就是 SIGABRT。这里先把
/// 字节落到临时文件，再用 [HeifImage] 走原生安全解码；失败只显示占位图标。
class _HeifStreamImage extends StatefulWidget {
  const _HeifStreamImage({required this.url, required this.targetSide});

  final String url;
  final int targetSide;

  @override
  State<_HeifStreamImage> createState() => _HeifStreamImageState();
}

class _HeifStreamImageState extends State<_HeifStreamImage> {
  // 同一页来回切换不必反复下载解密流。
  static final Map<String, File> _cache = <String, File>{};

  File? _file;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final cached = _cache[widget.url];
    if (cached != null && cached.existsSync()) {
      _file = cached;
    } else {
      _fetch();
    }
  }

  @override
  void didUpdateWidget(covariant _HeifStreamImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url == widget.url) return;
    final cached = _cache[widget.url];
    _file = (cached != null && cached.existsSync()) ? cached : null;
    _failed = false;
    if (_file == null) _fetch();
  }

  Future<void> _fetch() async {
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final request = await client.getUrl(Uri.parse(widget.url));
      final response = await request.close();
      final bytes = await consolidateHttpClientResponseBytes(response);
      if (bytes.isEmpty) throw StateError('empty decrypted stream');
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/zenfile_heif_${widget.url.hashCode}.heic');
      await file.writeAsBytes(bytes, flush: true);
      if (_cache.length >= 8) _cache.clear();
      _cache[widget.url] = file;
      if (mounted) setState(() => _file = file);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      client?.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    if (_failed || file == null) {
      return Center(
        child: _failed
            ? const Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
                size: 48,
              )
            : const CircularProgressIndicator(color: Colors.white70),
      );
    }
    return Image(
      image: HeifImage(file, targetSide: widget.targetSide, lossless: true),
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: Colors.white54,
          size: 48,
        ),
      ),
    );
  }
}
