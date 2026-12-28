import 'dart:async';

import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;

import 'preferences_service.dart';

/// 播放队列中的一首曲目。
///
/// 统一承载本地 SongModel 与在线试听曲目：在线项的 [path] 直接是 http(s) 播放地址，
/// 转回 [SongModel] 后可沿用播放器既有队列 / 后台通知栏 / 切歌链路，无需两套播放路径。
class PlayQueueItem {
  final String path;
  final String title;
  final String artist;
  final String album;
  final int? duration;
  final int id;
  final bool online;
  final String? sourceName;
  final String? qualityTag;

  const PlayQueueItem({
    required this.path,
    required this.title,
    this.artist = '',
    this.album = '',
    this.duration,
    this.id = 0,
    this.online = false,
    this.sourceName,
    this.qualityTag,
  });

  static bool isOnlinePath(String path) =>
      path.startsWith('http://') || path.startsWith('https://');

  factory PlayQueueItem.fromSongModel(
    SongModel song, {
    bool? online,
    String? sourceName,
    String? qualityTag,
  }) {
    final path = song.data;
    final isOnline = online ?? isOnlinePath(path);
    return PlayQueueItem(
      path: path,
      title: song.title,
      artist: song.artist ?? '',
      album: song.album ?? '',
      duration: song.duration,
      id: isOnline ? 0 : song.id,
      online: isOnline,
      sourceName: sourceName,
      qualityTag: qualityTag,
    );
  }

  SongModel toSongModel() => SongModel({
        '_id': id,
        '_data': path,
        'title': title,
        'artist': artist,
        'album': album,
        'duration': duration,
      });

  Map<String, dynamic> toJson() => {
        'path': path,
        'title': title,
        'artist': artist,
        'album': album,
        'duration': duration,
        'id': id,
        'online': online,
        'sourceName': sourceName,
        'qualityTag': qualityTag,
      };

  factory PlayQueueItem.fromJson(Map<String, dynamic> json) => PlayQueueItem(
        path: (json['path'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        artist: (json['artist'] as String?) ?? '',
        album: (json['album'] as String?) ?? '',
        duration: json['duration'] is num ? (json['duration'] as num).toInt() : null,
        id: json['id'] is num ? (json['id'] as num).toInt() : 0,
        online: (json['online'] as bool?) ?? isOnlinePath((json['path'] as String?) ?? ''),
        sourceName: json['sourceName'] as String?,
        qualityTag: json['qualityTag'] as String?,
      );
}

/// 一个可持久化的播放队列。
///
/// - [folderPath] 非空表示「文件夹队列」：标题由 UI 取文件夹名显示，同一文件夹的曲目独立成队；
/// - [name] 用于用户自建队列；
/// - [builtIn] 为 true 表示系统管理（在线试听 / 文件夹队列）。
class PlayQueue {
  final String id;
  final String name;
  final String? folderPath;
  final bool builtIn;
  final List<PlayQueueItem> items;

  const PlayQueue({
    required this.id,
    this.name = '',
    this.folderPath,
    this.builtIn = false,
    this.items = const [],
  });

  bool get isFolderQueue => folderPath != null && folderPath!.isNotEmpty;

  PlayQueue copyWith({
    String? name,
    List<PlayQueueItem>? items,
  }) =>
      PlayQueue(
        id: id,
        name: name ?? this.name,
        folderPath: folderPath,
        builtIn: builtIn,
        items: items ?? this.items,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'folderPath': folderPath,
        'builtIn': builtIn,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory PlayQueue.fromJson(Map<String, dynamic> json) => PlayQueue(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        folderPath: json['folderPath'] as String?,
        builtIn: (json['builtIn'] as bool?) ?? false,
        items: ((json['items'] as List<dynamic>?) ?? const [])
            .whereType<Map>()
            .map((e) => PlayQueueItem.fromJson(Map<String, dynamic>.from(e)))
            .where((e) => e.path.isNotEmpty)
            .toList(),
      );
}

/// 音频播放队列持久化服务。
///
/// 本地曲目按所在文件夹拆分为独立队列（标题显示文件夹名），在线试听进入「在线试听」队列，
/// 互不覆盖；用户可额外新建 / 重命名 / 删除自定义队列，当前播放队列始终排在最左侧。
class AudioPlayQueueService {
  AudioPlayQueueService._();
  static final AudioPlayQueueService instance = AudioPlayQueueService._();

  static const String kOnlineId = 'online';

  /// 旧版单一「本地音乐」队列 id，仅用于历史数据迁移。
  static const String kLegacyLocalId = 'local';

  List<PlayQueue> _cache = [];
  String _activeQueueId = '';

  /// 当前播放队列排在最左侧，其余保持创建顺序。
  /// 空的「在线试听」队列不展示，只有再次试听入队后才重新出现。
  List<PlayQueue> get queues {
    final result = _cache
        .where((q) => q.id != kOnlineId || q.items.isNotEmpty)
        .toList();
    final idx = result.indexWhere((q) => q.id == _activeQueueId);
    if (idx > 0) {
      result.insert(0, result.removeAt(idx));
    }
    return List.unmodifiable(result);
  }

  String? get activeQueueId => _activeQueueId.isEmpty ? null : _activeQueueId;

  String? get currentPath => PreferencesService.getAudioPlayQueueCurrentPath();

  PlayQueue? queueOf(String id) {
    for (final q in _cache) {
      if (q.id == id) return q;
    }
    return null;
  }

  /// 取本地曲目所在目录；在线 / 远程虚拟路径返回空串。
  static String folderOf(String path) {
    if (path.isEmpty ||
        PlayQueueItem.isOnlinePath(path) ||
        path.startsWith('remote://')) {
      return '';
    }
    final dir = p.dirname(path);
    if (dir.isEmpty || dir == '.' || dir == '/') return '';
    return dir;
  }

  static String folderQueueId(String folderPath) => 'folder:$folderPath';

  /// 加载队列；无历史数据时创建默认「在线试听」队列，本地文件夹队列按需创建。
  List<PlayQueue> load() {
    final raw = PreferencesService.getAudioPlayQueues();
    var loaded = raw
        .map(PlayQueue.fromJson)
        .where((q) => q.id.isNotEmpty)
        .toList();

    // 历史数据迁移：旧版单一「本地音乐」队列按曲目所在文件夹拆分为多个文件夹队列。
    final legacy = loaded.where((q) => q.id == kLegacyLocalId).toList();
    if (legacy.isNotEmpty) {
      final byFolder = <String, List<PlayQueueItem>>{};
      for (final q in legacy) {
        for (final item in q.items) {
          final dir = folderOf(item.path);
          if (dir.isEmpty) continue;
          byFolder.putIfAbsent(dir, () => []).add(item);
        }
      }
      loaded = loaded.where((q) => q.id != kLegacyLocalId).toList();
      for (final entry in byFolder.entries) {
        loaded.add(PlayQueue(
          id: folderQueueId(entry.key),
          folderPath: entry.key,
          builtIn: true,
          items: entry.value,
        ));
      }
    }
    _cache = loaded;

    // 「在线试听」始终存在（即使历史版本删除过）
    if (!_cache.any((q) => q.id == kOnlineId)) {
      _cache.add(const PlayQueue(id: kOnlineId, builtIn: true));
    }
    final active = PreferencesService.getAudioPlayQueueActiveId();
    _activeQueueId = active == kLegacyLocalId ? '' : (active ?? '');
    if (active == kLegacyLocalId) {
      // 迁移旧「本地音乐」：默认指向当前播放曲目所在的文件夹队列
      final currentPath = PreferencesService.getAudioPlayQueueCurrentPath();
      final folder = currentPath == null ? '' : folderOf(currentPath);
      if (folder.isNotEmpty) {
        final migratedId = folderQueueId(folder);
        if (queueOf(migratedId) != null) _activeQueueId = migratedId;
      }
    }
    if (_activeQueueId == kOnlineId &&
        (queueOf(kOnlineId)?.items.isEmpty ?? true)) {
      _activeQueueId = '';
    }
    if (!queues.any((q) => q.id == _activeQueueId)) {
      _activeQueueId = queues.isNotEmpty ? queues.first.id : _cache.first.id;
    }
    return queues;
  }

  Future<void> _persist() =>
      PreferencesService.saveAudioPlayQueues(_cache.map((e) => e.toJson()).toList());

  Future<void> setActiveQueue(String id) async {
    _activeQueueId = id;
    await PreferencesService.saveAudioPlayQueueActiveId(id);
  }

  Future<void> setCurrentPath(String? path) async {
    await PreferencesService.saveAudioPlayQueueCurrentPath(path);
  }

  /// 确保某个文件夹的队列存在（不存在则创建）。
  PlayQueue ensureFolderQueue(String folderPath) {
    final id = folderQueueId(folderPath);
    final idx = _cache.indexWhere((q) => q.id == id);
    if (idx < 0) {
      _cache.add(PlayQueue(
        id: id,
        folderPath: folderPath,
        builtIn: true,
      ));
      unawaited(_persist());
      return _cache.last;
    }
    return _cache[idx];
  }

  Future<void> replaceQueueItems(String id, List<PlayQueueItem> items) async {
    final idx = _cache.indexWhere((q) => q.id == id);
    if (idx < 0) return;
    _cache[idx] = _cache[idx].copyWith(items: items);
    await _persist();
  }

  Future<PlayQueue> createQueue(
    String name, {
    List<PlayQueueItem> items = const [],
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('队列名称不能为空');
    }
    var id = DateTime.now().microsecondsSinceEpoch.toString();
    while (queueOf(id) != null) {
      id = '${DateTime.now().microsecondsSinceEpoch}_${_cache.length}';
    }
    final q = PlayQueue(
      id: id,
      name: trimmed,
      items: _dedupItems(items),
    );
    _cache.add(q);
    await _persist();
    return q;
  }

  /// 把一首曲目复制进目标队列（按 path 去重），返回是否实际追加。
  /// 用于自定义队列的单曲「添加到队列」；不影响来源队列。
  Future<bool> addItemToQueue(String targetId, PlayQueueItem item) async {
    final idx = _cache.indexWhere((q) => q.id == targetId);
    if (idx < 0 || item.path.isEmpty) return false;
    final items = _cache[idx].items;
    if (items.any((e) => e.path == item.path)) return false;
    await replaceQueueItems(targetId, [...items, item]);
    return true;
  }

  static List<PlayQueueItem> _dedupItems(Iterable<PlayQueueItem> items) {
    final seen = <String>{};
    final out = <PlayQueueItem>[];
    for (final item in items) {
      if (item.path.isEmpty || !seen.add(item.path)) continue;
      out.add(item);
    }
    return out;
  }

  Future<void> renameQueue(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final idx = _cache.indexWhere((q) => q.id == id);
    if (idx < 0 || _cache[idx].builtIn) return;
    _cache[idx] = _cache[idx].copyWith(name: trimmed);
    await _persist();
  }

  /// 删除队列；删空时补回默认「在线试听」队列。
  Future<void> deleteQueue(String id) async {
    _cache.removeWhere((q) => q.id == id);
    if (_cache.isEmpty) {
      _cache = [const PlayQueue(id: kOnlineId, builtIn: true)];
    }
    if (_activeQueueId == id) {
      await setActiveQueue(_cache.first.id);
    }
    await _persist();
  }

  /// 在线试听入队：按 URL 去重后追加到「在线试听」队列末尾，返回下标（同步更新内存索引）。
  int enqueueOnlineItem(PlayQueueItem item) {
    if (!item.online) return -1;
    var idx = _cache.indexWhere((q) => q.id == kOnlineId);
    if (idx < 0) {
      _cache.add(const PlayQueue(id: kOnlineId, builtIn: true));
      idx = _cache.length - 1;
    }
    final items = [..._cache[idx].items];
    final existing = items.indexWhere((e) => e.path == item.path);
    if (existing >= 0) {
      items[existing] = item;
      unawaited(replaceQueueItems(kOnlineId, items));
      return existing;
    }
    items.add(item);
    unawaited(replaceQueueItems(kOnlineId, items));
    return items.length - 1;
  }
}
