// 音源插件的数据模型。
//
// 设计参考 LX Music（洛雪音乐）自定义源的事件模型与脚本元信息约定，
// 但只保留「用户自行提供脚本 → 把曲目解析为音频 URL」这一中性能力，
// ZenFile 不内置任何第三方在线曲库，音源内容由用户自行导入并负责合法性。

/// 脚本头部注释中解析出的元信息（@name / @description / @version / @author / @homepage）。
class AudioSourceMeta {
  final String name;
  final String description;
  final String version;
  final String author;
  final String homepage;

  const AudioSourceMeta({
    required this.name,
    this.description = '',
    this.version = '',
    this.author = '',
    this.homepage = '',
  });

  String get displayName => name.trim().isEmpty ? 'Untitled Source' : name.trim();

  factory AudioSourceMeta.fromJson(Map<String, dynamic> json) => AudioSourceMeta(
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        version: (json['version'] as String?) ?? '',
        author: (json['author'] as String?) ?? '',
        homepage: (json['homepage'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'version': version,
        'author': author,
        'homepage': homepage,
      };

  /// 从脚本开头注释块解析 @xxx 字段。
  static AudioSourceMeta parse(String code) {
    // 只在前 2KB 里找头部注释，避免误解析正文。
    final head = code.length > 2048 ? code.substring(0, 2048) : code;
    String pick(String key) {
      final m = RegExp(r'@' + key + r'\s+([^\r\n*]+)').firstMatch(head);
      return m?.group(1)?.trim() ?? '';
    }

    return AudioSourceMeta(
      name: pick('name'),
      description: pick('description'),
      version: pick('version'),
      author: pick('author'),
      homepage: pick('homepage'),
    );
  }
}

/// 脚本 `inited` 事件声明的一个源规格。
class AudioSourceSpec {
  final String key;
  final String name;
  final String type;
  final List<String> actions;
  final List<String> qualitys;

  const AudioSourceSpec({
    required this.key,
    required this.name,
    this.type = 'music',
    this.actions = const [],
    this.qualitys = const [],
  });

  bool get supportsSearch => actions.contains('search');
  bool get supportsMusicUrl => actions.contains('musicUrl');
  bool get supportsLyric => actions.contains('lyric');
  bool get supportsPic => actions.contains('pic');

  factory AudioSourceSpec.fromJson(Map<String, dynamic> json) =>
      AudioSourceSpec(
        key: (json['key'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        type: (json['type'] as String?) ?? 'music',
        actions: (json['actions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        qualitys: (json['qualitys'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'type': type,
        'actions': actions,
        'qualitys': qualitys,
      };
}

/// 用户导入的一个音源脚本（索引信息；脚本正文单独存成 .js 文件）。
class AudioSourceScript {
  final String id;
  final String fileName;
  final AudioSourceMeta meta;
  final bool enabled;
  final DateTime importedAt;

  const AudioSourceScript({
    required this.id,
    required this.fileName,
    required this.meta,
    this.enabled = true,
    required this.importedAt,
  });

  AudioSourceScript copyWith({bool? enabled, AudioSourceMeta? meta}) =>
      AudioSourceScript(
        id: id,
        fileName: fileName,
        meta: meta ?? this.meta,
        enabled: enabled ?? this.enabled,
        importedAt: importedAt,
      );

  factory AudioSourceScript.fromJson(Map<String, dynamic> json) =>
      AudioSourceScript(
        id: (json['id'] as String?) ?? '',
        fileName: (json['fileName'] as String?) ?? '',
        meta: AudioSourceMeta.fromJson(
          (json['meta'] as Map<String, dynamic>?) ?? const {},
        ),
        enabled: (json['enabled'] as bool?) ?? true,
        importedAt: DateTime.tryParse((json['importedAt'] as String?) ?? '') ??
            DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'meta': meta.toJson(),
        'enabled': enabled,
        'importedAt': importedAt.toIso8601String(),
      };
}

/// 在线音频曲目（搜索结果 / 播放队列项）。
///
/// [musicInfo] 原样回传给音源脚本，供 `musicUrl` / `lyric` / `pic` action 使用；
/// 这使脚本可以携带任意自定义字段（如 id / mid / hash / albumId）。
class OnlineAudioTrack {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String sourceKey;
  final String sourceName;
  final String qualityTag;
  final String? quality;
  final String? picUrl;
  final String? lyricUrl;
  final int? durationMs;
  final Map<String, dynamic> musicInfo;

  const OnlineAudioTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    required this.sourceKey,
    this.sourceName = '',
    this.qualityTag = '',
    this.quality,
    this.picUrl,
    this.lyricUrl,
    this.durationMs,
    this.musicInfo = const {},
  });

  String get subtitle {
    final a = artist.trim();
    final b = album.trim();
    if (a.isEmpty) return b;
    if (b.isEmpty || b == a) return a;
    return '$a · $b';
  }

  OnlineAudioTrack copyWith({String? sourceName, String? qualityTag}) =>
      OnlineAudioTrack(
        id: id,
        title: title,
        artist: artist,
        album: album,
        sourceKey: sourceKey,
        sourceName: sourceName ?? this.sourceName,
        qualityTag: qualityTag ?? this.qualityTag,
        quality: quality,
        picUrl: picUrl,
        lyricUrl: lyricUrl,
        durationMs: durationMs,
        musicInfo: musicInfo,
      );

  factory OnlineAudioTrack.fromJson(Map<String, dynamic> json) {
    final info = (json['musicInfo'] as Map<String, dynamic>?) ??
        Map<String, dynamic>.from(json);
    final rawTag = (json['qualityTag'] ?? '').toString();
    final quality = json['quality']?.toString();
    return OnlineAudioTrack(
      id: (json['id'] ?? info['id'] ?? info['songmid'] ?? '').toString(),
      title: (json['title'] ?? info['title'] ?? info['name'] ?? '').toString(),
      artist: (json['artist'] ?? info['artist'] ?? info['singer'] ?? '')
          .toString(),
      album: (json['album'] ?? info['album'] ?? '').toString(),
      sourceKey: (json['sourceKey'] ?? info['source'] ?? '').toString(),
      sourceName: (json['sourceName'] ?? '').toString(),
      qualityTag: rawTag.isNotEmpty ? rawTag : qualityToTag(quality),
      quality: quality,
      picUrl: json['picUrl']?.toString(),
      lyricUrl: json['lyricUrl']?.toString(),
      durationMs: json['durationMs'] is num
          ? (json['durationMs'] as num).toInt()
          : null,
      musicInfo: info,
    );
  }

  /// 洛雪音质值 → 列表音质标识（SQ = 无损 / HQ = 高品 / 24bit）。
  static String qualityToTag(Object? quality) {
    switch (quality?.toString()) {
      case 'flac24bit':
        return '24bit';
      case 'flac':
        return 'SQ';
      case '320k':
        return 'HQ';
      default:
        return '';
    }
  }
}
