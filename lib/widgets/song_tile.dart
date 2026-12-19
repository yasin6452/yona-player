import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import 'sheets.dart';
import 'track_artwork.dart';

/// ردیف آهنگ در همه‌ی لیست‌ها (کتابخانه، صف، پلی‌لیست).
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.track,
    this.onPlay,
    this.isCurrent = false,
    this.trailing,
  });

  final Track track;

  /// رفتار پخش (هر صفحه خودش لیست و اندیسش را می‌دهد).
  final VoidCallback? onPlay;
  final bool isCurrent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();
    final fav = library.isFavorite(track.id);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPlay,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: isCurrent
                  ? AppColors.recessed.withValues(alpha: 0.8)
                  : Colors.transparent,
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    TrackArtwork(track: track, size: 46),
                    if (isCurrent && player.isPlaying)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                          ),
                          child: const Icon(
                            Icons.graphic_eq_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? AppColors.accent
                              : AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${track.artist}${track.album.isEmpty ? '' : ' · ${track.album}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  formatDuration(track.duration),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                if (trailing != null) trailing!,
                _MenuButton(
                  track: track,
                  isFavorite: fav,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.track, required this.isFavorite});

  final Track track;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    final library = context.read<LibraryProvider>();
    final player = context.read<PlayerProvider>();

    return PopupMenuButton<String>(
      icon: const Icon(
        Icons.more_vert_rounded,
        size: 20,
        color: AppColors.inkSecondary,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: AppColors.surface,
      onSelected: (value) {
        switch (value) {
          case 'next':
            player.playNext(track);
          case 'queue':
            player.addToQueue(track);
            _toast(context, 'به صف پخش اضافه شد');
          case 'playlist':
            showAddToPlaylistSheet(context, track);
          case 'favorite':
            library.toggleFavorite(track);
        }
      },
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        const PopupMenuItem(
          value: 'next',
          height: 44,
          child: Text('پخش بعدی', style: TextStyle(fontSize: 13.5)),
        ),
        const PopupMenuItem(
          value: 'queue',
          height: 44,
          child: Text('افزودن به صف پخش', style: TextStyle(fontSize: 13.5)),
        ),
        const PopupMenuItem(
          value: 'playlist',
          height: 44,
          child: Text('افزودن به پلی‌لیست', style: TextStyle(fontSize: 13.5)),
        ),
        PopupMenuItem(
          value: 'favorite',
          height: 44,
          child: Text(
            isFavorite ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
            style: const TextStyle(fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(milliseconds: 1400),
      ),
    );
}
