import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zxing2/qrcode.dart';
// zxing2 0.2.4 未从公共库导出 PlanarYUVLuminanceSource，只能按内部路径导入。
// ignore: implementation_imports
import 'package:zxing2/src/planar_yuv_luminance_source.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../l10n/generated/app_localizations.dart';

/// 取景区域。
///
/// camerax 的 Preview 与 ImageAnalysis **各自独立裁切**（未设置 ViewPort），
/// 竖屏全屏预览与分析流（横幅 4:3 / 16:9）覆盖的画面范围并不一致：
/// 用户把码放进屏幕中央的扫描框时，码在分析帧里可能已被裁到边缘甚至外面。
/// 因此除全帧外，再补两个「中心区域」取景，覆盖瞄准方向。
enum _Region { full, centerLarge, centerSmall }

/// 二值化策略。
enum _DecodeStrategy { hybrid, globalHistogram }

/// 一次解码尝试 = 取景区域 + 二值化策略。
class _DecodePlan {
  const _DecodePlan(this.region, this.strategy);

  final _Region region;
  final _DecodeStrategy strategy;
}

/// 解码尝试顺序：命中概率高、成本低优先。
///
/// 绝大多数场景第 1 条（整帧 + 局部自适应二值化）即可命中；后面的组合用于
/// 兜底（码偏出分析帧中央、差光导致局部阈值失效等）。
const List<_DecodePlan> _kDecodePlans = <_DecodePlan>[
  _DecodePlan(_Region.full, _DecodeStrategy.hybrid),
  _DecodePlan(_Region.centerLarge, _DecodeStrategy.hybrid),
  _DecodePlan(_Region.centerSmall, _DecodeStrategy.hybrid),
  _DecodePlan(_Region.full, _DecodeStrategy.globalHistogram),
  _DecodePlan(_Region.centerLarge, _DecodeStrategy.globalHistogram),
  _DecodePlan(_Region.centerSmall, _DecodeStrategy.globalHistogram),
];

/// 中心区域相对整帧的边长比例。
const double _kCenterLargeRatio = 0.75;
const double _kCenterSmallRatio = 0.5;

/// 相册图片解码前的最长边上限（像素）。
///
/// 一是避免 4000×3000 的照片在 `convert(numChannels: 4)` 时分配 ~48MB 触发 OOM；
/// 二是 ZXing 的 finder pattern 扫描步长 iSkip 与图像尺寸成正比
/// （`iSkip = 3 * 高 / (4 * 57)`），超大图上步长可达数十行，小码极易被整行跳过。
const int _kGalleryMaxDimension = 2000;

/// 一次解码的结果（含诊断信息）。
class _DecodeOutcome {
  const _DecodeOutcome({this.text, this.strategy = '-', this.error = ''});

  /// 识别到的文本；null 表示未识别。
  final String? text;

  /// 命中的策略描述，用于真机排查。
  final String strategy;

  /// 最后一次异常信息；为空表示只是「没找到」。
  final String error;
}

/// 一次解码请求的完整报告（跨 isolate 传递）。
class _DecodeReport {
  const _DecodeReport({
    this.text,
    this.strategy = '-',
    this.error = '',
    this.elapsedMs = 0,
  });

  final String? text;
  final String strategy;
  final String error;
  final int elapsedMs;
}

/// 常驻解码 isolate。
///
/// 早期实现用 `Isolate.run` 逐帧开一个新 isolate：每帧都要新建 isolate + 拷贝
/// 整帧亮度数据（1080p ≈ 2MB），单帧往返上百毫秒，相机 30fps 的帧根本
/// 处理不过来，表现为「扫不出来」。这里改为**常驻 isolate + 零拷贝传输**
/// （`TransferableTypedData`），把开销压到只剩解码本身。
class _DecodeWorker {
  _DecodeWorker._(this._isolate, this._receive);

  final Isolate _isolate;
  final ReceivePort _receive;

  /// 解码 isolate 的命令通道；由 isolate 启动后回传的第一条消息填充。
  late final SendPort _commands;

  static _DecodeWorker? _instance;

  final Map<int, Completer<_DecodeReport>> _pending =
      <int, Completer<_DecodeReport>>{};
  int _nextRequestId = 0;

  /// 启动（或复用）常驻解码 isolate。
  static Future<_DecodeWorker> ensureStarted() async {
    final existing = _instance;
    if (existing != null) return existing;

    final receive = ReceivePort();
    final isolate = await Isolate.spawn<SendPort>(
      _decodeWorkerMain,
      receive.sendPort,
      debugName: 'zenfile-qr-decoder',
    );
    final worker = _DecodeWorker._(isolate, receive);

    // 注意：ReceivePort 是**单订阅流**。这里唯一的 listen 必须同时处理两类
    // 消息：isolate 启动后回传的 SendPort（首条）与之后每帧的解码报告。
    // 不能先 receive.first 再 listen —— 会抛
    // "Bad state: Stream has already been listened to."，导致每帧解码请求
    // 都在启动阶段失败（真机表现为「帧数在涨、解码永远是 0」）。
    final ready = Completer<void>();
    receive.listen((dynamic message) {
      if (message is SendPort) {
        worker._commands = message;
        ready.complete();
        return;
      }
      final id = message[0] as int;
      final completer = worker._pending.remove(id);
      if (completer == null || completer.isCompleted) return;
      completer.complete(
        _DecodeReport(
          text: message[1] as String?,
          strategy: message[2] as String,
          error: message[3] as String,
          elapsedMs: message[4] as int,
        ),
      );
    });
    await ready.future;

    _instance = worker;
    return worker;
  }

  /// 停止常驻解码 isolate。
  ///
  /// 正常流程不需要调用（解码器随应用生命周期常驻复用），仅在需要立即释放
  /// isolate 资源时使用。
  void shutdown() {
    _receive.close();
    _isolate.kill(priority: Isolate.immediate);
    _instance = null;
  }

  /// 提交一帧亮度数据解码。
  Future<_DecodeReport> decodeFrame(
    Uint8List bytes,
    int width,
    int height,
    int stride,
  ) {
    final id = _nextRequestId++;
    final completer = Completer<_DecodeReport>();
    _pending[id] = completer;
    try {
      // TransferableTypedData 走共享内存，避免整帧深拷贝。
      final transferable = TransferableTypedData.fromList(<Uint8List>[bytes]);
      _commands.send(<Object?>[id, transferable, width, height, stride]);
    } catch (e) {
      _pending.remove(id);
      return Future<_DecodeReport>.value(
        _DecodeReport(error: '提交解码请求失败：$e'),
      );
    }
    return completer.future;
  }
}

/// 常驻 isolate 的入口：收到帧 → 解码 → 回传报告。
void _decodeWorkerMain(SendPort mainPort) {
  final commands = ReceivePort();
  mainPort.send(commands.sendPort);
  commands.listen((dynamic message) {
    final id = message[0] as int;
    final transferable = message[1] as TransferableTypedData;
    final width = message[2] as int;
    final height = message[3] as int;
    final stride = message[4] as int;

    final stopwatch = Stopwatch()..start();
    var text = '';
    var strategy = '-';
    var error = '';
    try {
      final bytes = transferable.materialize().asUint8List();
      final outcome = _decodeLuma(bytes, width, height, stride);
      text = outcome.text ?? '';
      strategy = outcome.strategy;
      error = outcome.error;
    } catch (e) {
      error = '$e';
    }
    stopwatch.stop();
    mainPort.send(
      <Object?>[id, text, strategy, error, stopwatch.elapsedMilliseconds],
    );
  });
}

/// 解码一份亮度数据，按 [_kDecodePlans] 依次尝试。
///
/// ## 为什么必须传 `tryHarder`
///
/// zxing2 的 `FinderPatternFinder.find()` 用**跳行扫描**找二维码的三个定位图案：
/// 扫描步长 `iSkip = (3 * 图像高) / (4 * 57)`，行与行之间整行跳过。
/// 720p 的画面 iSkip ≈ 9 行，3000 高的照片 iSkip ≈ 39 行——二维码在画面里只占
/// 几十像素时，定位图案所在的那几行很可能**整行落在扫描间隙里**，
/// 于是永远找不到定位图案，表现为「怎么都对不上焦也扫不出来」。
///
/// `tryHarder` 会把 iSkip 降到最小值 3（逐行密集扫描），这才是让小码能被
/// 找到的关键。**之前没有传任何 hint，等于一直用稀疏扫描，这是「相机和相册
/// 都不行」的直接原因。**
///
/// 注：zxing2 的 Dart 移植版 QR 检测器**未实现 Java 版的 tryInverted**
/// （实测白码黑底的反色二维码无法被识别），故不做反色尝试——
/// 那只会白白多跑一倍解码耗时而毫无收益。
_DecodeOutcome _decodeLuma(
  Uint8List bytes,
  int width,
  int height,
  int stride,
) {
  final luma = _extractTightLuma(bytes, width, height, stride);
  if (luma == null) {
    return const _DecodeOutcome(error: '亮度数据不足（frame 尺寸与 buffer 不匹配）');
  }

  var lastError = '';
  for (final plan in _kDecodePlans) {
    final cropped = _cropRegion(luma, width, height, plan.region);
    if (cropped == null) continue;
    final label = '${plan.region.name}/${plan.strategy.name}';
    try {
      final source = PlanarYUVLuminanceSource(
        Int8List.sublistView(cropped.bytes),
        cropped.width,
        cropped.height,
        0,
        0,
        cropped.width,
        cropped.height,
        false,
      );
      final Binarizer binarizer = plan.strategy == _DecodeStrategy.hybrid
          ? HybridBinarizer(source)
          : GlobalHistogramBinarizer(source);
      final hints = DecodeHints();
      // 关键：密集扫描定位图案，否则小码会被整行跳过。
      hints.put(DecodeHintType.tryHarder);
      final result = QRCodeReader().decode(
        BinaryBitmap(binarizer),
        hints: hints,
      );
      if (result.text.isNotEmpty) {
        return _DecodeOutcome(text: result.text, strategy: label);
      }
      lastError = '未解码出内容';
    } on NotFoundException {
      lastError = 'NotFoundException（未找到定位图案）';
    } catch (e) {
      lastError = '$e';
    }
  }
  return _DecodeOutcome(error: lastError.isEmpty ? '未找到二维码' : lastError);
}

/// 按行把 Y 平面中的有效像素抽成紧密缓冲（stride == width）。
///
/// zxing2 的 `PlanarYUVLuminanceSource` 把构造参数里的 `dataWidth` 当作**行步长**
/// 使用，而 `width` 是有效像素宽；一旦 `width > dataWidth` 就会抛
/// `ArgumentError: Crop rectangle does not fit within image data.`。
/// CameraX 的 rowStride 确实 ≥ width，但不同机型/分辨率下二者关系并不稳定，
/// 且部分设备会给出 `rowStride < width` 的异常组合 → 解码 100% 失败且被
/// catch 静默吞掉，用户表现就是「怎么都扫不出来」。
///
/// 这里显式按行把有效像素抽出来组成**紧密排列**（stride == width）的缓冲，
/// 再交给解码器，彻底消除对 rowStride 语义的依赖。
///
/// 返回 null 表示数据不足（行数据被截断），此时无法安全解码。
Uint8List? _extractTightLuma(
  Uint8List bytes,
  int width,
  int height,
  int stride,
) {
  if (width <= 0 || height <= 0) return null;

  // stride 非法或与 width 不一致时退化为「按 width 连续取值」。
  final effectiveStride = (stride > 0 && stride >= width) ? stride : width;

  // 最后一行所需字节：offset + width
  final needed = (height - 1) * effectiveStride + width;
  if (bytes.length < needed) {
    // 数据不足：无法按 stride 逐行取。此时尝试按连续方式取（部分机型
    // 交付的 buffer 恰好是紧密排列的）。
    if (bytes.length < width * height) return null;
    return Uint8List.sublistView(bytes, 0, width * height);
  }

  final tight = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    final src = y * effectiveStride;
    tight.setRange(y * width, (y + 1) * width, bytes, src);
  }
  return tight;
}

/// 从紧密 Y 平面裁出指定区域，返回记录 (像素, 宽, 高)。
/// full 区域直接复用原缓冲（零拷贝）。
({Uint8List bytes, int width, int height})? _cropRegion(
  Uint8List luma,
  int width,
  int height,
  _Region region,
) {
  if (region == _Region.full) {
    return (bytes: luma, width: width, height: height);
  }
  final ratio = region == _Region.centerLarge
      ? _kCenterLargeRatio
      : _kCenterSmallRatio;
  final cw = (width * ratio).round();
  final ch = (height * ratio).round();
  if (cw < 32 || ch < 32) return null;
  final x0 = (width - cw) ~/ 2;
  final y0 = (height - ch) ~/ 2;
  final out = Uint8List(cw * ch);
  for (var y = 0; y < ch; y++) {
    final src = (y0 + y) * width + x0;
    out.setRange(y * cw, (y + 1) * cw, luma, src);
  }
  return (bytes: out, width: cw, height: ch);
}

/// 相册图片解码同样放后台 isolate（大图解码 + 扫描耗时）。
///
/// 与相机路径共享同一套 [_kDecodePlans] + `tryHarder` 策略。
String? _decodeImageIsolate(List<int> bytes) {
  final image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) return null;

  // 1) 原始分辨率优先：tryHarder 已把定位图案扫描步长固定为 3 行（与图像
  //    高度无关），高分辨率能保住小码的模块像素。不要先降采样——插值模糊
  //    会破坏模块边界，反而让小码无法定位（探针实证过的陷阱）。
  final direct = _decodeImagePixels(image);
  if (direct != null) return direct;

  // 2) 兜底：超大图缩到 [_kGalleryMaxDimension] 内重试，为低内存设备兜底
  //    （4000×3000 的 convert 要分配 ~48MB）。用 nearest 插值保持模块边缘
  //    硬朗（average/bilinear 的模糊同样会毁掉小码）。
  final longest = image.width > image.height ? image.width : image.height;
  if (longest > _kGalleryMaxDimension) {
    final scale = _kGalleryMaxDimension / longest;
    final resized = img.copyResize(
      image,
      width: (image.width * scale).round(),
      height: (image.height * scale).round(),
      interpolation: img.Interpolation.nearest,
    );
    return _decodeImagePixels(resized);
  }
  return null;
}

/// 对一张已解码的位图按 [_kDecodePlans] 依次尝试解码。
String? _decodeImagePixels(img.Image image) {
  try {
    final rgb = image.convert(numChannels: 4);
    final source = RGBLuminanceSource(
      image.width,
      image.height,
      rgb.getBytes(order: img.ChannelOrder.bgra).buffer.asInt32List(),
    );

    for (final plan in _kDecodePlans) {
      final cropped = plan.region == _Region.full
          ? source
          : _cropLuminance(source, plan.region);
      if (cropped == null) continue;
      try {
        final Binarizer binarizer = plan.strategy == _DecodeStrategy.hybrid
            ? HybridBinarizer(cropped)
            : GlobalHistogramBinarizer(cropped);
        final hints = DecodeHints();
        // 关键：密集扫描定位图案，否则小码会被整行跳过。
        hints.put(DecodeHintType.tryHarder);
        final result = QRCodeReader().decode(
          BinaryBitmap(binarizer),
          hints: hints,
        );
        if (result.text.isNotEmpty) return result.text;
      } on NotFoundException {
        continue;
      } catch (_) {
        continue;
      }
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// 从 [RGBLuminanceSource] 裁出中心区域（用于相册路径）。
LuminanceSource? _cropLuminance(RGBLuminanceSource source, _Region region) {
  if (region == _Region.full) return source;
  final ratio = region == _Region.centerLarge
      ? _kCenterLargeRatio
      : _kCenterSmallRatio;
  final cw = (source.width * ratio).round();
  final ch = (source.height * ratio).round();
  if (cw < 32 || ch < 32) return null;
  final x0 = (source.width - cw) ~/ 2;
  final y0 = (source.height - ch) ~/ 2;
  try {
    return source.crop(x0, y0, cw, ch);
  } catch (_) {
    return null;
  }
}

/// 真机诊断信息：用于定位扫码到底卡在「没收到帧」「帧尺寸异常」还是「解码失败」。
class _ScanDiagnostics {
  const _ScanDiagnostics({
    this.frames = 0,
    this.decoded = 0,
    this.width = 0,
    this.height = 0,
    this.stride = 0,
    this.elapsedMs = 0,
    this.strategy = '-',
    this.error = '-',
  });

  final int frames;
  final int decoded;
  final int width;
  final int height;
  final int stride;
  final int elapsedMs;
  final String strategy;
  final String error;

  _ScanDiagnostics copyWith({
    int? frames,
    int? decoded,
    int? width,
    int? height,
    int? stride,
    int? elapsedMs,
    String? strategy,
    String? error,
  }) {
    return _ScanDiagnostics(
      frames: frames ?? this.frames,
      decoded: decoded ?? this.decoded,
      width: width ?? this.width,
      height: height ?? this.height,
      stride: stride ?? this.stride,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      strategy: strategy ?? this.strategy,
      error: error ?? this.error,
    );
  }
}

/// 扫一扫页面：使用相机实时识别二维码 / 条形码，
/// 检测到内容后弹出结果卡片，支持复制、打开链接（URL）、继续扫描。
///
/// 解码引擎为 zxing2（ZXing 的纯 Dart 移植，Apache-2.0）+ camera（系统 CameraX），
/// 完全开源，不含 Google ML Kit 等闭源二进制（issue #40）。
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  bool _torchEnabled = false;
  bool _hasResult = false;
  bool _decoding = false;
  int _cameraIndex = 0;
  String? _lastResult;
  String? _initError;
  bool _showDiagnostics = false;
  _ScanDiagnostics _diagnostics = const _ScanDiagnostics();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.stopImageStream();
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (!controller.value.isStreamingImages) _startStream();
    } else if (!controller.value.isStreamingImages) {
      controller.stopImageStream();
    }
  }

  Future<void> _initCamera() async {
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (mounted) setState(() => _initError = 'permission');
        return;
      }
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) setState(() => _initError = 'none');
        return;
      }
      // 优先后置摄像头
      _cameraIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (_cameraIndex < 0) _cameraIndex = 0;
      await _setupController(_cameraIndex);
    } catch (_) {
      if (mounted) setState(() => _initError = 'error');
    }
  }

  Future<void> _setupController(int index) async {
    final previous = _controller;
    await previous?.stopImageStream();
    previous?.dispose();

    final controller = CameraController(
      _cameras[index],
      // 扫码必须用高分辨率：二维码在画面中的实际像素数随分辨率线性变化，
      // 720p 下远处的码往往只剩几十像素，ZXing 连定位图案都找不到。
      // veryHigh = 1920×1080，配合解码侧的 tryHarder 密集扫描，
      // 才能覆盖「手臂长度外的小码」这一最常见的失败场景。
      ResolutionPreset.veryHigh,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _cameraIndex = index;
        _initError = null;
      });
      if (!_hasResult) _startStream();
    } catch (_) {
      if (mounted) setState(() => _initError = 'error');
    }
  }

  void _startStream() {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isStreamingImages ||
        _decoding) {
      return;
    }
    controller.startImageStream(_onFrame);
  }

  /// 相机每帧回调：节流 + 后台解码，避免 CPU 堆积。
  ///
  /// 帧参数取自 Y 平面（planes[0]）：`width/height` 用**有效像素尺寸**，
  /// `stride` 用**行步长**（含 padding）。两者语义不同，混淆会让解码器
  /// 抛 `Crop rectangle does not fit within image data.` 而静默失败。
  void _onFrame(CameraImage image) {
    if (_hasResult || _decoding || image.planes.isEmpty) return;
    _decoding = true;
    final plane = image.planes.first;
    final width = image.width;
    final height = image.height;
    final stride = plane.bytesPerRow;

    if (_showDiagnostics && mounted) {
      setState(() {
        _diagnostics = _diagnostics.copyWith(
          frames: _diagnostics.frames + 1,
          width: width,
          height: height,
          stride: stride,
        );
      });
    }

    _DecodeWorker.ensureStarted()
        .then((worker) => worker.decodeFrame(plane.bytes, width, height, stride))
        .then((report) {
          _decoding = false;
          if (!mounted) return;
          if (_showDiagnostics) {
            setState(() {
              _diagnostics = _diagnostics.copyWith(
                decoded: _diagnostics.decoded + 1,
                elapsedMs: report.elapsedMs,
                strategy: report.strategy,
                error: report.error.isEmpty ? '-' : report.error,
              );
            });
          }
          final value = report.text;
          if (value != null && value.isNotEmpty && value != _lastResult) {
            HapticFeedback.mediumImpact();
            setState(() {
              _hasResult = true;
              _lastResult = value;
            });
            _controller?.stopImageStream();
            _showResultDialog(value);
          }
        })
        .catchError((Object e) {
          _decoding = false;
          if (mounted && _showDiagnostics) {
            setState(() {
              _diagnostics = _diagnostics.copyWith(error: '$e');
            });
          }
        });
  }

  bool _isUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  Future<void> _openUrl(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _copyToClipboard(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(L10n.of(context).scan_copied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showResultDialog(String value) {
    final l10n = L10n.of(context);
    final isUrl = _isUrl(value);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Broken.scan, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.scan_result_title)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                value,
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _resumeScanning();
            },
            child: Text(l10n.scan_continue),
          ),
          TextButton(
            onPressed: () => _copyToClipboard(value),
            child: Text(l10n.scan_copy),
          ),
          if (isUrl)
            FilledButton(
              onPressed: () => _openUrl(value),
              child: Text(l10n.scan_open_link),
            ),
        ],
      ),
    );
  }

  void _resumeScanning() {
    setState(() {
      _hasResult = false;
      _lastResult = null;
    });
    _startStream();
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final next = !_torchEnabled;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _torchEnabled = next);
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final next = (_cameraIndex + 1) % _cameras.length;
    await _setupController(next);
  }

  /// 从相册选择图片并识别其中的二维码 / 条形码（zxing2 后台解码）。
  Future<void> _pickFromGallery() async {
    final l10n = L10n.of(context);
    try {
      final result = await FilePicker.pickFiles(type: FileType.image);
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) return;

      // 暂停实时扫描，避免与图片分析冲突
      await _controller?.stopImageStream();

      final bytes = await File(path).readAsBytes();
      final value = await Isolate.run(() => _decodeImageIsolate(bytes));
      if (!mounted) return;

      if (value != null && value.isNotEmpty) {
        HapticFeedback.mediumImpact();
        setState(() {
          _hasResult = true;
          _lastResult = value;
        });
        _showResultDialog(value);
        return;
      }

      // 未识别到条码：提示并恢复实时扫描
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.scan_no_barcode),
          duration: const Duration(seconds: 2),
        ),
      );
      _resumeScanning();
    } catch (_) {
      if (!mounted) return;
      _resumeScanning();
    }
  }

  /// 真机诊断面板：显示帧尺寸、行步长、解码耗时与失败原因。
  Widget _buildDiagnosticsPanel() {
    final d = _diagnostics;
    Widget line(String text) => Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        height: 1.5,
        fontFamily: 'monospace',
      ),
    );

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          line('帧 ${d.frames}  解码 ${d.decoded}  ${d.elapsedMs}ms'),
          line('尺寸 ${d.width}×${d.height}  stride ${d.stride}'),
          line('策略 ${d.strategy}'),
          line('错误 ${d.error}'),
        ],
      ),
    );
  }

  Widget _buildPreview(ThemeData theme, L10n l10n) {
    final controller = _controller;
    if (_initError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.white, size: 48),
              const SizedBox(height: 12),
              Text(
                l10n.scan_camera_error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller),
        // 扫描框遮罩
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.primary, width: 2.5),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        if (_showDiagnostics)
          Positioned(top: 0, left: 0, right: 0, child: _buildDiagnosticsPanel()),
        // 底部提示
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.scan_hint,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(l10n.toolbox_scan),
        actions: [
          IconButton(
            tooltip: l10n.scan_torch,
            icon: Icon(
              _torchEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchEnabled ? Colors.amber : Colors.white,
            ),
            onPressed: _toggleTorch,
          ),
          IconButton(
            tooltip: l10n.scan_switch_camera,
            icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
            onPressed: _switchCamera,
          ),
          IconButton(
            tooltip: l10n.scan_from_gallery,
            icon: const Icon(Icons.photo_library_rounded, color: Colors.white),
            onPressed: _pickFromGallery,
          ),
          IconButton(
            tooltip: '诊断',
            icon: Icon(
              Icons.bug_report_outlined,
              color: _showDiagnostics ? Colors.amber : Colors.white,
            ),
            onPressed: () {
              setState(() {
                _showDiagnostics = !_showDiagnostics;
                if (!_showDiagnostics) {
                  _diagnostics = const _ScanDiagnostics();
                }
              });
            },
          ),
        ],
      ),
      body: _buildPreview(theme, l10n),
    );
  }
}
