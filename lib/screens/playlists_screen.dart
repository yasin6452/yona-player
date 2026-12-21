import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/playlist.dart';
import '../state/playlists_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/pressable.dart';
import '../widgets/sheets.dart';
import '../widgets/track_artwork.dart';
import 'playlist_detail_screen.dart';

/// تب پلی‌لیست‌ها.
class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final playlists = context.watch<PlaylistsProvider>();
    final list = playlists.playlists;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'پلی‌لیست‌ها',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                CapsuleButton(
                  label: 'پلی‌لیست جدید',
                  icon: Icons.add_rounded,
                  height: 50,
                  fontSize: 14,
                  onTap: () => showCreatePlaylistDialog(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const Center(
                    child: Text(
                      'هنوز پلی‌لیستی نساخته‌اید',
                      style: TextStyle(
                        color: AppColors.inkSecondary,
                        fontSize: 14,
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 110),
                    itemCount: list.length,
                    itemBuilder: (context, index) =>
                        _PlaylistRow(playlist: list[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final playlists = context.read<PlaylistsProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: PressableScale(
        squash: 0.035,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
          ),
        ),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 26,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (playlist.tracks.isEmpty)
                const _EmptyThumb()
              else
                TrackArtwork(track: playlist.tracks.first, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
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
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: AppColors.inkSecondary,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: AppColors.surface,
                onSelected: (value) async {
                  switch (value) {
                    case 'play':
                      playlists.play(playlist);
                    case 'shuffle':
                      playlists.play(playlist, shuffle: true);
                    case 'rename':
                      await _rename(context, playlists);
                    case 'delete':
                      await playlists.remove(playlist.id);
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem(
                    value: 'play',
                    height: 44,
                    child: Text('پخش', style: TextStyle(fontSize: 13.5)),
                  ),
                  const PopupMenuItem(
                    value: 'shuffle',
                    height: 44,
                    child:
                        Text('پخش تصادفی', style: TextStyle(fontSize: 13.5)),
                  ),
                  const PopupMenuItem(
                    value: 'rename',
                    height: 44,
                    child:
                        Text('تغییر نام', style: TextStyle(fontSize: 13.5)),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    height: 44,
                    child:
                        Text('حذف پلی‌لیست', style: TextStyle(fontSize: 13.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, PlaylistsProvider playlists) {
    final controller = TextEditingController(text: playlist.name);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تغییر نام پلی‌لیست',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              NeuCard(
                style: NeuStyle.recessed,
                radius: 20,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: controller,
                  autofocus: true,
                  style: const TextStyle(fontSize: 14.5, color: AppColors.ink),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text(
                      'انصراف',
                      style: TextStyle(color: AppColors.inkSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CapsuleButton(
                    label: 'ذخیره',
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    fontSize: 14,
                    onTap: () async {
                      await playlists.rename(
                        playlist.id,
                        controller.text,
                      );
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyThumb extends StatelessWidget {
  const _EmptyThumb();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.recessed,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(
        Icons.queue_music_rounded,
        size: 24,
        color: AppColors.inkSecondary,
      ),
    );
  }
}
