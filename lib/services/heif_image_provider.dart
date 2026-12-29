// HEIC/HEIF 的安全解码入口（issue #61）。
//
// Flutter engine 在 Android 上遇到 Skia 不认识的格式（相机 HEIC/HEIF）会走
// `AndroidImageGenerator`：Java `ImageDecoder` 整幅全尺寸解码，**无视**
// Dart 侧的 cacheWidth / ResizeImage；一旦 Java 抛异常（内存不足、10-bit HDR、
// 数据损坏），engine 在 android_image_generator.cc:117 用
// `FML_CHECK(fml::jni::CheckException(env))` 断言失败 → SIGABRT。
// 这是 native abort，Dart 的 try/catch / errorBuilder / ImageCache 全部兜不住。
//
// 因此 HEIF 一律不交给 engine：先经原生桥降采样解成普通 JPEG，再由 Skia 解码。
// 原生桥内部 catch Throwable，失败只返回 null（UI 走 errorBuilder 显示格式图标）。

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_avif/flutter_avif.dart';
import 'package:koni_jxl_flutter/koni_jxl_flutter.dart';

class HeifDecodeResult {
  const HeifDecodeResult(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width;
  final int height;
}

class HeifDecoder {
  static const MethodChannel _channel =
      MethodChannel('com.sequl.zenfile/heif_decoder');

  // 同一张图在列表 / 网格 / 查看器会以不同 targetSide 各请求一次；缓存少量
  // 最近结果，避免滚动时反复跨通道解码。真正的大缓存交给 Flutter imageCache。
  static final Map<String, HeifDecodeResult> _cache = {};
  static const int _kCacheLimit = 12;

  /// 缓存总字节上限（32 MB）。
  ///
  /// 全屏查看的单张 HEIF 无损 PNG 可达数 MB，仅按条数限制（12 条）会累积
  /// 几十 MB 常驻 Dart 堆，配合大图解码容易触发堆压力。
  static const int _kCacheBytesLimit = 32 * 1024 * 1024;

  /// 单次解码结果允许的最大字节数（16 MB）。
  ///
  /// 原生桥已把回传字节限制在 8 MB 内（issue #132：MethodChannel 一次性编码
  /// 几十 MB 会触发 `OutOfMemoryError` 直接杀进程），这里再兜一层。
  static const int _kMaxReturnBytes = 16 * 1024 * 1024;

  static Future<HeifDecodeResult?> decode(
    String path,
    int targetSide, {
    bool lossless = false,
  }) async {
    if (!Platform.isAndroid) return null;
    final side = targetSide.clamp(64, 4096);
    // PNG 与 JPEG 输出不能共用缓存 key，否则全屏查看会命中缩略图的 JPEG
    // 有损结果（或反之，缩略图命中大 PNG 拖慢滚动）。
    final key = '$path|$side|${lossless ? 'png' : 'jpg'}';
    final hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // 命中即刷新 LRU 位置
      return hit;
    }
    try {
      // 用 dynamic 承接：StandardMessageCodec 解出来的是 Map<Object?, Object?>，
      // 直接声明 Map<dynamic, dynamic> 在部分版本上会触发类型转换失败。
      final dynamic reply = await _channel.invokeMethod<dynamic>(
        'decode',
        <String, dynamic>{'path': path, 'side': side, 'lossless': lossless},
      );
      if (reply is! Map) return null;
      final bytes = reply['bytes'];
      if (bytes is! Uint8List || bytes.isEmpty) return null;
      // 防御：原生侧对回传字节有硬上限（issue #132 的 native OOM），
      // 这里再挡一层，超大字节直接丢弃，避免撑爆 Dart 堆。
      if (bytes.length > _kMaxReturnBytes) return null;
      final w = reply['width'];
      final h = reply['height'];
      final result = HeifDecodeResult(
        bytes,
        w is int ? w : 0,
        h is int ? h : 0,
      );
      // 满时淘汰最旧一条而非全清：来回滚动时全清会导致反复跨通道重解码。
      // 但要同时按**总字节**淘汰：全屏查看的单张 PNG 可达数 MB，
      // 只按条数限制（12 条）可能累积几十 MB 撑爆 Dart 堆。
      _cache[key] = result;
      _evictCache();
      return result;
    } catch (_) {
      // 通道不存在（桌面端 / 旧版原生壳）、解码失败：一律降级，不抛给 UI。
      return null;
    }
  }

  /// 缓存淘汰：先按条数上限，再按总字节上限（先淘汰最旧）。
  static void _evictCache() {
    while (_cache.length > _kCacheLimit || _cacheBytes > _kCacheBytesLimit) {
      final oldest = _cache.keys.first;
      _cache.remove(oldest);
      if (_cache.isEmpty) break;
    }
  }

  /// 缓存当前占用的字节数。
  static int get _cacheBytes =>
      _cache.values.fold<int>(0, (sum, e) => sum + e.bytes.length);

  /// 已解码过的 HEIF 的原始尺寸；未解码过返回 null。
  /// 「适应高度」模式靠它拿尺寸，避免为了读尺寸再整幅解码。
  static ui.Size? cachedSourceSize(String path) {
    for (final entry in _cache.entries) {
      if (entry.key.startsWith('$path|') && entry.value.width > 0) {
        return ui.Size(
          entry.value.width.toDouble(),
          entry.value.height.toDouble(),
        );
      }
    }
    return null;
  }

  /// 清除某路径的全部解码缓存（key 形如 `$path|$side|png`）。
  ///
  /// 编辑器覆盖保存后路径不变、内容已变，旧解码结果必须失效——否则
  /// 分类页/查看器会继续显示保存前的旧图（缓存 key 不含 mtime，无法自动
  /// 判别内容变化）。
  static void evictPath(String path) {
    final prefix = '$path|';
    _cache.removeWhere((key, _) => key.startsWith(prefix));
  }
}

/// 供 `Image(image: ...)` 使用的 HEIF provider。
///
/// key 只由路径 + 目标边长构成，保证 Flutter imageCache 能复用同一张图的解码结果。
class HeifImage extends ImageProvider<HeifImage> {
  const HeifImage(this.file, {this.targetSide = 2048, this.lossless = false});

  final File file;
  final int targetSide;
  /// 全屏查看时为 true：原生桥输出 PNG，避免 JPEG 二次有损压缩。
  final bool lossless;

  @override
  Future<HeifImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<HeifImage>(this);

  @override
  ImageStreamCompleter loadImage(
    HeifImage key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      _imageInfo(key, decode),
      informationCollector: () => <DiagnosticsNode>[
        ErrorDescription('Path: ${file.path}'),
      ],
    );
  }

  Future<ImageInfo> _imageInfo(
    HeifImage key,
    ImageDecoderCallback decode,
  ) async {
    final result = await HeifDecoder.decode(
      file.path,
      targetSide,
      lossless: lossless,
    );
    if (result == null) {
      // 让下次进入页面能重试，而不是把失败结果永久留在 imageCache 里。
      PaintingBinding.instance.imageCache.evict(key);
      throw StateError('HEIF decode failed: ${file.path}');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(result.bytes);
    final codec = await decode(buffer);
    final frame = await codec.getNextFrame();
    return ImageInfo(image: frame.image, scale: 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is HeifImage &&
      other.file.path == file.path &&
      other.targetSide == targetSide &&
      other.lossless == lossless;

  @override
  int get hashCode => Object.hash(file.path, targetSide, lossless);
}

/// 同步判断文件是否为 HEIF 家族（含加密条目那种没有扩展名的文件）。
///
/// 只读前 16 字节；结果按路径缓存，列表滚动时不会反复开文件。
bool isHeifFile(File file) {
  final key = file.path;
  final cached = _heifFlagCache.remove(key);
  if (cached != null) {
    _heifFlagCache[key] = cached; // 命中即刷新 LRU 位置
    return cached;
  }
  final value = _detectHeifSync(file);
  // 满时淘汰最旧一条而非整体 clear：大目录滚动时 1024 条很快写满，
  // 全清会让后续滚动反复同步开文件探测（build 路径上的同步 IO 卡顿源）。
  if (_heifFlagCache.length >= 1024) {
    _heifFlagCache.remove(_heifFlagCache.keys.first);
  }
  _heifFlagCache[key] = value;
  return value;
}

final Map<String, bool> _heifFlagCache = <String, bool>{};

bool _detectHeifSync(File file) {
  final lower = file.path.toLowerCase();
  // AVIF 同为 ftyp 容器，但已有 flutter_avif 独立解码，别抢走。
  if (lower.endsWith('.avif') || lower.endsWith('.avis')) return false;
  if (lower.endsWith('.heic') ||
      lower.endsWith('.heif') ||
      lower.endsWith('.heix') ||
      lower.endsWith('.hevc')) {
    return true;
  }
  // 常见非 HEIF 图片格式直接短路：否则每张 .jpg/.png 缩略图都要在 build
  // 路径上同步 open+read 一次（SD 卡上单次可达数 ms，滚动卡顿源）。
  // 魔数探测只留给无扩展名 / 未知扩展名（如加密条目）的文件。
  if (lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.bmp') ||
      lower.endsWith('.svg') ||
      lower.endsWith('.ico') ||
      lower.endsWith('.tif') ||
      lower.endsWith('.tiff')) {
    return false;
  }
  RandomAccessFile? raf;
  try {
    raf = file.openSync(mode: FileMode.read);
    final head = raf.readSync(16);
    if (head.length < 12) return false;
    // ISO BMFF: ....ftyp<major brand>；AVIF 的 major brand 是 'avif'，不在下表。
    if (head[4] != 0x66 || // f
        head[5] != 0x74 || // t
        head[6] != 0x79 || // y
        head[7] != 0x70) { // p
      return false;
    }
    final brand = String.fromCharCodes(head.sublist(8, 12));
    return const <String>{
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'hevm',
      'hevs',
      'mif1',
      'msf1',
    }.contains(brand);
  } catch (_) {
    return false;
  } finally {
    try {
      raf?.closeSync();
    } catch (_) {}
  }
}

/// 同步判断文件是否为 AVIF（含无扩展名 / 改名文件）。
/// 只读 ftyp box 的 12 字节 brand，结果按路径 LRU 缓存。
bool isAvifFile(File file) {
  final key = file.path;
  final cached = _avifFlagCache.remove(key);
  if (cached != null) {
    _avifFlagCache[key] = cached;
    return cached;
  }
  final value = _detectAvifSync(file);
  if (_avifFlagCache.length >= 1024) {
    _avifFlagCache.remove(_avifFlagCache.keys.first);
  }
  _avifFlagCache[key] = value;
  return value;
}

final Map<String, bool> _avifFlagCache = <String, bool>{};

bool _detectAvifSync(File file) {
  final lower = file.path.toLowerCase();
  if (lower.endsWith('.avif') || lower.endsWith('.avis')) return true;
  // 与 JXL 同样的短路：避免每张普通图都多开一次文件。
  if (lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.bmp') ||
      lower.endsWith('.svg') ||
      lower.endsWith('.ico') ||
      lower.endsWith('.tif') ||
      lower.endsWith('.tiff') ||
      lower.endsWith('.heic') ||
      lower.endsWith('.heif') ||
      lower.endsWith('.jxl')) {
    return false;
  }
  RandomAccessFile? raf;
  try {
    raf = file.openSync(mode: FileMode.read);
    final head = raf.readSync(12);
    if (head.length < 12) return false;
    if (head[4] != 0x66 || head[5] != 0x74 || head[6] != 0x79 || head[7] != 0x70) {
      return false;
    }
    final brand = String.fromCharCodes(head.sublist(8, 12));
    return brand == 'avif' || brand == 'avis' || brand == 'avio';
  } catch (_) {
    return false;
  } finally {
    try {
      raf?.closeSync();
    } catch (_) {}
  }
}

/// 同步判断文件是否为 JPEG XL（含无扩展名 / 改扩展名的封面图）。
///
/// JXL 有两种容器：
///  1. 裸 codestream：FF 0A；
///  2. ISO BMFF：`....ftypjxl `（12 字节处 brand 为 `jxl `）。
/// 只读前 16 字节，结果按路径缓存；与 [isHeifFile] 同一套 LRU 策略避免
/// 大目录滚动时反复同步开文件。
bool isJxlFile(File file) {
  final key = file.path;
  final cached = _jxlFlagCache.remove(key);
  if (cached != null) {
    _jxlFlagCache[key] = cached;
    return cached;
  }
  final value = _detectJxlSync(file);
  if (_jxlFlagCache.length >= 1024) {
    _jxlFlagCache.remove(_jxlFlagCache.keys.first);
  }
  _jxlFlagCache[key] = value;
  return value;
}

final Map<String, bool> _jxlFlagCache = <String, bool>{};

bool _detectJxlSync(File file) {
  if (file.path.toLowerCase().endsWith('.jxl')) return true;
  // 常见非 JXL 格式短路：避免每张 jpg/png 缩略图都在 build 路径上多开一次文件。
  final lower = file.path.toLowerCase();
  if (lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.png') ||
      lower.endsWith('.gif') ||
      lower.endsWith('.webp') ||
      lower.endsWith('.bmp') ||
      lower.endsWith('.svg') ||
      lower.endsWith('.ico') ||
      lower.endsWith('.tif') ||
      lower.endsWith('.tiff') ||
      lower.endsWith('.heic') ||
      lower.endsWith('.heif') ||
      lower.endsWith('.avif')) {
    return false;
  }
  RandomAccessFile? raf;
  try {
    raf = file.openSync(mode: FileMode.read);
    final head = raf.readSync(16);
    if (head.length < 12) return false;
    // 裸 JXL codestream 签名 FF 0A
    if (head[0] == 0xFF && head[1] == 0x0A) return true;
    // ISO BMFF 容器：....ftypjxl （brand 在 8..12）
    if (head[4] == 0x66 &&
        head[5] == 0x74 &&
        head[6] == 0x79 &&
        head[7] == 0x70 &&
        head[8] == 0x6A && // j
        head[9] == 0x78 && // x
        head[10] == 0x6C && // l
        head[11] == 0x20) {
      return true;
    }
    return false;
  } catch (_) {
    return false;
  } finally {
    try {
      raf?.closeSync();
    } catch (_) {}
  }
}

/// 统一的图片 provider 工厂。
///
/// - HEIF：走 [HeifImage] 原生桥安全解码（绕开 engine 的 SIGABRT）；
/// - JXL：走 [JxlImageProvider] 纯 Dart 解码（Android 全版本都不支持 JXL）；
/// - AVIF：走 flutter_avif 自带 libavif 解码；
/// - 其他：`ResizeImage.resizeIfNeeded`，与普通 `Image.file(cacheWidth:…)` 等价。
/// 桌面端没有原生桥，HEIF 按原逻辑走 Skia（不会触发 engine 的 abort）。
ImageProvider imageProviderForFile(
  File file, {
  int? cacheWidth,
  int? cacheHeight,
  bool lossless = false,
}) {
  // JXL 优先：它既可能是 .jxl 扩展名，也可能是无扩展名封面；先判可避免
  // 被当成普通 FileImage 交给 engine（engine 不认识 → 空白/报错图标）。
  // JxlImageProvider 的 cacheWidth/Height 会真正降采样解码，不是包一层 ResizeImage。
  if (isJxlFile(file)) {
    return JxlImageProvider.file(
      file,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
  }
  // AVIF 同为 ftyp 容器，交给 flutter_avif 的 provider（含 libavif）。
  // 用 provider 形式而非 widget，保证分类页/查看器等只接收 ImageProvider 的
  // 调用点也能显示 AVIF。扩展名优先，无扩展名/改名文件再读魔数（brand）。
  final lowerPath = file.path.toLowerCase();
  if (lowerPath.endsWith('.avif') || lowerPath.endsWith('.avis') || isAvifFile(file)) {
    return FileAvifImage(file);
  }
  if (Platform.isAndroid && isHeifFile(file)) {
    final side = (cacheWidth ?? cacheHeight ?? 2048).clamp(64, 4096);
    return HeifImage(file, targetSide: side, lossless: lossless);
  }
  // cacheWidth 与 cacheHeight **同时**给出时，ResizeImage 默认 policy=exact
  // 会把位图硬拉成给定的宽×高（BoxFit.fill 类行为、比例失真）——查看器全屏
  // 解码用的正是「两边都 = 上限」的调用方式，非方形图会被压扁/拉伸（issue #77
  // 的失真根因）。改用 fit：在给定边长盒内**保比例**缩放。只传单边的调用方
  // （列表缩略图）行为不变。
  if (cacheWidth != null && cacheHeight != null) {
    return ResizeImage(
      FileImage(file),
      width: cacheWidth,
      height: cacheHeight,
      policy: ResizeImagePolicy.fit,
    );
  }
  return ResizeImage.resizeIfNeeded(cacheWidth, cacheHeight, FileImage(file));
}
