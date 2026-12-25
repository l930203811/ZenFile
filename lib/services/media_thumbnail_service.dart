import '../models/network_connection_model.dart';
import 'network_connections_service.dart';
import 'remote/smart_fallback_client.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/utils.dart';
import 'remote/remote_client.dart';
import 'remote_streaming_service.dart';
import 'webdav_debug_log.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Service for generating media thumbnails from local file paths.
/// Uses Android's [MediaMetadataRetriever] via platform channel.
class MediaThumbnailService {
  static const _channel = MethodChannel('com.sequl.zenfile/root_shizuku');

  /// Generate a thumbnail from a video file path.
  /// Returns JPEG-encoded bytes, or null if generation failed.
  static Future<Uint8List?> generateVideoThumbnail(String filePath) async {
    try {
      final result = await _runBoundedNativeThumb(() => _channel.invokeMethod(
        'generateMediaThumbnail',
        {
          'filePath': filePath,
          'isVideo': true,
        },
      ));
      if (result is Uint8List) return result;
      if (result is List<int>) return Uint8List.fromList(result);
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Generate a thumbnail from an audio file path (embedded artwork).
  /// Returns JPEG-encoded bytes, or null if no artwork found.
  static Future<Uint8List?> generateAudioThumbnail(String filePath) async {
    try {
      final result = await _runBoundedNativeThumb(() => _channel.invokeMethod(
        'generateMediaThumbnail',
        {
          'filePath': filePath,
          'isVideo': false,
        },
      ));
      if (result is Uint8List) return result;
      if (result is List<int>) return Uint8List.fromList(result);
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 原生缩略图解码的**并发上限**。
  ///
  /// 原生侧已经是固定 3 线程（`MainActivity.thumbnailExecutor`），但 Dart 侧若
  /// 一次性发起几十个请求，每个都会占住一个 MethodChannel 的 pending 回调，
  /// Dart 侧还会排几十个 Future。滚动一个大目录时这很常见。
  ///
  /// 放在本类而不是 [MediaProvider] 那边，是因为**所有**走原生解码的路径都经过
  /// 这里（分类页视频瓦片、文件列表回退、远程视频缩略图），一处收口最不容易漏。
  static const int _kMaxNativeThumbConcurrency = 4;
  static int _nativeThumbRunning = 0;
  static final List<Completer<void>> _nativeThumbWaiters = <Completer<void>>[];

  /// 把原生缩略图解码的并发压在 [_kMaxNativeThumbConcurrency] 以内。
  static Future<T> _runBoundedNativeThumb<T>(Future<T> Function() task) async {
    while (_nativeThumbRunning >= _kMaxNativeThumbConcurrency) {
      final c = Completer<void>();
      _nativeThumbWaiters.add(c);
      await c.future;
    }
    _nativeThumbRunning++;
    try {
      return await task();
    } finally {
      _nativeThumbRunning--;
      if (_nativeThumbWaiters.isNotEmpty) {
        _nativeThumbWaiters.removeAt(0).complete();
      }
    }
  }

  /// Generate a thumbnail from a media file path, auto-detecting type.
  static Future<Uint8List?> generateThumbnail(String filePath) async {
    // effectiveExtensionWithDot：忽略 IM 追加后缀（`clip.mp4.1` → `.mp4`），
    // 否则 QQ 传来的视频/音频拿不到缩略图。
    final ext = FileUtils.effectiveExtensionWithDot(filePath);
    final videoExts = ['.mp4', '.mkv', '.avi', '.mov', '.wmv', '.flv', '.webm', '.m4v', '.3gp', '.ts', '.mpeg', '.mpg'];
    final audioExts = ['.mp3', '.aac', '.wav', '.flac', '.m4a', '.ogg', '.opus', '.wma', '.amr', '.aiff'];

    if (videoExts.contains(ext)) {
      return generateVideoThumbnail(filePath);
    } else if (audioExts.contains(ext)) {
      return generateAudioThumbnail(filePath);
    }
    return null;
  }

  // ---- 远程缩略图队列（FIFO + 小并发）+ 全局带宽限制 ----

  /// 超过此大小的远程图片不自动下载缩略图（列表显示占位图标，点击预览时
  /// 才完整下载）。避免超大原图（如 10-30MB 照片）占住下载队列，把整屏
  /// 缩略图全部拖到超时/卡住——这是「开了缩略图却显示不出来」的主要根因。
  static const int kRemoteThumbMaxBytes = 8 * 1024 * 1024; // 8MB

  /// 远程视频缩略图的头部探测字节数。
  ///
  /// faststart 编码的 MP4/MOV 把 moov 元数据放在文件开头，首帧关键帧通常也
  /// 在前几 MB 内；此前固定只取 2MB，导致「moov 稍大 / 首帧靠后」的视频
  /// 拿不到首帧（用户反馈：大部分远程视频不显示缩略图）。提高到 8MB 可覆盖
  /// 绝大多数 faststart 视频，同时仍远小于整文件，带宽代价可控。
  static const int kVideoHeaderBytes = 8 * 1024 * 1024; // 8MB

  /// 远程视频完整下载兜底的大小上限。
  ///
  /// 头部拿不到首帧（moov 在文件尾部的非 faststart 视频）时，仅对不超过此
  /// 大小的文件做完整下载重试；更大的文件放弃，避免为一张缩略图下载整部
  /// 电影、长时间占用下载队列与带宽。
  static const int kVideoFullDownloadMaxBytes = 300 * 1024 * 1024; // 300MB

  /// 远程视频缩略图「失败负缓存」（内存级，仅当前会话有效）。
  ///
  /// RMVB（原生 MediaMetadataRetriever 不支持 RealMedia 解码）、moov 在尾部的
  /// 非 faststart MP4 等，头部探测**永远**拿不到首帧。若不记负缓存，每次重进
  /// 目录都会重新下载 8MB 头部并重试一次注定失败的提取——反复占用仅有的
  /// 3 个并发槽与带宽令牌，把同一批其它文件的缩略图全部拖到超时。这是
  /// 「有的显示有的不显示 / 时有时无」的另一半根因（成功结果走磁盘缓存，
  /// 天然不会重复下载；这里补上失败侧）。
  static final Set<String> _videoThumbFailedKeys = <String>{};

  static String _videoThumbFailKey(String? connectionId, String remotePath, int fileSize) =>
      '${connectionId ?? ''}|$remotePath|$fileSize';

  /// 远程缩略图任务队列（FIFO）。任务按加入顺序出队，但最多同时执行
  /// [_remoteMaxConcurrent] 个（而不是严格串行）：小缩略图不会被前面一个大
  /// 文件堵死；总带宽仍受全局令牌桶限制（约 5MB/s），不会打满网络。
  static final _remoteTaskQueue = <_QueuedTask>[];
  static int _remoteActiveCount = 0;
  static const int _remoteMaxConcurrent = 3;

  /// 是否有媒体正在播放。为 true 时暂停新的远程缩略图任务（并跳过视频的
  /// 完整下载兜底），把带宽让给播放流——「边播边下缩略图」是远程视频卡顿的
  /// 主要诱因之一。用引用计数避免多播放器叠加时被提前复位。
  static bool _playbackActive = false;
  static int _playbackRefCount = 0;

  /// 播放开始前调用：暂停远程缩略图队列，释放带宽给播放流。
  static void beginPlayback() {
    _playbackRefCount++;
    _playbackActive = true;
  }

  /// 播放结束后调用：引用计数归零时恢复远程缩略图队列。
  static void endPlayback() {
    if (_playbackRefCount > 0) _playbackRefCount--;
    if (_playbackRefCount == 0) {
      _playbackActive = false;
      _drainRemoteQueue();
    }
  }

  /// 将远程缩略图任务加入全局 FIFO 队列并限并发执行。
  ///
  /// [bytes]：本任务预计下载的字节数（用于带宽限速，约 5MB/s）。传入 >0 时，
  /// 任务开始前先从全局带宽令牌桶取令牌，令牌不足则等待，从而把「同时下载」
  /// 变成「小并发 + 全局限速」。
  ///
  /// [token]：取消令牌。widget 滚出可视区域 dispose 时调用 [CancelToken.cancel]，
  /// 队列里未执行的任务直接摘掉不占并发槽；已在执行的任务在下载完成后
  /// 检查点退出，不再写缓存 / setState。这是「从上到下依次显示」的关键：
  /// 快速滚动时上面不可见的项立即取消，带宽全部让给当前可见项。
  static Future<T> withRemoteThrottle<T>(
    Future<T> Function() task, {
    int bytes = 0,
    CancelToken? token,
  }) {
    final completer = Completer<T>();
    final taskToken = token ?? CancelToken();
    final queued = _QueuedTask(
      token: taskToken,
      run: () async {
        try {
          // 等待带宽令牌期间可能已被取消：在取令牌前先检查一次。
          taskToken.check();
          if (bytes > 0) await _acquireBandwidth(bytes);
          taskToken.check();
          final result = await task();
          completer.complete(result);
        } on _CancelledException {
          // 任务被取消：以 null 完成（调用方判空保持占位图标），不抛错。
          completer.complete(null as T);
        } catch (e, st) {
          completer.completeError(e, st);
        }
      },
    );
    _remoteTaskQueue.add(queued);
    _drainRemoteQueue();
    return completer.future;
  }

  static void _drainRemoteQueue() {
    while (!_playbackActive &&
        _remoteActiveCount < _remoteMaxConcurrent &&
        _remoteTaskQueue.isNotEmpty) {
      // 出队前先摘掉已取消的任务：不占并发槽、不浪费带宽。
      final next = _remoteTaskQueue.removeAt(0);
      if (next.token.isCancelled) {
        continue;
      }
      _remoteActiveCount++;
      unawaited(() async {
        try {
          await next.run();
        } catch (_) {
          // 错误已通过 completer 转发给调用方，这里只是防止 worker 中断
        }
        _remoteActiveCount--;
        _drainRemoteQueue();
      }());
    }
  }

  // ---- 全局带宽令牌桶（约 5MB/s）----
  static const double _bandwidthBytesPerSec = 5 * 1024 * 1024; // 5MB/s
  static double _bandwidthTokens = 0;
  static DateTime _bandwidthLastRefill = DateTime.now();
  static const double _bandwidthMaxTokens = 5 * 1024 * 1024; // 桶容量 = 1 秒量

  /// 获取 [bytes] 字节的带宽令牌；令牌按 5MB/s 速率补充，不足则等待。
  ///
  /// 注意：令牌桶容量（[_bandwidthMaxTokens]）只有 1 秒量（约 5MB），而单次
  /// 请求可能远超该值（图片上限 8MB、视频头部 8MB）。旧实现要求一次性凑齐
  /// [bytes] 个令牌，但令牌桶封顶 5MB 永远凑不齐，导致 >5MB 的缩略图任务
  /// 死循环、永久占用并发槽，把整个缩略图队列拖死（用户反馈：照片缩略图
  /// 不全、大部分视频无缩略图）。这里改为「按桶容量分批取」，令牌随补随取，
  /// 总速率仍被约束在 5MB/s。
  static Future<void> _acquireBandwidth(int bytes) async {
    double remaining = bytes.toDouble();
    while (remaining > 0) {
      final now = DateTime.now();
      final elapsedMs = now.difference(_bandwidthLastRefill).inMilliseconds;
      _bandwidthLastRefill = now;
      _bandwidthTokens = math.min(
        _bandwidthMaxTokens,
        _bandwidthTokens + elapsedMs / 1000 * _bandwidthBytesPerSec,
      );
      if (_bandwidthTokens <= 0) {
        await Future.delayed(const Duration(milliseconds: 100));
        continue;
      }
      final take = math.min(_bandwidthTokens, remaining);
      _bandwidthTokens -= take;
      remaining -= take;
    }
  }

  /// 远程缩略图统一下载入口：FIFO 小并发 + 按文件大小限速（约 5MB/s）。
  ///
  /// [useRange] 为 true 时只取头部 [rangeBytes]（视频/音频缩略图只需文件头），
  /// range 失败回退完整下载；false 时（图片）完整下载。下载过程受全局
  /// 队列（最多 3 并发）与带宽令牌桶双重约束，避免目录浏览时多文件同时
  /// 下载占满带宽导致卡顿。
  static Future<void> downloadThumbnailFile({
    required RemoteClient client,
    required String remotePath,
    required String localPath,
    required int fileSize,
    bool useRange = false,
    /// Range 模式的头部字节数。调用方显式指定：
    ///  · 视频头部探测传 [kVideoHeaderBytes]（8MB，覆盖 faststart 的 moov+首帧）；
    ///  · 音频封面默认 1MB（内嵌封面通常在前几 KB~几 MB）。
    ///
    /// ⚠️ 旧实现在这里有一行「rangeBytes > 512KB → 钳到 1MB」的无注释钳制，
    /// 把视频的 8MB 头部请求静默砍成 1MB——moov/首帧超过 1MB 的视频一律
    /// 提取不到首帧，列表回退占位图标，正是「同格式视频随机不显示缩略图」
    /// 的根因。现改为完全尊重调用方的显式请求。
    int rangeBytes = 1024 * 1024,
    /// 取消令牌：widget 滚出可视区域时由调用方 cancel，队列里未执行的任务
    /// 直接摘掉；已在下载的任务在下载完成后检查点退出，不写缓存 / setState。
    CancelToken? token,
  }) async {
    if (client is SmartFallbackRemoteClient &&
        client.conn.blockVideoThumbOnTunnel &&
        DualHostRouteTracker.notifierFor(client.conn.id).value == DualHostRouteState.tunnelFallback) {
      return;
    }
    final effectiveRange = rangeBytes;
    WebdavDebugLog.log('[远程缩略图] 开始下载 path=$remotePath '
        'size=$fileSize range=${useRange ? effectiveRange : 0}');
    try {
      await withRemoteThrottle(() async {
        token?.check();
        if (useRange) {
          try {
            await client.downloadRange(remotePath, localPath, 0, effectiveRange);
          } catch (e) {
            // 部分服务器/客户端不支持 range 下载，回退到完整下载。
            // ⚠️ 兜底必须受大小约束：为一张缩略图整文件下载一部 127MB 的
            // 电影会占用并发槽数十秒，把同一批其它缩略图全部拖到超时
            // （issue #83 同类反馈）。与整文件下载路径共用 15MB 上限。
            if (fileSize > 15 * 1024 * 1024) {
              WebdavDebugLog.log(
                  '[远程缩略图] range 失败且文件 >15MB，跳过整文件兜底 path=$remotePath');
              return;
            }
            WebdavDebugLog.log('[远程缩略图] range 失败，回退整文件下载: $e');
            await client.downloadFile(remotePath, localPath, (_) {});
          }
        } else {
          // 非 Range 模式（整文件下载路径）：大文件与隧道流量直接跳过，
          // 杜绝为一张缩略图下载数十 MB / 数 GB 的完整文件（issue #83 反馈）。
          if (fileSize > 15 * 1024 * 1024) {
            WebdavDebugLog.log('[远程缩略图] 文件 >15MB，跳过整文件下载 path=$remotePath');
            return;
          }
          if (client is SmartFallbackRemoteClient &&
              client.conn.blockVideoThumbOnTunnel &&
              DualHostRouteTracker.notifierFor(client.conn.id).value ==
                  DualHostRouteState.tunnelFallback) {
            WebdavDebugLog.log('[远程缩略图] 隧道线路阻断，跳过 path=$remotePath');
            return;
          }
          await client.downloadFile(remotePath, localPath, (_) {});
        }
        token?.check();
      }, bytes: useRange ? math.min(fileSize, effectiveRange) : fileSize, token: token);
    } on _CancelledException {
      // widget 已滚出可视区域：静默退出，不记日志不抛错。
    } catch (e) {
      WebdavDebugLog.log('[远程缩略图] 下载失败 path=$remotePath: $e');
      rethrow;
    }
  }

  /// 生成远程视频缩略图（统一入口，供列表 / 网格 / 紧凑三种视图复用，避免
  /// 三处各自维护一份逻辑导致行为漂移）。
  ///
  /// 策略：
  /// 1. 先下载文件头部 [kVideoHeaderBytes]（约 8MB，覆盖 faststart 视频的
  ///    moov 与首帧关键帧），用原生 MediaMetadataRetriever 提取首帧；
  /// 2. 头部拿不到首帧（通常是 moov 在文件尾部的非 faststart 视频）时直接
  ///    放弃返回 null——不再完整下载兜底（issue #83：.avi/.mkv 会反复触发
  ///    全量下载整部电影）；调用方回退到占位图标；
  /// 3. 双线路连接开启「隧道禁用视频缩略图」（[blockVideoThumbOnTunnel]，
  ///    默认开启）且当前处于 SOCKS5 隧道线路时直接跳过，保护移动流量。
  ///
  /// 返回 JPEG 缩略图字节；失败返回 null（由调用方回退到占位图标）。
  static Future<Uint8List?> generateRemoteVideoThumbnail({
    required RemoteClient client,
    required String remotePath,
    required int fileSize,
    required String ext,
    /// 连接模型：mpv 兜底需要一条**独立**远程会话经 Range 反代按需取块，
    /// 绝不能复用浏览页传入的活跃 client（反代回收会 disconnect 它，直接
    /// 断开浏览页正在用的 SMB/FTP/SFTP 会话）。传了它就能重建独立连接。
    NetworkConnectionModel? connection,
    /// 取消令牌：widget 滚出可视区域时由调用方 cancel，下载完成后 / mpv
    /// 兜底前检查点退出，不再写缓存 / setState。
    CancelToken? token,
  }) async {
    // 本会话已确认失败的文件（RMVB / moov 在尾部等）直接跳过：
    // 不再重复下载 8MB 头部做注定失败的提取，把并发槽与带宽让给其它文件。
    final failKey = _videoThumbFailKey(
      client is SmartFallbackRemoteClient ? client.conn.id : null,
      remotePath,
      fileSize,
    );
    if (_videoThumbFailedKeys.contains(failKey)) {
      return null;
    }
    final tempDir = await getTempDir();
    final headerPath = p.join(tempDir.path, uniqueTempName(ext));
    if (client is SmartFallbackRemoteClient &&
        client.conn.blockVideoThumbOnTunnel &&
        DualHostRouteTracker.notifierFor(client.conn.id).value ==
            DualHostRouteState.tunnelFallback) {
      WebdavDebugLog.log('[远程缩略图] 视频缩略图隧道线路阻断，跳过 path=$remotePath');
      return null;
    }
    try {
      // 头部探测（受全局队列 + 带宽令牌桶约束）
      await downloadThumbnailFile(
        client: client,
        remotePath: remotePath,
        localPath: headerPath,
        fileSize: fileSize,
        useRange: true,
        rangeBytes: kVideoHeaderBytes,
        token: token,
      );
      // 下载完成后可能已被取消：不再走提取 / mpv 兜底，直接退出。
      token?.check();
      var bytes = await generateVideoThumbnail(headerPath);
      if (bytes != null && bytes.length > 20) {
        WebdavDebugLog.log('[远程缩略图] 视频首帧提取成功 path=$remotePath');
        return bytes;
      }

      // 头部拿不到首帧（moov 在尾部的非 faststart 视频、RMVB 这类原生提取器
      // 不支持的容器、部分机型对截断文件的帧解码失败）：走 mpv 截帧兜底——
      // 经按需 Range 反代打开临时流式会话，libmpv/ffmpeg 解码首帧（与实际
      // 播放同一套解码器，反代会按需拉「尾部 moov + 首帧」少量字节）。
      // 播放中跳过兜底（带宽让给播放流），且不记负缓存——下次进目录重试。
      // 进入兜底前先检查取消：widget 已滚出可视区域就不要再拉起 mpv 实例
      // （每个 mpv 解码器 + 渲染上下文约 50~100MB 内存）。
      token?.check();
      Uint8List? mpvBytes;
      final playbackActive = _playbackRefCount > 0;
      if (!playbackActive) {
        // 独立连接：绝不把浏览页活跃 client 交给 Range 反代（其 stop 会
        // disconnect 会话，导致浏览页连接被缩略图任务悄悄断开）。
        RemoteClient? mpvClient;
        var ownsClient = false;
        if (connection != null) {
          try {
            mpvClient = NetworkConnectionsService.buildRemoteClient(connection);
            await mpvClient.connect();
            ownsClient = true;
          } catch (e) {
            WebdavDebugLog.log('[远程缩略图] mpv 独立连接建立失败 path=$remotePath: $e');
            try {
              await mpvClient?.disconnect();
            } catch (_) {}
            mpvClient = null;
          }
        }
        // 无连接模型时退回复用（仅影响该次兜底，不主动断开活跃会话）。
        // ⚠️ 但绝不复用**已被外层 disconnect 回收**的独立连接（分类页缩略图
        // 在 finally 里先 disconnect 了 remoteClient，mpv 兜底才异步发起）：
        // 复用死掉的会话会让 startStreaming 起不来、帧请求永远超时。无模型
        // 时只能放弃这次兜底（由负缓存兜底下一轮重试），保证下不为例。
        final fallbackClient = mpvClient ??
            (connection != null ? client : null);
        if (fallbackClient == null) {
          WebdavDebugLog.log(
              '[远程缩略图] 无连接模型且不能复用外层会话，跳过 mpv 兜底 path=$remotePath');
        }
        // fileSize 未知时先补齐：块缓存反代对未知大小只能回 chunked 200
        // （不可 seek），mpv 探测 mp4 时读不到尾部 moov，非 faststart 视频
        // 必然截帧失败——这是「有的 mp4 出缩略图有的不出」的确定性根因之一。
        if (fallbackClient != null && fileSize <= 0) {
          try {
            final s = await fallbackClient
                .getFileSize(remotePath)
                .timeout(const Duration(seconds: 5));
            if (s > 0) fileSize = s;
          } catch (_) {}
        }
        if (fallbackClient != null) {
          try {
            mpvBytes = await generateRemoteVideoThumbnailViaMpv(
              client: fallbackClient,
              remotePath: remotePath,
              fileSize: fileSize,
            );
          } finally {
            if (ownsClient && mpvClient != null) {
              try {
                await mpvClient.disconnect();
              } catch (_) {}
            }
          }
        }
        if (mpvBytes != null && mpvBytes.length > 20) {
          WebdavDebugLog.log('[远程缩略图] mpv 截帧兜底成功 path=$remotePath');
          return mpvBytes;
        }
      }

      // 兜底后仍拿不到首帧：记入本会话负缓存，避免每次重进目录都重新下载
      // 8MB 头部重试，毒化整个缩略图队列。（issue #83 反馈：.avi/.mkv 反复
      // 触发全量下载。）
      _videoThumbFailedKeys.add(failKey);
      WebdavDebugLog.log('[远程缩略图] 视频首帧提取失败（已记本会话负缓存）path=$remotePath');
      return null;
    } on _CancelledException {
      // widget 已滚出可视区域：静默退出，不记负缓存（下次滚回时重试）。
      return null;
    } catch (e) {
      // 下载/提取抛异常（瞬时网络问题）：只记日志不加负缓存，下次仍会重试。
      WebdavDebugLog.log('[远程缩略图] 视频缩略图异常 path=$remotePath: $e');
      rethrow;
    } finally {
      try {
        final f = File(headerPath);
        if (f.existsSync()) await f.delete();
      } catch (_) {}
    }
  }

  // ── mpv 截帧兜底（无内嵌封面 / 原生提取器不支持的容器）────────────────────

  /// mpv 截帧兜底的串行链尾：同一时刻最多一个临时 mpv 实例（每个实例
  /// 解码器 + 渲染上下文约占 50~100MB，串行把峰值内存钉住）。
  static Future<void>? _mpvThumbTail;

  /// 等待视频首帧解码就绪的等待上限（含 demuxer 拉尾部 moov + 解码首帧的
  /// 全程；moov 在尾部时反代要先按需拉尾部块再取首帧关键帧，给足时间）。
  static const Duration _mpvFrameTimeout = Duration(seconds: 20);

  /// 经流式反代 + libmpv 截取远程视频首帧（重量级兜底）。
  ///
  /// 覆盖原生 MediaMetadataRetriever 解不了的场景：
  ///  · RMVB 等私有容器——原生提取器不支持 RealMedia，但随 media_kit 内置的
  ///    ffmpeg 可以顺序解码（App 播放 RMVB 走的正是 mpv）；
  ///  · moov 在尾部的 MP4——截断头部文件无 moov，而反代会按需拉取尾部块；
  ///  · 部分机型对截断文件帧解码失败。
  ///
  /// 前提：客户端支持随机读（[RemoteClient.supportsRangeRead]）——mpv 用
  /// Range 请求按需取「尾部 moov + 首帧」少量字节，不会下载整个文件；
  /// 不支持随机读的协议（顺序下载代理）跳过，避免为一张缩略图拉整文件。
  ///
  /// 串行执行（同一时刻最多一个 mpv 实例）；失败返回 null（由调用方记
  /// 负缓存）。播放中不会被调用（调用方已用 [_playbackRefCount] 过滤）。
  static Future<Uint8List?> generateRemoteVideoThumbnailViaMpv({
    required RemoteClient client,
    required String remotePath,
    required int fileSize,
  }) async {
    if (!client.supportsRangeRead) return null;
    final result = Completer<Uint8List?>();
    _mpvThumbTail = (_mpvThumbTail ?? Future<void>.value()).then((_) async {
      try {
        result.complete(await _mpvCaptureFirstFrame(client, remotePath, fileSize));
      } catch (e) {
        WebdavDebugLog.log('[远程缩略图] mpv 截帧异常 path=$remotePath: $e');
        result.complete(null);
      }
    });
    return result.future;
  }

  static Future<Uint8List?> _mpvCaptureFirstFrame(
    RemoteClient client,
    String remotePath,
    int fileSize,
  ) async {
    // 经按需 Range 反代起一个临时流式会话（与实际播放共用同一套取流链路；
    // stopStreaming 兼容回收 HttpRangeProxyService 与顺序下载两种会话）。
    final proxyUrl = await RemoteStreamingService.instance.startStreaming(
      client,
      remotePath,
      p.basename(remotePath),
      fileSize: fileSize > 0 ? fileSize : null,
    );
    final player = Player(
      configuration: PlayerConfiguration(
        // 缩略图只需首帧附近数据，缓冲给小（默认 32MB 太奢侈）
        bufferSize: 16 * 1024 * 1024,
        osc: false,
        libass: false,
        muted: true,
      ),
    );
    // 离屏渲染上下文：screenshot-raw 需要 VO 帧输出，创建离屏 texture
    // 即可满足（不挂到任何 widget）；软解避免无显示表面的硬解问题。
    // 构造函数内部异步初始化（screenshot 会等待其就绪）；其原生资源在
    // player.dispose() 时经 release 链自动释放（2.0.1 无公开 dispose）。
    VideoController(
      player,
      configuration: VideoControllerConfiguration(
        enableHardwareAcceleration: false,
      ),
    );
    try {
      // 必须真正起播：screenshot-raw 捕获的是视频输出(VO)上当前显示的帧，
      // play:false 时 mpv 不解码任何帧、video-params 永不下发，width/height
      // 恒为 null、截帧必然失败。静音起播拿到首帧后立即暂停，带宽消耗极小。
      await player.open(Media(proxyUrl), play: true);
      // 先等首帧真正出到 VO（width/height 就绪），再决定是否 seek：
      // 旧实现先 seek(1s) 再等 width/height，对 moov 在尾部的非 faststart
      // 视频，seek 会触发反代按需拉「尾部 moov + 中段关键帧」两次大范围请求，
      // 在 8s 窗口内经常出不来帧而整体失败——正好解释「96~127MB 手机录像
      // 全部占位，只有小体积带封面视频有缩略图」。先拿起播首帧可大幅提升成功率。
      final frameReady = await _waitUntil(
        () =>
            player.state.width != null &&
            player.state.height != null &&
            player.state.position > Duration.zero,
        _mpvFrameTimeout,
      );
      if (!frameReady) {
        WebdavDebugLog.log(
            '[远程缩略图] mpv 截帧超时（等待首帧解码）path=$remotePath '
            'w=${player.state.width} h=${player.state.height} '
            'pos=${player.state.position}');
        return null;
      }
      // 起播首帧拿到后暂停取流再截图（避免持续下载占带宽）。
      try {
        await player.pause();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 200));
      var shot = await player.screenshot(format: 'image/jpeg');
      // width/height 就绪 ≠ 首帧已解码：pause 若抢在解码器吐出首帧之前，
      // VO 上永远没有帧，暂停状态下也不会再解码，此后截图恒为空——表现为
      // 「同样的 mp4 有的出缩略图有的不出」（解码快慢随分辨率/码率/服务器
      // 速度浮动）。为空时短暂恢复播放让解码器前进，再暂停重截（最多 2 轮）。
      for (var retry = 0; (shot == null || shot.length < 100) && retry < 2; retry++) {
        try {
          await player.play();
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 400));
        try {
          await player.pause();
        } catch (_) {}
        await Future.delayed(const Duration(milliseconds: 200));
        shot = await player.screenshot(format: 'image/jpeg');
      }
      if (shot == null || shot.length < 100) {
        WebdavDebugLog.log('[远程缩略图] mpv screenshot-raw 返回空 path=$remotePath');
        return null;
      }
      final frame = shot;
      // 缩放到 ≤512px JPEG（复用既有 isolate 缩放函数），控制缓存体积与
      // 列表解码开销；解码失败退回 mpv 原图，功能不降级。
      final scaled = await Isolate.run(() => _encodeThumbnail(frame, 512));
      return scaled ?? frame;
    } finally {
      // VideoController 无公开 dispose：player.dispose() 经 release 链
      // 一并释放其原生资源（texture / 渲染上下文）。
      try {
        await player.dispose();
      } catch (_) {}
      try {
        await RemoteStreamingService.instance.stopStreaming(proxyUrl);
      } catch (_) {}
    }
  }

  /// 轮询等待 [test] 成立或超时，返回 test 的最终值。
  static Future<bool> _waitUntil(bool Function() test, Duration timeout) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (test()) return true;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return test();
  }

  /// 将已下载的远程图片压缩为最长边 [maxDim] 的 JPEG 缩略图并写入 [thumbPath]。
  ///
  /// 返回缩略图字节（供 UI 直接显示）。解码失败（HEIC/损坏/超大图）或原图
  /// 过小时回退为原图直存，保证功能不降级。相比「原图直接当缩略图缓存」，
  /// 缓存体积可减小 90%+，二次打开目录时读取与解码都更快。
  static Future<Uint8List> makeImageThumbBytes(
    String srcPath,
    String thumbPath, {
    int maxDim = 512,
  }) async {
    final srcFile = File(srcPath);
    try {
      final srcBytes = await srcFile.readAsBytes();
      // 超大原图（>30MB）不做内存解码，避免 OOM，直接原样缓存
      if (srcBytes.length > 30 * 1024 * 1024) {
        await srcFile.copy(thumbPath);
        return srcBytes;
      }
      // 解码/缩放/编码放入独立 isolate：`image` 包是纯 Dart 实现，一张
      // 10~30MB 的 JPEG 在主 isolate 解码会卡 UI 数秒甚至 ANR。
      final outBytes = await Isolate.run(() => _encodeThumbnail(srcBytes, maxDim));
      if (outBytes != null) {
        await File(thumbPath).writeAsBytes(outBytes, flush: true);
        return outBytes;
      }
    } catch (e) {
      debugPrint('图片缩略图解码失败，回退原图直存: $e');
    }
    // 回退：原图直接作为缩略图缓存
    await srcFile.copy(thumbPath);
    return await srcFile.readAsBytes();
  }

  /// 纯函数：解码并缩放图片（供 isolate 执行）。解码失败返回 null，
  /// 由调用方回退原图直存。
  static Uint8List? _encodeThumbnail(Uint8List srcBytes, int maxDim) {
    final decoded = img.decodeImage(srcBytes);
    if (decoded == null) return null;
    final resized = img.copyResize(decoded, width: maxDim);
    return Uint8List.fromList(img.encodeJpg(resized, quality: 85));
  }

  /// 远程缩略图缓存旧路径（公共存储）。
  ///
  /// 历史遗留：早期版本把远程缩略图持久缓存在公共存储
  /// `/storage/emulated/0/ZenFile/.nomedia/thumbnails/remote`，靠 `.nomedia`
  /// 标记防 MediaStore 索引。但公共存储目录：
  ///  · 会被用户用其它文件管理器看到/误删；
  ///  · 占用公共存储空间，无法被系统在存储不足时自动回收；
  ///  · 卸载应用后残留（用户数据目录会被系统清理，缓存不会）。
  ///
  /// 2026-12-25 起迁到应用私有 cache 目录（[getThumbDir]），系统可在存储
  /// 紧张时自动回收，且天然不会被 MediaStore 索引。这里保留旧路径常量
  /// 仅用于「一次性迁移」老用户已生成的缩略图，避免全部重新下载。
  static const String _legacyRemoteThumbBasePath =
      '/storage/emulated/0/ZenFile/.nomedia';
  static const String _legacyRemoteThumbDirPath =
      '$_legacyRemoteThumbBasePath/thumbnails/remote';

  /// 老缓存一次性迁移锁：避免并发首次进入时多个任务同时搬目录。
  static Future<void>? _legacyMigrationFuture;

  /// 远程缩略图缓存目录（应用私有 cache）。
  ///
  /// 目录为 `<应用私有 cache>/thumbnails/remote`：
  ///  · 应用私有目录天然不会被 MediaStore 索引，无需 `.nomedia` 标记；
  ///  · 系统可在存储不足时自动回收（Android 官方推荐做法）；
  ///  · 卸载应用时系统一并清理，无残留。
  static Future<Directory> getThumbDir() async {
    final appCache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(appCache.path, 'thumbnails', 'remote'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    // 首次调用时尝试把老公共存储缓存一次性搬到新目录（幂等）。
    await _migrateLegacyThumbDir(dir);
    return dir;
  }

  /// 一次性把老公共存储缩略图缓存迁到应用私有 cache（幂等）。
  ///
  /// 只搬「还没在新目录出现」的文件，已存在的不重复覆盖；搬完后删除老
  /// 空目录与 `.nomedia` 标记文件。任何异常都不外抛——迁移失败就当
  /// 老缓存不存在，新目录从零开始，不影响功能。
  static Future<void> _migrateLegacyThumbDir(Directory newDir) async {
    // 并发入口串行化：多个 widget 首次 build 同时调 getThumbDir 时，
    // 只跑一次迁移。
    final mig = _legacyMigrationFuture;
    if (mig != null) {
      try {
        await mig;
      } catch (_) {}
      return;
    }
    final completer = Completer<void>();
    _legacyMigrationFuture = completer.future;
    // 不 await：调用方继续往下走，迁移在后台慢慢搬，不阻塞首次 build。
    unawaited(() async {
      try {
        final legacy = Directory(_legacyRemoteThumbDirPath);
        if (!legacy.existsSync()) return;
        final entries = legacy.listSync();
        var moved = 0;
        for (final e in entries) {
          if (e is! File) continue;
          final name = p.basename(e.path);
          final target = File(p.join(newDir.path, name));
          if (target.existsSync()) continue; // 新目录已有同名，跳过
          try {
            e.copySync(target.path);
            moved++;
          } catch (_) {}
        }
        if (moved > 0) {
          WebdavDebugLog.log(
              '[远程缩略图] 老缓存迁移到应用私有 cache: $moved 个文件');
        }
        // 搬完后清空老目录（含 .nomedia 标记），不残留公共存储。
        try {
          for (final e in legacy.listSync()) {
            try {
              e.deleteSync(recursive: true);
            } catch (_) {}
          }
          legacy.deleteSync();
        } catch (_) {}
        try {
          final marker = File('$_legacyRemoteThumbBasePath/.nomedia');
          if (marker.existsSync()) marker.deleteSync();
        } catch (_) {}
        try {
          Directory(_legacyRemoteThumbBasePath).deleteSync();
        } catch (_) {}
      } catch (_) {
        // 迁移失败静默：新目录已可用，下次启动再试。
      } finally {
        completer.complete();
      }
    }());
  }

  /// 远程临时下载目录（应用私有 cache/temp）。
  ///
  /// 用于「下载 8MB 头部 → 提取首帧 → 删除」的临时文件。公共存储的
  /// `/ZenFile/cache/temp` 旧路径已废弃（系统可自动回收应用私有目录，
  /// 且不会被用户在文件管理器里看到一堆临时文件）。
  static Future<Directory> getTempDir() async {
    final appCache = await getApplicationCacheDirectory();
    final dir = Directory(p.join(appCache.path, 'temp'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// Get the cache path for a remote file's thumbnail.
  static String getThumbPath(String remotePath, Directory thumbDir) {
    final thumbName = '${remotePath.replaceAll('/', '_').replaceAll('\\', '_')}_thumb.jpg';
    return p.join(thumbDir.path, thumbName);
  }

  /// 远程缩略图磁盘缓存文件名（全局唯一，不碰撞）。
  ///
  /// 命名规则：`{connectionId_}{safePathKey}_{modified.millisecondsSinceEpoch}_{size}_thumb.jpg`
  /// - [connectionId]：远程连接标识。不同远程连接即使服务端路径/修改时间/大小完全相同，
  ///   也能通过连接 id 区分，避免「同名文件串图」（例如两个 WebDAV 服务器都有 movie.mp4）。
  ///   [connectionId] 为 null 或空时回退为仅 path 前缀，保持向后兼容（旧缓存仍可命中）。
  /// - path 不再做 `/`→`_` 扁平化（`a/b.mp4` 与 `a_b.mp4` 会映射同一键而串图），
  ///   改用 base64url 编码（双射、无碰撞），超长时截断并以 hashCode 兜底区分。
  /// - [modified] + [size]：同名文件被删除重建后内容已变，靠这两项区分，避免复用旧缩略图。
  static String remoteThumbName(String? connectionId, String path, DateTime modified, int size) {
    final conn = (connectionId == null || connectionId.isEmpty) ? '' : '${connectionId}_';
    return '${conn}${_safePathKey(path)}_${modified.millisecondsSinceEpoch}_${size}_thumb.jpg';
  }

  /// 将远程路径编码为「安全且不碰撞」的文件名片段。
  static String _safePathKey(String path) {
    final encoded = base64Url.encode(utf8.encode(path));
    // 超长路径截断（文件名长度限制），截断后用 hashCode 兜底区分可能碰撞的尾部。
    if (encoded.length <= 80) return encoded;
    return '${encoded.substring(0, 80)}_${path.hashCode.toRadixString(36)}';
  }

  static int _tempSeq = 0;

  /// 生成唯一的远程临时文件名（时间戳 + 全局递增序号）。
  ///
  /// 避免并发缩略图任务在同一毫秒生成相同文件名、互相覆盖导致串图
  /// （旧实现 `remote_temp_${DateTime.now().millisecondsSinceEpoch}$ext`
  /// 在限流并发下存在碰撞风险）。
  static String uniqueTempName(String ext) {
    final seq = _tempSeq++;
    return 'remote_temp_${DateTime.now().millisecondsSinceEpoch}_$seq$ext';
  }
}

/// 队列任务包装：携带取消令牌，widget 滚出可视区域 dispose 时可取消。
///
/// 「从上到下依次显示」的关键：列表一次性给所有可见项发请求时，队列里会
/// 堆满整屏任务；用户快速向下滚动时，上面的项早已不可见但仍在队列里占着
/// 并发槽。有了取消令牌，widget dispose 时把对应任务从队列摘掉，队列里
/// 只保留当前可见项——天然实现「可见的先显示、滚出的取消」。
class _QueuedTask {
  final Future<void> Function() run;
  final CancelToken token;
  _QueuedTask({required this.run, required this.token});
}

/// 取消令牌：任务入队时创建，widget dispose 时调用 [cancel]。
/// 已在执行的任务会在下次检查点（下载完成后 / setState 前）退出。
///
/// 放在顶层（Dart 不允许类内嵌套类）。调用方通过 `MediaThumbnailService.CancelToken`
/// 引用（见文件底部 typedef）。
class CancelToken {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
  /// 在异步断点处调用：若已取消则抛出 [_CancelledException]。
  void check() {
    if (_cancelled) throw _CancelledException();
  }
}

/// 任务被取消时抛出的内部异常（不外抛给调用方）。
class _CancelledException implements Exception {}
