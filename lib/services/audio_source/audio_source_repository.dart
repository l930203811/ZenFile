import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../preferences_service.dart';
import 'audio_source_engine.dart';
import 'audio_source_plugin.dart';

/// 用户导入的音源脚本仓库。
///
/// 脚本正文以 `<id>.js` 存放于应用文档目录的 `audio_sources/`，
/// 元信息索引存 SharedPreferences；引擎实例由 UI 层持有以保证其隐藏
/// WebView 常驻 widget 树。
class AudioSourceRepository {
  AudioSourceRepository._();
  static final AudioSourceRepository instance = AudioSourceRepository._();

  static const String _dirName = 'audio_sources';
  static const String activeSpecDelimiter = '::';

  Future<Directory> _scriptsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$_dirName');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  List<AudioSourceScript> loadScripts() {
    final scripts = PreferencesService.getAudioSourceScripts()
        .map(AudioSourceScript.fromJson)
        .toList()
      ..sort((a, b) => b.importedAt.compareTo(a.importedAt));
    // 沙箱引擎一次只加载一个脚本，列表勾选框为单选语义。
    // 历史数据中可能多个脚本同时 enabled，收敛为仅保留当前激活的脚本。
    final enabled = scripts.where((s) => s.enabled).toList();
    if (enabled.length > 1) {
      final active = getActiveSpecs();
      final activeId = active.isEmpty
          ? null
          : active.first.split(activeSpecDelimiter).first;
      final kept = enabled.any((s) => s.id == activeId)
          ? activeId
          : enabled.first.id;
      for (var i = 0; i < scripts.length; i++) {
        final s = scripts[i];
        if (s.enabled && s.id != kept) {
          scripts[i] = s.copyWith(enabled: false);
        }
      }
      unawaited(_saveIndex(scripts));
    }
    return scripts;
  }

  Future<void> _saveIndex(List<AudioSourceScript> scripts) async {
    await PreferencesService.saveAudioSourceScripts(
      scripts.map((s) => s.toJson()).toList(),
    );
  }

  Future<String> readCode(AudioSourceScript script) async {
    final dir = await _scriptsDir();
    final file = File('${dir.path}/${script.fileName}');
    if (!file.existsSync()) {
      throw Exception('脚本文件不存在：${script.fileName}');
    }
    return decodeUtf8(file.readAsBytesSync());
  }

  /// 按 UTF-8 解码脚本文本；若字节流存在 UTF-8 BOM 则剥离，
  /// 避免因本地文件编码/剪贴板转码导致的中文乱码。
  static String decodeUtf8(List<int> bytes) {
    var data = bytes;
    if (data.length >= 3 &&
        data[0] == 0xEF &&
        data[1] == 0xBB &&
        data[2] == 0xBF) {
      data = data.sublist(3);
    }
    return utf8.decode(data, allowMalformed: true);
  }

  /// 从在线 URL 下载 JS 脚本并导入（强制 UTF-8 解码，忽略远端 charset 声明，
  /// 避免中文注释/字符串被误按 GBK 等编码解读）。
  Future<AudioSourceScript> importFromUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw Exception('请输入有效的 http(s) 链接');
    }
    final resp = await http.get(uri).timeout(const Duration(seconds: 30));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('下载失败：HTTP ${resp.statusCode}');
    }
    return importScript(decodeUtf8(resp.bodyBytes));
  }

  /// 导入一段 JS 脚本文本，返回保存后的索引条目。
  Future<AudioSourceScript> importScript(
    String code, {
    String? fileName,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) throw Exception('脚本内容为空');
    final meta = AudioSourceMeta.parse(trimmed);
    if (meta.name.isEmpty) {
      throw Exception('脚本缺少 @name 头部注释');
    }
    final dir = await _scriptsDir();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final safeName = '$id.js';
    await File('${dir.path}/$safeName').writeAsString(trimmed);

    final scripts = loadScripts()
        .map((s) => s.copyWith(enabled: false))
        .toList();
    final entry = AudioSourceScript(
      id: id,
      fileName: safeName,
      meta: meta,
      enabled: true,
      importedAt: DateTime.now(),
    );
    scripts.insert(0, entry);
    await _saveIndex(scripts);
    return entry;
  }

  Future<void> deleteScript(String id) async {
    final scripts = loadScripts();
    final target = scripts.where((s) => s.id == id).toList();
    if (target.isEmpty) return;
    final dir = await _scriptsDir();
    for (final s in target) {
      final file = File('${dir.path}/${s.fileName}');
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
    }
    final remaining = scripts.where((s) => s.id != id).toList();
    await _saveIndex(remaining);
    final specs = getActiveSpecs()
        .where((s) => !s.startsWith('$id$activeSpecDelimiter'))
        .toList();
    await setActiveSpecs(specs);
  }

  Future<void> setEnabled(String id, bool enabled) async {
    final scripts = loadScripts()
        .map((s) => s.id == id ? s.copyWith(enabled: enabled) : s)
        .toList();
    await _saveIndex(scripts);
  }

  /// 勾选唯一生效的脚本（其余脚本取消勾选）。
  Future<void> selectOnly(String id) async {
    final scripts = loadScripts()
        .map((s) => s.copyWith(enabled: s.id == id))
        .toList();
    await _saveIndex(scripts);
  }

  /// 当前多选的「脚本 id::源 key」列表。
  List<String> getActiveSpecs() => PreferencesService.getAudioSourceActiveSpecs();

  Future<void> setActiveSpecs(List<String> specs) async {
    await PreferencesService.saveAudioSourceActiveSpecs(specs);
    // 同步旧的单值键，保证向后兼容。
    await PreferencesService.saveAudioSourceActiveSpec(
      specs.isEmpty ? null : specs.first,
    );
  }

  String? getActiveSpec() => PreferencesService.getAudioSourceActiveSpec();

  Future<void> setActiveSpec(String scriptId, String sourceKey) async {
    await setActiveSpecs(['$scriptId$activeSpecDelimiter$sourceKey']);
  }

  /// 加载指定脚本到引擎，返回其声明的源规格。
  Future<List<AudioSourceSpec>> activate(
    AudioSourceEngine engine,
    AudioSourceScript script,
  ) async {
    final code = await readCode(script);
    return engine.load(code, script.meta);
  }
}

/// 演示用音源脚本模板：用公开的无版权测试音频演示 search / musicUrl / lyric
/// 三个 action，方便用户验证插件链路与编写自己的脚本（不含任何第三方曲库）。
const String kExampleAudioSourceScript = r'''
/**
 * @name ZenFile 示例音源
 * @description 使用公开测试音频演示插件接口，可据此编写自己的音源脚本
 * @version 1.0.0
 * @author ZenFile
 */

const { EVENT_NAMES, on, send } = globalThis.lx

const DEMO = [
  { id: '1', title: 'SoundHelix Song 1', artist: 'SoundHelix', album: 'Demo',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3' },
  { id: '2', title: 'SoundHelix Song 2', artist: 'SoundHelix', album: 'Demo',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3' },
  { id: '3', title: 'SoundHelix Song 3', artist: 'SoundHelix', album: 'Demo',
    url: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3' },
]

on(EVENT_NAMES.request, ({ source, action, info }) => {
  switch (action) {
    case 'search': {
      const kw = String(info.keyword || '').toLowerCase()
      const list = DEMO.filter(t =>
        !kw || t.title.toLowerCase().includes(kw) || t.artist.toLowerCase().includes(kw)
      )
      return Promise.resolve(list.map(t => ({
        id: t.id, title: t.title, artist: t.artist, album: t.album,
        source: source, musicInfo: { id: t.id, title: t.title, artist: t.artist },
      })))
    }
    case 'musicUrl': {
      const id = info.musicInfo && info.musicInfo.id
      const found = DEMO.find(t => t.id === id)
      return found ? Promise.resolve(found.url) : Promise.reject(new Error('未找到曲目'))
    }
    case 'lyric': {
      return Promise.resolve({ lyric: '[00:00.00] ZenFile 示例音源\n[00:05.00] 这是演示歌词' })
    }
    default:
      return Promise.resolve(null)
  }
})

send(EVENT_NAMES.inited, {
  sources: {
    demo: {
      name: '示例音源',
      type: 'music',
      actions: ['search', 'musicUrl', 'lyric'],
      qualitys: ['128k'],
    },
  },
})
''';
