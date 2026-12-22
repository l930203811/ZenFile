import '../network_connections_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart' as xml;
import 'remote_client.dart';
import 'socks5_socket.dart';
import '../http_range_proxy_service.dart';
import '../webdav_debug_log.dart';

/// `getStreamUrl` 重定向探测的结果。
class _StreamTarget {
  /// 是否发生过重定向（OpenList「302 重定向」模式）。
  final bool isRedirect;

  /// 跟随重定向后的最终网盘直链；仅当该直链支持 Range(206) 时非空。
  final String? finalUrl;

  _StreamTarget.direct() : isRedirect = false, finalUrl = null;

  _StreamTarget.redirect(this.finalUrl) : isRedirect = true;
}

class WebDavRemoteClient extends RemoteClient {
  final String host;
  final int port;
  final String username;
  final String password;
  final String protocol;
  final String rootPath;

  // 逐连接 SOCKS5 代理（访问虚拟内网里的 WebDAV 服务器）。
  final String? proxyType;
  final String? proxyHost;
  final int? proxyPort;
  final String? proxyUsername;
  final String? proxyPassword;

  bool get _useProxy =>
      proxyType == 'socks5' &&
      proxyHost != null &&
      proxyHost!.isNotEmpty &&
      proxyPort != null &&
      proxyPort! > 0;

  late HttpClient _httpClient;
  HttpClientRequest? _activeServerOpReq;

  /// 是否支持直接流式播放（无 302 重定向）。
  /// 在 connect() 时通过 HEAD 请求检测一次：
  /// - 普通 WebDAV 服务器 / OpenList 本机代理模式：无 302，支持直连（性能好）
  /// - OpenList 302 重定向模式：有 302，返回 null 让视频播放器走本地代理服务
  ///   （302 重定向到网盘直链后，media_kit 无法正常播放：防盗链/有效期/Range 不支持等）
  bool _supportsDirectStreaming = true;

  /// 当前正在进行的上传请求（PUT）集合，用于在取消时立即中断底层 socket。
  /// 多文件并发上传时会有多个 PUT 在途，用集合而非单字段，cancel() 才能逐个
  /// 精确 abort；单字段会互相覆盖，导致部分连接悬挂、取消不彻底。
  final Set<HttpClientRequest> _activeUploadRequests = <HttpClientRequest>{};

  WebDavRemoteClient({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    this.protocol = 'http',
    this.rootPath = '/',
    this.proxyType,
    this.proxyHost,
    this.proxyPort,
    this.proxyUsername,
    this.proxyPassword,
  }) {
    _httpClient = _createHttpClient();
  }

  /// 构造 HttpClient：若本连接配置了 SOCKS5 代理，则把底层 TCP 连接拦截、
  /// 经由代理服务器建立（用于访问虚拟内网里的 WebDAV）。
  ///
  /// ⚠️ 设置了自定义 `connectionFactory` 后，HttpClient **不会**再对 "https"
  /// 自动做 TLS 握手 —— 必须在工厂里对返回的 socket 自行升级（与 socks5_proxy
  /// 包同思路），否则 HTTPS 请求会以明文 HTTP 打到 443 端口直接失败。
  ///
  /// 注意：`connectionFactory` 的 `proxyHost`/`proxyPort` 参数来自 dart:io
  /// 自带的 `findProxy`，此处【一律忽略】，强制使用本连接独立的 SOCKS5 配置，
  /// 避免被设备环境变量里的 HTTP_PROXY 干扰。
  HttpClient _createHttpClient() {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    client.idleTimeout = const Duration(seconds: 5);
    client.maxConnectionsPerHost = 6;
    if (!_useProxy) {
      client.findProxy = (_) => 'DIRECT';
    }
    if (_useProxy) {
      client.connectionFactory = (uri, _, __) async {
        final sock = await Socks5Socket.connectViaSocks5(
          proxyHost: proxyHost!,
          proxyPort: proxyPort!,
          targetHost: uri.host,
          targetPort: uri.port,
          username: proxyUsername,
          password: proxyPassword,
        );
        if (uri.scheme == 'https') {
          final secure = sock.secureForTLS(host: uri.host);
          return ConnectionTask.fromSocket(secure, () async {
            try {
              (await secure).destroy();
            } catch (_) {}
          });
        }
        return ConnectionTask.fromSocket(
          Future.value(sock),
          () => sock.destroy(),
        );
      };
    }
    return client;
  }

  String get _baseUrl {
    var sanitizedHost = host.trim();
    if (sanitizedHost.startsWith('http://')) {
      sanitizedHost = sanitizedHost.substring(7);
    } else if (sanitizedHost.startsWith('https://')) {
      sanitizedHost = sanitizedHost.substring(8);
    }
    if (sanitizedHost.contains('/')) {
      final parts = sanitizedHost.split('/');
      sanitizedHost = parts.first;
    }
    return '$protocol://$sanitizedHost:$port';
  }

  /// 按 / 分段对路径做 percent 编码（每段 encodeComponent）。
  /// 不能用 Uri.encodeFull：它不编码 # 和 ?（RFC 2396 保留字符原样放行），
  /// 文件名含这些字符会被解析成 fragment/query，PROPFIND/GET/DELETE 等请求
  /// 直接打到错误路径（与 FTP「CWD 空格路径」同类问题）。encodeComponent
  /// 会编码 # ? & = 空格等全部保留字符，仅保留 / 分隔符，服务端可正确还原。
  static String _encodeUrlPath(String path) {
    if (path.isEmpty) return path;
    return path
        .split('/')
        .map((seg) => seg.isEmpty ? '' : Uri.encodeComponent(seg))
        .join('/');
  }

  String _authHeader() {
    if (username.isEmpty && password.isEmpty) return '';
    final bytes = utf8.encode('$username:$password');
    final base64Str = base64.encode(bytes);
    return 'Basic $base64Str';
  }

  @override
  Future<void> connect() async {
    var normalizedRoot = rootPath;
    if (!normalizedRoot.startsWith('/')) {
      normalizedRoot = '/$normalizedRoot';
    }
    if (!normalizedRoot.endsWith('/')) {
      normalizedRoot = '$normalizedRoot/';
    }
    final url = Uri.parse('$_baseUrl${_encodeUrlPath(normalizedRoot)}');
    final request = await _httpClient.openUrl('PROPFIND', url);
    request.headers.set('Depth', '0');
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }
    final response = await request.close();
    // 仅接受 WebDAV 的成功响应：207 Multi-Status 或 200。
    // 不能只判断 >= 400：任意普通 HTTP 服务（如路由器管理页、反代登录页）对
    // PROPFIND 常返回 3xx 重定向或其他 2xx，会被误判为「测试成功」，但保存后
    // 列目录拿到的是 HTML 而非 WebDAV XML，必然失败。
    if (response.statusCode != 207 && response.statusCode != 200) {
      await response.drain();
      throw Exception('Failed to connect to WebDAV: ${response.statusCode}');
    }
    await response.drain();
    unawaited(_flushPendingCleanups());

    // 检测是否支持直接流式播放（无 302 重定向）
    // 使用单独的 HttpClient（followRedirects: false）发送 HEAD 请求，
    // 避免影响主 _httpClient 的连接池。
    try {
      final detectClient = _createHttpClient();
      detectClient.connectionTimeout = const Duration(seconds: 5);
      final detectUrl = Uri.parse('$_baseUrl$normalizedRoot');
      final detectRequest = await detectClient.openUrl('HEAD', detectUrl);
      // followRedirects 是 HttpClientRequest 的属性，不是 HttpClient 的属性
      detectRequest.followRedirects = false;
      final auth = _authHeader();
      if (auth.isNotEmpty) {
        detectRequest.headers.set('Authorization', auth);
      }
      final detectResponse = await detectRequest.close();
      // 301/302/303/307/308 重定向：不支持直连，走代理服务
      if (detectResponse.statusCode >= 300 && detectResponse.statusCode < 400) {
        _supportsDirectStreaming = false;
        debugPrint(
          '[WebDAV] Detected ${detectResponse.statusCode} redirect, will use streaming proxy instead of direct URL',
        );
      } else {
        _supportsDirectStreaming = true;
        debugPrint('[WebDAV] No redirect detected, direct streaming supported');
      }
      await detectResponse.drain();
      detectClient.close();
    } catch (e) {
      // HEAD 请求失败（服务器不支持 HEAD / 超时等），默认支持直连（保持原有行为）
      _supportsDirectStreaming = true;
      debugPrint(
        '[WebDAV] Redirect detection failed, default to direct streaming: $e',
      );
    }
  }

  @override
  Future<void> disconnect() async {
    _httpClient.close();
  }

  @override
  void cancel() {
    super.cancel();
    // 立即中断正在进行的 PUT 请求：否则请求体仍会在后台发送，取消后上传仍持续
    // 十几秒；且挂起的连接会污染 HttpClient 连接池，导致后续 DELETE 复用该坏
    // 连接而失败（表现就是“残留的部分文件无法删除”）。
    // 逐个中断所有在途 PUT（并发上传时可能有多个），避免任何一个悬挂。
    for (final req in List<HttpClientRequest>.from(_activeUploadRequests)) {
      try {
        req.abort();
      } catch (_) {}
    }
  }

  @override
  void resetCancel() {
    super.resetCancel();
    _activeUploadRequests.clear();
    try {
      _httpClient.close(force: true);
    } catch (_) {}
    _httpClient = _createHttpClient();
  }

  @override
  Future<List<RemoteFileItem>> listDirectory(
    String path, {
    bool forceRefresh = false,
  }) async {
    WebdavDebugLog.log('[WebDAV] PROPFIND list $path');
    if (isCancelled) resetCancel();
    var normalizedPath = path;
    if (!normalizedPath.startsWith('/')) {
      normalizedPath = '/$normalizedPath';
    }
    if (!normalizedPath.endsWith('/') && normalizedPath != '/') {
      normalizedPath = '$normalizedPath/';
    }

    final url = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
    WebdavDebugLog.log('[webdav] PROPFIND $url');
    final request = await _httpClient.openUrl('PROPFIND', url);
    request.headers.set('Depth', '1');
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }

    // ⚠️ 响应读必须带超时：`HttpClient.connectionTimeout` 只覆盖「建立连接」，
    // 服务端接受连接后一直不回包时这里会**无限挂起** —— 表现为 loadDirectory
    // 永不返回、页面卡在加载中（详见 loadDirectory 里关于「WebDAV 无超时一直
    // 挂起」的说明）。超时后抛 TimeoutException，会被上游判定为连接类错误并
    // 重建+重试一次，用户能拿到明确反馈而不是傻等。
    final response = await request.close().timeout(const Duration(seconds: 20));
    WebdavDebugLog.log('[webdav] PROPFIND status ${response.statusCode}');
    if (response.statusCode >= 400) {
      throw Exception('WebDAV list error: ${response.statusCode}');
    }
    // 非 207/200 说明对端不是 WebDAV 服务（如管理页 302 跳转、反代 HTML 页），
    // 继续走 XML 解析只会抛出难懂的解析异常，这里提前给出明确错误。
    if (response.statusCode != 207 && response.statusCode != 200) {
      await response.drain();
      throw Exception(
        'WebDAV list error: not a WebDAV response (${response.statusCode})',
      );
    }

    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 20));
    // ⚠️ 这里**绝不能**无条件 print 响应体：大目录的 PROPFIND XML 可达数百 KB，
    // 逐行刷进 logcat 是同步阻塞调用，足以把「进入大目录」额外拖慢 1~2 秒。
    // 只记录长度，需要正文时走 WebdavDebugLog 受控开关。
    WebdavDebugLog.log('[webdav] PROPFIND body ${body.length} bytes');
    final document = xml.XmlDocument.parse(body);

    // Find response tags under any namespace prefix case-insensitively
    final responses = document.descendants.whereType<xml.XmlElement>().where(
      (element) => element.name.local.toLowerCase() == 'response',
    );

    final list = <RemoteFileItem>[];

    for (final element in responses) {
      final hrefElement = element.children
          .whereType<xml.XmlElement>()
          .where((el) => el.name.local.toLowerCase() == 'href')
          .firstOrNull;
      if (hrefElement == null) continue;

      var href = Uri.decodeFull(hrefElement.innerText);
      if (href.startsWith('http://') || href.startsWith('https://')) {
        final uri = Uri.parse(href);
        href = uri.path;
      }

      if (href == normalizedPath ||
          href == normalizedPath.substring(0, normalizedPath.length - 1)) {
        continue;
      }

      final propstats = element.children.whereType<xml.XmlElement>().where(
        (el) => el.name.local.toLowerCase() == 'propstat',
      );

      var isCollection = false;
      var size = 0;
      var modified = DateTime.now();

      for (final propstat in propstats) {
        final resourcetype = propstat.descendants
            .whereType<xml.XmlElement>()
            .where((el) => el.name.local.toLowerCase() == 'resourcetype')
            .firstOrNull;
        if (resourcetype != null) {
          isCollection = resourcetype.descendants
              .whereType<xml.XmlElement>()
              .where((el) => el.name.local.toLowerCase() == 'collection')
              .isNotEmpty;
        }

        final getcontentlength = propstat.descendants
            .whereType<xml.XmlElement>()
            .where((el) => el.name.local.toLowerCase() == 'getcontentlength')
            .firstOrNull;
        if (getcontentlength != null) {
          size = int.tryParse(getcontentlength.innerText) ?? 0;
        }

        final getlastmodified = propstat.descendants
            .whereType<xml.XmlElement>()
            .where((el) => el.name.local.toLowerCase() == 'getlastmodified')
            .firstOrNull;
        if (getlastmodified != null) {
          try {
            modified = HttpDate.parse(getlastmodified.innerText);
          } catch (_) {}
        }
      }

      final name = href.endsWith('/')
          ? href.substring(0, href.length - 1).split('/').last
          : href.split('/').last;

      if (name.isEmpty) continue;

      list.add(
        RemoteFileItem(
          name: name,
          path: href,
          isDirectory: isCollection,
          size: size,
          modified: modified,
        ),
      );
    }
    return list;
  }

  @override
  Future<void> createDirectory(String path) async {
    var normalizedPath = path;
    if (!normalizedPath.startsWith('/')) {
      normalizedPath = '/$normalizedPath';
    }
    final url = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
    final request = await _httpClient.openUrl('MKCOL', url);
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }
    final response = await request.close();
    // 405 Method Not Allowed / 301 已存在：视为创建成功（幂等），避免二次同步报错。
    if (response.statusCode == 405 || response.statusCode == 301) {
      await response.drain();
      return;
    }
    if (response.statusCode >= 400) {
      throw Exception('WebDAV folder create error: ${response.statusCode}');
    }
    await response.drain();
  }

  @override
  Future<void> createFile(String path) async {
    var normalizedPath = path;
    if (!normalizedPath.startsWith('/')) {
      normalizedPath = '/$normalizedPath';
    }
    final url = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
    final request = await _httpClient.openUrl('PUT', url);
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }
    request.contentLength = 0;
    final response = await request.close();
    if (response.statusCode >= 400) {
      throw Exception('WebDAV createFile error: ${response.statusCode}');
    }
    await response.drain();
  }

  @override
  Future<void> delete(String path, bool isDir) async {
    WebdavDebugLog.log('[WebDAV] DELETE $path (isDir=$isDir)');
    // WebDAV 删除偶尔会因网络抖动或服务器锁文件失败，增加重试逻辑
    const maxRetries = 3;
    Exception? lastError;
    for (int attempt = 0; attempt < maxRetries; attempt++) {
      HttpClientRequest? request;
      HttpClientResponse? response;
      try {
        final url = Uri.parse(_baseUrl + _encodeUrlPath(path));
        request = await _httpClient.openUrl('DELETE', url);
        final auth = _authHeader();
        if (auth.isNotEmpty) {
          request.headers.set('Authorization', auth);
        }
        response = await request.close().timeout(const Duration(seconds: 30));
        // 404 表示文件/目录不存在，不重试直接抛出
        if (response.statusCode == 404) {
          await response.drain();
          throw Exception('WebDAV delete error: 404 (not found): $path');
        }
        if (response.statusCode >= 400) {
          throw Exception('WebDAV delete error: ${response.statusCode}');
        }
        await response.drain();
        return; // 成功则直接返回
      } on TimeoutException {
        // 确保响应体被消费，避免连接泄漏
        try {
          if (response != null) await response.drain();
        } catch (_) {}
        lastError = Exception('WebDAV delete timed out');
        if (attempt < maxRetries - 1) {
          await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
        }
      } on Exception catch (e) {
        // 确保响应体被消费，避免连接泄漏
        try {
          if (response != null) await response.drain();
        } catch (_) {}
        lastError = e;
        // 如果是"文件不存在"类错误，不重试直接抛出
        final msg = e.toString().toLowerCase();
        if (msg.contains('not found') ||
            msg.contains('does not exist') ||
            msg.contains('404')) {
          rethrow;
        }
        // 其他错误（网络抖动、服务器锁文件等）延迟后重试
        if (msg.contains('423')) {
          for (int lockTry = 0; lockTry < 6; lockTry++) {
            await Future.delayed(const Duration(milliseconds: 1500));
            try {
              final retryReq = await _httpClient.openUrl('DELETE', Uri.parse(_baseUrl + _encodeUrlPath(path)));
              final retryAuth = _authHeader();
              if (retryAuth.isNotEmpty) {
                retryReq.headers.set('Authorization', retryAuth);
              }
              final retryResp = await retryReq.close().timeout(const Duration(seconds: 10));
              final retryCode = retryResp.statusCode;
              await retryResp.drain();
              if (retryCode == 200 || retryCode == 204 || retryCode == 404) {
                return;
              }
              if (retryCode != 423) break;
            } catch (_) {}
          }
        }
        if (attempt < maxRetries - 1) {
          await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
        }
      }
    }
    // 所有重试都失败，抛出最后一个错误
    throw Exception(
      'WebDAV delete failed after $maxRetries attempts: $lastError',
    );
  }

  @override
  Future<void> rename(String oldPath, String newPath) async {
    final url = Uri.parse(_baseUrl + _encodeUrlPath(oldPath));
    final request = await _httpClient.openUrl('MOVE', url);
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }
    request.headers.set('Destination', _baseUrl + _encodeUrlPath(newPath));
    final response = await request.close();
    if (response.statusCode >= 400) {
      throw Exception('WebDAV rename error: ${response.statusCode}');
    }
    await response.drain();
  }

  @override
  void cancelActiveServerOp() {
    try {
      _activeServerOpReq?.abort();
    } catch (_) {}
    _activeServerOpReq = null;
  }

  @override
  Future<void> cleanupAbortedRemotePath(String remotePath, {int? expectedSize}) =>
      _cleanupAbortedUpload(remotePath, expectedSize: expectedSize ?? 0);

  @override
  Future<void> copy(String oldPath, String newPath) async {
    final url = Uri.parse(_baseUrl + _encodeUrlPath(oldPath));
    final request = await _httpClient.openUrl('COPY', url);
    _activeServerOpReq = request;
    try {
      final auth = _authHeader();
      if (auth.isNotEmpty) {
        request.headers.set('Authorization', auth);
      }
      request.headers.set('Destination', _baseUrl + _encodeUrlPath(newPath));
      request.headers.set('Overwrite', 'T');
      final response = await request.close();
      if (response.statusCode >= 400) {
        throw Exception('WebDAV copy error: ${response.statusCode}');
      }
      await response.drain();
    } finally {
      if (identical(_activeServerOpReq, request)) {
        _activeServerOpReq = null;
      }
    }
  }

  /// 发送 GET 请求，遇到 301/302/307/308 时**手动**跟随重定向，并在跳转后
  /// 【保留 Range 头】。
  ///
  /// 原因：dart:io 的 HttpClient 在自动跟随**跨域**重定向时会丢弃 Range 等自定义头，
  /// OpenList「302 重定向」模式下网盘文件 GET 会 302 到云盘直链，于是拖动进度条
  /// 的随机读退化成整文件重新下载（大视频表现为卡死/极慢）。这里手动跟随可在云盘
  /// 直链上重新带上 Range，让 206 随机读正常工作。跨域跳转不再携带 Authorization
  /// （避免向第三方云盘直链泄露凭据，且与 HttpClient 默认行为一致）。
  Future<HttpClientResponse> _followRedirectGet(
    String urlStr, {
    String? range,
  }) async {
    var url = Uri.parse(urlStr);
    String? auth = _authHeader();
    for (int i = 0; i <= 3; i++) {
      final request = await _httpClient.openUrl('GET', url);
      // 必须关闭自动跟随，否则本函数的手动跟随逻辑永远不会触发：
      // HttpClientRequest.followRedirects 默认 true（继承自 _httpClient），
      // dart:io 会在 request.close() 内部直接跟完 302 再返回最终响应，
      // 于是下面拿到的 status 已是 200，看不到 3xx；更严重的是 dart:io
      // 自动跟随【跨域】重定向时会丢弃 Range 头，导致 downloadRange 拿到
      // 整文件 200 而非 206，OpenList 302 模式下拖动进度条会退化成整文件重下
      // （表现为播放失败/卡死）。
      request.followRedirects = false;
      request.maxRedirects = 0;
      if (auth != null && auth.isNotEmpty) {
        request.headers.set('Authorization', auth);
      }
      if (range != null) {
        request.headers.set(HttpHeaders.rangeHeader, range);
      }
      final response = await request.close();
      final status = response.statusCode;
      if (status >= 300 && status < 400) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        try {
          await response.drain();
        } catch (_) {}
        if (location == null) return response;
        // 跨域跳转：不再携带 Authorization；Range 下一轮会重新设置
        auth = null;
        url = url.resolve(location);
        continue;
      }
      return response;
    }
    throw Exception('WebDAV: too many redirects for $urlStr');
  }

  @override
  bool get supportsRangeRead => true;

  @override
  bool get rangeViaPassthrough => true;

  /// WebDAV / OpenList 是无状态 HTTP 协议，每次请求独立建连，支持同一客户端
  /// 实例上并发跑多个 [uploadFile]。开启后 FileManagerProvider 会把多文件粘贴
  /// 改成有界并发，把「本地→服务器→网盘」的等待重叠起来（OpenList 本机代理
  /// 模式下尤为明显：单文件 PUT 要等它把数据传到网盘才返回，串行会空闲大量
  /// 本地→服务器带宽）。
  @override
  bool get supportsConcurrentUpload => true;

  /// WebDAV 走**原生透传**：把播放器的 Range 头原样发给远端（自动跟随 302 并
  /// 保留 Range），再原样回传状态码/实体头与响应流，不产生任何本地临时文件。
  @override
  Future<RemoteRangeResponse> openRangeResponse(
    String remotePath,
    String? rangeHeader, {
    required String tempDir,
    int maxChunk = 4 * 1024 * 1024,
    int? fileSize,
  }) async {
    final resp = await _followRedirectGet(
      _baseUrl + _encodeUrlPath(remotePath),
      range: rangeHeader,
    );
    final headers = <String, String>{};
    for (final name in const [
      'content-type',
      'content-length',
      'content-range',
      'accept-ranges',
      'etag',
      'last-modified',
    ]) {
      final value = resp.headers.value(name);
      if (value != null && value.isNotEmpty) headers[name] = value;
    }
    return RemoteRangeResponse(
      statusCode: resp.statusCode,
      headers: headers,
      stream: resp,
    );
  }

  @override
  Future<void> downloadFile(
    String remotePath,
    String localPath,
    Function(double progress) onProgress, {
    int? expectedSize,
  }) async {
    // 逐连接「多线程传输」：尝试单文件分段并行下载。getFileSize 走 PROPFIND
    // （302 模式下由 OpenList 自身应答，可靠拿大小）。分片大小校验失败或任一
    // 段异常时回退下面的单连接流式下载，绝不产出残缺文件。
    if (multiThreadEnabled) {
      try {
        final segSize = expectedSize ?? await getFileSize(remotePath);
        if (segSize > 0) {
          final ok = await downloadFileSegmented(
            remotePath,
            localPath,
            segSize,
            onProgress,
            tag: 'webdav',
          );
          if (ok) return;
        }
      } catch (e) {
        // 用户取消导致的异常一律不回退，直接抛出，避免"点了取消后台仍续传"。
        if (isCancelled) rethrow;
        // 分段不可用（服务端忽略 Range / 302 直链不支持分段）→ 回退单连接。
        WebdavDebugLog.log('[WebDAV] segmented download failed, fallback to single stream: $e');
      }
    }

    final response = await _followRedirectGet(
      _baseUrl + _encodeUrlPath(remotePath),
    );
    if (response.statusCode >= 400) {
      throw Exception('WebDAV download error: ${response.statusCode}');
    }

    // content-length 缺失（chunked 响应）时退回调用方提供的 expectedSize，
    // 否则整个下载期间进度回调不触发（弹窗内圈停 0、速率冻结）。
    final totalSize = response.contentLength > 0
        ? response.contentLength
        : (expectedSize ?? 0);
    final file = File(localPath);
    final sink = file.openWrite();
    int downloaded = 0;
    int sinceFlush = 0;

    try {
      await for (final chunk in response) {
        if (isCancelled) break;
        sink.add(chunk);
        downloaded += chunk.length;
        sinceFlush += chunk.length;
        // issue #83：每 4MB await flush 一次做背压。不 flush 时 add() 只进
        // IOSink 内存缓冲，网速快于磁盘时进度到 100% 文件却还没落盘——弹窗关了、
        // 顶部进度条还在跑、目录里迟迟看不到文件（close() 在补排空整个缓冲）。
        // 周期 flush 让缓冲恒 ≤4MB：进度即真实落盘进度，收尾 close 近乎瞬时。
        final downloadFlushThreshold = _useProxy ? 8 * 1024 * 1024 : 4 * 1024 * 1024;
        if (sinceFlush >= downloadFlushThreshold) {
          await sink.flush();
          sinceFlush = 0;
        }
        if (totalSize > 0) {
          onProgress(downloaded / totalSize);
        }
      }
    } finally {
      // IOSink.close() 自身会 flush 后再关闭；有上面的周期 flush，这里最多
      // 排空不足 4MB 的尾巴，不会再出现进度 100% 后卡 10–30 秒。
      await sink.close();
    }
    if (isCancelled) {
      // 取消下载：删除本地未完成的半截文件，避免留下虚假文件。
      try {
        await file.delete();
      } catch (_) {}
      throw Exception('Cancelled');
    }
  }

  @override
  Future<void> downloadRange(
    String remotePath,
    String localPath,
    int startByte,
    int length,
  ) async {
    WebdavDebugLog.log('[Stream] downloadRange $remotePath offset=$startByte len=$length');
    final response = await _followRedirectGet(
      _baseUrl + _encodeUrlPath(remotePath),
      range: 'bytes=$startByte-${startByte + length - 1}',
    );
    // 206 = Partial Content（range 请求成功）；200 = 服务器忽略 Range 返回完整内容
    if (response.statusCode != 206 && response.statusCode != 200) {
      throw Exception('WebDAV downloadRange error: ${response.statusCode}');
    }

    final file = File(localPath);
    final sink = file.openWrite();
    int downloaded = 0;
    try {
      await for (final chunk in response) {
        if (downloaded + chunk.length > length) {
          // 防止服务器返回超出请求范围的数据
          sink.add(chunk.sublist(0, length - downloaded));
          break;
        }
        sink.add(chunk);
        downloaded += chunk.length;
        if (downloaded >= length) break;
      }
    } finally {
      // issue #83：IOSink.close() 自身会 flush 后再关闭，额外的 flush()
      // 等于多一次 fsync（大视频可阻塞 20–30s，进度环已 100% 仍卡住对话框）。
      await sink.close();
    }
  }

  static const String _pendingCleanupPrefsKey = 'webdav_pending_cleanup_v1';

  Future<void> _enqueuePendingCleanup(String normalizedPath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingCleanupPrefsKey) ?? <String>[];
      final entry = '$_baseUrl|$normalizedPath';
      if (!list.contains(entry)) {
        list.add(entry);
        await prefs.setStringList(_pendingCleanupPrefsKey, list);
      }
    } catch (_) {}
  }

  Future<void> _removePendingCleanup(String normalizedPath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingCleanupPrefsKey);
      if (list == null || list.isEmpty) return;
      final entry = '$_baseUrl|$normalizedPath';
      if (list.remove(entry)) {
        await prefs.setStringList(_pendingCleanupPrefsKey, list);
      }
    } catch (_) {}
  }

  Future<void> _flushPendingCleanups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pendingCleanupPrefsKey);
      if (list == null || list.isEmpty) return;
      final prefix = '$_baseUrl|';
      final matching = list.where((e) => e.startsWith(prefix)).toList();
      for (final entry in matching) {
        final remotePath = entry.substring(prefix.length);
        final ok = await _tryDeleteOnce(remotePath);
        if (ok) {
          await _removePendingCleanup(remotePath);
        }
      }
    } catch (_) {}
  }

  Future<bool> _tryDeleteOnce(String normalizedPath) async {
    final targetUrl = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
    final auth = _authHeader();
    HttpClient? cleanupClient;
    try {
      cleanupClient = _createHttpClient();
      final req = await cleanupClient.openUrl('DELETE', targetUrl);
      if (auth.isNotEmpty) {
        req.headers.set('Authorization', auth);
      }
      final resp = await req.close().timeout(const Duration(seconds: 10));
      final code = resp.statusCode;
      WebdavDebugLog.log('[OP] Cleanup DELETE $normalizedPath -> HTTP $code');
      await resp.drain();
      return code == 200 || code == 204 || code == 404;
    } catch (_) {
      return false;
    } finally {
      try {
        cleanupClient?.close(force: true);
      } catch (_) {}
    }
  }

  Future<void> _cleanupAbortedUpload(String remotePath, {int expectedSize = 0}) async {
    var normalizedPath = remotePath;
    if (!normalizedPath.startsWith('/')) {
      normalizedPath = '/$normalizedPath';
    }
    WebdavDebugLog.log('[OP] Cleanup START: $normalizedPath (expectedSize=$expectedSize)');
    await _enqueuePendingCleanup(normalizedPath);

    final delays = <int>[200, 1000, 2500, 4500, 7000, 10000];
    if (expectedSize > 100 * 1024 * 1024) {
      final extraSeconds = ((expectedSize / (15 * 1024 * 1024)).ceil() + 30).clamp(30, 300);
      final extraRounds = (extraSeconds / 5).ceil();
      for (int i = 0; i < extraRounds; i++) {
        delays.add(5000);
      }
    }

    bool cleaned = false;
    for (final delayMs in delays) {
      await Future.delayed(Duration(milliseconds: delayMs));
      final ok = await _tryDeleteOnce(normalizedPath);
      if (ok) {
        cleaned = true;
        break;
      }
    }
    if (cleaned) {
      await _removePendingCleanup(normalizedPath);
    }
    NetworkConnectionsService.onAbortedUploadCleaned?.call();
  }

  @override
  Future<void> uploadFile(
    String localPath,
    String remotePath,
    Function(double progress) onProgress,
  ) async {
    final localFile = File(localPath);
    if (!localFile.existsSync()) {
      throw Exception('Local file not found: $localPath');
    }

    final totalSize = await localFile.length();

    var normalizedPath = remotePath;
    if (!normalizedPath.startsWith('/')) normalizedPath = '/$normalizedPath';
    final url = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
    final request = await _httpClient.openUrl('PUT', url);
    _activeUploadRequests.add(request);
    final auth = _authHeader();
    if (auth.isNotEmpty) {
      request.headers.set('Authorization', auth);
    }
    request.headers.contentLength = totalSize;
    request.headers.contentType = ContentType.binary;

    int uploaded = 0;
    int sinceFlush = 0;
    onProgress(0.0);

    // 用 4MB 大块读取替代 openRead() 默认的 64KB 分块。
    // 更大的块减少 request.add() 调用次数和 TCP 小包数量，提升上传吞吐。
    // flush 间隔也从 512KB 增大到 4MB，与读取块对齐，减少 flush 阻塞打断发送循环。
    const blockSize = 4 * 1024 * 1024;
    final raf = await localFile.open();
    final readBuffer = Uint8List(blockSize);

    try {
      while (true) {
        if (isCancelled) {
          throw Exception('Cancelled');
        }
        final n = await raf.readInto(readBuffer);
        if (n <= 0) break;
        // 仅发送实际读取到的字节（最后一块可能不足 4MB）
        final chunk = n < blockSize ? Uint8List.sublistView(readBuffer, 0, n) : readBuffer;
        request.add(chunk);
        uploaded += n;
        sinceFlush += n;
        // 每 4MB flush 一次，确保数据从 Dart IOSink 内部缓冲区真正发送到
        // 网络 socket。不 flush 时 add() 只写入内存缓冲区，uploaded 以本地
        // SSD 读取速率增长（约 800MB/s），远快于网络发送（约 110MB/s），
        // 导致进度条过早完成、实时速率虚高约 2-7 倍。
        if (sinceFlush >= blockSize) {
          await request.flush();
          sinceFlush = 0;
        }
        if (totalSize > 0) {
          // 限制到 0.95：flush 只保证数据从 Dart 层移到 OS socket 层，
          // TCP 发送缓冲区中仍有部分未真正发出。预留 5% 直到 response
          // 返回才报 100%，避免进度条过早完成。
          onProgress((uploaded / totalSize).clamp(0.0, 0.95));
        }
      }

      if (isCancelled) {
        throw Exception('Cancelled');
      }
      await request.flush();
      final response = await request.close();
      await response.drain();

      if (response.statusCode >= 400) {
        throw Exception('WebDAV upload error: ${response.statusCode}');
      }
      if (totalSize > 0) {
        // OpenList 302 模式下 PUT 返回后服务端仍在异步转存到网盘，PROPFIND 查
        // 大小偶发滞后（返回 0 或旧值）。短暂重试几次再判定，避免并发上传时
        // 误判 size mismatch 而连累整批（用户反馈「传一半就取消」的根因之一）。
        var remoteSize = await getFileSize(normalizedPath);
        for (int attempt = 0;
            attempt < 3 && remoteSize >= 0 && remoteSize != totalSize;
            attempt++) {
          await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
          remoteSize = await getFileSize(normalizedPath);
        }
        WebdavDebugLog.log('[OP] PUT size check $normalizedPath: local=$totalSize, remote=$remoteSize');
        if (remoteSize >= 0 && remoteSize != totalSize) {
          unawaited(_cleanupAbortedUpload(normalizedPath));
          throw Exception('WebDAV upload size mismatch: expected $totalSize, got $remoteSize');
        }
      }
      onProgress(1.0);
    } catch (e) {
      if (isCancelled) {
        // 立即中断底层 socket，停止上传，避免"取消后仍传输十几秒"与挂起连接。
        try {
          request.abort();
        } catch (_) {}
        // 取消上传：删除服务端尚未完成的半截目标文件，避免留下残缺文件。
        // abort 后服务端可能仍在处理写入，同步 delete 常以 409/423 失败——
        // 改为异步延迟重试 DELETE（150ms→6s 退避），清完回调刷新目录。
        unawaited(_cleanupAbortedUpload(normalizedPath));
        throw Exception('Cancelled');
      }
      rethrow;
    } finally {
      await raf.close();
      _activeUploadRequests.remove(request);
    }
  }

  @override
  Future<String?> getStreamUrl(String remotePath) async {
    // issue #83：配置了 SOCKS5 代理的连接一律走本地流式代理（返回 null）。
    // 直连 URL 交给 media_kit/libmpv 后由播放器自己建 TCP —— 它不认识本连接
    // 的 SOCKS5 配置，TailSocks 场景下 100.x 主机仅经 127.0.0.1:1080 可达，
    // 直连必然失败，表现为无限缓冲。本地代理的取流走本客户端（_createHttpClient
    // 已拦截到 SOCKS5），目录/下载/播放同一条通道。
    if (_useProxy) {
      WebdavDebugLog.log('getStreamUrl: SOCKS5 连接 -> null(走本地代理,播放器直连无法过代理)');
      return null;
    }
    // 已通过连接期探测确定走代理（个别 OpenList 302 配置根目录也重定向）
    if (!_supportsDirectStreaming) {
      WebdavDebugLog.log('getStreamUrl: 连接期已判定不支持直连 -> null(走本地代理)');
      return null;
    }
    WebdavDebugLog.log('getStreamUrl 开始 remotePath=$remotePath');

    // OpenList「302 重定向」模式：目录列表(PROPFIND / 根目录 HEAD)正常返回 200，
    // 但【实际文件】GET 时 302 跳转到网盘直链。连接期只对根目录做了探测，会漏判
    // 这种「仅文件重定向」，所以这里对单个文件做重定向探测（见 _resolveStreamTarget）：
    //   · 无重定向（普通 WebDAV / OpenList 本机代理）→ 走下面的直连 URL；
    //   · 有重定向（OpenList 302 模式）→ 返回 null 走本地代理（原因见下方分支注释）。
    try {
      final startUrl = Uri.parse(_baseUrl + _encodeUrlPath(remotePath));
      final auth = _authHeader();
      final target = await _resolveStreamTarget(
        startUrl,
        auth.isEmpty ? null : auth,
      );
      if (target.isRedirect) {
        // 【重要决策】302 模式一律走本地代理，不再把网盘直链交给播放器。
        //
        // 曾尝试「自己跟完重定向，把最终网盘直链交给 media_kit 直连流式」（a850432），
        // 实测失败：直链解析完全成功（302 -> 115 CDN，且 Range 探测返回 206），
        // 但播放器拿到直链后**完全不产生流量**（logcat/日志无取流，通知栏无速率）。
        // 根因是能正常播放的场景（OpenList「本机代理」模式）走的是 **HTTP**
        // （http://192.168.100.1:5244/dav/...），而 302 解析出的网盘直链是
        // **HTTPS**（https://cdnfhnfile.115cdn.net/...）——media_kit/FFmpeg 在
        // Android 上取 https 直链会因 TLS/CA 或防盗链(UA/Referer)校验直接失败，
        // 表现为「点了播放但毫无反应」。
        //
        // 改走本地代理 RemoteStreamingService 后：
        //   · 取流由 Dart 客户端完成（302 下上传/下载/重命名/删除均正常，通道已验证）；
        //   · 播放器只连 http://127.0.0.1:<port>，纯 HTTP，无 TLS/防盗链问题；
        //   · 属于 App 内传输，通知栏速率可见，符合用户预期。
        // 取流走 HttpRangeProxyService：播放器要哪个区间就向远端取哪个区间并
        // 原样透传 206，实现真正的边下边播（开播只等首段缓冲，拖动即时响应）。
        // 启动失败则退回 null，由调用方走 RemoteStreamingService（顺序下载兜底）。
        try {
          final proxyUrl = await HttpRangeProxyService.instance.start(
            this,
            remotePath,
          );
          WebdavDebugLog.log('getStreamUrl -> 走 Range 反代 $proxyUrl');
          return proxyUrl;
        } catch (e) {
          WebdavDebugLog.log('getStreamUrl -> Range 反代启动失败,回退顺序下载代理: $e');
          return null;
        }
      }
    } catch (e) {
      debugPrint('[WebDAV] 单文件重定向探测失败，改走本地代理: $e');
      WebdavDebugLog.log('getStreamUrl -> null(探测异常,走本地代理)');
      return null;
    }

    // WebDAV supports HTTP streaming: construct URL with Basic Auth embedded
    var normalizedPath = remotePath;
    if (!normalizedPath.startsWith('/')) normalizedPath = '/$normalizedPath';
    final url = '$_baseUrl${_encodeUrlPath(normalizedPath)}';
    final auth2 = _authHeader();
    if (auth2.isEmpty) {
      WebdavDebugLog.log(
        'getStreamUrl -> WebDAV 直连(无认证) ${WebdavDebugLog.mask(url)}',
      );
      return url;
    }
    // Embed credentials in URL for media_kit (format: http://user:pass@host:port/path)
    final sanitizedHost = host.trim();
    final cleanHost = sanitizedHost
        .replaceFirst('http://', '')
        .replaceFirst('https://', '')
        .split('/')
        .first;
    // media_kit / libmpv supports HTTP Basic Auth via URL credentials.
    // 2026-12-15：账号/密码必须做 percent 编码。VLC 等外部播放器用严格的
    // RFC 3986 解析 URL，密码里若含 @ : # / % 等字符，未编码会在第一个分隔符
    // 处被截断 → 认证失败 → 音频流播不了（系统内置播放器解析宽松故正常）。
    // libmpv / 系统播放器都会对 userinfo 做 percent-decode，故内置播放零回归。
    final encodedUsername = Uri.encodeComponent(username);
    final encodedPassword = Uri.encodeComponent(password);
    final streamUrl =
        '$protocol://$encodedUsername:$encodedPassword@$cleanHost:$port${_encodeUrlPath(normalizedPath)}';
    WebdavDebugLog.log(
      'getStreamUrl -> WebDAV 直连(带认证) ${WebdavDebugLog.mask(streamUrl)}',
    );
    return streamUrl;
  }

  /// 对单个文件做重定向探测，并在发生重定向时**自己把重定向跟到底**。
  ///
  /// 为什么要自己跟到底（而不是把会跳转的 OpenList URL 交给 media_kit）：
  /// FFmpeg/mpv 跟随跨域 302 时会丢弃 Range 头、还可能把 WebDAV 的
  /// Authorization 带去网盘直链被拒，播放器只能整文件缓冲 —— 表现为
  ///「302 模式下要等视频下载完才能播」。这里解析出最终直链后直接给播放器，
  /// media_kit 对直链发 Range 请求，即可实现真正的边下边播 + 拖动。
  ///
  /// 返回：
  /// - `_StreamTarget.direct()`：无重定向（普通 WebDAV / OpenList 本机代理）；
  /// - `_StreamTarget.redirect(url)`：发生重定向且最终直链支持 Range(206)；
  /// - `_StreamTarget.redirect(null)`：重定向但直链不可用 → 调用方走本地代理。
  Future<_StreamTarget> _resolveStreamTarget(Uri start, String? auth) async {
    final client = _createHttpClient();
    // OpenList 需先向网盘申请临时直链才返回 302，耗时可能数秒，放宽到 15s。
    client.connectionTimeout = const Duration(seconds: 15);
    var sawRedirect = false;
    try {
      var url = start;
      var curAuth = auth;
      WebdavDebugLog.log('探测开始 url=${WebdavDebugLog.mask(start.toString())}');
      for (int i = 0; i <= 5; i++) {
        final req = await client.openUrl('GET', url);
        // 必须关闭自动跟随：否则看不到 3xx，且跨域自动跳转会丢 Range。
        req.followRedirects = false;
        req.maxRedirects = 0;
        if (curAuth != null && curAuth.isNotEmpty) {
          req.headers.set('Authorization', curAuth);
        }
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
        final resp = await req.close();
        final status = resp.statusCode;
        final location = resp.headers.value(HttpHeaders.locationHeader);
        WebdavDebugLog.log(
          'hop=$i url=${WebdavDebugLog.mask(url.toString())} status=$status location=${WebdavDebugLog.mask(location ?? "(none)")}',
        );

        if (status >= 300 && status < 400) {
          try {
            await resp.drain();
          } catch (_) {}
          if (location == null) {
            WebdavDebugLog.log('结果: $status 但无 Location -> 走本地代理');
            return _StreamTarget.redirect(null);
          }
          sawRedirect = true;
          // 跨域跳转：不再携带 Authorization，避免把 WebDAV 凭据泄露给网盘直链
          curAuth = null;
          url = url.resolve(location);
          continue;
        }

        if (status >= 200 && status < 300) {
          // 206 = 直链支持 Range（可拖动/真流式）；200 = 服务器忽略 Range，
          // 播放器只能整文件缓冲，不如交给本地代理。
          // 注意：200 时响应体是【整个文件】，绝不能 drain，否则会把整文件下下来。
          final rangeOk = status == 206;
          if (rangeOk) {
            try {
              await resp.drain();
            } catch (_) {}
          }
          if (!sawRedirect) {
            WebdavDebugLog.log('结果: 无重定向 -> 直连 WebDAV URL');
            return _StreamTarget.direct();
          }
          if (rangeOk) {
            WebdavDebugLog.log(
              '结果: 302 已解析为直链(支持Range) url=${WebdavDebugLog.mask(url.toString())}',
            );
            return _StreamTarget.redirect(url.toString());
          }
          WebdavDebugLog.log('结果: 302 但直链不支持 Range(返回200) -> 走本地代理');
          return _StreamTarget.redirect(null);
        }

        // 其他状态码（4xx/5xx 等）：探测失败，走本地代理
        try {
          await resp.drain();
        } catch (_) {}
        WebdavDebugLog.log('结果: 探测返回 $status -> 走本地代理');
        return _StreamTarget.redirect(null);
      }
      WebdavDebugLog.log('结果: 重定向超过 5 跳 -> 走本地代理');
      return _StreamTarget.redirect(null);
    } catch (e) {
      WebdavDebugLog.log('结果: 探测异常 $e -> 走本地代理');
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<int> getFileSize(String remotePath) async {
    // 之前固定返回 -1，导致本地代理(RemoteStreamingService)只能用 chunked 200
    // （Accept-Ranges: none）响应：进度条不走、拖动进度条卡在"正在缓存"。
    // 这里改为通过 PROPFIND(Depth:0) 读取真实 getcontentlength。
    // 用 PROPFIND 而非 HEAD：OpenList 302 模式下文件的 GET/HEAD 会跳转到网盘直链，
    // 而 PROPFIND 由 OpenList 自身应答（207），既能拿到真实大小又不会触发重定向。
    var normalizedPath = remotePath;
    if (!normalizedPath.startsWith('/')) normalizedPath = '/$normalizedPath';
    try {
      final url = Uri.parse(_baseUrl + _encodeUrlPath(normalizedPath));
      final request = await _httpClient.openUrl('PROPFIND', url);
      request.headers.set('Depth', '0');
      final auth = _authHeader();
      if (auth.isNotEmpty) {
        request.headers.set('Authorization', auth);
      }
      final response = await request.close();
      if (response.statusCode >= 400) {
        WebdavDebugLog.log(
          'getFileSize: PROPFIND 返回 ${response.statusCode} path=$normalizedPath',
        );
        return -1;
      }
      final body = await response.transform(utf8.decoder).join();
      final document = xml.XmlDocument.parse(body);
      final sizeText = document.descendants
          .whereType<xml.XmlElement>()
          .where((el) => el.name.local.toLowerCase() == 'getcontentlength')
          .map((el) => el.innerText.trim())
          .firstWhere((t) => t.isNotEmpty, orElse: () => '');
      if (sizeText.isNotEmpty) {
        return int.tryParse(sizeText) ?? -1;
      }
      WebdavDebugLog.log(
        'getFileSize: 207 响应里没有 getcontentlength path=$normalizedPath',
      );
    } catch (e) {
      debugPrint('[WebDAV] getFileSize 失败: $e');
      WebdavDebugLog.log('getFileSize 异常 path=$normalizedPath: $e');
    }
    return -1;
  }
}
