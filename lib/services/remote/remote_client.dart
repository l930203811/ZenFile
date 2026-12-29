
import 'dart:async';
import 'dart:io';

import '../webdav_debug_log.dart';

class RemoteFileItem {
  final String name;
  final String path;
  final bool isDirectory;
  final int size;
  final DateTime modified;

  RemoteFileItem({
    required this.name,
    required this.path,
    required this.isDirectory,
    required this.size,
    required this.modified,
  });

  String get formattedSize {
    if (isDirectory) return '';
    if (size <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB'];
    var i = 0;
    var doubleSize = size.toDouble();
    while (doubleSize >= 1024 && i < suffixes.length - 1) {
      doubleSize /= 1024;
      i++;
    }
    return '${doubleSize.toStringAsFixed(1)} ${suffixes[i]}';
  }
}

/// SMB 共享枚举的诊断结果（2026-11-04，issue #55）。
///
/// 只有 SMB 客户端会填；其它协议恒为 null。
///
/// 背景：`Windows` 对普通账号经常拒绝 `NetShareEnum`，而共享枚举失败时
/// 原生层是「静默返回空列表」的 —— 用户只看到空文件夹、界面不报错，
/// 反馈里也只能写「连上了但没内容」。这里把三级降级每一步的结果/异常/
/// 耗时带到 Dart 层，用于：① 落盘进运行时日志；② 空目录时给出手填共享名
/// 的引导；③ 随反馈附件上传。
class ShareEnumDiagnostics {
  const ShareEnumDiagnostics({
    required this.failed,
    required this.detail,
    required this.cachedCount,
  });

  /// 枚举跑完但一个共享都没拿到（根目录必然为空）。
  final bool failed;

  /// 三级降级的过程文本（host/user、每级结果、异常、耗时、结论）。
  final String detail;

  /// 当前缓存里的共享数，-1 表示本次会话还没枚举过。
  final int cachedCount;
}

abstract class RemoteClient {
  Future<void> connect();
  Future<void> disconnect();
  Future<List<RemoteFileItem>> listDirectory(String path, {bool forceRefresh = false});
  Future<void> createDirectory(String path);
  Future<void> createFile(String path);
  Future<void> delete(String path, bool isDir);
  Future<void> rename(String oldPath, String newPath);
  Future<void> copy(String oldPath, String newPath) => throw UnsupportedError('Server-side copy not supported');
  void cancelActiveServerOp() {}
  Future<void> cleanupAbortedRemotePath(String remotePath, {int? expectedSize}) async {}
  /// 下载远程文件到本地。
  ///
  /// [expectedSize]：调用方从目录列表已知的文件大小。部分协议（SMB/FTP）的
  /// 进度分母需要额外一次「查大小」往返，而该查询与刚启动的下载共用同一会话，
  /// 偶发超时会导致整个传输期间进度回调一次都不触发（弹窗内圈停在 0、速率
  /// 冻结，通知栏却照常跳动——偶发性「没有内圈」的根因）。提供已知大小后
  /// 实现可跳过查询，同时消除会话争用。传 null 保持原行为。
  Future<void> downloadFile(
    String remotePath,
    String localPath,
    Function(double progress) onProgress, {
    int? expectedSize,
  });

  /// 下载远程文件的指定字节范围到本地文件，用于生成缩略图等只需文件头部的场景。
  /// [startByte] 起始字节偏移（inclusive），[length] 要下载的字节数。
  /// 下载结果写入 localPath（只包含请求范围内的字节）。
  Future<void> downloadRange(String remotePath, String localPath, int startByte, int length);
  Future<void> uploadFile(String localPath, String remotePath, Function(double progress) onProgress);

  /// Returns a URL that can be used for streaming playback, or null if streaming is not supported.
  /// Currently only WebDAV supports this (returns HTTP URL with Basic Auth).
  /// Returns null when the file requires the local proxy (e.g. OpenList 302 redirect mode).
  Future<String?> getStreamUrl(String remotePath);

  /// Returns the file size in bytes, or -1 if unknown.
  /// Used by RemoteStreamingService for progressive streaming support.
  Future<int> getFileSize(String remotePath);

  // 逐连接单文件多线程分段下载开关（对齐 MT 管理器的「多线程传输」）。
  // 默认 false；由 buildRemoteClient 从 NetworkConnectionModel.multiThreadTransfer
  // 注入。各协议 downloadFile 依据此值决定是否走分段并行：
  //   · SFTP/SMB：内建并行，关闭时退化为单连接；
  //   · WebDAV/FTP：支持时分段并行，探测不支持 Range 自动回退；
  //   · SAF：无分段能力，忽略此值。
  bool multiThreadEnabled = false;

  // 取消令牌：设置为 true 时，进行中的 downloadFile/uploadFile 应尽快退出
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() {
    _cancelled = true;
  }
  void resetCancel() {
    _cancelled = false;
  }

  /// 上传完成后最终化：部分服务端（飞牛 NAS、openlist 等）在传输期间把数据写入
  /// 临时文件（如 `file-<数字>`），传输结束后才重命名为目标文件。
  ///
  /// 默认实现：列出目录，若存在完整临时文件且目标文件不存在，则主动 rename。
  /// 子类可覆盖以实现更精确的检测逻辑（如 FTP 的 [FtpRemoteClient]）。
  ///
  /// 返回值：目标文件是否已最终化（存在、无临时文件、大小达标）。
  Future<bool> finalizeUpload(String remoteDir, String targetName, int expectedSize) async {
    return true; // 默认实现：不做任何检测，视为已最终化
  }

  /// 底层连接是否仍然可用。
  ///
  /// 默认返回 true：WebDAV 这类无状态 HTTP 协议每次请求独立建连，「永远可用」。
  /// 有长会话的协议（SMB / SFTP / FTP）**必须覆盖**它去查原生会话的真实状态——
  /// 应用切后台后 socket 会被系统回收、服务器也会因空闲断开，此时 Dart 侧保存的
  /// 「已连接」标记仍然为 true（假连接），用户的下一次操作必然失败。
  ///
  /// 约定：本方法不得抛异常，探测失败一律返回 false（由调用方决定是否重建）。
  Future<bool> checkAlive() async => true;

  /// 是否支持**并发上传**：同一客户端实例上同时跑多个 [uploadFile]。
  ///
  /// WebDAV / OpenList 这类无状态 HTTP 协议每次请求独立建连，天然支持并发，
  /// 开启后 FileManagerProvider 会把多文件粘贴改成有界并发（见
  /// [_uploadFilesConcurrently]），把「本地→服务器→网盘」的等待重叠起来，
  /// 大幅缩短多文件总耗时。
  ///
  /// 有长会话的协议（SMB / SFTP / FTP）**必须保持 false**：单连接上交错多个
  /// 上传会互相打乱请求/响应，导致文件损坏或会话错乱。FileManagerProvider 对
  /// 返回 false 的客户端一律回退到原有串行上传，行为与旧版完全一致。
  bool get supportsConcurrentUpload => false;

  /// 最近一次 **SMB 共享枚举**的诊断；非 SMB、或本次会话还没进过根目录时为 null。
  ///
  /// 仅供 UI 在「根目录为空」时判断是「真的没有共享」还是「枚举被服务端拒绝」，
  /// 以及把原生侧的过程文本落到运行时日志里（issue #55）。
  ShareEnumDiagnostics? get shareEnumDiagnostics => null;

  // ── 按需区间随机读（用于 HttpRangeProxyService 流式播放） ────────────────

  /// 是否支持「从任意偏移读取指定长度」的随机读。
  ///
  /// 为 true 时流式播放走 `HttpRangeProxyService`：播放器请求哪个区间就取哪个
  /// 区间（206 + Content-Range），开播只等首段缓冲、拖动进度条即时响应，
  /// **不需要**先把整个文件下载完。
  ///
  /// 为 false 时退回 `RemoteStreamingService`（整文件顺序下载到 .partial 再供流）。
  ///
  /// 现状：WebDAV（HTTP Range）、FTP（REST）、SFTP（JSch 服务端偏移读）、
  /// SMB（smbj skip，仅更新 readOffset）均支持；SAF 不支持。
  bool get supportsRangeRead => false;

  /// Range 反代是否为 **HTTP 原样透传**（Range 头发远端、206 实体流原样回传，
  /// 零落盘、不经块缓存）。仅 WebDAV/OpenList 这类 HTTP 协议为 true；
  /// FTP/SFTP/SMB 为 false，由 HttpRangeProxyService 的会话块缓存供给。
  bool get rangeViaPassthrough => false;

  /// 按播放器给出的**原始 Range 头**取流。
  ///
  /// 默认实现走 [downloadRange]（写入临时文件后以流的形式返回），
  /// HTTP 系协议（WebDAV）会覆盖为原样透传，避免多余的本地落盘。
  ///
  /// [maxChunk] 单次最多取多少字节：播放器常发开放式 Range（`bytes=0-`），
  /// 若照单全收就等于把整个文件下完——这里截断成一个块，播放器读完会自然
  /// 发起下一段请求，从而实现渐进式流式播放。
  Future<RemoteRangeResponse> openRangeResponse(
    String remotePath,
    String? rangeHeader, {
    required String tempDir,
    int maxChunk = 4 * 1024 * 1024,
    int? fileSize,
  }) async {
    final wanted = _parseRangeHeader(rangeHeader);
    final start = wanted.start;
    var total = fileSize ?? -1;
    if (total <= 0) {
      try {
        total = await getFileSize(remotePath).timeout(const Duration(seconds: 8));
      } catch (_) {
        total = -1;
      }
    }

    if (total > 0 && start >= total) {
      return RemoteRangeResponse(
        statusCode: HttpStatus.requestedRangeNotSatisfiable,
        headers: {'content-range': 'bytes */$total'},
        stream: const Stream.empty(),
      );
    }

    int length;
    if (total > 0) {
      final remaining = total - start;
      length = wanted.end != null
          ? (wanted.end! - start + 1).clamp(0, remaining)
          : remaining;
    } else {
      length = wanted.end != null ? (wanted.end! - start + 1) : maxChunk;
    }
    if (length <= 0) length = maxChunk;
    if (length > maxChunk) length = maxChunk;

    final tmp = '$tempDir/r_${DateTime.now().microsecondsSinceEpoch}_$start.bin';
    // 2026-09-16 诊断增强：量化每次 Range 区间读取耗时（含 FTP 重建连接 /
    // SFTP open+read / SMB skip），配合 Range代理完成耗时判断瓶颈在哪一层。
    final sw = Stopwatch()..start();
    await downloadRange(remotePath, tmp, start, length);
    sw.stop();
    WebdavDebugLog.log('Range读取 ${sw.elapsedMilliseconds}ms start=$start len=$length total=$total');

    // total>0 时返回 206 + Content-Range（真流式、可 seek）；
    // total<=0（getFileSize 失败）时不撒谎成 206，改返回 200 且不加
    // Content-Length —— dart:io 会走分块编码，播放器读完本段会自然发起下
    // 一段 Range 请求，从而渐进播放（虽不可 seek，但至少不会把整文件下完）。
    final headers = <String, String>{};
    int statusCode;
    if (total > 0) {
      headers['content-length'] = '$length';
      headers['content-range'] = 'bytes $start-${start + length - 1}/$total';
      headers['accept-ranges'] = 'bytes';
      statusCode = HttpStatus.partialContent;
    } else {
      statusCode = HttpStatus.ok;
    }
    return RemoteRangeResponse(
      statusCode: statusCode,
      headers: headers,
      stream: File(tmp).openRead(),
      tempFilePath: tmp,
    );
  }

  /// 单文件多线程分段下载（逐连接「多线程传输」开关的实现）。
  ///
  /// 把 [totalSize] 切成 [_segmentCount] 段，每段经 [downloadRange] 写入独立
  /// 分片文件并**校验分片实际大小 == 请求长度**——若某段大小不符（服务端忽略
  /// Range/REST 返回了整文件），立即抛异常让调用方回退单连接，绝不产出残缺文件。
  /// 各段并行拉取，进度按已落盘字节汇总；全部成功后按顺序合并到 [localPath]。
  ///
  /// 返回 true 表示分段下载成功；调用方捕获到异常即回退原单连接 downloadFile。
  static const int _segmentCount = 4;
  static const int _minSizeForSegment = 8 * 1024 * 1024;

  Future<bool> downloadFileSegmented(
    String remotePath,
    String localPath,
    int totalSize,
    Function(double progress) onProgress, {
    String? tag,
  }) async {
    if (totalSize < _minSizeForSegment) {
      throw Exception('file too small for segmented download');
    }
    final tmpDir = await Directory.systemTemp.createTemp('zenfile_seg_');
    final partPaths = <String>[];
    try {
      final rawChunk = (totalSize / _segmentCount).ceil();
      final ranges = <(int start, int len)>[];
      for (int i = 0; i < _segmentCount; i++) {
        final start = i * rawChunk;
        if (start >= totalSize) break;
        final len = (start + rawChunk <= totalSize) ? rawChunk : (totalSize - start);
        ranges.add((start, len));
      }

      int doneBytes = 0;
      Future<void> fetch(int idx, int start, int len) async {
        final part = '${tmpDir.path}/part_$idx.bin';
        partPaths.add(part);
        await downloadRange(remotePath, part, start, len);
        final actual = await File(part).length();
        if (actual != len) {
          // 服务端未按 Range 返回精确区间（如返回整文件/忽略 REST）→ 判定不支持
          // 分段，抛异常让调用方整体回退单连接，避免合并出残缺文件。
          throw Exception(
            'segment $idx size mismatch: expected $len got $actual',
          );
        }
        doneBytes += len;
        onProgress((doneBytes / totalSize).clamp(0.0, 1.0));
      }

      await Future.wait([
        for (int i = 0; i < ranges.length; i++)
          fetch(i, ranges[i].$1, ranges[i].$2),
      ]);

      // 顺序合并各分片到目标文件。
      final out = File(localPath);
      if (out.existsSync()) out.deleteSync();
      final sink = out.openWrite();
      try {
        for (final part in partPaths) {
          await for (final chunk in File(part).openRead()) {
            sink.add(chunk);
          }
          await sink.flush();
        }
      } finally {
        await sink.close();
      }
      if (isCancelled) throw Exception('Cancelled');
      onProgress(1.0);
      return true;
    } finally {
      // 清理分片临时目录。
      try {
        tmpDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  }
}

/// 解析后的 Range 请求。
class _ParsedRange {
  final int start;
  final int? end; // null = 开放式（到文件尾）
  _ParsedRange(this.start, this.end);
}

/// 解析 `bytes=start-end` / `bytes=start-` / `bytes=-suffixLength`。
_ParsedRange _parseRangeHeader(String? header) {
  if (header == null) return _ParsedRange(0, null);
  final v = header.trim().toLowerCase();
  const prefix = 'bytes=';
  if (!v.startsWith(prefix)) return _ParsedRange(0, null);
  final spec = v.substring(prefix.length).split(',').first.trim();
  final dash = spec.indexOf('-');
  if (dash < 0) return _ParsedRange(0, null);
  final first = int.tryParse(spec.substring(0, dash).trim());
  final second =
      dash + 1 < spec.length ? int.tryParse(spec.substring(dash + 1).trim()) : null;
  if (first == null) {
    // 后缀形式 bytes=-N：只取最后 N 字节
    if (second != null) return _ParsedRange(0, second - 1);
    return _ParsedRange(0, null);
  }
  return _ParsedRange(first, second);
}

/// `RemoteClient.openRangeResponse` 的返回：按需区间取流的结果。
class RemoteRangeResponse {
  final int statusCode;
  final Map<String, String> headers;

  /// 响应体字节流。HTTP 系协议直接透传远端响应流，其余为本地临时文件流。
  final Stream<List<int>> stream;

  /// 需要在使用完毕后删除的临时文件路径（仅非 HTTP 协议存在）。
  final String? tempFilePath;

  RemoteRangeResponse({
    required this.statusCode,
    required this.headers,
    required this.stream,
    this.tempFilePath,
  });
}
