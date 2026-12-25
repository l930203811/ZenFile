import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/utils.dart';
import 'archive_service.dart';
import 'media_thumbnail_service.dart';

/// zip 压缩包内条目缩略图服务（方案①：图片全支持 + ≤50MB 小视频）。
///
/// zip:// 虚拟路径条目不是真实文件，常规缩略图链路（imageProviderForFile /
/// MediaThumbnailService.generateVideoThumbnail）全部拿不到内容，需要先用
/// [ArchiveService.extractEntriesToBytes] 把条目字节从包内解出，再生成缩略图。
///
/// 设计要点：
/// - **按 zip 分批合并请求**：extractEntriesToBytes 每次调用都会开隔离区并完整
///   解析 zip 中央目录，逐条目调用会产生 N 个隔离区 + N 次全包解析。这里把
///   30ms 窗口内到达的同一 zip 的请求合并为一次批量解压。
/// - **磁盘缓存**：key = zip 路径 + 内部路径 + zip 修改时间（zip 变更自动失效），
///   存放在 `.nomedia/thumbnails/zip` 下（不进媒体库）。
/// - **加密 zip 不生成**：加密预检按 zip 路径做会话级缓存，加密包直接返回 null
///   （与 zip 浏览链路的密码门槛保持一致）。
/// - **失败负缓存**：生成失败（缺项/解码失败）在内存缓存记 null，本次会话不再重试。
class ZipThumbnailService {
  /// 超过此大小的 zip 内视频不生成缩略图：视频必须整条解压出真实文件才能取帧，
  /// 大视频解压耗时长、临时文件大，为一张缩略图不划算。
  static const int kZipVideoThumbMaxBytes = 50 * 1024 * 1024;

  /// 内存缓存：key -> 缩略图字节（null = 已知失败，负缓存防重复解压）。
  static final Map<String, Uint8List?> _memCache = {};

  /// 进行中的加载 Future（同 key 去重）。
  static final Map<String, Future<Uint8List?>> _inFlight = {};

  /// 按 zip 分组的待处理请求。
  static final Map<String, List<_ZipThumbRequest>> _pending = {};

  /// 批量合并窗口的定时器。
  static Timer? _flushTimer;

  /// 加密预检的会话级缓存：zipPath -> 是否需要密码。
  static final Map<String, Future<bool>> _pwdCheckFutures = {};

  static const int _memCacheCap = 400;

  static void _memCachePut(String key, Uint8List? bytes) {
    if (!_memCache.containsKey(key) && _memCache.length >= _memCacheCap) {
      _memCache.remove(_memCache.keys.first);
    }
    _memCache[key] = bytes;
  }

  /// 加载 zip 内条目的缩略图（图片 / SVG 全支持，视频 ≤[kZipVideoThumbMaxBytes]）。
  ///
  /// [virtualPath] 为 zip:// 虚拟路径；[entrySize] 为条目大小（视频门槛用）。
  /// 返回缩略图字节（SVG 为原始字节）；失败 / 不支持 / 加密包返回 null。
  static Future<Uint8List?> load({
    required String virtualPath,
    required bool isVideo,
    required int entrySize,
  }) async {
    try {
      if (!virtualPath.startsWith('zip://')) return null;
      // 仅 .zip：extractEntriesToBytes 的解压任务走 decodeZip，只认 zip 容器
      if (!zipEntryPath(virtualPath).toLowerCase().endsWith('.zip')) {
        return null;
      }
      if (isVideo && entrySize > kZipVideoThumbMaxBytes) {
        return null;
      }

      final (zipPath, internalDir) = FileUtils.parseZipVirtualPath(virtualPath);
      final internalPath = internalDir.replaceAll(RegExp(r'/+$'), '');
      if (internalPath.isEmpty) return null;

      // zip 文件必须存在且可取修改时间（mtime 参与 cache key，zip 变更自动失效）
      int zipMtimeMs;
      try {
        zipMtimeMs = File(zipPath).lastModifiedSync().millisecondsSinceEpoch;
      } catch (_) {
        return null;
      }

      final dir = await _getThumbDir();
      final key = _thumbName(zipPath, internalPath, zipMtimeMs);
      final thumbPath = p.join(dir.path, key);

      // 内存缓存（含负缓存）
      if (_memCache.containsKey(key)) return _memCache[key];
      // 同 key 去重
      final inflight = _inFlight[key];
      if (inflight != null) return await inflight;

      // 磁盘缓存命中直接返回
      try {
        final cached = await File(thumbPath).readAsBytes();
        if (cached.isNotEmpty) {
          _memCachePut(key, cached);
          return cached;
        }
      } catch (_) {}

      final completer = Completer<Uint8List?>();
      final future = completer.future;
      _inFlight[key] = future;
      unawaited(future.whenComplete(() => _inFlight.remove(key)));

      _pending
          .putIfAbsent(zipPath, () => [])
          .add(
            _ZipThumbRequest(
              internalPath: internalPath,
              completer: completer,
              isVideo: isVideo,
              isSvg: FileUtils.isSvg(virtualPath),
              thumbPath: thumbPath,
              cacheKey: key,
            ),
          );
      // 短窗口合并：等一小段时间把同屏同 zip 的请求凑成一次批量解压
      _flushTimer ??= Timer(const Duration(milliseconds: 30), _flushAll);
      return await future;
    } catch (_) {
      return null;
    }
  }

  /// zip:// 虚拟路径中的 zip 文件真实路径部分（`|` 之前）。
  static String zipEntryPath(String virtualPath) {
    final rest = virtualPath.substring('zip://'.length);
    final sep = rest.indexOf('|');
    return sep < 0 ? rest : rest.substring(0, sep);
  }

  static void _flushAll() {
    _flushTimer = null;
    if (_pending.isEmpty) return;
    final groups = Map<String, List<_ZipThumbRequest>>.of(_pending);
    _pending.clear();
    for (final e in groups.entries) {
      unawaited(_flushZip(e.key, e.value));
    }
  }

  /// 处理一个 zip 的一批请求：加密预检（会话级缓存）→ 批量解压 → 逐条生成。
  static Future<void> _flushZip(
    String zipPath,
    List<_ZipThumbRequest> requests,
  ) async {
    void completeAll(Uint8List? bytes) {
      for (final r in requests) {
        _memCachePut(r.cacheKey, bytes);
        r.completer.complete(bytes);
      }
    }

    try {
      final needPwd = await _zipNeedsPassword(zipPath);
      if (needPwd) {
        completeAll(null);
        return;
      }

      // 同一条目去重（同屏不可能重复，防御性处理）
      final unique = <String, _ZipThumbRequest>{};
      for (final r in requests) {
        unique[r.internalPath] = r;
      }

      Map<String, Uint8List?> extracted;
      try {
        extracted = await ArchiveService.extractEntriesToBytes(
          zipPath,
          unique.keys.toList(),
        );
      } catch (_) {
        extracted = const {};
      }

      for (final e in unique.entries) {
        final r = e.value;
        Uint8List? result;
        try {
          final raw = extracted[e.key];
          if (raw != null && raw.isNotEmpty) {
            result = await _generateThumb(r, raw);
          }
        } catch (_) {
          result = null;
        }
        _memCachePut(r.cacheKey, result);
        r.completer.complete(result);
      }
    } catch (_) {
      completeAll(null);
    }
  }

  /// 由解压出的原始字节生成缩略图并写入磁盘缓存。
  ///
  /// - SVG：原始字节直存（由 UI 用 SvgPicture.memory 渲染）；
  /// - 图片：写临时文件后走 [MediaThumbnailService.makeImageThumbBytes]
  ///   （独立 isolate 解码缩放，HEIC 等解码失败自动回退原图直存）；
  /// - 视频：写临时文件后走 [MediaThumbnailService.generateVideoThumbnail]
  ///   （原生 MediaMetadataRetriever 取首帧，并发已有全局上限）。
  static Future<Uint8List?> _generateThumb(
    _ZipThumbRequest r,
    Uint8List raw,
  ) async {
    final ext = FileUtils.effectiveExtensionWithDot(r.internalPath);
    final tempDir = await MediaThumbnailService.getTempDir();
    final tempPath = p.join(
      tempDir.path,
      MediaThumbnailService.uniqueTempName(ext),
    );
    try {
      if (r.isSvg) {
        await File(r.thumbPath).writeAsBytes(raw, flush: true);
        return raw;
      }
      await File(tempPath).writeAsBytes(raw, flush: true);
      if (r.isVideo) {
        final bytes = await MediaThumbnailService.generateVideoThumbnail(
          tempPath,
        );
        if (bytes == null || bytes.isEmpty) return null;
        await File(r.thumbPath).writeAsBytes(bytes, flush: true);
        return bytes;
      }
      return await MediaThumbnailService.makeImageThumbBytes(
        tempPath,
        r.thumbPath,
      );
    } finally {
      try {
        final f = File(tempPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  /// 加密预检（每个 zip 一次，会话内缓存）。
  static Future<bool> _zipNeedsPassword(String zipPath) {
    return _pwdCheckFutures.putIfAbsent(zipPath, () async {
      try {
        return await ArchiveService.zipNeedsPasswordAsync(zipPath);
      } catch (_) {
        return true; // 预检失败按加密处理（宁缺勿错）
      }
    });
  }

  /// 缩略图缓存旧路径（公共存储，仅用于一次性迁移）。
  ///
  /// 历史遗留：与远程缩略图同一 `.nomedia` 体系。2026-12-25 起迁到
  /// 应用私有 cache 目录（[ _getThumbDir]），与远程缩略图同源。
  static const String _legacyThumbBasePath =
      '/storage/emulated/0/ZenFile/.nomedia';

  /// 缩略图缓存目录（应用私有 cache/thumbnails/zip）。
  ///
  /// 与远程缩略图同源迁到应用私有 cache：系统可自动回收，天然不被
  /// MediaStore 索引，卸载无残留。
  static Future<Directory> _getThumbDir() async {
    final appCache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(appCache.path, 'thumbnails', 'zip'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    // 一次性迁移老公共存储缓存（幂等，失败静默）。
    try {
      final legacy = Directory('$_legacyThumbBasePath/thumbnails/zip');
      if (legacy.existsSync()) {
        for (final e in legacy.listSync()) {
          if (e is! File) continue;
          final target = File(p.join(dir.path, p.basename(e.path)));
          if (target.existsSync()) continue;
          try {
            e.copySync(target.path);
          } catch (_) {}
        }
        // 搬完后清空老目录
        try {
          for (final e in legacy.listSync()) {
            try {
              e.deleteSync(recursive: true);
            } catch (_) {}
          }
          legacy.deleteSync();
        } catch (_) {}
      }
    } catch (_) {}
    return dir;
  }

  /// 缩略图磁盘缓存文件名（双射编码防串图，与远程缩略图同一策略）：
  /// `zip_{zipPath编码}_{内部路径编码}_{zip mtime}_thumb.jpg`。
  static String _thumbName(
    String zipPath,
    String internalPath,
    int zipMtimeMs,
  ) {
    return 'zip_${_safeKey(zipPath)}_${_safeKey(internalPath)}_${zipMtimeMs}_thumb.jpg';
  }

  /// 路径编码为安全文件名片段（base64url 双射；超长截断 + hashCode 兜底）。
  static String _safeKey(String s) {
    final encoded = base64Url.encode(utf8.encode(s));
    if (encoded.length <= 80) return encoded;
    return '${encoded.substring(0, 80)}_${s.hashCode.toRadixString(36)}';
  }
}

/// 一次 zip 缩略图请求（批处理的最小单元）。
class _ZipThumbRequest {
  final String internalPath; // 归一化（无尾斜杠）的 zip 内部路径
  final Completer<Uint8List?> completer;
  final bool isVideo;
  final bool isSvg;
  final String thumbPath; // 磁盘缓存绝对路径
  final String cacheKey; // 内存缓存 key

  const _ZipThumbRequest({
    required this.internalPath,
    required this.completer,
    required this.isVideo,
    required this.isSvg,
    required this.thumbPath,
    required this.cacheKey,
  });
}
