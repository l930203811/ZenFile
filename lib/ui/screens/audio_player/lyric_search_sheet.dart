import 'package:flutter/material.dart';

import '../../../core/icon_fonts/broken_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../services/lyric_search_service.dart';
import '../../../services/preferences_service.dart';

/// 在线搜索歌词底部弹窗：对齐「在线搜索歌曲」的样式。
///
/// 搜索框（歌名 / 歌手）、音源 chips 与搜索结果**同屏显示**（不再分页），
/// 打开即用当前歌曲信息自动搜索；选择结果下载成功后以 `true` 关闭弹窗。
class LyricSearchSheet extends StatefulWidget {
  const LyricSearchSheet({
    super.key,
    required this.initialTitle,
    required this.initialArtist,
    required this.audioPath,
  });

  /// 预填的歌名（来自当前播放曲目元数据或文件名拆分）。
  final String initialTitle;

  /// 预填的歌手（可为空）。
  final String initialArtist;

  /// 当前播放文件路径（下载歌词时定位同名 .lrc）。
  final String audioPath;

  @override
  State<LyricSearchSheet> createState() => _LyricSearchSheetState();
}

class _LyricSearchSheetState extends State<LyricSearchSheet> {
  late final TextEditingController _titleController =
      TextEditingController(text: widget.initialTitle);
  late final TextEditingController _artistController =
      TextEditingController(text: widget.initialArtist);

  bool _searching = false;
  String? _errorMessage;
  bool _searched = false;
  List<LyricSearchResult> _results = [];

  // 当前搜索源（chips 选择行；切源即写盘并自动重搜当前关键词）。
  late LyricSearchSource _currentSource = lyricSearchSourceFromName(
    PreferencesService.getLyricSearchSource(),
  );

  @override
  void initState() {
    super.initState();
    // 打开即搜索：歌名 / 歌手已由调用方按当前曲目预填。
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    super.dispose();
  }

  String _sourceLabel(L10n l10n, LyricSearchSource s) {
    switch (s) {
      case LyricSearchSource.auto:
        return l10n.ui_lyric_source_auto;
      case LyricSearchSource.qq:
        return l10n.ui_lyric_source_qq;
      case LyricSearchSource.kugou:
        return l10n.ui_lyric_source_kugou;
      case LyricSearchSource.lrclib:
        return l10n.ui_lyric_source_lrclib;
    }
  }

  LyricSearchSource _sourceOf(LyricSourceId id) {
    switch (id) {
      case LyricSourceId.qq:
        return LyricSearchSource.qq;
      case LyricSourceId.kugou:
        return LyricSearchSource.kugou;
      case LyricSourceId.lrclib:
        return LyricSearchSource.lrclib;
    }
  }

  Future<void> _search() async {
    final title = _titleController.text.trim();
    final artist = _artistController.text.trim();
    final l10n = L10n.of(context);
    if (title.isEmpty) {
      setState(() => _errorMessage = l10n.ui_lyrics_not_found_online);
      return;
    }
    setState(() {
      _searching = true;
      _errorMessage = null;
    });
    // 多源聚合搜索：auto=三源并发、结果合并为一个列表。
    final multi = await LyricSearchService.searchAll(
      title: title,
      artist: artist,
    );
    if (!mounted) return;
    setState(() {
      _searching = false;
      _searched = true;
      _results = multi.results;
    });
  }

  Future<void> _pickSong(LyricSearchResult song) async {
    setState(() => _searching = true);
    final download = await LyricSearchService.downloadForSong(
      song: song,
      audioPath: widget.audioPath,
    );
    if (!mounted) return;
    if (download != null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _searching = false;
        _errorMessage = L10n.of(context).ui_lyrics_not_found_online;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final fieldFill = isDark
        ? Colors.white.withValues(alpha: 0.05)
        : cs.onSurface.withValues(alpha: 0.04);
    final textColor = isDark ? Colors.white : cs.onSurface;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        children: [
          // ── 标题行 ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                Icon(
                  Broken.music_filter,
                  color: cs.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.ui_search_lyrics_online,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.audioSourceSearchButton,
                  icon: _searching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.search_rounded, size: 22, color: cs.primary),
                  onPressed: _searching ? null : _search,
                ),
              ],
            ),
          ),
          // ── 搜索框（歌名 / 歌手同屏紧凑排布） ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _titleController,
                    enabled: !_searching,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    style: TextStyle(color: textColor, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: l10n.ui_lyric_search_song_title,
                      labelStyle: TextStyle(
                        color: cs.primary.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: fieldFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: Icon(
                        Icons.music_note_rounded,
                        color: cs.primary.withValues(alpha: 0.6),
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _artistController,
                    enabled: !_searching,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    style: TextStyle(color: textColor, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: l10n.ui_lyric_search_artist,
                      labelStyle: TextStyle(
                        color: cs.primary.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: fieldFill,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: Icon(
                        Icons.person_rounded,
                        color: cs.primary.withValues(alpha: 0.6),
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // ── 音源 chips ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in LyricSearchSource.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_sourceLabel(l10n, s)),
                        selected: s == _currentSource,
                        visualDensity: VisualDensity.compact,
                        labelPadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                        onSelected: (sel) {
                          if (!sel || s == _currentSource) return;
                          PreferencesService.saveLyricSearchSource(s.name);
                          setState(() => _currentSource = s);
                          if (_searched) _search();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_errorMessage != null && !_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orangeAccent.shade100.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color:
                        Colors.orangeAccent.shade100.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Colors.orange.shade600,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: isDark
                              ? Colors.orange.shade200
                              : Colors.orange.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          // ── 结果区（与搜索框同屏，不再分页） ──
          Expanded(
            child: _searching && _results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 8),
                        Text(
                          l10n.ui_lyrics_searching,
                          style: TextStyle(
                            color: isDark
                                ? Colors.white70
                                : cs.onSurface.withValues(alpha: 0.5),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : _searched && _results.isEmpty && !_searching
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              color: Colors.orange.shade400,
                              size: 40,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.ui_lyric_no_result_all_sources,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white70
                                    : cs.onSurface.withValues(alpha: 0.6),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _results.length,
                        separatorBuilder: (_, __) => Divider(
                            color: isDark
                                ? Colors.white12
                                : cs.outlineVariant.withValues(alpha: 0.55),
                            height: 1),
                        itemBuilder: (_, i) {
                          final song = _results[i];
                          final subParts = <String>[
                            if (song.singer.isNotEmpty) song.singer,
                            if (song.albumName != null &&
                                song.albumName!.isNotEmpty)
                              song.albumName!,
                          ];
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    song.title,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // 「逐字 / 逐句」徽标：标记该条目预计可下载到的歌词形态
                                LyricTypeTag(
                                  label: song.enhanced
                                      ? l10n.ui_lyric_enhanced_tag
                                      : l10n.ui_lyric_plain_tag,
                                  enhanced: song.enhanced,
                                ),
                                const SizedBox(width: 4),
                                // 来源徽标：auto 模式三源结果合并展示
                                LyricSourceTag(
                                  label: _sourceLabel(
                                      l10n, _sourceOf(song.source)),
                                ),
                              ],
                            ),
                            subtitle: subParts.isNotEmpty
                                ? Text(
                                    subParts.join(' · '),
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : cs.onSurface.withValues(alpha: 0.6),
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : null,
                            trailing: _searching
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : Icon(
                                    Icons.chevron_right,
                                    color: isDark
                                        ? Colors.white38
                                        : cs.onSurface.withValues(alpha: 0.35),
                                  ),
                            onTap: _searching ? null : () => _pickSong(song),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

/// 搜索结果列表的「逐字 / 逐句」小徽标：圆角描边 + 细字，颜色按形态区分
///（逐字 = 强调色，逐句 = 中性灰）。
class LyricTypeTag extends StatelessWidget {
  final String label;
  final bool enhanced;

  const LyricTypeTag({super.key, required this.label, required this.enhanced});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = enhanced
        ? (isDark ? Colors.deepPurpleAccent.shade200 : Colors.deepPurpleAccent)
        : (isDark
            ? Colors.white54
            : theme.colorScheme.onSurface.withValues(alpha: 0.5));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}

/// 搜索结果的来源徽标（条目来自哪个歌词源；auto 模式合并列表中用于区分）。
class LyricSourceTag extends StatelessWidget {
  final String label;

  const LyricSourceTag({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark
              ? Colors.white24
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isDark
              ? Colors.white70
              : theme.colorScheme.onSurface.withValues(alpha: 0.65),
          fontSize: 10,
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
    );
  }
}
