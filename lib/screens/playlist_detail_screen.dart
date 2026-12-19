import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../state/player_provider.dart';
import '../state/playlists_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/neu_button.dart';
import '../widgets/sheets.dart';
import '../widgets/song_tile.dart';

/// جزئیات یک پلی‌لیست: پخش، شافل و مدیریت ترتیب/حذف آهنگ‌ها.
class PlaylistDetailScreen extends StatelessWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context) {
    final playlists = context.watch<PlaylistsProvider>();
    final playlist = playlists.byId(playlistId);
    final currentId = context.watch<PlayerProvider>().currentTrack?.id;

    if (playlist == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Text(
            'این پلی‌لیست وجود ندارد',
            style: TextStyle(color: AppColors.inkSecondary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    NeuButton(
                      icon: Icons.keyboard_arrow_right_rounded,
                      size: 50,
                      iconSize: 28,
                      iconColor: AppColors.ink,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${toFaDigits('${playlist.tracks.length}')} آهنگ',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: CapsuleButton(
                        label: 'پخش',
                        icon: Icons.play_arrow_rounded,
                        height: 48,
                        fontSize: 14,
                        onTap: () => playlists.play(playlist),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CapsuleButton(
                        label: 'تصادفی',
                        icon: Icons.shuffle_rounded,
                        height: 48,
                        fontSize: 14,
                        onTap: () =>
                            playlists.play(playlist, shuffle: true),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: playlist.tracks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'این پلی‌لیست خالی است',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'از منوی آهنگ‌ها «افزودن به پلی‌لیست» را انتخاب کنید',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 40),
                        itemCount: playlist.tracks.length,
                        itemBuilder: (context, index) {
                          final track = playlist.tracks[index];
                          return SongTile(
                            track: track,
                            isCurrent: currentId == track.id,
                            onPlay: () => context
                                .read<PlayerProvider>()
                                .playQueue(playlist.tracks, startIndex: index),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.swap_vert_rounded,
                                size: 20,
                                color: AppColors.inkSecondary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              color: AppColors.surface,
                              onSelected: (value) async {
                                switch (value) {
                                  case 'up':
                                    if (index > 0) {
                                      await playlists.moveTrack(
                                        playlist.id,
                                        index,
                                        index - 1,
                                      );
                                    }
                                  case 'down':
                                    if (index < playlist.tracks.length - 1) {
                                      await playlists.moveTrack(
                                        playlist.id,
                                        index,
                                        index + 1,
                                      );
                                    }
                                  case 'remove':
                                    await playlists.removeTrack(
                                      playlist.id,
                                      track.id,
                                    );
                                  case 'addMore':
                                    // باز کردن تب کتابخانه برای افزودن
                                    showAddToPlaylistSheet(context, track);
                                }
                              },
                              itemBuilder: (context) => <PopupMenuEntry<String>>[
                                const PopupMenuItem(
                                  value: 'up',
                                  height: 44,
                                  child: Text(
                                    'بردن به بالا',
                                    style: TextStyle(fontSize: 13.5),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'down',
                                  height: 44,
                                  child: Text(
                                    'بردن به پایین',
                                    style: TextStyle(fontSize: 13.5),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'remove',
                                  height: 44,
                                  child: Text(
                                    'حذف از پلی‌لیست',
                                    style: TextStyle(fontSize: 13.5),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
