import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../services/audio_source/audio_source_engine.dart';
import '../../../services/audio_source/audio_source_plugin.dart';
import '../../../services/audio_source/audio_source_repository.dart';
import '../../../services/preferences_service.dart';
import '../internal_file_picker_screen.dart';

/// 音源插件管理页（脚本导入 / 勾选生效脚本 / 激活音源 / 下载路径设置）。
///
/// 在线搜索已迁移至播放器页底部弹窗（audio_source_search_sheet.dart）。
/// 引擎的隐藏 WebView 常驻本页 widget 树；脚本由用户导入并负责合法性，
/// ZenFile 不内置任何第三方在线曲库。
class AudioSourceScreen extends StatefulWidget {
  const AudioSourceScreen({super.key});

  @override
  State<AudioSourceScreen> createState() => _AudioSourceScreenState();
}

class _AudioSourceScreenState extends State<AudioSourceScreen> {
  AudioSourceEngine _engine = AudioSourceEngine();

  /// 释放并重建引擎：dispose 后的 WebView 控制器不可复用，
  /// 重新启用 / 切换脚本时必须换新引擎再激活。
  void _recreateEngine() {
    _engine.dispose();
    _engine = AudioSourceEngine();
  }

  List<AudioSourceScript> _scripts = [];
  String? _activeScriptId;
  List<String> _activeSourceKeys = [];
  List<AudioSourceSpec> _specs = [];
  bool _initializing = false;
  String? _error;

  // 下载保存目录（持久化，默认 /storage/emulated/0/Music）。
  late String _downloadDir = PreferencesService.getAudioSourceDownloadDir();

  @override
  void initState() {
    super.initState();
    _scripts = AudioSourceRepository.instance.loadScripts();
    _downloadDir = PreferencesService.getAudioSourceDownloadDir();
    _restoreActiveSource();
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  Future<void> _restoreActiveSource() async {
    final repo = AudioSourceRepository.instance;
    final active = repo.getActiveSpecs();
    for (final entry in active) {
      final parts = entry.split(AudioSourceRepository.activeSpecDelimiter);
      if (parts.length != 2) continue;
      final script = _scripts.where((s) => s.id == parts[0] && s.enabled).toList();
      if (script.isEmpty) continue;
      await _activate(script.first, preferredKeys: active, silent: true);
      return;
    }
    // 有勾选脚本但激活记录为空（例如历史数据收敛后）：激活勾选的脚本。
    final checked = _scripts.where((s) => s.enabled).toList();
    if (checked.isNotEmpty) {
      await _activate(checked.first, preferredKeys: active, silent: true);
    }
  }

  /// 激活脚本到沙箱引擎；从 [preferredKeys] 恢复该脚本下已多选的源。
  Future<void> _activate(
    AudioSourceScript script, {
    List<String>? preferredKeys,
    bool silent = false,
  }) async {
    if (!silent) {
      setState(() {
        _initializing = true;
        _error = null;
      });
    }
    try {
      final specs = await AudioSourceRepository.instance.activate(_engine, script);
      if (specs.isEmpty) {
        throw Exception('脚本未声明任何音源（inited.sources 为空）');
      }
      final wanted = (preferredKeys ?? const <String>[])
          .map((e) => e.split(AudioSourceRepository.activeSpecDelimiter))
          .where((p) =>
              p.length == 2 &&
              p[0] == script.id &&
              specs.any((s) => s.key == p[1]))
          .map((p) => p[1])
          .toList();
      final keys = wanted.isNotEmpty ? wanted : [specs.first.key];
      await _saveActiveKeys(script.id, keys);
      if (mounted) {
        setState(() {
          _activeScriptId = script.id;
          _activeSourceKeys = keys;
          _specs = specs;
          _initializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _activeScriptId = null;
          _activeSourceKeys = [];
          _specs = [];
          if (!silent) _error = e.toString();
        });
      }
    }
  }

  Future<void> _saveActiveKeys(String scriptId, List<String> keys) async {
    await AudioSourceRepository.instance.setActiveSpecs(
      keys
          .map((k) =>
              '$scriptId${AudioSourceRepository.activeSpecDelimiter}$k')
          .toList(),
    );
  }

  Future<void> _toggleSource(AudioSourceSpec spec, bool selected) async {
    final scriptId = _activeScriptId;
    if (scriptId == null) return;
    List<String> keys;
    if (selected) {
      if (_activeSourceKeys.contains(spec.key)) return;
      keys = [..._activeSourceKeys, spec.key];
    } else {
      if (_activeSourceKeys.length <= 1) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(L10n.of(context).audioSourceNeedSource)),
          );
        }
        return;
      }
      keys = _activeSourceKeys.where((k) => k != spec.key).toList();
    }
    setState(() => _activeSourceKeys = keys);
    await _saveActiveKeys(scriptId, keys);
  }

  /// 勾选 / 取消勾选脚本（单选语义：勾选即切换并激活，取消则清空当前激活）。
  Future<void> _toggleScriptSelected(
    AudioSourceScript script,
    bool selected,
  ) async {
    if (_initializing) return;
    final repo = AudioSourceRepository.instance;
    if (selected) {
      await repo.selectOnly(script.id);
      if (mounted) {
        setState(() => _scripts = repo.loadScripts());
      }
      // 切换脚本时重建引擎，保证干净的沙箱并恢复该脚本此前多选的音源。
      _recreateEngine();
      await _activate(script, preferredKeys: repo.getActiveSpecs());
    } else {
      if (script.id != _activeScriptId) return;
      await repo.setEnabled(script.id, false);
      final rest = repo
          .getActiveSpecs()
          .where((s) =>
              !s.startsWith('${script.id}${AudioSourceRepository.activeSpecDelimiter}'))
          .toList();
      await repo.setActiveSpecs(rest);
      _recreateEngine();
      if (mounted) {
        setState(() {
          _scripts = repo.loadScripts();
          _activeScriptId = null;
          _activeSourceKeys = [];
          _specs = [];
        });
      }
    }
  }

  Future<void> _importCode(String code) async {
    try {
      setState(() {
        _initializing = true;
        _error = null;
      });
      final script = await AudioSourceRepository.instance.importScript(code);
      setState(() => _scripts = AudioSourceRepository.instance.loadScripts());
      await _activate(script);
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _importFromFile() async {
    try {
      final res = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['js'],
        withData: false,
      );
      final path = res?.files.single.path;
      if (path == null) return;
      final bytes = await File(path).readAsBytes();
      final code = AudioSourceRepository.decodeUtf8(bytes);
      await _importCode(code);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  /// 在线导入：输入音源脚本 URL，下载后按 UTF-8 解码导入并激活。
  Future<void> _importFromUrl() async {
    final controller = TextEditingController();
    final l10n = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.audioSourceImportUrlTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 3,
            minLines: 1,
            keyboardType: TextInputType.url,
            autofocus: true,
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: l10n.audioSourceImportUrlHint,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.ui_confirm),
          ),
        ],
      ),
    );
    final url = controller.text.trim();
    controller.dispose();
    if (ok != true || url.isEmpty) return;
    try {
      setState(() {
        _initializing = true;
        _error = null;
      });
      final script =
          await AudioSourceRepository.instance.importFromUrl(url);
      if (!mounted) return;
      setState(() => _scripts = AudioSourceRepository.instance.loadScripts());
      await _activate(script);
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _showPasteDialog() async {
    final controller = TextEditingController();
    final l10n = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.audioSourcePasteTitle),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 12,
            minLines: 6,
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: l10n.audioSourcePasteHint,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.ui_confirm),
          ),
        ],
      ),
    );
    if (ok == true && controller.text.trim().isNotEmpty) {
      await _importCode(controller.text);
    }
    controller.dispose();
  }

  Future<void> _showGuideDialog() async {
    final l10n = L10n.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.audioSourceGuide),
        content: SingleChildScrollView(
          child: Text(
            l10n.audioSourceGuideBody,
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              unawaited(_importCode(kExampleAudioSourceScript));
            },
            child: Text(l10n.audioSourceLoadExample),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.ui_cancel),
          ),
        ],
      ),
    );
  }

  /// 选择并持久化下载保存目录（复用应用内目录选择器，不弹出系统文件选择器）。
  Future<void> _chooseDownloadDir() async {
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: '/storage/emulated/0',
      pickDirectory: true,
      initialPath: _downloadDir,
    );
    final dir = picked?.isNotEmpty == true ? picked!.first : null;
    if (dir == null || !mounted) return;
    setState(() => _downloadDir = dir);
    await PreferencesService.saveAudioSourceDownloadDir(dir);
  }

  /// 恢复默认下载目录（/storage/emulated/0/Music）。
  Future<void> _resetDownloadDir() async {
    setState(() =>
        _downloadDir = PreferencesService.kDefaultAudioSourceDownloadDir);
    await PreferencesService.saveAudioSourceDownloadDir(null);
  }

  Widget _buildSourcesTab(L10n l10n, ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 合规与能力说明
        Card(
          elevation: 0,
          color: cs.surfaceContainerHighest.withAlpha(90),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              l10n.audioSourceGuideBody,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _importFromUrl,
              icon: const Icon(Icons.link, size: 18),
              label: Text(l10n.audioSourceImportUrl),
            ),
            OutlinedButton.icon(
              onPressed: _importFromFile,
              icon: const Icon(Icons.upload_file, size: 18),
              label: Text(l10n.audioSourceImportFile),
            ),
            OutlinedButton.icon(
              onPressed: _showPasteDialog,
              icon: const Icon(Icons.code, size: 18),
              label: Text(l10n.audioSourceImportPaste),
            ),
            OutlinedButton.icon(
              onPressed: _showGuideDialog,
              icon: const Icon(Icons.help_outline, size: 18),
              label: Text(l10n.audioSourceGuide),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_scripts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text(
                l10n.audioSourceNoScripts,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ..._scripts.map((script) {
            final checked = script.enabled;
            return Card(
              elevation: 0,
              color: checked
                  ? cs.primaryContainer.withAlpha(110)
                  : cs.surfaceContainerHighest.withAlpha(70),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: CheckboxListTile(
                value: checked,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: _initializing
                    ? null
                    : (v) => _toggleScriptSelected(script, v ?? false),
                contentPadding: const EdgeInsets.only(left: 8, right: 4),
                title: Text(
                  script.meta.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  [
                    if (script.meta.version.isNotEmpty) 'v${script.meta.version}',
                    if (script.meta.author.isNotEmpty) script.meta.author,
                    script.meta.description,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                isThreeLine: false,
                secondary: IconButton(
                  tooltip: L10n.of(context).ui_delete,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () async {
                    await AudioSourceRepository.instance
                        .deleteScript(script.id);
                    if (script.id == _activeScriptId) {
                      _recreateEngine();
                      setState(() {
                        _activeScriptId = null;
                        _activeSourceKeys = [];
                        _specs = [];
                      });
                    }
                    setState(() =>
                        _scripts = AudioSourceRepository.instance.loadScripts());
                  },
                ),
              ),
            );
          }),
        if (_specs.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            l10n.audioSourceSelectSource,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _specs.map((spec) => ChoiceChip(
              label: Text(spec.name),
              tooltip: spec.supportsSearch
                  ? l10n.audioSourceChipSearchTip
                  : l10n.audioSourceChipUrlOnlyTip,
              selected: _activeSourceKeys.contains(spec.key),
              onSelected: (selected) => _toggleSource(spec, selected),
            )).toList(),
          ),
        ],
        const SizedBox(height: 16),
        // 下载保存目录设置（持久化，置于页面最底部）
        Card(
          elevation: 0,
          color: cs.surfaceContainerHighest.withAlpha(90),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(l10n.audioSourceDownloadDir),
            subtitle: Text(
              _downloadDir,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            trailing: IconButton(
              tooltip: l10n.audioSourceDownloadDirReset,
              icon: const Icon(Icons.restart_alt, size: 20),
              onPressed: _resetDownloadDir,
            ),
            onTap: _chooseDownloadDir,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.audioSourceTitle),
      ),
      body: Column(
        children: [
          // 隐藏但常驻的 JS 沙箱 WebView（1x1 近透明，保证 platform view 活跃）。
          SizedBox(
            width: 1,
            height: 1,
            child: Opacity(
              opacity: 0.01,
              child: _engine.sandboxView,
            ),
          ),
          if (_initializing)
            LinearProgressIndicator(
              color: cs.primary,
              backgroundColor: cs.primaryContainer.withAlpha(60),
            ),
          if (_error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: cs.errorContainer,
              child: Text(
                _error!,
                style: TextStyle(
                  color: cs.onErrorContainer,
                  fontSize: 12,
                ),
              ),
            ),
          Expanded(
            child: _buildSourcesTab(l10n, cs),
          ),
        ],
      ),
    );
  }
}
