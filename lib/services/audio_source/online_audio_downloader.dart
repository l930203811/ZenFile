import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'audio_source_plugin.dart';

/// 在线音源音频下载（流式写盘，支持进度与取消）。
///
/// 下载目标由调用方指定（默认由 UI 提供目录选择），不隐式写公共目录。
class OnlineAudioDownloader {
  OnlineAudioDownloader._();
  static final OnlineAudioDownloader instance = OnlineAudioDownloader._();

  http.Client? _client;
  bool _canceled = false;

  void cancel() {
    _canceled = true;
    _client?.close();
    _client = null;
  }

  /// 下载 [url] 到 [targetDir]，返回落盘文件。
  Future<File> download(
    String url,
    String targetDir, {
    required OnlineAudioTrack track,
    void Function(int received, int total)? onProgress,
  }) async {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw Exception('无效的下载地址');
    }
    _canceled = false;
    _client = http.Client();
    final dir = Directory(targetDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final name = _safeFileName(track);
    final out = File('${dir.path}/$name');
    final tmp = File('${dir.path}/$name.part');
    if (tmp.existsSync()) tmp.deleteSync();

    try {
      final request = http.Request('GET', Uri.parse(url));
      final streamed = await _client!.send(request).timeout(
            const Duration(seconds: 30),
          );
      if (streamed.statusCode >= 400) {
        throw Exception('HTTP ${streamed.statusCode}');
      }
      final total = streamed.contentLength ?? 0;
      var received = 0;
      final sink = tmp.openWrite();
      try {
        await for (final chunk in streamed.stream) {
          if (_canceled) throw _CanceledException();
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, total);
        }
      } finally {
        await sink.close();
      }
      if (_canceled) throw _CanceledException();
      if (out.existsSync()) out.deleteSync();
      tmp.renameSync(out.path);
      return out;
    } catch (e) {
      if (tmp.existsSync()) {
        try {
          tmp.deleteSync();
        } catch (_) {}
      }
      rethrow;
    } finally {
      _client?.close();
      _client = null;
    }
  }

  /// 下载目录中是否已有对应曲目的完整落盘文件（用于队列面板标记「已保存」）。
  static File? existingFile(String targetDir, OnlineAudioTrack track) {
    final file = File('$targetDir/${_safeFileName(track)}');
    try {
      return file.existsSync() && file.lengthSync() > 0 ? file : null;
    } catch (_) {
      return null;
    }
  }

  static String _safeFileName(OnlineAudioTrack track) {
    String stem = '${track.artist} - ${track.title}';
    if (track.artist.trim().isEmpty) stem = track.title;
    stem = stem.replaceAll(RegExp(r'[\\/:*?"<>|\r\n\t]'), '_').trim();
    if (stem.isEmpty) stem = 'audio_${DateTime.now().millisecondsSinceEpoch}';
    if (stem.length > 120) stem = stem.substring(0, 120);
    return '$stem.mp3';
  }
}

class _CanceledException implements Exception {
  @override
  String toString() => '下载已取消';
}
