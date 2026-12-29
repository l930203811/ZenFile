import 'dart:async';
import 'dart:io';

import 'package:mime/mime.dart';

import 'remote/remote_client.dart';
import 'webdav_debug_log.dart';

/// 通用 **按需 Range** 反代服务（远程文件流式播放）。
///
/// ## 两条数据路径
///
/// 1. **HTTP 透传**（WebDAV / OpenList 302，
///    [RemoteClient.rangeViaPassthrough] == true）：Range 头原样发往远端、
///    206 响应与实体流原样回传，零落盘，由 libmpv 原生处理 Range/重连。
/// 2. **块缓存反代**（FTP / SFTP / SMB）：每个播放会话维护固定大小
///    （[_blockSize]）的块文件缓存（LRU [_maxBlocks]）。播放器的开放式
///    Range（`bytes=N-`）被响应为【到文件尾的长流】，代理从 N 起逐块供给：
///    命中缓存立即写出、未命中则经会话级互斥锁串行 `downloadRange` 拉一块
///    （FTP 每块都要重连登录、SFTP/SMB 会话非线程安全，故远端读必须串行）。
///
/// ## 为什么必须有块缓存（实测日志结论）
/// libmpv/ffmpeg 解复用 MP4 时存在大量 KB 级小步 seek（实测中位步长仅
/// ~2.7KB，SMB 甚至 52 字节）：旧实现对每个开放式请求都截断成固定 4MB 响应、
/// 同步整段落盘且**不缓存**，导致 74 秒播放产生 259 次 FTP 重连、偏移仅推进
/// 104MB 却传输约 1GB（约 9.9 倍重复数据），表现为「播几秒卡几秒」。
/// 块缓存后：ffmpeg 在长连接上持续顺序读（顺序拉块即预读），小步 seek 重连
/// 时目标位置几乎总在缓存窗口内 → 本地毫秒响应、零远程往返、零重复传输，
/// 对齐 WebDAV 直连体验；尾部 moov 与进度条拖动则按需拉取对应块（约 1 块、
/// 亚秒级），保持 2 秒级开播与即时拖动。
///
/// 不支持随机读的协议（`supportsRangeRead == false`）继续走
/// RemoteStreamingService，两者互不干扰。
class HttpRangeProxyService {
  HttpRangeProxyService._();

  static final HttpRangeProxyService instance = HttpRangeProxyService._();

  /// 单块大小。FTP 实测 4MB 区间随机读 p50≈149ms（含重连登录），2MB 兼顾
  /// 缓存粒度与重连摊薄（有效吞吐 ≈ 10MB/s+，远超视频码率）。
  static const int _blockSize = 2 * 1024 * 1024;

  /// 会话块缓存上限（块数）。64 × 2MB = 128MB，覆盖 libmpv
  /// demuxer-max-bytes=300M 的主要工作集，避免尾部 moov 与开头互踢。
  static const int _maxBlocks = 64;

  final Map<int, _RangeSession> _sessions = {};

  /// 启动针对 [remotePath] 的反代，返回 `http://127.0.0.1:<port>/stream<ext>`。
  Future<String> start(
    RemoteClient client,
    String remotePath, {
    String? fileName,
    int? fileSize,
  }) async {
    // 回收上次播放器异常退出（应用被杀 / 页面 dispose 竞态）遗留的会话：
    // 这些会话的原生远程 client 若一直不断开，会累积占用 SMB/FTP 会话槽位，
    // 把后续浏览目录的 listDirectory 拖到超时。与 stop() 的释放路径共用。
    _cleanupStale();

    // 绑定 all interfaces：内置播放器继续用返回的 127.0.0.1 URL；外部播放器
    // 由调用方换成本机 LAN IP 后走同一端口流式播放（详见 remote_streaming_service
    // 的同款说明）。0.0.0.0 含 loopback，内置链路零回归。
    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    final name = fileName ?? remotePath.split('/').where((s) => s.isNotEmpty).last;
    final ext = _ext(name);
    final dir = _ensureTempDir(server.port);
    _sessions[server.port] = _RangeSession(
      client: client,
      remotePath: remotePath,
      fileName: name,
      fileSize: fileSize,
      server: server,
      tempDir: dir,
    );
    server.listen(
      (request) => _handle(server.port, request),
      onError: (e) => WebdavDebugLog.log('Range代理 server error: $e'),
    );
    final url = 'http://127.0.0.1:${server.port}/stream$ext';
    WebdavDebugLog.log('Range代理启动 url=$url remotePath=$remotePath '
        'fileName=$name fileSize=$fileSize client=${client.runtimeType} '
        'passthrough=${client.rangeViaPassthrough}');
    return url;
  }

  /// 客户端支持随机读时才启动；否则返回 null 交由调用方走顺序下载代理。
  static Future<String?> startIfSupported(
    RemoteClient client,
    String remotePath, {
    String? fileName,
    int? fileSize,
  }) async {
    if (!client.supportsRangeRead) return null;
    try {
      return await instance.start(
        client,
        remotePath,
        fileName: fileName,
        fileSize: fileSize,
      );
    } catch (e) {
      WebdavDebugLog.log('Range代理启动失败,回退顺序下载代理: $e');
      return null;
    }
  }

  bool isOurs(String url) {
    try {
      return _sessions.containsKey(Uri.parse(url).port);
    } catch (_) {
      return false;
    }
  }

  /// 清理超过 2 小时无请求的僵尸会话（通常是播放器未走 dispose 就退出）。
  void _cleanupStale() {
    final stalePorts = <int>[];
    _sessions.forEach((port, session) {
      if (session.isStale) stalePorts.add(port);
    });
    for (final port in stalePorts) {
      final session = _sessions.remove(port);
      if (session != null) unawaited(_disposeSession(session));
    }
  }

  /// 统一释放会话：关闭 HTTP server、断开远程 client、删临时块。
  /// stop() 与 _cleanupStale() 共用，保证两条路径都释放原生会话。
  Future<void> _disposeSession(_RangeSession session) async {
    session.closing = true;
    try {
      session.client.cancel();
    } catch (_) {}
    try {
      await session.drain().timeout(const Duration(seconds: 3));
    } catch (_) {}
    try {
      await session.server.close(force: true);
    } catch (_) {}
    try {
      await session.client.disconnect();
    } catch (e) {
      WebdavDebugLog.log('Range代理清理 client.disconnect 失败: $e');
    }
    session.clearTemp();
  }

  Future<void> stop(String url) async {
    try {
      final port = Uri.parse(url).port;
      final session = _sessions.remove(port);
      if (session == null) return;
      WebdavDebugLog.log('Range代理停止 url=$url');
      // 【核心修复】必须断开 Range 代理持有的独立远程客户端会话。
      // 此前只关 HTTP server + 删临时块，从未 disconnect client —— 每播放
      // 一次远程视频就泄漏一个原生 session（SMB 的 native sessions map 里
      // socket 永不释放，块预读/后台下载还挂在上面）。用户播放视频后退出
      // 远程目录、再返回上级目录时，浏览 tab 的 listDirectory 撞上被泄漏
      // 会话占满的服务器会话槽位/原生线程池，30s 后抛「连接超时」，只有
      // 重启应用清空 native sessions map 才恢复 —— 与用户反馈完全一致。
      // 此 client 是播放专用独立连接（见 video/audio_player 的
      // _resolveRemotePath），断开它不影响浏览 tab 自身的会话。
      await _disposeSession(session);
    } catch (_) {}
  }

  Future<void> _handle(int port, HttpRequest request) async {
    final response = request.response;
    final session = _sessions[port];
    if (session == null || session.closing) {
      response.statusCode = HttpStatus.serviceUnavailable;
      await response.close();
      return;
    }

    session.lastRequestAt = DateTime.now();
    final range = request.headers.value(HttpHeaders.rangeHeader);
    WebdavDebugLog.log(
        'Range代理收到 ${request.method} ${request.uri.path} range=$range');
    final sw = Stopwatch()..start();
    session.active++;
    try {
      if (session.client.rangeViaPassthrough) {
        await _servePassthrough(session, request, range);
      } else {
        await _serveBlockCache(session, request, range, sw);
      }
    } catch (e) {
      WebdavDebugLog.log('Range代理【异常】${sw.elapsedMilliseconds}ms: $e');
      try {
        response.statusCode = HttpStatus.internalServerError;
        await response.close();
      } catch (_) {}
    } finally {
      session.active--;
      session.notifyIdle();
    }
  }

  /// 路径 1：HTTP 透传（WebDAV/OpenList）。
  Future<void> _servePassthrough(
    _RangeSession session,
    HttpRequest request,
    String? range,
  ) async {
    final response = request.response;
    final sw = Stopwatch()..start();
    final upstream = await session.client.openRangeResponse(
      session.remotePath,
      range,
      tempDir: session.tempDir,
      fileSize: session.fileSize,
    );
    response.statusCode = upstream.statusCode;
    upstream.headers.forEach((name, value) {
      response.headers.set(name, value);
    });
    if (response.headers.value('content-type') == null) {
      response.headers
          .set('content-type', lookupMimeType(session.fileName) ?? 'application/octet-stream');
    }
    if (upstream.statusCode == HttpStatus.partialContent) {
      response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    }
    final status = upstream.statusCode;
    if (request.method == 'HEAD') {
      await upstream.stream.drain();
      await response.close();
    } else {
      await response.addStream(upstream.stream);
      await response.close();
    }
    WebdavDebugLog.log('Range代理透传完成 ${sw.elapsedMilliseconds}ms status=$status range=$range');
  }

  /// 路径 2：块缓存反代（FTP/SFTP/SMB）。
  Future<void> _serveBlockCache(
    _RangeSession session,
    HttpRequest request,
    String? rangeHeader,
    Stopwatch sw,
  ) async {
    final response = request.response;
    final total = session.fileSize ?? -1;
    final wanted = _parseRange(rangeHeader, total);

    if (wanted == null) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }
    var start = wanted.start;
    // 后缀形式 bytes=-N：取最后 N 字节
    if (wanted.suffixBytes != null && total > 0) {
      start = total - wanted.suffixBytes!;
      if (start < 0) start = 0;
    }
    if (total > 0 && start >= total) {
      response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      response.headers.set(HttpHeaders.contentRangeHeader, 'bytes */$total');
      await response.close();
      return;
    }

    // 客户端断开（seek 后 ffmpeg 关闭旧连接）→ 置位，供给循环尽快退出，
    // 不再抢占远端读取锁。
    var cancelled = false;
    final cancelCompleter = Completer<void>();
    void onCancel() {
      if (!cancelled) {
        cancelled = true;
        if (!cancelCompleter.isCompleted) cancelCompleter.complete();
      }
    }

    // 注意：不能监听 request 的 onDone 来判断断开 —— GET 无请求体，
    // onDone 在请求处理开始时就会立即触发（只代表 body 结束），曾因此导致
    // 0 字节响应、播放器直接 Failed to open。客户端中途断开由两处感知：
    //   1) response.done 以错误完成（连接被对端关闭）；
    //   2) response.add/flush 抛 HttpException（供给循环 catch 后退出）。
    unawaited(response.done.then((_) {}, onError: (_) => onCancel()));

    // 响应区间终点：固定区间按请求；开放式且总大小已知 → 到文件尾（长流）；
    // 总大小未知 → 持续供给到远端 EOF（chunked 200，不可 seek）。
    final int? last;
    if (wanted.end != null) {
      last = total > 0 ? wanted.end!.clamp(0, total - 1) : wanted.end;
    } else if (total > 0) {
      last = total - 1;
    } else {
      last = null;
    }

    response.headers
        .set('content-type', lookupMimeType(session.fileName) ?? 'application/octet-stream');
    response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    if (total > 0) {
      response.statusCode = HttpStatus.partialContent;
      response.headers
          .set(HttpHeaders.contentRangeHeader, 'bytes $start-$last/$total');
      response.headers
          .set(HttpHeaders.contentLengthHeader, '${last! - start + 1}');
    } else {
      response.statusCode = HttpStatus.ok;
    }
    if (request.method == 'HEAD') {
      // HEAD：只回头部，不供给实体。
      await response.close();
      return;
    }
    try {
      await response.flush();
    } catch (_) {
      return;
    }

    var pos = start;
    var blocksHit = 0;
    var blocksFetched = 0;
    var bytesSent = 0;
    final retriedBlocks = <int>{};
    RandomAccessFile? raf;
    int? rafBlockStart;
    var pendingFlush = 0;

    Future<void> closeRaf() async {
      final r = raf;
      raf = null;
      rafBlockStart = null;
      if (r != null) {
        try {
          await r.close();
        } catch (_) {}
      }
    }

    try {
      while (!cancelled && !session.closing) {
        if (last != null && pos > last) break;

        final blockStart = (pos ~/ _blockSize) * _blockSize;
        final wasReady = session.isBlockReady(blockStart);
        // 按需取块走优先级锁：拖动/起播的目标块插队到一切后台预读之前。
        await session.ensureBlock(
          blockStart,
          total,
          cancelled: () => cancelled || session.closing,
          priority: true,
        );
        if (cancelled || session.closing) break;
        if (wasReady) {
          blocksHit++;
        } else {
          blocksFetched++;
        }
        // 每块就绪（含缓存命中）后滚动预读下一块，流水线化「远端取块」与
        // 「播放消费」。命中缓存也要滚：预读使本地始终保有下一块数据，
        // 消费端从纯网络限速变为磁盘限速，消除「播几秒卡几秒」。
        session.schedulePrefetch(blockStart + _blockSize, total);

        final path = session.blockPath(blockStart);
        final f = File(path);
        if (!f.existsSync()) {
          // 块文件缺失（被淘汰/清理）：下一轮重新拉取
          continue;
        }
        final blockLen = f.lengthSync();
        if (blockLen <= 0) break;

        final inOffset = pos - blockStart;
        if (inOffset >= blockLen) {
          if (total <= 0) break; // 大小未知模式：块短即 EOF
          // total>0 时块短于预期（远端提前断开等）：作废重拉一次，而不是
          // 按声明的 Content-Length 提前截断响应——截断会让播放器判定
          // seek 失败 / 空等，正是「拖动后卡在正在缓存中」的直接原因之一。
          final expected =
              _blockSize < (total - blockStart) ? _blockSize : (total - blockStart);
          if (blockLen < expected && !retriedBlocks.contains(blockStart)) {
            retriedBlocks.add(blockStart);
            session.invalidateBlock(blockStart);
            continue;
          }
          // 重试后仍短：避免死循环，结束响应（播放器会按需重发 Range）。
          break;
        }
        var segEnd = blockStart + blockLen - 1;
        if (last != null && last < segEnd) segEnd = last;

        if (rafBlockStart != blockStart) {
          await closeRaf();
          raf = await f.open(mode: FileMode.read);
          rafBlockStart = blockStart;
        }
        final raf2 = raf!;
        var readPos = inOffset;
        while (readPos < blockLen && (last == null || blockStart + readPos <= last)) {
          if (cancelled || session.closing) break;
          var want = segEnd - (blockStart + readPos) + 1;
          if (want <= 0) break;
          if (want > 256 * 1024) want = 256 * 1024;
          await raf2.setPosition(readPos);
          final data = await raf2.read(want);
          if (data.isEmpty) break;
          response.add(data);
          readPos += data.length;
          pos += data.length;
          bytesSent += data.length;
          pendingFlush += data.length;
          // 首字节立即 flush；之后每 1MB flush 一次，平衡延迟与系统调用。
          if (bytesSent <= _blockSize || pendingFlush >= 1024 * 1024) {
            await response.flush();
            pendingFlush = 0;
          }
        }
        if (cancelled || session.closing) break;

        // 大小未知：短于整块的最后一块即 EOF。
        if (total <= 0 && blockLen < _blockSize) break;
      }
    } catch (e) {
      WebdavDebugLog.log('Range块供给异常 ${sw.elapsedMilliseconds}ms: $e');
    } finally {
      if (pendingFlush > 0) {
        try {
          await response.flush();
        } catch (_) {}
      }
      await closeRaf();
      try {
        await response.close();
      } catch (_) {}
    }
    WebdavDebugLog.log(
        'Range代理完成 ${sw.elapsedMilliseconds}ms range=$rangeHeader '
        '发送=${(bytesSent / 1024 / 1024).toStringAsFixed(1)}MB '
        '命中块=$blocksHit 新拉块=$blocksFetched');
  }

  /// 解析 `bytes=start-end` / `bytes=start-` / `bytes=-suffix`。
  _RangeReq? _parseRange(String? header, int total) {
    if (header == null) return _RangeReq(0, null, null);
    final v = header.trim().toLowerCase();
    const prefix = 'bytes=';
    if (!v.startsWith(prefix)) return _RangeReq(0, null, null);
    final spec = v.substring(prefix.length).split(',').first.trim();
    final dash = spec.indexOf('-');
    if (dash < 0) return _RangeReq(0, null, null);
    final first = int.tryParse(spec.substring(0, dash).trim());
    final secondRaw = dash + 1 < spec.length ? spec.substring(dash + 1).trim() : '';
    final second = secondRaw.isEmpty ? null : int.tryParse(secondRaw);
    if (first == null) {
      if (second != null && second > 0) {
        return _RangeReq(0, null, second); // bytes=-N
      }
      return _RangeReq(0, null, null);
    }
    return _RangeReq(first, second, null);
  }

  String _ensureTempDir(int port) {
    final base = Directory('/storage/emulated/0/ZenFile/cache/range');
    if (!base.existsSync()) base.createSync(recursive: true);
    // 首个会话启动时清理崩溃/强杀遗留的旧会话目录与旧格式临时文件
    //（正常 stop 会删除自己的目录）。
    if (_sessions.isEmpty) {
      try {
        for (final e in base.listSync()) {
          if (e is Directory && e.path.contains('/s_')) {
            try {
              e.deleteSync(recursive: true);
            } catch (_) {}
          } else if (e is File) {
            final baseName = e.uri.pathSegments.last;
            // 旧实现（每请求落盘）遗留的 r_<ts>_<start>.bin
            if (baseName.startsWith('r_') && baseName.endsWith('.bin')) {
              try {
                e.deleteSync();
              } catch (_) {}
            }
          }
        }
      } catch (_) {}
    }
    final dir = Directory('${base.path}/s_$port');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir.path;
  }

  String _ext(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot);
  }
}

/// 简单串行互斥锁（远端读会话非线程安全，且 FTP 需避免并发连接）。
///
/// 支持**优先级插队**：播放器的按需取块（起播 / 拖动目标块）用
/// `priority: true` 排到队列最前，后台预读块排到队尾。这样预读永远不会
/// 挡住真正的播放请求——按需读最多只等当前在途的一块（2MB）完成。
class _Mutex {
  final List<Future<void> Function()> _queue = [];
  bool _running = false;

  Future<T> run<T>(Future<T> Function() fn, {bool priority = false}) {
    final completer = Completer<T>();
    Future<void> task() async {
      try {
        completer.complete(await fn());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    }

    if (priority) {
      _queue.insert(0, task);
    } else {
      _queue.add(task);
    }
    _drain();
    return completer.future;
  }

  void _drain() {
    if (_running || _queue.isEmpty) return;
    _running = true;
    final task = _queue.removeAt(0);
    // task 内部已捕获全部异常，whenComplete 不会收到错误。
    task().whenComplete(() {
      _running = false;
      _drain();
    });
  }
}

class _RangeReq {
  final int start;
  final int? end; // null = 开放式（到文件尾）
  final int? suffixBytes; // bytes=-N
  _RangeReq(this.start, this.end, this.suffixBytes);
}

class _RangeSession {
  final RemoteClient client;
  final String remotePath;
  final String fileName;
  final int? fileSize;
  final HttpServer server;
  final String tempDir;

  bool closing = false;
  int active = 0;
  Completer<void>? _idleWaiter;
  DateTime lastRequestAt = DateTime.now();

  /// 超过 2 小时没有任何请求视为僵尸会话（播放器异常退出未 stop）。
  bool get isStale =>
      DateTime.now().difference(lastRequestAt) > const Duration(hours: 2);

  _RangeSession({
    required this.client,
    required this.remotePath,
    required this.fileName,
    required this.fileSize,
    required this.server,
    required this.tempDir,
  });

  // ── 块缓存 ──────────────────────────────────────────────────────────────
  final _Mutex _fetchLock = _Mutex();
  final Set<int> _blockReady = <int>{};
  final Map<int, Completer<void>> _blockFetching = {};
  final List<int> _blockLru = [];

  String blockPath(int blockStart) => '$tempDir/b_$blockStart.bin';

  bool isBlockReady(int blockStart) => _blockReady.contains(blockStart);

  /// 确保块可用：命中立即返回；在途则等待同一 Completer；否则持锁拉取。
  ///
  /// [priority]：true 表示播放器的按需取块（起播 / 拖动目标块），插到远端读
  /// 锁队列最前；后台预读传 false 排队尾。同一时刻最多一个在途远端读，
  /// 故按需读的等待上限就是当前这块（2MB）的取回时间。
  Future<void> ensureBlock(
    int blockStart,
    int total, {
    required bool Function() cancelled,
    bool priority = false,
  }) async {
    if (_blockReady.contains(blockStart)) {
      _touch(blockStart);
      return;
    }
    final existing = _blockFetching[blockStart];
    if (existing != null) {
      await existing.future;
      if (_blockReady.contains(blockStart)) _touch(blockStart);
      return;
    }
    final completer = Completer<void>();
    _blockFetching[blockStart] = completer;
    try {
      await _fetchLock.run(() async {
        // 双检：可能在等锁期间已被其他请求拉取
        if (_blockReady.contains(blockStart)) return;
        if (closing || cancelled()) return;

        var len = HttpRangeProxyService._blockSize;
        if (total > 0) {
          final remain = total - blockStart;
          if (remain <= 0) {
            _blockReady.add(blockStart);
            return;
          }
          if (remain < len) len = remain;
        }
        final tmp = '${blockPath(blockStart)}.tmp';
        final sw = Stopwatch()..start();
        try {
          await client.downloadRange(remotePath, tmp, blockStart, len);
        } catch (e) {
          // 瞬时网络抖动 / FTP 重连失败：重试一次。旧实现一次偶发异常直接
          // 抛出 → 整个响应 500 关闭，播放器表现为「正在缓存中」后卡死。
          // downloadRange 目标文件按截断模式（openWrite）写入，重试安全。
          if (closing || cancelled()) rethrow;
          WebdavDebugLog.log('Range块拉取失败重试 @$blockStart: $e');
          await Future.delayed(const Duration(milliseconds: 200));
          await client.downloadRange(remotePath, tmp, blockStart, len);
        }
        sw.stop();
        final f = File(tmp);
        if (!f.existsSync()) {
          throw Exception('block fetch produced no file @$blockStart');
        }
        final dst = blockPath(blockStart);
        try {
          File(dst).deleteSync();
        } catch (_) {}
        f.renameSync(dst);
        _blockReady.add(blockStart);
        _touch(blockStart);
        WebdavDebugLog.log(
            'Range块拉取 ${sw.elapsedMilliseconds}ms start=$blockStart len=$len '
            '实际=${File(dst).lengthSync()}');
      }, priority: priority);
      if (!completer.isCompleted) completer.complete();
    } catch (e, st) {
      if (!completer.isCompleted) completer.completeError(e, st);
      rethrow;
    } finally {
      _blockFetching.remove(blockStart);
    }
  }

  /// 作废一块（实际取回的字节比预期短）：从就绪集合移除并删除块文件，
  /// 下一轮循环重新拉取。用于处理远端提前断开导致的短块——直接沿用短块
  /// 会按声明的 Content-Length 提前截断响应，播放器判定 seek 失败。
  void invalidateBlock(int blockStart) {
    _blockReady.remove(blockStart);
    try {
      File(blockPath(blockStart)).deleteSync();
    } catch (_) {}
  }

  /// 后台预读链尾。预读任务串行排队（同一时刻最多一个预读在途）且排在
  /// 远端读锁队列尾部，播放器的按需取块（priority）永远先于预读执行。
  Future<void>? _prefetchTail;

  /// 顺序播放预读：在当前位置之后预拉下一块，使「远端取块」与「播放消费」
  /// 流水线化。
  ///
  /// 旧实现严格按需取块——每消费完 2MB 才发起下一次远程读（FTP 还要重新
  /// 登录握手），网络吞吐 ≈ 码率时 mpv 的 demuxer 缓冲被逐块耗干，表现为
  /// 「播几秒 → 正在缓存中请稍后 → 再播几秒」的循环。预读让本地始终保有
  /// 下一块数据，消费端从纯网络限速变为磁盘限速。
  ///
  /// 设计约束：
  ///  · 每次只预读**紧邻的下一块**（而非一次排 N 块）：拖动发生时最多只有
  ///    一个预读在途挡路，且优先级锁保证按需读插队，拖拽延迟不受影响。
  ///  · 由供给循环在每块就绪后调用（命中缓存也调用），预读自然跟随播放
  ///    位置滚动；播放暂停/停止后链上最多剩一次 2MB 取块，自动终止。
  void schedulePrefetch(int nextBlockStart, int total) {
    // total<=0（大小未知）也预读：短块即 EOF，多取一块后链自然终止。
    var s = nextBlockStart;
    while (total > 0 && s < total && _blockReady.contains(s)) {
      s += HttpRangeProxyService._blockSize;
    }
    if (total > 0 && s >= total) return;
    _prefetchTail = (_prefetchTail ?? Future<void>.value()).then((_) async {
      if (closing) return;
      try {
        await ensureBlock(s, total, cancelled: () => closing);
      } catch (_) {
        // 预读失败静默：按需路径会重试真实拉取
      }
    });
  }

  /// LRU 触达与淘汰（队首最旧）。
  void _touch(int blockStart) {
    _blockLru.remove(blockStart);
    _blockLru.add(blockStart);
    while (_blockLru.length > HttpRangeProxyService._maxBlocks) {
      final old = _blockLru.removeAt(0);
      _blockReady.remove(old);
      // 正在拉取中的块不删文件（极端情况下刚发起又被淘汰）
      if (_blockFetching.containsKey(old)) continue;
      try {
        File(blockPath(old)).deleteSync();
      } catch (_) {}
    }
  }

  Future<void> drain() {
    if (active <= 0) return Future.value();
    _idleWaiter ??= Completer<void>();
    return _idleWaiter!.future;
  }

  void notifyIdle() {
    if (active <= 0 && _idleWaiter != null && !_idleWaiter!.isCompleted) {
      _idleWaiter!.complete();
    }
  }

  void clearTemp() {
    try {
      final dir = Directory(tempDir);
      if (dir.existsSync()) {
        dir.deleteSync(recursive: true);
      }
    } catch (_) {}
  }
}
