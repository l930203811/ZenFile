import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../services/audio_source/audio_source_engine.dart';
import '../../../services/audio_source/audio_source_plugin.dart';
import '../../../services/audio_source/audio_source_repository.dart';
import '../../../services/audio_play_queue_service.dart';
import '../../../services/audio_source/builtin_search_service.dart';
import '../../../services/audio_source/online_audio_downloader.dart';
import '../../../services/preferences_service.dart';
import '../audio_player/audio_player_screen.dart';
import 'audio_source_screen.dart';

/// 在线搜索底部弹窗（从播放器页底部工具行的在线搜索按钮进入）。
///
/// 独立持有 JS 沙箱引擎（隐藏 WebView 常驻弹窗树内），关闭弹窗时释放。
/// 未添加任何启用的音源脚本时，引导用户前往「音源插件」管理页添加。
class AudioSourceSearchSheet extends StatefulWidget {
  const AudioSourceSearchSheet({super.key});

  @override
  State<AudioSourceSearchSheet> createState() => _AudioSourceSearchSheetState();
}

class _AudioSourceSearchSheetState extends State<AudioSourceSearchSheet> {
  final AudioSourceEngine _engine = AudioSourceEngine();
  final TextEditingController _searchController = TextEditingController();

  String? _activeScriptId;
  List<String> _activeSourceKeys = [];
  List<AudioSourceSpec> _specs = [];

  // 启动检查是否完成（避免激活期间闪现「未添加」空状态）。
  bool _bootstrapped = false;

  // 是否存在已启用的音源脚本（区分「没插件」与「插件激活失败」）。
  bool _hasEnabledScript = false;

  List<OnlineAudioTrack> _results = [];
  bool _initializing = false;
  bool _searching = false;
  String? _error;

  // 正在取链试听的曲目 id（耳机按钮显示 loading）。
  String? _resolvingTrackId;

  // 下载状态
  bool _downloading = false;
  int _received = 0;
  int _total = 0;
  String? _lastSavedPath;

  // ── 搜索结果临时缓存（进程内） ──
  // 试听会关闭弹窗，重开时恢复上次的关键词与结果，
  // 方便试听后回到结果列表直接下载。
  static List<OnlineAudioTrack> _cachedResults = [];
  static String _cachedKeyword = '';

  @override
  void initState() {
    super.initState();
    _searchController.text = _cachedKeyword;
    _results = _cachedResults;
    // 延迟到首帧之后激活：隐藏 WebView 平台视图需要一帧完成挂载，
    // 否则 onPageFinished / 脚本注入偶发超时（「脚本初始化超时」）。
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    OnlineAudioDownloader.instance.cancel();
    _engine.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// 弹窗打开 / 从管理页返回后：加载脚本并恢复已激活音源。
  /// 没有任何启用的脚本时展示「去添加」引导。
  Future<void> _bootstrap() async {
    final scripts = AudioSourceRepository.instance.loadScripts();
    if (mounted) {
      setState(() {
        _error = null;
      });
    }
    final hasEnabled = scripts.any((s) => s.enabled);
    if (mounted) setState(() => _hasEnabledScript = hasEnabled);
    if (!hasEnabled) {
      if (mounted) setState(() => _bootstrapped = true);
      return;
    }
    // 恢复持久化的多选音源（与音源管理页共用一份激活记录）。
    final active = AudioSourceRepository.instance.getActiveSpecs();
    for (final entry in active) {
      final parts = entry.split(AudioSourceRepository.activeSpecDelimiter);
      if (parts.length != 2) continue;
      final script = scripts
          .where((s) => s.id == parts[0] && s.enabled)
          .toList();
      if (script.isEmpty) continue;
      try {
        await _activateWithRetry(script.first, preferredKeys: active);
      } catch (_) {}
      if (mounted) setState(() => _bootstrapped = true);
      return;
    }
    // 有启用脚本但从未激活过：激活第一个启用脚本。
    final first = scripts.firstWhere((s) => s.enabled);
    try {
      await _activateWithRetry(first, preferredKeys: active);
    } catch (_) {}
    if (mounted) setState(() => _bootstrapped = true);
  }

  /// WebView 在弹窗中首挂载偶发「脚本初始化超时」，自动重试一次。
  Future<void> _activateWithRetry(
    AudioSourceScript script, {
    List<String>? preferredKeys,
  }) async {
    try {
      await _activate(script, preferredKeys: preferredKeys);
    } catch (_) {
      if (!mounted) return;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _activate(script, preferredKeys: preferredKeys);
    }
  }

  /// 激活脚本到沙箱引擎；从 [preferredKeys] 恢复该脚本下已多选的源。
  Future<void> _activate(
    AudioSourceScript script, {
    List<String>? preferredKeys,
  }) async {
    setState(() {
      _initializing = true;
      _error = null;
    });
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
      await AudioSourceRepository.instance.setActiveSpecs(
        keys
            .map((k) =>
                '${script.id}${AudioSourceRepository.activeSpecDelimiter}$k')
            .toList(),
      );
      if (mounted) {
        setState(() {
          _activeScriptId = script.id;
          _activeSourceKeys = keys;
          _specs = specs;
          _initializing = false;
          // 不清空 _results：重开弹窗后保留上次搜索结果，方便试听后直接下载。
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _activeScriptId = null;
          _activeSourceKeys = [];
          _specs = [];
          _error = e.toString();
        });
      }
      // 向外抛出让重试包装器（_activateWithRetry）能感知失败。
      rethrow;
    }
  }

  Future<void> _search() async {
    final keyword = _searchController.text.trim();
    if (keyword.isEmpty || _activeSourceKeys.isEmpty || _searching) return;
    // 每个已选源：优先走脚本声明的 search；否则用内置搜索适配层
    // （对齐洛雪「搜索内置、音源取链」的分工），两者都不支持则跳过。
    final tasks = <Future<List<OnlineAudioTrack>>>[];
    for (final key in _activeSourceKeys) {
      AudioSourceSpec? spec;
      for (final s in _specs) {
        if (s.key == key) {
          spec = s;
          break;
        }
      }
      // 固定为非空局部引用，避免闭包捕获可空变量的分析限制。
      final cur = spec;
      if (cur == null) continue;
      if (cur.supportsSearch) {
        tasks.add(_engine
            .search(source: key, keyword: keyword)
            .then((l) => l.map((t) => t.copyWith(sourceName: cur.name)).toList())
            .catchError((_) => <OnlineAudioTrack>[]));
      } else if (BuiltinSearchService.supportedKeys.contains(key)) {
        tasks.add(BuiltinSearchService.search(key, keyword)
            .then((l) => l.map((t) => t.copyWith(sourceName: cur.name)).toList())
            .catchError((_) => <OnlineAudioTrack>[]));
      }
    }
    if (tasks.isEmpty) {
      _showError(L10n.of(context).audioSourceNoSearchSupport);
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final responses = await Future.wait(tasks);
      final merged = <OnlineAudioTrack>[];
      final seen = <String>{};
      for (final list in responses) {
        for (final t in list) {
          final dedup =
              '${t.title.trim().toLowerCase()}|${t.artist.trim().toLowerCase()}';
          if (seen.add(dedup)) merged.add(t);
        }
      }
      if (mounted) {
        setState(() => _results = merged);
        _cachedResults = merged;
        _cachedKeyword = keyword;
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<String> _resolveUrl(OnlineAudioTrack track) async {
    final sourceKey = track.sourceKey.isNotEmpty
        ? track.sourceKey
        : (_activeSourceKeys.isNotEmpty ? _activeSourceKeys.first : '');
    if (sourceKey.isEmpty) throw Exception('请先选择音源');
    AudioSourceSpec? spec;
    for (final s in _specs) {
      if (s.key == sourceKey) {
        spec = s;
        break;
      }
    }
    final quality = (spec != null && spec.qualitys.isNotEmpty)
        ? spec.qualitys.first
        : null;
    return _engine.musicUrl(
      source: sourceKey,
      musicInfo: track.musicInfo,
      quality: quality,
    );
  }

  /// 在线试听：解析播放链接后关闭本弹窗，跳转原有播放器页面播放。
  /// 重开弹窗时会恢复上次的关键词与搜索结果（临时缓存）。
  Future<void> _playTrack(OnlineAudioTrack track) async {
    if (_resolvingTrackId != null) return;
    setState(() {
      _resolvingTrackId = track.id;
    });
    try {
      final url = await _resolveUrl(track);
      if (!mounted) return;
      setState(() => _resolvingTrackId = null);
      // 先取根导航，再关闭弹窗：pop 之后本 widget 会卸载，
      // 不能再用 context 做任何导航。
      final navigator = Navigator.of(context);
      navigator.pop(); // 关闭在线搜索弹窗
      unawaited(navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => AudioPlayerScreen(
            audioPath: url,
            title: track.title,
            artist: track.artist,
            isRemote: true,
            // 在线试听独立入「在线试听」队列，不与本地播放队列冲突。
            initialQueueItem: PlayQueueItem(
              path: url,
              title: track.title,
              artist: track.artist,
              album: track.album,
              online: true,
              sourceName: track.sourceName.isNotEmpty ? track.sourceName : null,
              qualityTag: track.qualityTag.isNotEmpty ? track.qualityTag : null,
            ),
          ),
        ),
      ));
    } catch (e) {
      if (mounted) {
        setState(() => _resolvingTrackId = null);
        _showError(e.toString());
      }
    }
  }

  Future<void> _downloadTrack(OnlineAudioTrack track) async {
    if (_downloading) return;
    try {
      final url = await _resolveUrl(track);
      // 使用持久化的下载目录（默认 /storage/emulated/0/Music），
      // 可在「音源插件」管理页修改。
      final dir = PreferencesService.getAudioSourceDownloadDir();
      if (!mounted) return;
      setState(() {
        _downloading = true;
        _received = 0;
        _total = 0;
        _lastSavedPath = null;
        _error = null;
      });
      final file = await OnlineAudioDownloader.instance.download(
        url,
        dir,
        track: track,
        onProgress: (received, total) {
          if (mounted) {
            setState(() {
              _received = received;
              _total = total;
            });
          }
        },
      );
      if (mounted) {
        setState(() {
          _downloading = false;
          _lastSavedPath = file.path;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _downloading = false);
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// 前往音源插件管理页；返回后重新加载激活状态。
  Future<void> _openManagePage() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const AudioSourceScreen()),
    );
    if (mounted) _bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final cs = Theme.of(context).colorScheme;
    final noSource =
        _bootstrapped && !_hasEnabledScript && !_initializing;
    final activateFailed = _bootstrapped &&
        _hasEnabledScript &&
        !_initializing &&
        _activeScriptId == null;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        children: [
          // ── 标题行 ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.audioSourceTabSearch,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.audioSourceTitle,
                  icon: const Icon(Icons.tune_outlined, size: 20),
                  onPressed: _openManagePage,
                ),
              ],
            ),
          ),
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
            child: noSource
                ? _buildEmptyState(l10n, cs)
                : activateFailed
                    ? _buildActivateFailedState(l10n, cs)
                    : _buildSearchBody(l10n, cs),
          ),
        ],
      ),
    );
  }

  /// 未添加任何启用的音源脚本：引导前往「音源插件」管理页。
  Widget _buildEmptyState(L10n l10n, ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.library_music_outlined, size: 56, color: cs.onSurfaceVariant),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              l10n.audioSourceSearchEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openManagePage,
            icon: const Icon(Icons.add, size: 18),
            label: Text(l10n.audioSourceGoAdd),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  /// 有启用脚本但激活失败（如「脚本初始化超时」）：显示重试而非误导性「去添加」。
  Widget _buildActivateFailedState(L10n l10n, ColorScheme cs) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 56, color: cs.error),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error ?? l10n.audioSourceSearchEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _bootstrap,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.ui_retry),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSearchBody(L10n l10n, ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: l10n.audioSourceSearchHint,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: (_searching || _activeSourceKeys.isEmpty || _initializing)
                  ? null
                  : _search,
              icon: _searching
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search, size: 18),
              label: Text(l10n.audioSourceSearchButton),
            ),
          ],
        ),
        if (_downloading) ...[
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _total > 0 ? _received / _total : null,
          ),
          const SizedBox(height: 4),
          Text(
            _total > 0
                ? '${l10n.audioSourceDownloading} ${(_received * 100 ~/ _total)}%'
                : l10n.audioSourceDownloading,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        if (_lastSavedPath != null) ...[
          const SizedBox(height: 8),
          Text(
            '${l10n.audioSourceDownloadDone}: $_lastSavedPath',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.primary,
                ),
          ),
        ],
        const SizedBox(height: 12),
        if (_results.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                l10n.audioSourceNoResults,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ..._results.map((track) {
            final resolving = _resolvingTrackId == track.id;
            return Card(
              elevation: 0,
              color: cs.surfaceContainerHighest.withAlpha(70),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                title: Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                // 洛雪风格：音质标识 + 来源 key + 歌手 · 专辑
                subtitle: Row(
                  children: [
                    if (track.qualityTag.isNotEmpty) ...[
                      _QualityBadge(tag: track.qualityTag, cs: cs),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      track.sourceKey.isNotEmpty
                          ? track.sourceKey
                          : track.sourceName,
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        track.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.audioSourcePreview,
                      icon: resolving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.headphones_outlined,
                              size: 20, color: cs.primary),
                      onPressed:
                          _resolvingTrackId != null || _initializing
                              ? null
                              : () => _playTrack(track),
                    ),
                    IconButton(
                      tooltip: l10n.audioSourceDownload,
                      icon: const Icon(Icons.download_outlined, size: 20),
                      onPressed: _downloading ? null : () => _downloadTrack(track),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// 音质标识徽章（SQ / HQ / 24bit），仿洛雪搜索列表样式。
class _QualityBadge extends StatelessWidget {
  final String tag;
  final ColorScheme cs;

  const _QualityBadge({required this.tag, required this.cs});

  Color get _color {
    switch (tag) {
      case 'SQ':
        return const Color(0xFFF59E0B); // 金橙：无损
      case '24bit':
        return const Color(0xFF8B5CF6); // 紫：Hi-Res
      default:
        return const Color(0xFF38BDF8); // 蓝：高品
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: _color, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 9,
          height: 1.2,
          color: _color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
