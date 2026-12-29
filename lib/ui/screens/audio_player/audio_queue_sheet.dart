import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path/path.dart' as p;

import '../../../core/utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../services/audio_play_queue_service.dart';
import '../../../services/audio_source/audio_source_plugin.dart';
import '../../../services/audio_source/online_audio_downloader.dart';
import '../../../services/preferences_service.dart';

/// 播放队列面板：支持多个持久化队列、左右滑动切换、单曲删除与整组队列管理。
class AudioQueueSheet extends StatefulWidget {
  final List<PlayQueue> queues;
  final String activeQueueId;
  final String currentPath;
  final Color accentColor;

  /// 播放指定队列中的指定曲目（只有点歌才切换播放队列）。
  final void Function(String queueId, int index) onSelectSong;

  /// 删除指定队列中的指定曲目。
  final void Function(String queueId, int index) onRemoveSong;

  /// 新建队列并带入勾选导入的曲目（成功后面板自动切到新队列页）。
  final Future<void> Function(String name, List<PlayQueueItem> items)
      onCreateQueue;

  /// 把单曲复制进目标自定义队列，返回是否实际追加。
  final Future<bool> Function(String targetQueueId, PlayQueueItem item)
      onAddSongToQueue;

  /// 删除整组队列。
  final ValueChanged<String> onDeleteQueue;

  /// 重命名自定义队列。
  final void Function(String queueId, String name) onRenameQueue;

  /// 下载在线试听曲目到下载保存位置，返回是否下载成功。
  final Future<bool> Function(String queueId, int index) onDownloadSong;

  const AudioQueueSheet({
    super.key,
    required this.queues,
    required this.activeQueueId,
    required this.currentPath,
    required this.accentColor,
    required this.onSelectSong,
    required this.onRemoveSong,
    required this.onCreateQueue,
    required this.onAddSongToQueue,
    required this.onDeleteQueue,
    required this.onRenameQueue,
    required this.onDownloadSong,
  });

  @override
  State<AudioQueueSheet> createState() => _AudioQueueSheetState();
}

class _AudioQueueSheetState extends State<AudioQueueSheet> {
  late final PageController _pageController;
  late int _viewingIndex;
  bool _suppressSwitchOnce = false;

  /// 已保存的在线曲目 URL（用于把下载按钮切换成「已保存」态，避免重复点击）。
  final Set<String> _downloadedPaths = <String>{};

  @override
  void initState() {
    super.initState();
    _viewingIndex = widget.queues.indexWhere((q) => q.id == widget.activeQueueId);
    if (_viewingIndex < 0) _viewingIndex = 0;
    _pageController = PageController(initialPage: _viewingIndex);
    _detectDownloadedItems();
  }

  /// 按下载目录已落盘文件初始化「已保存」状态（重启 App 后依然准确）。
  void _detectDownloadedItems() {
    final dir = PreferencesService.getAudioSourceDownloadDir();
    for (final q in widget.queues) {
      for (final item in q.items) {
        if (!item.online) continue;
        final track = OnlineAudioTrack(
          id: item.path,
          title: item.title,
          artist: item.artist,
          album: item.album,
          sourceKey: '',
          sourceName: item.sourceName ?? '',
          qualityTag: item.qualityTag ?? '',
        );
        if (OnlineAudioDownloader.existingFile(dir, track) != null) {
          _downloadedPaths.add(item.path);
        }
      }
    }
  }

  @override
  void didUpdateWidget(covariant AudioQueueSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.queues.isEmpty) {
      _viewingIndex = 0;
      return;
    }
    if (widget.activeQueueId != oldWidget.activeQueueId) {
      // 当前播放队列始终排在最左侧；切换后回到第 0 页（即当前播放队列）
      _viewingIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    } else if (widget.queues.length > oldWidget.queues.length) {
      // 新建队列后自动滑到新页浏览，但不切换当前播放队列
      final last = widget.queues.length - 1;
      _suppressSwitchOnce = true;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          last,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
      _viewingIndex = last;
    } else if (widget.queues.length < oldWidget.queues.length) {
      _viewingIndex = _viewingIndex.clamp(0, widget.queues.length - 1);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_viewingIndex);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _queueLabel(L10n l10n, PlayQueue queue) {
    if (queue.id == AudioPlayQueueService.kOnlineId) return l10n.ui_queue_online;
    if (queue.isFolderQueue) {
      final name = p.basename(queue.folderPath!);
      if (name.isNotEmpty && name != '.' && name != '/') return name;
      return l10n.ui_playback_queue;
    }
    return queue.name.isNotEmpty ? queue.name : l10n.ui_playback_queue;
  }

  /// 新建队列：输入名称，并可勾选现有队列的歌曲一次性复制进新队列（原队列不变）。
  Future<void> _showCreateQueueDialog() async {
    final l10n = L10n.of(context);
    final controller = TextEditingController();
    final sources = <({String queueLabel, PlayQueueItem item})>[];
    for (final q in widget.queues) {
      final label = _queueLabel(l10n, q);
      for (final item in q.items) {
        sources.add((queueLabel: label, item: item));
      }
    }
    final selected = <int>{};
    List<PlayQueueItem> pickedItems() {
      final seen = <String>{};
      final picked = <PlayQueueItem>[];
      for (var i = 0; i < sources.length; i++) {
        if (!selected.contains(i)) continue;
        final item = sources[i].item;
        if (seen.add(item.path)) picked.add(item);
      }
      return picked;
    }
    final result = await showDialog<({String name, List<PlayQueueItem> items})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.ui_queue_new),
          content: SizedBox(
            width: double.maxFinite,
            // ⚠️ 键盘弹出时 showDialog 内置的 AnimatedPadding 会压缩弹窗可用高度；
            // 列表必须按「扣除软键盘后的剩余高度」受限并 Flexible 滚动，
            // 否则 shrinkWrap 列表会撑破弹窗，与底部「取消/确定」按钮重叠。
            child: Builder(
              builder: (ctx) => ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: (MediaQuery.sizeOf(ctx).height -
                          MediaQuery.viewInsetsOf(ctx).bottom) *
                      0.55,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    final name = controller.text.trim();
                    if (name.isEmpty) return;
                    Navigator.pop(ctx, (name: name, items: pickedItems()));
                  },
                  decoration: InputDecoration(
                    hintText: l10n.ui_queue_name_hint,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (sources.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.ui_queue_import_songs,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        l10n.ui_queue_selected_count(selected.length),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(ctx)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: ListView.builder(
                      itemCount: sources.length,
                      itemBuilder: (_, i) {
                        final s = sources[i];
                        return CheckboxListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          value: selected.contains(i),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            s.item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            [
                              s.queueLabel,
                              if (s.item.artist.isNotEmpty &&
                                  !FileUtils.isUnknownArtist(s.item.artist))
                                s.item.artist,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          onChanged: (v) => setState(() {
                            if (v == true) {
                              selected.add(i);
                            } else {
                              selected.remove(i);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                ],
              ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.ui_cancel),
            ),
            TextButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(ctx, (name: name, items: pickedItems()));
              },
              child: Text(l10n.ui_confirm),
            ),
          ],
        ),
      ),
  );
  controller.dispose();
  if (result != null && mounted) {
    await widget.onCreateQueue(result.name, result.items);
  }
}

  /// 把单首曲目复制进某个自定义队列（原队列不变）。
  Future<void> _showAddToQueueSheet(PlayQueueItem item) async {
    final l10n = L10n.of(context);
    final targets = widget.queues.where((q) => !q.builtIn).toList();
    if (targets.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.ui_queue_new} · ${l10n.ui_queue_empty}')),
        );
      }
      return;
    }
    final cs = Theme.of(context).colorScheme;
    final targetId = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text(
                l10n.ui_queue_add_to,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            ...targets.map((q) {
              final already = q.items.any((e) => e.path == item.path);
              return ListTile(
                dense: true,
                leading: Icon(Icons.playlist_play_rounded,
                    size: 20, color: cs.primary),
                title: Text(_queueLabel(l10n, q), maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                subtitle: Text('${q.items.length}'),
                trailing: already
                    ? Icon(Icons.check_rounded,
                        size: 20, color: const Color(0xFF4CAF50))
                    : null,
                onTap: () => Navigator.pop(ctx, q.id),
              );
            }),
          ],
        ),
      ),
    );
    if (targetId == null || !mounted) return;
    final ok = await widget.onAddSongToQueue(targetId, item);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.ui_queue_added)),
      );
    }
  }

  Future<void> _showNameDialog({
    required String title,
    String initial = '',
    required ValueChanged<String> onSubmit,
  }) async {
    final controller = TextEditingController(text: initial);
    final l10n = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => Navigator.pop(ctx, true),
          decoration: InputDecoration(
            hintText: l10n.ui_queue_name_hint,
            border: const OutlineInputBorder(),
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
    final name = controller.text.trim();
    controller.dispose();
    if (ok == true && name.isNotEmpty && mounted) onSubmit(name);
  }

  Future<void> _confirmDeleteQueue(PlayQueue queue) async {
    final l10n = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ui_queue_delete),
        content: Text(
          l10n.ui_queue_delete_confirm(_queueLabel(l10n, queue)),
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
    if (ok == true && mounted) widget.onDeleteQueue(queue.id);
  }

  Widget _buildQueueTab(L10n l10n, PlayQueue q, int index) {
    final selected = index == _viewingIndex;
    final playing = q.id == widget.activeQueueId;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (playing)
              Padding(
                padding: const EdgeInsets.only(right: 5),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 14,
                  color: selected ? cs.onPrimaryContainer : widget.accentColor,
                ),
              ),
            Text(
              '${_queueLabel(l10n, q)} (${q.items.length})',
              style: playing && !selected
                  ? TextStyle(fontSize: 13, color: widget.accentColor)
                  : const TextStyle(fontSize: 13),
            ),
          ],
        ),
        selected: selected,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onSelected: (_) {
          if (index == _viewingIndex) return;
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        },
      ),
    );
  }

  Widget _buildSongList(PlayQueue queue) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    if (queue.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.queue_music_rounded,
              size: 40,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.ui_queue_empty,
              style: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: queue.items.length,
      itemBuilder: (context, index) {
        final item = queue.items[index];
        final isPlaying =
            queue.id == widget.activeQueueId && item.path == widget.currentPath;
        final subParts = <String>[
          if (item.artist.isNotEmpty && !FileUtils.isUnknownArtist(item.artist))
            item.artist,
          if (item.sourceName != null && item.sourceName!.isNotEmpty)
            item.sourceName!,
          if (item.qualityTag != null && item.qualityTag!.isNotEmpty)
            item.qualityTag!,
        ];
        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isPlaying
                  ? widget.accentColor.withValues(alpha: 0.2)
                  : theme.colorScheme.onSurface.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: item.online
                  ? Icon(
                      Icons.cloud_queue_rounded,
                      color: isPlaying ? widget.accentColor : theme.iconTheme.color,
                    )
                  : QueryArtworkWidget(
                      id: item.id,
                      type: ArtworkType.AUDIO,
                      artworkWidth: 46,
                      artworkHeight: 46,
                      nullArtworkWidget: Icon(
                        isPlaying
                            ? Icons.multitrack_audio_rounded
                            : Icons.music_note_rounded,
                        color:
                            isPlaying ? widget.accentColor : theme.iconTheme.color,
                      ),
                    ),
            ),
          ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isPlaying ? FontWeight.bold : FontWeight.w500,
              color: isPlaying
                  ? widget.accentColor
                  : theme.colorScheme.onSurface,
            ),
          ),
          subtitle: subParts.isEmpty
              ? null
              : Text(
                  subParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isPlaying)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(
                    Icons.equalizer_rounded,
                    size: 20,
                    color: widget.accentColor,
                  ),
                ),
              IconButton(
                tooltip: l10n.ui_queue_add_to,
                icon: const Icon(Icons.playlist_add_check_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                onPressed: () => _showAddToQueueSheet(item),
              ),
              if (item.online)
                () {
                  final saved = _downloadedPaths.contains(item.path);
                  return IconButton(
                    tooltip: saved
                        ? l10n.audioSourceDownloadDone
                        : l10n.audioSourceDownload,
                    icon: Icon(
                      saved
                          ? Icons.check_circle_rounded
                          : Icons.download_outlined,
                      size: 20,
                      color: saved ? const Color(0xFF4CAF50) : null,
                    ),
                    onPressed: saved
                        ? null
                        : () async {
                            final ok =
                                await widget.onDownloadSong(queue.id, index);
                            if (ok && mounted) {
                              setState(() => _downloadedPaths.add(item.path));
                            }
                          },
                  );
                }(),
              IconButton(
                tooltip: l10n.ui_delete,
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => widget.onRemoveSong(queue.id, index),
              ),
            ],
          ),
          onTap: () {
            Navigator.pop(context);
            widget.onSelectSong(queue.id, index);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    final total = widget.queues.fold<int>(0, (n, q) => n + q.items.length);
    final viewing = widget.queues.isEmpty
        ? null
        : widget.queues[_viewingIndex.clamp(0, widget.queues.length - 1)];

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161622) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.ui_playback_queue} ($total)',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.ui_queue_new,
                  icon: Icon(Icons.playlist_add_rounded, color: cs.primary),
                  onPressed: _showCreateQueueDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // 队列标签行（点标签或左右滑 PageView 切换队列）
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < widget.queues.length; i++)
                    _buildQueueTab(l10n, widget.queues[i], i),
                ],
              ),
            ),
          ),
          // 当前查看队列的操作行（重命名 / 删除整组队列）
          if (viewing != null)
            Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_queueLabel(l10n, viewing)} · ${viewing.items.length}',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                if (!viewing.builtIn)
                  IconButton(
                    tooltip: l10n.ui_queue_rename,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    onPressed: () => _showNameDialog(
                      title: l10n.ui_queue_rename,
                      initial: viewing.name,
                      onSubmit: (name) =>
                          widget.onRenameQueue(viewing.id, name),
                    ),
                  ),
                IconButton(
                  tooltip: l10n.ui_queue_delete,
                  icon: const Icon(Icons.delete_outline, size: 19),
                  onPressed: () => _confirmDeleteQueue(viewing),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                if (index < 0 || index >= widget.queues.length) return;
                // 左右滑动 / 点标签只切换浏览页，不切换正在播放的队列；
                // 只有点击队列内歌曲才由 onSelectSong 切到新队列播放。
                setState(() => _viewingIndex = index);
                if (_suppressSwitchOnce) {
                  _suppressSwitchOnce = false;
                }
              },
              itemCount: widget.queues.length,
              itemBuilder: (_, index) => _buildSongList(widget.queues[index]),
            ),
          ),
        ],
      ),
    );
  }
}
