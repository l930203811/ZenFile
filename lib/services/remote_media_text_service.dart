import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/network_connection_model.dart';
import 'network_connections_service.dart';

/// 远程媒体「伴随文本文件」（视频外挂字幕 / 音频 LRC 歌词）的公共辅助服务。
///
/// 远程视频/音频通过 `remote://{connectionId}|{serverPath}` 虚拟路径播放，
/// mpv 与 dart:io 都不能直接读这个路径下的字幕/歌词文件。本服务负责：
///   1. 解析虚拟路径拿到连接与服务端路径；
///   2. 列举同目录匹配扩展名的字幕/歌词文件（供自动匹配与手动选择）；
///   3. 把选中的远程文本文件下载到本地缓存目录，返回可被现有
///      `_applySubtitle` / `LyricParser.loadFromFile` 消费的本地路径。
class RemoteMediaTextService {
  RemoteMediaTextService._();

  /// 解析 `remote://{connectionId}|{remotePath}`。
  static ({NetworkConnectionModel conn, String remoteFilePath})? parse(
    String remotePathStr,
  ) {
    if (!remotePathStr.startsWith('remote://')) return null;
    final uriPart = remotePathStr.substring('remote://'.length);
    final sep = uriPart.indexOf('|');
    if (sep < 0) return null;
    final connectionId = uriPart.substring(0, sep);
    final remoteFilePath = uriPart.substring(sep + 1);
    final conn = NetworkConnectionsService.getConnections()
        .where((c) => c.id == connectionId)
        .firstOrNull;
    if (conn == null) return null;
    return (conn: conn, remoteFilePath: remoteFilePath);
  }

  /// 把服务端路径编码为 `remote://{connectionId}|{path}` 虚拟路径。
  static String toRemoteUri(String connectionId, String remoteFilePath) =>
      'remote://$connectionId|$remoteFilePath';

  /// 列举远程媒体同目录下、扩展名在 [extensions]（小写带点）中的文件。
  /// 返回 `(文件名, remote:// 虚拟路径, 文件大小)` 列表，按文件名升序。
  static Future<List<({String name, String remoteUri, int size})>>
      listSiblingFiles(
    String remotePathStr, {
    required Set<String> extensions,
  }) async {
    final parsed = parse(remotePathStr);
    if (parsed == null) return const [];
    final conn = parsed.conn;
    final parent = p.posix.dirname(parsed.remoteFilePath);
    final client = NetworkConnectionsService.buildRemoteClient(conn);
    await client.connect();
    try {
      final items = await client.listDirectory(parent, forceRefresh: true);
      final result = <({String name, String remoteUri, int size})>[];
      for (final item in items) {
        if (item.isDirectory) continue;
        if (!extensions.contains(
          p.posix.extension(item.name).toLowerCase(),
        )) {
          continue;
        }
        result.add((
          name: item.name,
          remoteUri: toRemoteUri(conn.id, item.path),
          size: item.size,
        ));
      }
      result.sort((a, b) => a.name.compareTo(b.name));
      return result;
    } finally {
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  /// 下载远程字幕/歌词文件到本地缓存目录，返回本地路径；失败返回 null。
  ///
  /// 文件名保留原名（前接 URI 哈希防不同目录同名冲突），这样 VOBSub
  /// `.idx` + `.sub` 成对下载后仍能通过「同基名」被 mpv 自动配对。
  static Future<String?> downloadToCache(
    String remoteUri, {
    int? expectedSize,
  }) async {
    final parsed = parse(remoteUri);
    if (parsed == null) return null;
    final client = NetworkConnectionsService.buildRemoteClient(parsed.conn);
    final tempDir = await getTemporaryDirectory();
    final cacheDir = Directory(p.join(tempDir.path, 'zenfile_remote_text'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final hash = md5.convert(utf8.encode(remoteUri)).toString().substring(0, 12);
    final safeName = p.posix.basename(parsed.remoteFilePath).replaceAll(
      RegExp(r'[<>:"/\\|?*]'),
      '_',
    );
    final localPath = p.join(cacheDir.path, '${hash}_$safeName');
    try {
      await client.connect();
      await client.downloadFile(
        parsed.remoteFilePath,
        localPath,
        (_) {},
        expectedSize: expectedSize,
      );
      return File(localPath).existsSync() ? localPath : null;
    } catch (e) {
      return null;
    } finally {
      try {
        await client.disconnect();
      } catch (_) {}
    }
  }

  /// VOBSub 位图字幕由 `.idx` + `.sub` 成对组成，加载 `.idx`/`.sub` 时把
  /// 同名配对文件一并下载到本地缓存，确保 mpv 能渲染位图字幕。
  static Future<String?> downloadSubtitlePairToCache(
    String remoteUri, {
    int? expectedSize,
  }) async {
    final ext = p.posix.extension(remoteUri).toLowerCase();
    if (ext != '.idx' && ext != '.sub') {
      return downloadToCache(remoteUri, expectedSize: expectedSize);
    }
    final primary = await downloadToCache(remoteUri, expectedSize: expectedSize);
    if (primary == null) return null;
    final parsed = parse(remoteUri);
    if (parsed == null) return primary;
    final siblingExt = ext == '.idx' ? '.sub' : '.idx';
    final siblingPath =
        p.posix.withoutExtension(parsed.remoteFilePath) + siblingExt;
    final siblingUri = toRemoteUri(parsed.conn.id, siblingPath);
    await downloadToCache(siblingUri);
    return primary;
  }
}
