import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'duplicate_scan_config.dart';
import 'recycle_bin_service.dart';

/// 收集分块哈希的最终摘要（[Hash.startChunkedConversion] 只回吐一个 Digest）。
class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

/// 「空间」页**扫描去重**的扫描与清理实现。
///
/// ## 判定口径
/// 1. 先按**文件大小**分组：大小不同的文件不可能相同（大小是最便宜的一刀）。
/// 2. 同尺寸的候选文件再算 **SHA-256 全文摘要**，摘要相同才判定为重复。
///    ⇒ 绝不会出现「名字不同、内容不同却被当成重复删掉」的误判。
/// 3. 组内按修改时间**从新到旧**排序：清理时**推荐保留最新的那份**、勾选较旧的副本
///    （用户要求「推荐勾选旧文件」）。
///
/// ## 扫描范围与剪枝
/// 默认根 = 内部存储根；跳过隐藏目录、`Android/{data,obb}`、本应用缓存目录、
/// 回收站、Windows 系统目录，以及小于 [minFileSize] 的碎文件（缩略图/缓存图标
/// 会产生海量无意义「重复」，纯噪音且拖慢扫描）。
///
/// ## 约定
/// 扫描与哈希全部在独立 isolate 中执行，逐帧回报进度，UI 线程不被阻塞；
/// 任何异常都不外抛——扫描失败只该是「没找到重复」，不该变成新的崩溃源。
class DuplicateScanService {
  DuplicateScanService._();

  /// 小于该体积的文件不参与扫描（默认 0：与 ES 一致，仅排除 0 字节空文件）。
  static const int defaultMinFileSize = 0;

  /// 当前正在跑的 isolate（用于页面退出时中止扫描）。
  static Isolate? _activeIsolate;
  static Completer<DupScanResult>? _activeCompleter;

  /// 中止正在进行的扫描（用户返回上一页时调用）。
  ///
  /// 全盘哈希可能持续几十秒，退出页面后没人再关心结果，必须让 isolate
  /// 立刻停下并释放 CPU / IO，否则后台会一直烧电。
  static void cancelActive() {
    _activeIsolate?.kill(priority: Isolate.immediate);
    final c = _activeCompleter;
    if (c != null && !c.isCompleted) {
      c.complete(const DupScanResult(groups: [], scanned: 0, candidates: 0));
    }
    _activeIsolate = null;
    _activeCompleter = null;
  }

  /// 扫描重复文件。
  ///
  /// [config] 为自定义扫描配置（范围 / 最小体积 / 扩展名 / 排除关键字 /
  /// 判定口径 / 保留策略）；缺省用 [DupScanConfig.defaults]。
  /// 兼容旧调用的 [rootPath] 与 [minFileSize] 参数（会覆盖 config 对应项）。
  /// [onProgress] 每处理一批文件回调一次（scanned = 已遍历文件数，
  /// candidates = 已进入哈希/比对阶段的候选数）。
  static Future<DupScanResult> scan({
    DupScanConfig? config,
    String? rootPath,
    int? minFileSize,
    void Function(int scanned, int candidates)? onProgress,
  }) async {
    var cfg = config ?? DupScanConfig.defaults;
    if (rootPath != null && rootPath.isNotEmpty) {
      cfg = DupScanConfig(
        roots: [rootPath],
        minFileSize: cfg.minFileSize,
        includeExtensions: cfg.includeExtensions,
        excludeKeywords: cfg.excludeKeywords,
        matchMode: cfg.matchMode,
        keepStrategy: cfg.keepStrategy,
      );
    }
    if (minFileSize != null) {
      cfg = DupScanConfig(
        roots: cfg.roots,
        minFileSize: minFileSize,
        includeExtensions: cfg.includeExtensions,
        excludeKeywords: cfg.excludeKeywords,
        matchMode: cfg.matchMode,
        keepStrategy: cfg.keepStrategy,
      );
    }
    // 同一时刻只保留一个扫描 isolate：重复触发（连点刷新）先停掉旧的。
    cancelActive();
    final port = ReceivePort();
    final exitPort = ReceivePort();
    final completer = Completer<DupScanResult>();
    _activeCompleter = completer;
    Isolate? isolate;
    try {
      isolate = await Isolate.spawn(
        _scanEntry,
        <Object>[port.sendPort, cfg.toJson()],
        errorsAreFatal: true,
        onError: exitPort.sendPort,
        onExit: exitPort.sendPort,
      );
      _activeIsolate = isolate;
      // isolate 意外崩溃/退出时也要结束 completer，否则页面会永远卡在「扫描中」。
      exitPort.listen((_) {
        if (!completer.isCompleted) {
          completer.complete(const DupScanResult(groups: [], scanned: 0, candidates: 0));
        }
      });
      port.listen((message) {
        if (message is Map && message['progress'] == true) {
          final scanned = message['scanned'] as int? ?? 0;
          final candidates = message['candidates'] as int? ?? 0;
          onProgress?.call(scanned, candidates);
          return;
        }
        if (message is List) {
          if (!completer.isCompleted) {
            completer.complete(_resultFromWire(message));
          }
        } else if (message is Map && message['error'] != null) {
          if (!completer.isCompleted) {
            completer.complete(const DupScanResult(groups: [], scanned: 0, candidates: 0));
          }
        }
      });
      return await completer.future;
    } catch (_) {
      return const DupScanResult(groups: [], scanned: 0, candidates: 0);
    } finally {
      if (identical(_activeIsolate, isolate)) {
        _activeIsolate = null;
        _activeCompleter = null;
      }
      if (!completer.isCompleted) {
        completer.complete(
          const DupScanResult(groups: [], scanned: 0, candidates: 0),
        );
      }
      port.close();
      exitPort.close();
      isolate?.kill(priority: Isolate.immediate);
    }
  }

  /// 删除（或移入回收站）指定文件，返回实际释放的字节数。
  ///
  /// 逐个处理，单个文件失败（被占用 / 无权限）不影响其余；
  /// 回收站开启时优先 [RecycleBinService.moveToTrash]（用户可撤销）。
  static Future<DupCleanResult> deleteFiles(List<DupFile> files) async {
    var deleted = 0;
    var freed = 0;
    var failed = 0;
    final useTrash = RecycleBinService.isEnabled();
    for (final f in files) {
      try {
        if (useTrash) {
          await RecycleBinService.moveToTrash(f.path);
        } else {
          final file = File(f.path);
          if (!file.existsSync()) continue;
          await file.delete();
        }
        deleted++;
        freed += f.size;
      } catch (_) {
        failed++;
      }
    }
    return DupCleanResult(deleted: deleted, freedBytes: freed, failed: failed);
  }

  // ---------------------------------------------------------------------------
  // isolate 侧实现
  // ---------------------------------------------------------------------------

  static void _scanEntry(List<Object> args) {
    final sendPort = args[0] as SendPort;
    final cfgJson = args[1] as Map<String, dynamic>;
    try {
      final wire = _scanSync(cfgJson, sendPort);
      sendPort.send(wire);
    } catch (e) {
      sendPort.send(<String, Object?>{'error': e.toString()});
    }
  }

  /// 扫描主体（纯同步，运行在 isolate 中）。
  ///
  /// 返回值必须是**可跨 isolate 克隆**的纯数据结构：
  /// `[ {size:int, files:[{path:String, size:int, modified:int}]}, ... ]`
  static List<Object?> _scanSync(
    Map<String, dynamic> cfgJson,
    SendPort progress,
  ) {
    final cfg = DupScanConfig.fromJson(cfgJson);
    final roots = cfg.roots.isEmpty ? const ['/storage/emulated/0'] : cfg.roots;
    final bySize = <int, List<List<Object>>>{};
    final byNameSize = <String, List<List<Object>>>{};
    var scanned = 0;
    var lastTick = 0;
    var hashTick = 0;
    final quick = cfg.matchMode == DupMatchMode.quick;

    void walk(Directory dir, {bool isRoot = false}) {
      List<FileSystemEntity> entries;
      try {
        entries = dir.listSync(followLinks: false);
      } catch (_) {
        return;
      }
      for (final e in entries) {
        final name = p.basename(e.path);
        // 与 ES 对齐：隐藏目录/隐藏文件也参与扫描（如 .thumbnails、应用私有缓存），
        // 只剪枝明确的本应用缓存与回收站。
        if (e is Directory) {
          if (!isRoot && _skipDir(e.path, name)) continue;
          walk(e);
        } else if (e is File) {
          scanned++;
          try {
            final size = e.lengthSync();
            if (cfg.accepts(e.path, size)) {
              final entry = <Object>[
                e.path,
                size,
                e.statSync().modified.millisecondsSinceEpoch,
              ];
              if (quick) {
                byNameSize
                    .putIfAbsent('${p.basename(e.path).toLowerCase()}|$size',
                        () => <List<Object>>[])
                    .add(entry);
              } else {
                bySize
                    .putIfAbsent(size, () => <List<Object>>[])
                    .add(entry);
              }
            }
          } catch (_) {}
          if (scanned - lastTick >= 200) {
            lastTick = scanned;
            progress.send(<String, Object?>{
              'progress': true,
              'scanned': scanned,
              'candidates': 0,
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

    final groups = <Object?>[];
    var candidateCount = 0;

    if (quick) {
      // 快速模式：同名（忽略大小写）+ 同体积即成组，不读文件内容。
      byNameSize.forEach((key, list) {
        if (list.length < 2) return;
        candidateCount += list.length;
        _sortGroupByStrategy(list, cfg.keepStrategy);
        groups.add(<String, Object?>{
          'size': (list.first[1] as int),
          'files': list
              .map((f) => <String, Object?>{
                    'path': f[0] as String,
                    'size': f[1] as int,
                    'modified': f[2] as int,
                  })
              .toList(),
        });
      });
    } else {
      // 只有「同尺寸且不止一个」的文件才值得算哈希。
      final candidates = <int, List<List<Object>>>{};
      bySize.forEach((size, list) {
        if (list.length > 1) {
          candidates[size] = list;
          candidateCount += list.length;
        }
      });

      var hashed = 0;
      candidates.forEach((size, list) {
        // 先用「头 64KB + 尾 64KB + 大小」快速指纹分桶：指纹不同必然内容不同，
        // 只有同桶候选才做全文 SHA-256。零误判，同时避免对几十 GB 无关大文件
        // 逐个全文读取（ES 扫得快的原因也是先做轻量预筛）。
        final preBuckets = <String, List<List<Object>>>{};
        for (final entry in list) {
          final sig = _quickSignature(File(entry[0] as String), size);
          if (sig == null) continue;
          preBuckets.putIfAbsent(sig, () => <List<Object>>[]).add(entry);
        }
        final buckets = <String, List<List<Object>>>{};
        for (final pre in preBuckets.values) {
          if (pre.length < 2) continue;
          for (final entry in pre) {
            final path = entry[0] as String;
            String digest;
            try {
              final d = _sha256OfFile(File(path));
              if (d == null) continue;
              digest = d;
            } catch (_) {
              continue;
            }
            buckets.putIfAbsent(digest, () => <List<Object>>[]).add(entry);
            hashed++;
            if (hashed - hashTick >= 50) {
              hashTick = hashed;
              progress.send(<String, Object?>{
                'progress': true,
                'scanned': scanned,
                'candidates': hashed,
              });
            }
          }
        }
        buckets.forEach((_, files) {
          if (files.length < 2) return;
          _sortGroupByStrategy(files, cfg.keepStrategy);
          groups.add(<String, Object?>{
            'size': size,
            'files': files
                .map((f) => <String, Object?>{
                      'path': f[0] as String,
                      'size': f[1] as int,
                      'modified': f[2] as int,
                    })
                .toList(),
          });
        });
      });
    }

    // 可释放体积从大到小 —— 用户先看到最值得清理的。
    groups.sort((a, b) {
      final ga = (a as Map)['files'] as List;
      final gb = (b as Map)['files'] as List;
      final sa = ((a)['size'] as int) * (ga.length - 1);
      final sb = ((b)['size'] as int) * (gb.length - 1);
      return sb.compareTo(sa);
    });

    return <Object?>[groups, scanned, candidateCount];
  }

  /// 从已收集的文件元数据检测重复组（供文件分析器「一次扫描出所有维度」复用）。
  ///
  /// [entries] 每项为 `[path, size, modified]`。判定口径与 [scan] 完全一致：
  /// 严格模式先按大小 + 头尾轻量指纹预筛，再做全文 SHA-256；快速模式按同名同大小。
  /// 返回的组按可释放体积降序，组内 `files.first` 为推荐保留的那份。
  static List<DupGroup> detectDuplicates(
    List<List<Object>> entries,
    DupScanConfig cfg, {
    void Function(int hashed)? onProgress,
  }) {
    final bySize = <int, List<List<Object>>>{};
    final byNameSize = <String, List<List<Object>>>{};
    final quick = cfg.matchMode == DupMatchMode.quick;
    for (final entry in entries) {
      final path = entry[0] as String;
      final size = entry[1] as int;
      if (!cfg.accepts(path, size)) continue;
      final item = <Object>[path, size, entry[2] as int];
      if (quick) {
        byNameSize
            .putIfAbsent(
              '${p.basename(path).toLowerCase()}|$size',
              () => <List<Object>>[],
            )
            .add(item);
      } else {
        bySize.putIfAbsent(size, () => <List<Object>>[]).add(item);
      }
    }

    final groups = <DupGroup>[];
    if (quick) {
      byNameSize.forEach((_, list) {
        if (list.length < 2) return;
        _sortGroupByStrategy(list, cfg.keepStrategy);
        groups.add(_groupFromWire(list));
      });
    } else {
      var hashed = 0;
      var hashTick = 0;
      bySize.forEach((size, list) {
        if (list.length < 2) return;
        final preBuckets = <String, List<List<Object>>>{};
        for (final entry in list) {
          final sig = _quickSignature(File(entry[0] as String), size);
          if (sig == null) continue;
          preBuckets.putIfAbsent(sig, () => <List<Object>>[]).add(entry);
        }
        final buckets = <String, List<List<Object>>>{};
        for (final pre in preBuckets.values) {
          if (pre.length < 2) continue;
          for (final entry in pre) {
            final digest = _sha256OfFile(File(entry[0] as String));
            if (digest == null) continue;
            buckets.putIfAbsent(digest, () => <List<Object>>[]).add(entry);
            hashed++;
            if (hashed - hashTick >= 50) {
              hashTick = hashed;
              onProgress?.call(hashed);
            }
          }
        }
        buckets.forEach((_, files) {
          if (files.length < 2) return;
          _sortGroupByStrategy(files, cfg.keepStrategy);
          groups.add(_groupFromWire(files));
        });
      });
      onProgress?.call(hashed);
    }

    groups.sort((a, b) => b.wastedBytes.compareTo(a.wastedBytes));
    return groups;
  }

  static DupGroup _groupFromWire(List<List<Object>> files) => DupGroup(
        size: files.first[1] as int,
        files: files
            .map(
              (f) => DupFile(
                path: f[0] as String,
                size: f[1] as int,
                modified: DateTime.fromMillisecondsSinceEpoch(f[2] as int),
              ),
            )
            .toList(),
      );

  /// 按保留策略排序组内文件：files.first 即推荐保留的那份。
  static void _sortGroupByStrategy(
    List<List<Object>> files,
    DupKeepStrategy strategy,
  ) {
    switch (strategy) {
      case DupKeepStrategy.oldest:
        files.sort((a, b) => (a[2] as int).compareTo(b[2] as int));
      case DupKeepStrategy.manual:
        files.sort((a, b) => (a[0] as String).compareTo(b[0] as String));
      case DupKeepStrategy.newest:
        files.sort((a, b) => (b[2] as int).compareTo(a[2] as int));
    }
  }

  /// 头尾各 64KB 的轻量指纹，用于同尺寸候选的预筛分桶。
  ///
  /// 内容相同的文件头尾必相同 ⇒ 绝不漏检；头尾不同必不相同 ⇒ 可安全跳过
  /// 全文哈希。读取量恒定（≤128KB/文件），对大体积视频尤为关键。
  static String? _quickSignature(File file, int size) {
    RandomAccessFile? raf;
    try {
      raf = file.openSync();
      final sink = _DigestSink();
      final out = sha256.startChunkedConversion(sink);
      final buf = Uint8List(64 * 1024);
      final headLen = size < buf.length ? size : buf.length;
      var read = 0;
      while (read < headLen) {
        final n = raf.readIntoSync(buf, 0, headLen - read);
        if (n <= 0) break;
        out.add(n == buf.length ? buf : Uint8List.sublistView(buf, 0, n));
        read += n;
      }
      if (size > buf.length) {
        final tailLen = size < buf.length * 2 ? size - buf.length : buf.length;
        raf.setPositionSync(size - tailLen);
        var tailRead = 0;
        while (tailRead < tailLen) {
          final n = raf.readIntoSync(buf, 0, tailLen - tailRead);
          if (n <= 0) break;
          out.add(n == buf.length ? buf : Uint8List.sublistView(buf, 0, n));
          tailRead += n;
        }
      }
      out.close();
      return sink.value?.toString();
    } catch (_) {
      return null;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  /// 分块计算 SHA-256（1MB 缓冲）。
  ///
  /// 直接 `readAsBytesSync()` 在 4K 视频这类超大文件上会瞬间吃掉几百 MB 内存，
  /// 甚至把 isolate 撑爆；分块读取内存占用恒定，速度差异可忽略。
  static String? _sha256OfFile(File file) {
    RandomAccessFile? raf;
    try {
      raf = file.openSync();
      final sink = _DigestSink();
      final out = sha256.startChunkedConversion(sink);
      final buf = Uint8List(1 << 20);
      while (true) {
        final n = raf.readIntoSync(buf);
        if (n <= 0) break;
        out.add(n == buf.length ? buf : Uint8List.sublistView(buf, 0, n));
      }
      out.close();
      return sink.value?.toString();
    } catch (_) {
      return null;
    } finally {
      try {
        raf?.closeSync();
      } catch (_) {}
    }
  }

  /// 目录剪枝：仅排除本应用缓存、回收站与系统目录。
  ///
  /// 与 ES 对齐：不再主动跳过 `Android/data`、`Android/obb` 与隐藏目录，
  /// 只要用户已授予「所有文件访问」权限，这些目录里的重复文件同样会被找出；
  /// 无权限时 `listSync` 抛异常会被 walk 的 try/catch 静默跳过。
  static bool _skipDir(String path, String name) {
    if (name == 'node_modules') return true;
    final norm = path.replaceAll('\\', '/');
    // 本应用缓存/中间产物（清理由「垃圾清理」负责，不进重复文件）
    const cacheDirs = <String>[
      '/storage/emulated/0/ZenFile/cache',
      '/storage/emulated/0/ZenFile/RemoteDecrypted',
      '/storage/emulated/0/ZenFile/apk_install',
      '/storage/emulated/0/ZenFile/apk_extract',
      '/storage/emulated/0/ZenFile/crash',
    ];
    for (final d in cacheDirs) {
      if (norm == d) return true;
    }
    // 回收站里的文件不参与去重（用户已决定不要它们）
    if (norm == RecycleBinService.trashDirectoryPath) return true;
    // Windows 系统目录（桌面端调试用，避免 AppData 之类几十万文件拖死扫描）
    const winSkip = <String>{
      'AppData',
      'Application Data',
      'Windows',
      'Program Files',
      'Program Files (x86)',
      'ProgramData',
      r'$Recycle.Bin',
      'System Volume Information',
    };
    if (winSkip.contains(name) &&
        (Platform.isWindows)) {
      return true;
    }
    return false;
  }

  static DupScanResult _resultFromWire(List<Object?> wire) {
    if (wire.length < 3) {
      return const DupScanResult(groups: [], scanned: 0, candidates: 0);
    }
    final rawGroups = wire[0] as List? ?? const [];
    final groups = <DupGroup>[];
    for (final g in rawGroups) {
      final map = g as Map;
      final size = map['size'] as int? ?? 0;
      final files = <DupFile>[];
      for (final f in (map['files'] as List? ?? const [])) {
        final fm = f as Map;
        files.add(DupFile(
          path: fm['path'] as String? ?? '',
          size: fm['size'] as int? ?? size,
          modified: DateTime.fromMillisecondsSinceEpoch(
            fm['modified'] as int? ?? 0,
          ),
        ));
      }
      if (files.length > 1) groups.add(DupGroup(size: size, files: files));
    }
    return DupScanResult(
      groups: groups,
      scanned: wire[1] as int? ?? 0,
      candidates: wire[2] as int? ?? 0,
    );
  }
}

/// 一个重复文件条目。
class DupFile {
  final String path;
  final int size;
  final DateTime modified;

  const DupFile({
    required this.path,
    required this.size,
    required this.modified,
  });

  String get name => p.basename(path);

  /// 所在目录（列表里给用户看上下文，同名文件才知道该删哪个）。
  String get directory => p.dirname(path);
}

/// 一组内容完全相同的文件（[files] 已按修改时间从新到旧排序）。
class DupGroup {
  final int size;
  final List<DupFile> files;

  const DupGroup({required this.size, required this.files});

  /// 该组可释放的字节数 = 保留一份后其余副本的总和。
  int get wastedBytes => size * (files.length - 1);

  /// 推荐保留的那份（最新修改）。
  DupFile get keeper => files.first;
}

/// 扫描结果。
class DupScanResult {
  final List<DupGroup> groups;
  final int scanned;
  final int candidates;

  const DupScanResult({
    required this.groups,
    required this.scanned,
    required this.candidates,
  });

  bool get isEmpty => groups.isEmpty;

  int get totalWasted => groups.fold(0, (sum, g) => sum + g.wastedBytes);

  int get totalFiles => groups.fold(0, (sum, g) => sum + g.files.length);
}

/// 清理结果。
class DupCleanResult {
  final int deleted;
  final int freedBytes;
  final int failed;

  const DupCleanResult({
    required this.deleted,
    required this.freedBytes,
    required this.failed,
  });
}
