import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../../core/utils.dart';

class AudioQueueSheet extends StatelessWidget {
  final List<SongModel> songs;
  final int currentIndex;
  final ValueChanged<int> onSelectSong;
  final Color accentColor;

  /// 来自外层 DraggableScrollableSheet：必须交给唯一的滚动视图，
  /// 否则面板拖拽与队列滚动各抢各的手势，下拉到顶时会拖面板而不是滚列表。
  final ScrollController? scrollController;

  const AudioQueueSheet({
    super.key,
    required this.songs,
    required this.currentIndex,
    required this.onSelectSong,
    required this.accentColor,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161622) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  // 标题与播放控件上「播放队列」按钮同一词条，10 语言均已翻译。
                  '${L10n.of(context).ui_playback_queue} (${songs.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              physics: const BouncingScrollPhysics(),
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                final isPlaying = index == currentIndex;

                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isPlaying
                          ? accentColor.withValues(alpha: 0.2)
                          : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: QueryArtworkWidget(
                        id: song.id,
                        type: ArtworkType.AUDIO,
                        artworkWidth: 48,
                        artworkHeight: 48,
                        nullArtworkWidget: Icon(
                          isPlaying
                              ? Icons.multitrack_audio_rounded
                              : Icons.music_note_rounded,
                          color: isPlaying ? accentColor : theme.iconTheme.color,
                        ),
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight:
                          isPlaying ? FontWeight.bold : FontWeight.w500,
                      color: isPlaying
                          ? accentColor
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    FileUtils.isUnknownArtist(song.artist) ? L10n.of(context).msg5e32276d : song.artist!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  trailing: isPlaying
                      ? Icon(Icons.equalizer_rounded, color: accentColor)
                      : null,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectSong(index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
