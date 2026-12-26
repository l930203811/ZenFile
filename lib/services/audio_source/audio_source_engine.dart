import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

import 'audio_source_plugin.dart';

/// 音源脚本 JS 沙箱引擎。
///
/// 复用项目已有的 [webview_flutter]（无需新增原生依赖），加载一段内联 HTML
/// 提供 `globalThis.lx` 宿主对象，完全遵循洛雪音乐自定义源的事件模型：
///   - `lx.send(EVENT_NAMES.inited, { sources })` 声明支持的源、actions、音质
///   - `lx.on(EVENT_NAMES.request, handler)` 响应 `musicUrl` / `lyric` / `pic` / `search`
///   - `lx.request(url, options, callback)` 由 Dart 侧代发 HTTP（不受跨域限制）
///   - `lx.utils` 提供 md5 / base64 / hex / aes-128-cbc,ecb 等同步工具
///
/// 沙箱只用单个 JavaScriptChannel 与 Dart 通信，不注入任何平台原生接口；
/// 脚本内容由用户自行导入，ZenFile 不内置任何在线曲库。
class AudioSourceEngine {
  /// 控制器在构造时即创建，保证隐藏 WebView 从首帧起就在 widget 树中，
  /// 否则 `onPageFinished` 不会触发，加载会一直等待。
  final WebViewController _controller;
  final Map<String, Completer<dynamic>> _callWaiters = {};
  int _seq = 0;

  final List<AudioSourceSpec> _specs = [];
  List<AudioSourceSpec> get specs => List.unmodifiable(_specs);

  AudioSourceMeta _meta = const AudioSourceMeta(name: '');
  AudioSourceMeta get meta => _meta;

  bool _ready = false;
  bool get isReady => _ready;

  Completer<void>? _pageLoaded;
  Completer<List<AudioSourceSpec>>? _inited;

  AudioSourceEngine() : _controller = WebViewController() {
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('ZenFileLx',
          onMessageReceived: (JavaScriptMessage message) {
        unawaited(_onJsMessage(message.message));
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (!(_pageLoaded?.isCompleted ?? true)) {
            _pageLoaded?.complete();
          }
        },
      ))
      ..loadHtmlString(_bridgeHtml);
  }

  /// 供页面挂载的隐藏 WebView 视图；引擎存活期间它必须在 widget 树中。
  Widget get sandboxView => WebViewWidget(controller: _controller);

  /// 加载脚本文本并等待其 `inited` 事件。
  ///
  /// 每次加载都重载一次干净的 bridge 页面（清掉旧脚本的全局状态与监听），
  /// 返回脚本声明的源列表；初始化失败抛 [Exception]（含原因）。
  Future<List<AudioSourceSpec>> load(String code, AudioSourceMeta meta) async {
    _meta = meta;
    _ready = false;
    _specs.clear();
    for (final c in _callWaiters.values) {
      if (!c.isCompleted) c.completeError(Exception('音源已切换'));
    }
    _callWaiters.clear();
    _pageLoaded = Completer<void>();
    _inited = Completer<List<AudioSourceSpec>>();

    await _controller.loadHtmlString(_bridgeHtml);
    await _pageLoaded!.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => throw Exception('沙箱加载超时'),
    );

    try {
      // 脚本体积可达数十 KB 且含中文注释/字符串，若直接拼进 JS 字符串字面量
      // 交给 WebView evaluateJavascript，中文会在 Dart→原生→JS 链路中被按
      // 系统编码误解码（典型症状：卡片名乱码、eval 抛语法错）。统一转 Base64
      // 纯 ASCII 注入，在 JS 侧解码回 UTF-8 再 eval，彻底规避编码与转义问题。
      final codeB64 = base64Encode(utf8.encode(code));
      final metaB64 = base64Encode(utf8.encode(jsonEncode(meta.toJson())));
      await _controller.runJavaScript(
        'window.__lxRunScript("$codeB64", "$metaB64");',
      );
    } catch (e) {
      if (!(_inited?.isCompleted ?? true)) {
        _inited?.completeError(e);
      }
      rethrow;
    }

    final specs = await _inited!.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () => throw Exception('脚本初始化超时（未发送 inited 事件）'),
    );
    _specs
      ..clear()
      ..addAll(specs);
    _ready = true;
    return specs;
  }

  /// 调用脚本注册的 `EVENT_NAMES.request` handler。
  Future<dynamic> call({
    required String source,
    required String action,
    required Map<String, dynamic> info,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (!_ready) {
      throw Exception('音源脚本未就绪');
    }
    final callId = 'c${++_seq}';
    final completer = Completer<dynamic>();
    _callWaiters[callId] = completer;

    // 与脚本文本同理：payload 可能含中文关键词，直接拼进 JS 字符串字面量
    // 会在 Android WebView 链路中被按系统编码误解码，导致 JS 侧解析/执行失败、
    // callResult 永不回传而表现为「音源响应超时」。统一 Base64 纯 ASCII 注入。
    final payloadB64 = base64Encode(
      utf8.encode(jsonEncode({'source': source, 'action': action, 'info': info})),
    );
    unawaited(_controller.runJavaScript(
      'window.__lxCall(${jsonEncode(callId)}, "request", "$payloadB64");',
    ));

    try {
      return await completer.future.timeout(timeout, onTimeout: () {
        _callWaiters.remove(callId);
        throw Exception('音源响应超时（$action）');
      });
    } catch (_) {
      _callWaiters.remove(callId);
      rethrow;
    }
  }

  Future<String> musicUrl({
    required String source,
    required Map<String, dynamic> musicInfo,
    String? quality,
  }) async {
    final res = await call(
      source: source,
      action: 'musicUrl',
      info: {'type': quality, 'musicInfo': musicInfo},
    );
    if (res == null) throw Exception('音源未返回播放地址');
    final url = res.toString().trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      throw Exception('音源返回了无效的播放地址');
    }
    return url;
  }

  /// 搜索：扩展 action，脚本返回曲目数组（兼容洛雪标准脚本的 `musicInfo` 结构）。
  Future<List<OnlineAudioTrack>> search({
    required String source,
    required String keyword,
    int page = 1,
  }) async {
    final res = await call(
      source: source,
      action: 'search',
      info: {'keyword': keyword, 'page': page},
      timeout: const Duration(seconds: 45),
    );
    if (res is! List) return const [];
    final out = <OnlineAudioTrack>[];
    for (final item in res) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        final track = OnlineAudioTrack.fromJson({
          ...map,
          'sourceKey': map['sourceKey'] ?? map['source'] ?? source,
        });
        if (track.title.isNotEmpty) out.add(track);
      }
    }
    return out;
  }

  Future<String?> lyric({
    required String source,
    required Map<String, dynamic> musicInfo,
  }) async {
    try {
      final res = await call(
        source: source,
        action: 'lyric',
        info: {'musicInfo': musicInfo},
        timeout: const Duration(seconds: 15),
      );
      if (res == null) return null;
      if (res is Map) {
        final map = Map<String, dynamic>.from(res);
        return (map['lyric'] ?? map['lrc'] ?? map['lryic'])?.toString();
      }
      return res.toString();
    } catch (_) {
      return null;
    }
  }

  Future<String?> pic({
    required String source,
    required Map<String, dynamic> musicInfo,
  }) async {
    try {
      final res = await call(
        source: source,
        action: 'pic',
        info: {'musicInfo': musicInfo},
        timeout: const Duration(seconds: 15),
      );
      if (res == null) return null;
      final url = res.toString().trim();
      return url.startsWith('http') ? url : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onJsMessage(String raw) async {
    dynamic msg;
    try {
      msg = jsonDecode(raw);
    } catch (_) {
      return;
    }
    if (msg is! Map<String, dynamic>) return;
    final type = msg['type']?.toString() ?? '';

    if (type == 'inited') {
      final sources = (msg['sources'] as Map<String, dynamic>?) ?? const {};
      final parsed = <AudioSourceSpec>[];
      sources.forEach((key, value) {
        if (value is Map) {
          final m = Map<String, dynamic>.from(value);
          parsed.add(AudioSourceSpec(
            key: key,
            name: (m['name'] ?? key).toString(),
            type: (m['type'] ?? 'music').toString(),
            actions: (m['actions'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                const [],
            qualitys: (m['qualitys'] as List<dynamic>?)
                    ?.map((e) => e.toString())
                    .toList() ??
                const [],
          ));
        }
      });
      if (!(_inited?.isCompleted ?? true)) {
        _inited?.complete(parsed);
      }
      return;
    }

    if (type == 'callResult') {
      final id = msg['id']?.toString() ?? '';
      final completer = _callWaiters.remove(id);
      if (completer == null || completer.isCompleted) return;
      if (msg['ok'] == true) {
        completer.complete(msg['result']);
      } else {
        completer.completeError(
          Exception(msg['error']?.toString() ?? '音源调用失败'),
        );
      }
      return;
    }

    if (type == 'http') {
      final id = msg['id']?.toString() ?? '';
      final args = (msg['args'] as Map<String, dynamic>?) ?? const {};
      final result = await _doHttp(args);
      // HTTP 响应体常含中文歌名/歌词，同样必须 Base64 纯 ASCII 注入，
      // 否则脚本侧 JSON.parse 会失败，回调链中断造成请求方超时。
      final dataB64 = base64Encode(utf8.encode(jsonEncode(result['data'])));
      final cb = 'window.__lxHttpResult(${jsonEncode(id)}, ${jsonEncode(result['ok'])}, "$dataB64");';
      try {
        await _controller.runJavaScript(cb);
      } catch (_) {}
      return;
    }

    if (type == 'initError') {
      if (!(_inited?.isCompleted ?? true)) {
        _inited?.completeError(
          Exception('脚本初始化失败：${msg['error']?.toString() ?? '未知错误'}'),
        );
      }
      return;
    }

    if (type == 'updateAlert') {
      debugPrint('[AudioSource] updateAlert: ${msg['log']}');
    }
  }

  /// 代脚本发 HTTP 请求（不受 WebView 跨域限制）。
  Future<Map<String, dynamic>> _doHttp(Map<String, dynamic> args) async {
    final url = args['url']?.toString() ?? '';
    final options = (args['options'] as Map<String, dynamic>?) ?? const {};
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return {'ok': false, 'data': 'invalid url'};
    }
    try {
      final method = (options['method'] as String?)?.toUpperCase() ?? 'GET';
      final headers = <String, String>{};
      (options['headers'] as Map<String, dynamic>?)?.forEach((k, v) {
        headers[k] = v.toString();
      });
      final timeoutMs = (options['timeout'] is num)
          ? (options['timeout'] as num).toInt()
          : 15000;
      final client = http.Client();
      final reqTimeout = Duration(milliseconds: timeoutMs.clamp(1000, 60000));
      http.Request req;
      try {
        var uri = Uri.parse(url);
        // 兼容洛雪脚本的 options.query 参数
        final query = options['query'];
        if (query is Map && query.isNotEmpty) {
          final merged = Map<String, String>.from(uri.queryParameters);
          query.forEach((k, v) => merged[k.toString()] = v.toString());
          uri = uri.replace(queryParameters: merged);
        }
        req = http.Request(method, uri);
        req.headers.addAll(headers);
        final form = options['form'];
        final body = options['body'];
        if (form is Map) {
          final pairs = form.entries
              .map((e) => MapEntry(e.key.toString(), e.value.toString()));
          req.body = Uri(queryParameters: {
            for (final p in pairs) p.key: p.value,
          }).query;
          req.headers.putIfAbsent(
            'content-type',
            () => 'application/x-www-form-urlencoded',
          );
        } else if (body != null) {
          if (body is Map || body is List) {
            req.body = jsonEncode(body);
            req.headers.putIfAbsent('content-type', () => 'application/json');
          } else {
            req.body = body.toString();
          }
        }
        final streamed = await client.send(req).timeout(reqTimeout);
        final response = await http.Response.fromStream(streamed).timeout(reqTimeout);
        final bytes = response.bodyBytes;
        final resp = <String, dynamic>{
          'statusCode': response.statusCode,
          'headers': response.headers,
          'body': utf8.decode(bytes, allowMalformed: true),
          'bodyBase64': base64Encode(bytes),
        };
        return {'ok': true, 'data': resp};
      } finally {
        client.close();
      }
    } catch (e) {
      return {'ok': false, 'data': e.toString()};
    }
  }

  void dispose() {
    for (final c in _callWaiters.values) {
      if (!c.isCompleted) c.completeError(Exception('引擎已释放'));
    }
    _callWaiters.clear();
    _specs.clear();
    _ready = false;
    if (!(_pageLoaded?.isCompleted ?? true)) {
      _pageLoaded?.completeError(Exception('引擎已释放'));
    }
    if (!(_inited?.isCompleted ?? true)) {
      _inited?.completeError(Exception('引擎已释放'));
    }
    _pageLoaded = null;
    _inited = null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 内联 JS 沙箱桥：构建 `globalThis.lx`，通过 ZenFileLx 通道与 Dart 交互。
// ─────────────────────────────────────────────────────────────────────────────
const String _bridgeHtml = r'''<!doctype html><html><head><meta charset="utf-8"></head><body>
<script>
(function () {
  'use strict';
  const CHANNEL = globalThis.ZenFileLx;
  const EVENT_NAMES = { inited: 'inited', request: 'request', updateAlert: 'updateAlert' };
  const listeners = Object.create(null);
  let seq = 0;
  const pending = Object.create(null);

  function post(obj) { CHANNEL.postMessage(JSON.stringify(obj)); }

  // ── 同步工具（洛雪 lx.utils 子集，纯 JS 实现） ──
  function utf8Bytes(s) {
    const out = [];
    for (let i = 0; i < s.length; i++) {
      let c = s.charCodeAt(i);
      if (c < 0x80) out.push(c);
      else if (c < 0x800) out.push(0xc0 | (c >> 6), 0x80 | (c & 0x3f));
      else if (c >= 0xd800 && c <= 0xdbff && i + 1 < s.length) {
        const c2 = s.charCodeAt(++i);
        const cp = 0x10000 + (((c & 0x3ff) << 10) | (c2 & 0x3ff));
        out.push(0xf0 | (cp >> 18), 0x80 | ((cp >> 12) & 0x3f), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f));
      } else out.push(0xe0 | (c >> 12), 0x80 | ((c >> 6) & 0x3f), 0x80 | (c & 0x3f));
    }
    return new Uint8Array(out);
  }
  function bytesToUtf8(b) {
    let s = '';
    for (let i = 0; i < b.length; i++) s += String.fromCharCode(b[i]);
    try { return decodeURIComponent(escape(s)); } catch (e) { return s; }
  }
  function toBytes(input, fmt) {
    if (input instanceof Uint8Array) return input;
    if (Array.isArray(input)) return new Uint8Array(input);
    const s = String(input == null ? '' : input);
    const f = (fmt || 'utf8').toLowerCase();
    if (f === 'hex') {
      const clean = s.replace(/[^0-9a-f]/gi, '');
      const out = new Uint8Array(Math.floor(clean.length / 2));
      for (let i = 0; i < out.length; i++) out[i] = parseInt(clean.substr(i * 2, 2), 16);
      return out;
    }
    if (f === 'base64') {
      const bin = atob(s.replace(/\s/g, ''));
      const out = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
      return out;
    }
    return utf8Bytes(s);
  }
  function bytesToStr(b, fmt) {
    const f = (fmt || 'utf8').toLowerCase();
    const arr = b instanceof Uint8Array ? b : toBytes(b, 'utf8');
    if (f === 'hex') return Array.from(arr, x => x.toString(16).padStart(2, '0')).join('');
    if (f === 'base64') {
      let s = '';
      for (let i = 0; i < arr.length; i++) s += String.fromCharCode(arr[i]);
      return btoa(s);
    }
    return bytesToUtf8(arr);
  }
  function md5(str) {
    const bytes = utf8Bytes(String(str == null ? '' : str));
    const len = bytes.length;
    const total = Math.ceil((len + 9) / 64) * 64;
    const msg = new Uint8Array(total);
    msg.set(bytes);
    msg[len] = 0x80;
    const bitLen = len * 8;
    const hi = Math.floor(bitLen / 4294967296);
    const lo = bitLen >>> 0;
    msg[total - 8] = lo & 0xff; msg[total - 7] = (lo >>> 8) & 0xff;
    msg[total - 6] = (lo >>> 16) & 0xff; msg[total - 5] = (lo >>> 24) & 0xff;
    msg[total - 4] = hi & 0xff; msg[total - 3] = (hi >>> 8) & 0xff;
    msg[total - 2] = (hi >>> 16) & 0xff; msg[total - 1] = (hi >>> 24) & 0xff;
    const S = [7,12,17,22,7,12,17,22,7,12,17,22,7,12,17,22,
               5,9,14,20,5,9,14,20,5,9,14,20,5,9,14,20,
               4,11,16,23,4,11,16,23,4,11,16,23,4,11,16,23,
               6,10,15,21,6,10,15,21,6,10,15,21,6,10,15,21];
    const K = [];
    for (let i = 0; i < 64; i++) K[i] = Math.floor(Math.abs(Math.sin(i + 1)) * 4294967296) >>> 0;
    let a0 = 0x67452301, b0 = 0xefcdab89, c0 = 0x98badcfe, d0 = 0x10325476;
    for (let off = 0; off < total; off += 64) {
      const M = [];
      for (let j = 0; j < 16; j++) M[j] = msg[off + j*4] | (msg[off + j*4 + 1] << 8) | (msg[off + j*4 + 2] << 16) | (msg[off + j*4 + 3] << 24);
      let A = a0, B = b0, C = c0, D = d0;
      for (let i = 0; i < 64; i++) {
        let F, g;
        if (i < 16) { F = (B & C) | (~B & D); g = i; }
        else if (i < 32) { F = (D & B) | (~D & C); g = (5*i + 1) % 16; }
        else if (i < 48) { F = B ^ C ^ D; g = (3*i + 5) % 16; }
        else { F = C ^ (B | ~D); g = (7*i) % 16; }
        const t = (A + F + K[i] + M[g]) >>> 0;
        const rot = ((t << S[i]) | (t >>> (32 - S[i]))) >>> 0;
        A = D; D = C; C = B; B = (B + rot) >>> 0;
      }
      a0 = (a0 + A) >>> 0; b0 = (b0 + B) >>> 0; c0 = (c0 + C) >>> 0; d0 = (d0 + D) >>> 0;
    }
    const hex = v => { let s = ''; for (let j = 0; j < 4; j++) s += ((v >>> (j*8)) & 0xff).toString(16).padStart(2, '0'); return s; };
    return hex(a0) + hex(b0) + hex(c0) + hex(d0);
  }
  function randomBytes(size) {
    const out = new Uint8Array(size);
    crypto.getRandomValues(out);
    return out;
  }
  // AES-128（CBC / ECB，PKCS7）
  function gfMul(a, b) {
    let p = 0;
    for (let i = 0; i < 8; i++) { if (b & 1) p ^= a; const hi = a & 0x80; a = (a << 1) & 0xff; if (hi) a ^= 0x1b; b >>= 1; }
    return p;
  }
  function gfInv(a) { if (!a) return 0; for (let i = 1; i < 256; i++) if (gfMul(a, i) === 1) return i; return 0; }
  function rotl(x, n) { return ((x << n) | (x >>> (8 - n))) & 0xff; }
  const SBOX = new Uint8Array(256);
  for (let i = 0; i < 256; i++) { const x = gfInv(i); SBOX[i] = (x ^ rotl(x,1) ^ rotl(x,2) ^ rotl(x,3) ^ rotl(x,4) ^ 0x63) & 0xff; }
  const RCON = [0x01,0x02,0x04,0x08,0x10,0x20,0x40,0x80,0x1b,0x36];
  function expandKey(key) {
    const w = [];
    for (let i = 0; i < 4; i++) w.push([key[4*i],key[4*i+1],key[4*i+2],key[4*i+3]]);
    for (let i = 4; i < 44; i++) {
      let t = w[i-1].slice();
      if (i % 4 === 0) {
        t = [SBOX[t[1]] ^ RCON[i/4-1], SBOX[t[2]], SBOX[t[3]], SBOX[t[0]]];
      }
      w.push(w[i-4].map((v, j) => v ^ t[j]));
    }
    return w;
  }
  function encryptBlock(block, w) {
    let s = [];
    for (let i = 0; i < 16; i++) s.push(block[i] ^ w[i >> 2][i % 4]);
    for (let r = 1; r <= 10; r++) {
      s = s.map(v => SBOX[v]);
      const shifted = [s[0],s[5],s[10],s[15], s[4],s[9],s[14],s[3], s[8],s[13],s[2],s[7], s[12],s[1],s[6],s[11]];
      if (r < 10) {
        for (let c = 0; c < 4; c++) {
          const i = c*4, a = shifted[i], b = shifted[i+1], d = shifted[i+2], e = shifted[i+3];
          const x = a ^ b ^ d ^ e;
          shifted[i] = a ^ x ^ gfMul(a ^ b, 2);
          shifted[i+1] = b ^ x ^ gfMul(b ^ d, 2);
          shifted[i+2] = d ^ x ^ gfMul(d ^ e, 2);
          shifted[i+3] = e ^ x ^ gfMul(e ^ a, 2);
        }
      }
      s = shifted.map((v, i) => v ^ w[r*4 + (i >> 2)][i % 4]);
    }
    return s;
  }
  function aesEncrypt(buffer, mode, key, iv) {
    const data = toBytes(buffer, 'utf8');
    const k = toBytes(key, 'utf8');
    const w = expandKey(k);
    const cbc = String(mode || '').toLowerCase().indexOf('cbc') >= 0;
    const ivBytes = iv ? toBytes(iv, 'utf8') : new Uint8Array(16);
    let prev = new Uint8Array(16); prev.set(ivBytes.subarray(0, 16));
    const pad = 16 - (data.length % 16);
    const input = new Uint8Array(data.length + pad);
    input.set(data); for (let i = data.length; i < input.length; i++) input[i] = pad;
    const out = new Uint8Array(input.length);
    for (let off = 0; off < input.length; off += 16) {
      const blk = new Uint8Array(16);
      for (let i = 0; i < 16; i++) blk[i] = input[off + i] ^ (cbc ? prev[i] : 0);
      const enc = encryptBlock(blk, w);
      out.set(enc, off);
      if (cbc) prev = new Uint8Array(enc);
    }
    return out;
  }

  function lxRequest(url, options, callback) {
    const id = 'h' + (++seq);
    pending[id] = callback;
    post({ type: 'http', id: id, args: { url: url, options: options || {} } });
    return function cancel() { delete pending[id]; };
  }
  globalThis.__lxHttpResult = function (id, ok, dataB64) {
    const cb = pending[id];
    if (!cb) return;
    delete pending[id];
    let data = null;
    try { data = JSON.parse(bytesToUtf8(toBytes(dataB64 || '', 'base64'))); } catch (e) {}
    if (!ok) cb(String(data), null);
    else {
      const resp = Object.assign({}, data);
      resp.body = data.body;
      try { resp.buffer = toBytes(data.bodyBase64 || '', 'base64'); } catch (e) {}
      cb(null, resp);
    }
  };

  globalThis.lx = {
    version: '1.0.0',
    env: 'mobile',
    currentScriptInfo: {},
    EVENT_NAMES: EVENT_NAMES,
    on: function (event, handler) {
      (listeners[event] || (listeners[event] = [])).push(handler);
    },
    send: function (event, datas) {
      if (event === EVENT_NAMES.inited) {
        post({ type: 'inited', sources: (datas && datas.sources) || {} });
      } else if (event === EVENT_NAMES.updateAlert) {
        post({ type: 'updateAlert', log: datas && datas.log, updateUrl: datas && datas.updateUrl });
      }
    },
    request: lxRequest,
    utils: {
      buffer: {
        from: function (s, fmt) { return toBytes(s, fmt); },
        bufToString: function (b, fmt) { return bytesToStr(b, fmt); },
      },
      crypto: {
        md5: md5,
        randomBytes: randomBytes,
        aesEncrypt: aesEncrypt,
      },
      zlib: { inflate: null, deflate: null },
    },
  };

  globalThis.__lxCall = function (callId, event, payloadB64) {
    const hs = listeners[event] || [];
    let payload;
    try { payload = JSON.parse(bytesToUtf8(toBytes(payloadB64 || '', 'base64'))); }
    catch (e) { payload = {}; }
    Promise.all(hs.map(h => Promise.resolve().then(() => h(payload))))
      .then(results => {
        post({ type: 'callResult', id: callId, ok: true, result: results.length ? results[0] : null });
      })
      .catch(err => {
        post({ type: 'callResult', id: callId, ok: false, error: String(err && err.message || err) });
      });
  };

  globalThis.__lxRunScript = function (codeB64, metaB64) {
    try {
      const code = bytesToUtf8(toBytes(codeB64 || '', 'base64'));
      const info = JSON.parse(bytesToUtf8(toBytes(metaB64 || '', 'base64')));
      globalThis.lx.currentScriptInfo = info || {};
      (0, eval)(code);
    } catch (e) {
      post({ type: 'initError', error: String((e && e.stack) || (e && e.message) || e) });
    }
  };
})();
</script></body></html>''';
