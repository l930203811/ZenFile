import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/utils.dart';
import 'duplicate_scan_config.dart';
import 'duplicate_scan_service.dart';
import 'file_analyzer_config.dart';
import 'junk_clean_service.dart';
import 'preferences_service.dart';
import 'recycle_bin_service.dart';

/// 文件分析器的扫描维度（对标 ES 文件分析器）。
enum AnalyzerDimension {
  /// 垃圾清理：应用缓存 / 旧版残留缓存 / 私有临时文件。
  junk,
  largeFiles,
  duplicates,
  emptyFiles,
  emptyFolders,
  apks,
  archives,
  tempFiles,
  similarImages,
  similarVideos,
}

/// 分析结果中的一项（文件或空文件夹）。
class AnalyzerItem {
  final String path;
  final int size;
  final int modified;
  final bool isFolder;

  /// 相似组 / 重复组的分组键；为空表示独立条目。
  final String? groupKey;

  const AnalyzerItem({
    required this.path,
    required this.size,
    required this.modified,
    this.isFolder = false,
    this.groupKey,
  });

  String get name => p.basename(path);
  String get directory => p.dirname(path);

  Map<String, Object?> toWire() => {
        'path': path,
        'size': size,
        'modified': modified,
        'isFolder': isFolder,
        'groupKey': groupKey,
      };

  static AnalyzerItem fromWire(Map map) => AnalyzerItem(
        path: map['path'] as String? ?? '',
        size: map['size'] as int? ?? 0,
        modified: map['modified'] as int? ?? 0,
        isFolder: map['isFolder'] as bool? ?? false,
        groupKey: map['groupKey'] as String?,
      );
}

class AnalyzerResult {
  final AnalyzerDimension dimension;
  final List<AnalyzerItem> items;
  final int scanned;

  const AnalyzerResult({
    required this.dimension,
    required this.items,
    required this.scanned,
  });

  int get totalSize => items.fold(0, (sum, e) => sum + e.size);
}

/// 一次扫描同时统计出的容量分类体积（供「总存储」扇形图复用）。
class AnalyzerCategorySizes {
  final int images;
  final int videos;
  final int audio;
  final int docs;
  final int apks;

  const AnalyzerCategorySizes({
    this.images = 0,
    this.videos = 0,
    this.audio = 0,
    this.docs = 0,
    this.apks = 0,
  });

  static AnalyzerCategorySizes fromWire(Map map) => AnalyzerCategorySizes(
        images: map['images'] as int? ?? 0,
        videos: map['videos'] as int? ?? 0,
        audio: map['audio'] as int? ?? 0,
        docs: map['docs'] as int? ?? 0,
        apks: map['apks'] as int? ?? 0,
      );
}

/// 「一次扫描分析出所有维度」的完整结果。
class AnalyzerFullResult {
  final Map<AnalyzerDimension, AnalyzerResult> results;
  final int scanned;
  final AnalyzerCategorySizes sizes;

  const AnalyzerFullResult({
    required this.results,
    required this.scanned,
    required this.sizes,
  });

  static const AnalyzerFullResult empty = AnalyzerFullResult(
    results: {},
    scanned: 0,
    sizes: AnalyzerCategorySizes(),
  );
}

class AnalyzerCleanResult {
  final int deleted;
  final int freedBytes;
  final int failed;

  const AnalyzerCleanResult({
    required this.deleted,
    required this.freedBytes,
    required this.failed,
  });
}

/// 文件分析器：一次遍历同时产出全部 9 个维度与容量分类体积。
///
/// 所有遍历、去重与相似度计算都在同一个独立 isolate 中完成，
/// 切换类别 / 展开排行 / 排序 / 调整大文件阈值均在本地内存完成，不再重复扫盘；
/// 退出页面时 [cancelActive] 立刻终止 isolate。
class FileAnalyzerService {
  FileAnalyzerService._();

  static Isolate? _activeIsolate;
  static Completer<AnalyzerResult>? _activeCompleter;
  static Completer<AnalyzerFullResult>? _activeFullCompleter;

  static void cancelActive() {
    _activeIsolate?.kill(priority: Isolate.immediate);
    final c = _activeCompleter;
    if (c != null && !c.isCompleted) {
      c.complete(const AnalyzerResult(
        dimension: AnalyzerDimension.largeFiles,
        items: [],
        scanned: 0,
      ));
    }
    final full = _activeFullCompleter;
    if (full != null && !full.isCompleted) {
      full.complete(AnalyzerFullResult.empty);
    }
    _activeIsolate = null;
    _activeCompleter = null;
    _activeFullCompleter = null;
  }

  /// 一次全盘扫描，产出所有分析维度 + 容量分类体积。
  static Future<AnalyzerFullResult> scanAll({
    AnalyzerConfig? config,
    DupScanConfig? dupConfig,
    void Function(int scanned, int hashed)? onProgress,
  }) async {
    final cfg = config ?? PreferencesService.getAnalyzerConfig();
    final dupCfg = dupConfig ?? PreferencesService.getDupScanConfig();
    final junkPaths = await _resolveJunkPaths();
    cancelActive();
    final port = ReceivePort();
    final exitPort = ReceivePort();
    final completer = Completer<AnalyzerFullResult>();
    _activeFullCompleter = completer;
    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(
        _scanAllEntry,
        <Object>[
          port.sendPort,
          cfg.toJson(),
          dupCfg.toJson(),
          junkPaths,
        ],
        errorsAreFatal: true,
        onError: exitPort.sendPort,
        onExit: exitPort.sendPort,
      );
      _activeIsolate = isolate;
      exitPort.listen((_) {
        if (!completer.isCompleted) completer.complete(AnalyzerFullResult.empty);
      });
      port.listen((message) {
        if (message is Map && message['progress'] == true) {
          onProgress?.call(
            message['scanned'] as int? ?? 0,
            message['hashed'] as int? ?? 0,
          );
          return;
        }
        if (message is Map && message['full'] == true) {
          final raw = (message['results'] as Map?) ?? const {};
          final scanned = message['scanned'] as int? ?? 0;
          final results = <AnalyzerDimension, AnalyzerResult>{};
          for (final dim in AnalyzerDimension.values) {
            final rawItems = raw[dim.name] as List? ?? const [];
            results[dim] = AnalyzerResult(
              dimension: dim,
              items: rawItems
                  .map((e) => AnalyzerItem.fromWire(e as Map))
                  .toList(),
              scanned: scanned,
            );
          }
          if (!completer.isCompleted) {
            completer.complete(AnalyzerFullResult(
              results: results,
              scanned: scanned,
              sizes: AnalyzerCategorySizes.fromWire(
                (message['sizes'] as Map?) ?? const {},
              ),
            ));
          }
        } else if (message is Map && message['error'] != null) {
          if (!completer.isCompleted) {
            completer.complete(AnalyzerFullResult.empty);
          }
        }
      });
      return await completer.future;
    } catch (_) {
      return AnalyzerFullResult.empty;
    } finally {
      if (identical(_activeIsolate, isolate)) {
        _activeIsolate = null;
        _activeCompleter = null;
        _activeFullCompleter = null;
      }
      if (!completer.isCompleted) completer.complete(AnalyzerFullResult.empty);
      port.close();
      exitPort.close();
      isolate?.kill(priority: Isolate.immediate);
    }
  }

  /// 单维度扫描（兼容旧调用；新代码统一使用 [scanAll]）。
  static Future<AnalyzerResult> scan(
    AnalyzerDimension dimension, {
    AnalyzerConfig? config,
    DupScanConfig? dupConfig,
    void Function(int scanned)? onProgress,
  }) async {
    final cfg = config ?? PreferencesService.getAnalyzerConfig();
    final dupCfg = dupConfig ?? PreferencesService.getDupScanConfig();
    final junkPaths = await _resolveJunkPaths();
    cancelActive();
    final port = ReceivePort();
    final exitPort = ReceivePort();
    final completer = Completer<AnalyzerResult>();
    _activeCompleter = completer;
    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(
        _scanEntry,
        <Object>[
          port.sendPort,
          dimension.name,
          cfg.toJson(),
          dupCfg.toJson(),
          junkPaths,
        ],
        errorsAreFatal: true,
        onError: exitPort.sendPort,
        onExit: exitPort.sendPort,
      );
      _activeIsolate = isolate;
      exitPort.listen((_) {
        if (!completer.isCompleted) {
          completer.complete(AnalyzerResult(
            dimension: dimension,
            items: const [],
            scanned: 0,
          ));
        }
      });
      port.listen((message) {
        if (message is Map && message['progress'] == true) {
          onProgress?.call(message['scanned'] as int? ?? 0);
          return;
        }
        if (message is List) {
          final items = (message[0] as List? ?? const [])
              .map((e) => AnalyzerItem.fromWire(e as Map))
              .toList();
          if (!completer.isCompleted) {
            completer.complete(AnalyzerResult(
              dimension: dimension,
              items: items,
              scanned: message.length > 1 ? (message[1] as int? ?? 0) : 0,
            ));
          }
        } else if (message is Map && message['error'] != null) {
          if (!completer.isCompleted) {
            completer.complete(AnalyzerResult(
              dimension: dimension,
              items: const [],
              scanned: 0,
            ));
          }
        }
      });
      return await completer.future;
    } catch (_) {
      return AnalyzerResult(dimension: dimension, items: const [], scanned: 0);
    } finally {
      if (identical(_activeIsolate, isolate)) {
        _activeIsolate = null;
        _activeCompleter = null;
        _activeFullCompleter = null;
      }
      if (!completer.isCompleted) {
        completer.complete(AnalyzerResult(
          dimension: dimension,
          items: const [],
          scanned: 0,
        ));
      }
      port.close();
      exitPort.close();
      isolate?.kill(priority: Isolate.immediate);
    }
  }

  /// 清理所选文件或空文件夹；回收站开启时走回收站可撤销。
  static Future<AnalyzerCleanResult> clean(List<AnalyzerItem> items) async {
    var deleted = 0;
    var freed = 0;
    var failed = 0;
    final useTrash = RecycleBinService.isEnabled();
    for (final item in items) {
      try {
        if (useTrash) {
          await RecycleBinService.moveToTrash(item.path);
        } else if (item.isFolder) {
          final dir = Directory(item.path);
          if (!dir.existsSync()) continue;
          await dir.delete(recursive: true);
        } else {
          final file = File(item.path);
          if (!file.existsSync()) continue;
          await file.delete();
        }
        deleted++;
        freed += item.size;
      } catch (_) {
        failed++;
      }
    }
    return AnalyzerCleanResult(deleted: deleted, freedBytes: freed, failed: failed);
  }

  static List<AnalyzerItem> sortItems(List<AnalyzerItem> items, AnalyzerSort sort) {
    switch (sort) {
      case AnalyzerSort.sizeAsc:
        items.sort((a, b) => a.size.compareTo(b.size));
      case AnalyzerSort.name:
        items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case AnalyzerSort.date:
        items.sort((a, b) => b.modified.compareTo(a.modified));
      case AnalyzerSort.sizeDesc:
        items.sort((a, b) => b.size.compareTo(a.size));
    }
    return items;
  }

  // ---------------------------------------------------------------------------
  // isolate 侧
  // ---------------------------------------------------------------------------

  /// 垃圾扫描路径：app 私有临时目录必须在主 isolate 取（path_provider 不能在
  /// 隔离 isolate 里调用），其余目录由 [JunkCleanService] 统一维护。
  static Future<List<String>> _resolveJunkPaths() async {
    var temp = '';
    try {
      temp = (await getTemporaryDirectory()).path;
    } catch (_) {}
    return JunkCleanService.junkScanPaths(temp);
  }

  static void _scanEntry(List<Object> args) {
    final sendPort = args[0] as SendPort;
    final dim = AnalyzerDimension.values.firstWhere(
      (d) => d.name == args[1],
      orElse: () => AnalyzerDimension.largeFiles,
    );
    final cfg = AnalyzerConfig.fromJson(args[2] as Map<String, dynamic>);
    final dupCfg = DupScanConfig.fromJson(args[3] as Map<String, dynamic>);
    final junkPaths =
        (args[4] as List?)?.map((e) => e.toString()).toList() ??
            const <String>[];
    try {
      final collected = _collectFiles(cfg, sendPort);
      final items = dim == AnalyzerDimension.junk
          ? _junkItems(junkPaths)
          : _buildDimension(dim, collected, cfg, dupCfg, sendPort);
      sendPort.send(<Object?>[
        sortItems(items, cfg.sort).map((e) => e.toWire()).toList(),
        collected.scanned,
      ]);
    } catch (e) {
      sendPort.send(<String, Object?>{'error': e.toString()});
    }
  }

  static void _scanAllEntry(List<Object> args) {
    final sendPort = args[0] as SendPort;
    final cfg = AnalyzerConfig.fromJson(args[1] as Map<String, dynamic>);
    final dupCfg = DupScanConfig.fromJson(args[2] as Map<String, dynamic>);
    final junkPaths =
        (args[3] as List?)?.map((e) => e.toString()).toList() ??
            const <String>[];
    try {
      // 全盘只遍历一次，所有维度共享同一份文件元数据。
      final collected = _collectFiles(cfg, sendPort);
      final junkItems = _junkItems(junkPaths);
      final results = <String, Object?>{};
      for (final dim in AnalyzerDimension.values) {
        final items = dim == AnalyzerDimension.junk
            ? junkItems
            : _buildDimension(dim, collected, cfg, dupCfg, sendPort);
        results[dim.name] = sortItems(items, cfg.sort)
            .map((e) => e.toWire())
            .toList();
      }
      sendPort.send(<String, Object?>{
        'full': true,
        'results': results,
        'scanned': collected.scanned,
        'sizes': <String, Object?>{
          'images': collected.sizes.images,
          'videos': collected.sizes.videos,
          'audio': collected.sizes.audio,
          'docs': collected.sizes.docs,
          'apks': collected.sizes.apks,
        },
      });
    } catch (e) {
      sendPort.send(<String, Object?>{'error': e.toString()});
    }
  }

  /// 垃圾条目（应用缓存 / 旧版残留缓存 / 私有临时文件）。
  static List<AnalyzerItem> _junkItems(List<String> junkPaths) {
    if (junkPaths.isEmpty) return const [];
    return JunkCleanService.listItemsSync(junkPaths)
        .map(
          (j) => AnalyzerItem(
            path: j.path,
            size: j.size,
            modified: j.modified,
          ),
        )
        .toList();
  }

  /// 一次 walk 收集全部文件与目录元数据，顺便累计容量分类体积。
  static _Collected _collectFiles(AnalyzerConfig cfg, SendPort progress) {
    final roots = cfg.roots.isEmpty ? const ['/storage/emulated/0'] : cfg.roots;
    final entries = <List<Object>>[];
    final dirs = <String>[];
    var scanned = 0;
    var lastTick = 0;
    var images = 0;
    var videos = 0;
    var audio = 0;
    var docs = 0;
    var apks = 0;

    const docExts = <String>[
      '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx',
      '.txt', '.csv', '.odt', '.ods', '.odp', '.rtf', '.epub',
    ];

    void walk(Directory dir, {bool isRoot = false}) {
      List<FileSystemEntity> list;
      try {
        list = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      for (final e in list) {
        final name = p.basename(e.path);
        // 与 ES 对齐：隐藏目录与隐藏文件也纳入分析范围。
        if (e is Directory) {
          if (!isRoot && _skipDir(e.path, name)) continue;
          dirs.add(e.path);
          walk(e);
        } else if (e is File) {
          scanned++;
          try {
            final size = e.lengthSync();
            final modified = e.statSync().modified.millisecondsSinceEpoch;
            final lower = e.path.toLowerCase();
            entries.add(<Object>[e.path, size, modified]);
            final ext = p.extension(lower);
            if (_apkExts.contains(ext)) {
              apks += size;
            }
            if (FileUtils.isImage(lower)) {
              images += size;
            } else if (FileUtils.isVideo(lower)) {
              videos += size;
            } else if (FileUtils.isAudio(lower)) {
              audio += size;
            } else if (docExts.any((ext) => lower.endsWith(ext)) ||
                FileUtils.isTextOrCode(lower)) {
              docs += size;
            }
          } catch (_) {}
          if (scanned - lastTick >= 300) {
            lastTick = scanned;
            progress.send(<String, Object?>{
              'progress': true,
              'scanned': scanned,
              'hashed': 0,
            });
          }
        }
      }
    }

    for (final root in roots) {
      final rootDir = Directory(root);
      if (!rootDir.existsSync()) continue;
      walk(rootDir, isRoot: true);
    }
    return _Collected(
      entries: entries,
      dirs: dirs,
      scanned: scanned,
      sizes: AnalyzerCategorySizes(
        images: images,
        videos: videos,
        audio: audio,
        docs: docs,
        apks: apks,
      ),
    );
  }

  /// 由共享元数据构建某一维度的结果。
  static List<AnalyzerItem> _buildDimension(
    AnalyzerDimension dim,
    _Collected collected,
    AnalyzerConfig cfg,
    DupScanConfig dupCfg,
    SendPort progress,
  ) {
    final entries = collected.entries;
    final items = <AnalyzerItem>[];

    switch (dim) {
      case AnalyzerDimension.junk:
        // 垃圾条目由 [JunkCleanService] 单独枚举，不参与主 walk。
        break;
      case AnalyzerDimension.largeFiles:
        // 收集所有 ≥1MB 的文件，UI 按用户选择的阈值本地过滤，切换阈值无需重扫。
        for (final e in entries) {
          final size = e[1] as int;
          if (size >= 1024 * 1024) {
            items.add(AnalyzerItem(
              path: e[0] as String,
              size: size,
              modified: e[2] as int,
            ));
          }
        }
      case AnalyzerDimension.emptyFiles:
        for (final e in entries) {
          if ((e[1] as int) == 0) {
            items.add(AnalyzerItem(
              path: e[0] as String,
              size: 0,
              modified: e[2] as int,
            ));
          }
        }
      case AnalyzerDimension.emptyFolders:
        final nonEmpty = <String>{};
        for (final e in entries) {
          var dir = p.dirname(e[0] as String);
          while (dir.isNotEmpty && dir != p.dirname(dir)) {
            if (!nonEmpty.add(dir)) break;
            dir = p.dirname(dir);
          }
        }
        for (final dir in collected.dirs) {
          if (nonEmpty.contains(dir)) continue;
          int modified;
          try {
            modified = Directory(dir).statSync().modified.millisecondsSinceEpoch;
          } catch (_) {
            modified = 0;
          }
          items.add(AnalyzerItem(
            path: dir,
            size: 0,
            modified: modified,
            isFolder: true,
          ));
        }
      case AnalyzerDimension.apks:
      case AnalyzerDimension.archives:
      case AnalyzerDimension.tempFiles:
        for (final e in entries) {
          final path = e[0] as String;
          final ext = p.extension(path).toLowerCase();
          final name = p.basename(path);
          final match = switch (dim) {
            AnalyzerDimension.apks => _apkExts.contains(ext),
            AnalyzerDimension.archives => _archiveExts.contains(ext),
            _ =>
              _tempExts.contains(ext) ||
                  name.endsWith('~') ||
                  name.toLowerCase() == 'thumbs.db',
          };
          if (match) {
            items.add(AnalyzerItem(
              path: path,
              size: e[1] as int,
              modified: e[2] as int,
            ));
          }
        }
      case AnalyzerDimension.duplicates:
        final groups = DuplicateScanService.detectDuplicates(
          entries,
          dupCfg,
          onProgress: (hashed) {
            progress.send(<String, Object?>{
              'progress': true,
              'scanned': collected.scanned,
              'hashed': hashed,
            });
          },
        );
        for (final g in groups) {
          for (var i = 1; i < g.files.length; i++) {
            final f = g.files[i];
            items.add(AnalyzerItem(
              path: f.path,
              size: f.size,
              modified: f.modified.millisecondsSinceEpoch,
              groupKey: g.keeper.path,
            ));
          }
        }
      case AnalyzerDimension.similarImages:
        final buckets = <String, List<AnalyzerItem>>{};
        final hashOf = <String, List<int>>{};
        for (final e in entries) {
          final path = e[0] as String;
          final size = e[1] as int;
          if (!_imageExts.contains(p.extension(path).toLowerCase())) continue;
          if (size > 20 * 1024 * 1024) continue; // 超大图跳过，避免解码 OOM
          final hash = _dHash(File(path));
          if (hash == null) continue;
          final hashKey = '${hash[0]}:${hash[1]}';
          hashOf[hashKey] = hash;
          buckets.putIfAbsent(hashKey, () => <AnalyzerItem>[]).add(AnalyzerItem(
            path: path,
            size: size,
            modified: e[2] as int,
          ));
        }
        final clusters = <Map<String, Object>>[];
        buckets.forEach((hashKey, list) {
          if (list.length < 2) return;
          final hash = hashOf[hashKey]!;
          for (final cluster in clusters) {
            if (_hamming(hash, cluster['hash'] as List<int>) <= 3) {
              (cluster['items'] as List<AnalyzerItem>).addAll(list);
              return;
            }
          }
          clusters.add({'hash': hash, 'items': List<AnalyzerItem>.from(list)});
        });
        var groupIdx = 0;
        for (final cluster in clusters) {
          final groupKey = 'img:${++groupIdx}';
          for (final item in cluster['items'] as List<AnalyzerItem>) {
            items.add(AnalyzerItem(
              path: item.path,
              size: item.size,
              modified: item.modified,
              groupKey: groupKey,
            ));
          }
        }
      case AnalyzerDimension.similarVideos:
        final buckets = <String, List<AnalyzerItem>>{};
        for (final e in entries) {
          final path = e[0] as String;
          if (!_videoExts.contains(p.extension(path).toLowerCase())) continue;
          final key = _normalizeVideoName(p.basenameWithoutExtension(path));
          final size = e[1] as int;
          if (key.length < 4 || size < 100 * 1024) continue;
          buckets.putIfAbsent(key, () => <AnalyzerItem>[]).add(AnalyzerItem(
            path: path,
            size: size,
            modified: e[2] as int,
          ));
        }
        var groupIdx = 0;
        buckets.forEach((_, list) {
          if (list.length < 2) return;
          final sorted = [...list]..sort((a, b) => a.size.compareTo(b.size));
          final subGroups = <List<AnalyzerItem>>[];
          for (final item in sorted) {
            List<AnalyzerItem>? target;
            for (final g in subGroups) {
              final ref = g.first.size;
              if (ref > 0 && item.size >= ref * 0.85 && item.size <= ref * 1.15) {
                target = g;
                break;
              }
            }
            if (target == null) {
              subGroups.add([item]);
            } else {
              target.add(item);
            }
          }
          for (final g in subGroups) {
            if (g.length < 2) continue;
            final groupKey = 'vid:${++groupIdx}';
            for (final item in g) {
              items.add(AnalyzerItem(
                path: item.path,
                size: item.size,
                modified: item.modified,
                groupKey: groupKey,
              ));
            }
          }
        });
    }
    return items;
  }

  static const Set<String> _apkExts = {
    '.apk', '.xapk', '.apks', '.aab', '.apkm',
  };
  static const Set<String> _archiveExts = {
    '.zip', '.7z', '.rar', '.tar', '.gz', '.tgz', '.bz2', '.xz',
    '.zst', '.lz4', '.jar', '.iso', '.cab', '.zipx',
  };
  static const Set<String> _tempExts = {
    '.tmp', '.temp', '.part', '.crdownload', '.download',
    '.log', '.bak', '.swp', '.old', '.partial',
  };
  static const Set<String> _imageExts = {
    '.jpg', '.jpeg', '.png', '.webp', '.bmp', '.gif',
  };
  static const Set<String> _videoExts = {
    '.mp4', '.mkv', '.avi', '.mov', '.wmv', '.flv', '.webm',
    '.m4v', '.mpg', '.mpeg', '.ts', '.3gp', '.rmvb',
  };

  static final RegExp _videoTagRegExp = RegExp(
    r'(1080p|720p|2160p|4k|480p|360p|hdr10?|dv|h\.?26[45]|x26[45]|'
    r'hevc|avc|web-?dl|bluray|bdrip|hdtv|dvdrip|aac|ac3|dts|flac|'
    r'10bit|8bit|remux|repack|proper|extended|uncut|chinese|zh|cn|eng|'
    r'\[[^\]]*\]|\([^)]*\))',
    caseSensitive: false,
  );

  static String _normalizeVideoName(String name) {
    return name
        .replaceAll(_videoTagRegExp, ' ')
        .replaceAll(RegExp(r'[^a-zA-Z0-9\u4e00-\u9fff]+'), ' ')
        .trim()
        .toLowerCase();
  }

  /// 9x8 灰度差值哈希（64 bit，用两个 32 位整数表示避免大整数运算）。
  static List<int>? _dHash(File file) {
    try {
      final bytes = file.readAsBytesSync();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final gray = img.grayscale(decoded);
      final small = img.copyResize(gray, width: 9, height: 8);
      var lo = 0;
      var hi = 0;
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          final a = small.getPixel(x, y).r.toInt();
          final b = small.getPixel(x + 1, y).r.toInt();
          final bit = a > b ? 1 : 0;
          final index = y * 8 + x;
          if (index < 32) {
            lo |= bit << index;
          } else {
            hi |= bit << (index - 32);
          }
        }
      }
      return <int>[lo, hi];
    } catch (_) {
      return null;
    }
  }

  static int _hamming(List<int> a, List<int> b) {
    return _bitCount(a[0] ^ b[0]) + _bitCount(a[1] ^ b[1]);
  }

  static int _bitCount(int value) {
    var v = value;
    var count = 0;
    while (v != 0) {
      v &= v - 1;
      count++;
    }
    return count;
  }

  static bool _skipDir(String path, String name) {
    if (name == 'node_modules') return true;
    final norm = path.replaceAll('\\', '/');
    // 与 ES 对齐：不再跳过 Android/data 与 Android/obb（有全文件权限时可读，
    // 其中常含大量重复与冗余文件；无权限时 listSync 异常会被静默忽略）。
    const cacheDirs = <String>[
      '/storage/emulated/0/ZenFile/cache',
      '/storage/emulated/0/ZenFile/RemoteDecrypted',
      '/storage/emulated/0/ZenFile/apk_install',
      '/storage/emulated/0/ZenFile/apk_extract',
      '/storage/emulated/0/ZenFile/crash',
    ];
    if (cacheDirs.contains(norm)) return true;
    if (norm == RecycleBinService.trashDirectoryPath) return true;
    return false;
  }
}

class _Collected {
  final List<List<Object>> entries;
  final List<String> dirs;
  final int scanned;
  final AnalyzerCategorySizes sizes;

  const _Collected({
    required this.entries,
    required this.dirs,
    required this.scanned,
    required this.sizes,
  });
}
