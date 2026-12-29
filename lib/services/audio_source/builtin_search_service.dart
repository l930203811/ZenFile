// 内置搜索适配层。
//
// 与洛雪音乐的分工一致：歌曲搜索由应用内置的公开网页搜索接口完成，
// 音源脚本只负责在播放/下载时按 musicInfo 解析播放链接。
// ZenFile 不内置任何音频文件与直链，搜索结果仅为歌曲元信息，
// 合法性与内容准确性由用户自行判断。

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'audio_source_plugin.dart';

class BuiltinSearchService {
  BuiltinSearchService._();

  /// 支持内置搜索的平台 key（与洛雪源 key 约定一致）。
  static const Set<String> supportedKeys = {'wy', 'tx', 'kg'};

  static const String _ua =
      'Mozilla/5.0 (Linux; Android 12) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const int _pageSize = 30;

  /// 按平台搜索；返回空列表表示该平台不支持内置搜索，网络失败抛异常。
  static Future<List<OnlineAudioTrack>> search(
    String sourceKey,
    String keyword, {
    int page = 1,
  }) async {
    switch (sourceKey) {
      case 'wy':
        return _searchWy(keyword, page);
      case 'tx':
        return _searchTx(keyword, page);
      case 'kg':
        return _searchKg(keyword, page);
      default:
        return const [];
    }
  }

  // ── 公共请求 ──

  static Future<Map<String, dynamic>> _getJson(
    Uri uri,
    Map<String, String> headers,
  ) async {
    final resp = await http
        .get(uri, headers: headers)
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('搜索接口 HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(utf8.decode(resp.bodyBytes, allowMalformed: true));
    if (decoded is! Map<String, dynamic>) {
      throw Exception('搜索接口返回格式异常');
    }
    return decoded;
  }

  static String _joinArtists(dynamic raw) {
    if (raw is List) {
      return raw
          .map((a) => a is Map ? (a['name']?.toString() ?? '') : a.toString())
          .where((n) => n.trim().isNotEmpty)
          .join('/');
    }
    return raw?.toString() ?? '';
  }

  // ── 网易云音乐（wy） ──

  static Future<List<OnlineAudioTrack>> _searchWy(
    String keyword,
    int page,
  ) async {
    final uri = Uri.https('music.163.com', '/api/search/get/web', {
      's': keyword,
      'type': '1',
      'limit': '$_pageSize',
      'offset': '${(page - 1) * _pageSize}',
    });
    final data = await _getJson(uri, {
      'User-Agent': _ua,
      'Referer': 'https://music.163.com',
    });
    final songs = ((data['result'] as Map?)?['songs'] as List?) ?? const [];
    final out = <OnlineAudioTrack>[];
    for (final item in songs) {
      if (item is! Map) continue;
      final song = Map<String, dynamic>.from(item);
      final id = song['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final title = song['name']?.toString() ?? '';
      final artists = _joinArtists(song['artists']);
      final albumName =
          song['album'] is Map ? ((song['album'] as Map)['name']?.toString() ?? '') : '';
      final durationMs =
          song['duration'] is num ? (song['duration'] as num).toInt() : null;
      out.add(OnlineAudioTrack(
        id: 'wy_$id',
        title: title,
        artist: artists,
        album: albumName,
        sourceKey: 'wy',
        durationMs: durationMs,
        musicInfo: {
          'songmid': id,
          'id': id,
          'name': title,
          'singer': artists,
          'albumName': albumName,
          'interval': durationMs == null ? '' : (durationMs / 1000).round(),
        },
      ));
    }
    return out;
  }

  // ── QQ 音乐（tx） ──

  static Future<List<OnlineAudioTrack>> _searchTx(
    String keyword,
    int page,
  ) async {
    final uri = Uri.https('c.y.qq.com', '/soso/fcgi-bin/client_search_cp', {
      'ct': '24',
      'format': 'json',
      'w': keyword,
      'n': '$_pageSize',
      'p': '$page',
    });
    final data = await _getJson(uri, {
      'User-Agent': _ua,
      'Referer': 'https://y.qq.com/',
    });
    final list =
        ((data['data'] as Map?)?['song'] as Map?)?['list'] as List? ?? const [];
    final out = <OnlineAudioTrack>[];
    for (final item in list) {
      if (item is! Map) continue;
      final song = Map<String, dynamic>.from(item);
      final songmid = song['songmid']?.toString() ?? '';
      if (songmid.isEmpty) continue;
      final title = song['songname']?.toString() ?? '';
      final artists = _joinArtists(song['singer']);
      final albumName = song['albumname']?.toString() ?? '';
      final intervalSec =
          song['interval'] is num ? (song['interval'] as num).toInt() : null;
      final strMediaMid = song['strMediaMid']?.toString() ?? '';
      // 音质标识：sizeflac > 0 → SQ（无损），size320 > 0 → HQ（高品）。
      final num sizeFlac = song['sizeflac'] is num ? (song['sizeflac'] as num) : 0;
      final num size320 = song['size320'] is num ? (song['size320'] as num) : 0;
      out.add(OnlineAudioTrack(
        id: 'tx_$songmid',
        title: title,
        artist: artists,
        album: albumName,
        sourceKey: 'tx',
        qualityTag: sizeFlac > 0 ? 'SQ' : (size320 > 0 ? 'HQ' : ''),
        durationMs: intervalSec == null ? null : intervalSec * 1000,
        musicInfo: {
          'songmid': songmid,
          if (strMediaMid.isNotEmpty) 'strMediaMid': strMediaMid,
          'songId': song['songid']?.toString() ?? '',
          'name': title,
          'singer': artists,
          'albumName': albumName,
          'interval': intervalSec ?? '',
        },
      ));
    }
    return out;
  }

  // ── 酷狗音乐（kg） ──

  static Future<List<OnlineAudioTrack>> _searchKg(
    String keyword,
    int page,
  ) async {
    final uri = Uri.https('mobiles.kugou.com', '/api/v3/search/song', {
      'format': 'json',
      'keyword': keyword,
      'page': '$page',
      'pagesize': '$_pageSize',
    });
    final data = await _getJson(uri, {'User-Agent': _ua});
    final info = ((data['data'] as Map?)?['info'] as List?) ?? const [];
    final out = <OnlineAudioTrack>[];
    for (final item in info) {
      if (item is! Map) continue;
      final song = Map<String, dynamic>.from(item);
      final hash = song['hash']?.toString() ?? '';
      if (hash.isEmpty) continue;
      final title = song['songname']?.toString() ?? '';
      final artists = song['singername']?.toString() ?? '';
      final albumName = song['album_name']?.toString() ?? '';
      final albumId = song['album_id']?.toString() ?? '';
      final durationSec =
          song['duration'] is num ? (song['duration'] as num).toInt() : null;
      // 各音质 hash：有值时写入 _qualitys，音源脚本可按音质取链。
      final qualitys = <String, dynamic>{};
      void putQuality(String q, String? h) {
        if (h != null && h.trim().isNotEmpty) qualitys[q] = {'hash': h};
      }

      putQuality('128k', song['hash']?.toString());
      putQuality('320k', song['320hash']?.toString());
      putQuality('flac', song['sqhash']?.toString());
      final sqHash = song['sqhash']?.toString() ?? '';
      final hqHash = song['320hash']?.toString() ?? '';
      out.add(OnlineAudioTrack(
        id: 'kg_$hash',
        title: title,
        artist: artists,
        album: albumName,
        sourceKey: 'kg',
        qualityTag: sqHash.isNotEmpty ? 'SQ' : (hqHash.isNotEmpty ? 'HQ' : ''),
        durationMs: durationSec == null ? null : durationSec * 1000,
        musicInfo: {
          'hash': hash,
          'songmid': hash,
          'albumId': albumId,
          'name': title,
          'singer': artists,
          'albumName': albumName,
          'interval': durationSec ?? '',
          if (qualitys.isNotEmpty) '_qualitys': qualitys,
        },
      ));
    }
    return out;
  }
}
