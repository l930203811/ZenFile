import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 系统媒体扫描器桥接。
///
/// App 用普通 File I/O 写入公共目录的新文件（复制/剪切粘贴、裁剪保存、
/// 解压产物等），Android **不会**自动加入 MediaStore 索引：相册能否显示
/// 取决于后续有没有别的机会触发全局扫描（重启、相机拍照等）——表现为
/// 「有时过一会儿出现、有时一直不出现」。规范做法（ES 文件管理器等）是
/// 写盘完成后主动调用 `MediaScannerConnection.scanFile`。
///
/// 必须在主隔离区调用（MethodChannel 不在普通 isolate 注册）。
class MediaScannerService {
  MediaScannerService._();

  static const MethodChannel _channel = MethodChannel(
    'com.sequl.zenfile/media_scanner',
  );

  /// 只把这些扩展名的文件交给 MediaStore，避免把临时/无关文件
  /// （.tmp、缩略图缓存等）塞进系统相册。
  static const Set<String> _mediaExts = {
    // 图片
    '.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.heic', '.heif',
    '.avif', '.jxl', '.svg', '.tiff', '.tif', '.dng',
    // 视频
    '.mp4', '.mkv', '.avi', '.mov', '.webm', '.3gp', '.m4v', '.ts',
    // 音频
    '.mp3', '.flac', '.aac', '.ogg', '.wav', '.m4a', '.opus',
  };

  /// 扫描一批新写盘的路径（fire-and-forget，绝不抛出）。
  ///
  /// [paths] 中的目录会被递归展开（上限 [maxFiles]，防止超大解压产物拖慢
  /// 完成回调）；文件则按扩展名过滤后直接扫描。任何失败只打日志——
  /// 扫描只是锦上添花，不能影响复制/解压主流程的成功状态。
  static Future<void> scanPaths(
    Iterable<String> paths, {
    int maxFiles = 512,
  }) async {
    try {
      if (!Platform.isAndroid) return;
      final files = <String>{};
      for (final raw in paths) {
        if (raw.isEmpty || files.length >= maxFiles) continue;
        final type = FileSystemEntity.typeSync(raw);
        if (type == FileSystemEntityType.directory) {
          final dir = Directory(raw);
          await for (final entity
              in dir.list(recursive: true, followLinks: false)) {
            if (files.length >= maxFiles) break;
            if (entity is File && _isMedia(entity.path)) {
              files.add(entity.path);
            }
          }
        } else if (type == FileSystemEntityType.file && _isMedia(raw)) {
          files.add(raw);
        }
      }
      if (files.isEmpty) return;
      await _channel.invokeMethod<void>('scan', files.toList());
    } catch (e) {
      debugPrint('[ZenFile] MediaScanner 扫描跳过: $e');
    }
  }

  static bool _isMedia(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0) return false;
    return _mediaExts.contains(path.substring(dot).toLowerCase());
  }
}
