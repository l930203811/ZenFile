import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 读取并注册「系统当前字体」（含用户在系统设置/主题里选的字体）为 Flutter 字体 family。
///
/// Flutter 用 Skia/Impeller 渲染，不走 Android 的 Typeface 系统，所以系统主题字体
/// 默认对 Flutter 无效，只会用出厂默认字体。本服务通过原生通道拿到系统字体文件
/// 路径，用 FontLoader 注册为 [fontFamily]，主题指向它即可真正跟随系统字体。
///
/// 另外提供一份**固定出厂 CJK 字体** [fallbackFontFamily]：应用内字体（Outfit 等）
/// 普遍不含中文字形，默认会回退到系统 sans-serif；在 vivo 这类把系统 sans-serif
/// 也替换为主题字体的 ROM 上，选应用字体后中文仍会跟着主题变。把它作为显式
/// fallback 后，中文走固定的出厂字形，不再被系统主题字体污染。
///
/// 任何失败（通道不可用 / 路径不存在 / 加载异常）都静默回退，[isLoaded] /
/// [isFallbackLoaded] 保持 false，由调用方退回原有行为，不影响启动。
class SystemFontService {
  SystemFontService._();

  static const MethodChannel _channel = MethodChannel('com.sequl.zenfile/system_font');

  /// 注册后的字体 family 名，主题用它指向系统主题字体。
  static const String fontFamily = 'SystemThemeFont';

  /// 注册后的固定出厂 CJK fallback family 名。
  static const String fallbackFontFamily = 'AppCjkFallback';

  static bool _loaded = false;
  static bool get isLoaded => _loaded;

  static bool _fallbackLoaded = false;
  static bool get isFallbackLoaded => _fallbackLoaded;

  static Future<Map<String, dynamic>?> _fontPaths() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getFontPaths');
      return result;
    } catch (e) {
      debugPrint('[SystemFont] getFontPaths failed: $e');
      return null;
    }
  }

  static Future<bool> _register(String family, Object? path) async {
    if (path is! String || path.isEmpty) return false;
    try {
      final file = File(path);
      if (!await file.exists()) return false;
      final Uint8List bytes = await file.readAsBytes();
      final loader = FontLoader(family);
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
      return true;
    } catch (e) {
      debugPrint('[SystemFont] load $family failed: $e');
      return false;
    }
  }

  /// 同时加载系统主题字体与固定出厂 CJK fallback。
  /// 重复调用安全：两项各自已加载则直接返回当前状态。
  /// 返回系统主题字体是否成功注册（失败则调用方回退系统默认字体）。
  static Future<bool> ensureLoaded() async {
    final paths = await _fontPaths();
    final systemPath = paths?['system'];
    final fallbackPath = paths?['cjkFallback'];

    if (!_fallbackLoaded && fallbackPath != null) {
      _fallbackLoaded = await _register(fallbackFontFamily, fallbackPath);
      if (_fallbackLoaded) debugPrint('[SystemFont] cjk fallback loaded: $fallbackPath');
    } else if (_fallbackLoaded) {
      debugPrint('[SystemFont] cjk fallback already loaded');
    }

    if (_loaded) return true;
    if (systemPath == null) return false;
    _loaded = await _register(fontFamily, systemPath);
    if (_loaded) debugPrint('[SystemFont] loaded: $systemPath');
    return _loaded;
  }

  /// 单独确保 CJK fallback 已加载（非系统字体选项使用）。
  static Future<bool> ensureFallbackLoaded() async {
    if (_fallbackLoaded) return true;
    final paths = await _fontPaths();
    final fallbackPath = paths?['cjkFallback'];
    if (fallbackPath == null) return false;
    _fallbackLoaded = await _register(fallbackFontFamily, fallbackPath);
    if (_fallbackLoaded) debugPrint('[SystemFont] cjk fallback loaded: $fallbackPath');
    return _fallbackLoaded;
  }
}
