import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../models/track.dart';
import '../state/player_provider.dart';
import '../state/playlists_provider.dart';
import 'capsule_button.dart';
import 'neu_button.dart';
import 'neu_card.dart';
import 'song_tile.dart';

/// شیت «صف پخش» — لیست ترتیب صف با پرش مستقیم.
Future<void> showQueueSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      final player = sheetContext.watch<PlayerProvider>();
      final tracks = player.queue;
      final currentId = player.currentTrack?.id;

      return Container(
        height: MediaQuery.of(sheetContext).size.height * 0.72,
        margin: const EdgeInsets.all(14),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 34,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(top: 4, bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.recessed,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const Text(
                      'صف پخش',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${tracks.length} آهنگ',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: tracks.isEmpty
                    ? const Center(
                        child: Text(
                          'صف خالی است',
                          style: TextStyle(color: AppColors.inkSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: tracks.length,
                        itemBuilder: (context, index) {
                          final t = tracks[index];
                          return SongTile(
                            track: t,
                            isCurrent: t.id == currentId,
                            onPlay: () {
                              player.jumpToQueueIndex(index);
                              Navigator.of(sheetContext).pop();
                            },
                            trailing: NeuButton(
                              icon: Icons.close_rounded,
                              size: 34,
                              iconSize: 16,
                              onTap: () =>
                                  player.removeFromQueue(index),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// شیت «افزودن به پلی‌لیست».
Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final playlists = sheetContext.watch<PlaylistsProvider>();

      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.6,
        ),
        margin: const EdgeInsets.all(14),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 34,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(top: 4, bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.recessed,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'افزودن «${track.title}» به پلی‌لیست',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    _ActionRow(
                      icon: Icons.add_rounded,
                      label: 'پلی‌لیست جدید',
                      onTap: () async {
                        final navigator = Navigator.of(sheetContext);
                        await showCreatePlaylistDialog(
                          sheetContext,
                          initialTrack: track,
                        );
                        navigator.pop();
                      },
                    ),
                    if (playlists.playlists.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Text(
                          'هنوز پلی‌لیستی ندارید؛ اولی را بسازید!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      )
                    else
                      ...playlists.playlists.map(
                        (p) => _ActionRow(
                          icon: p.tracks.isEmpty
                              ? Icons.queue_music_rounded
                              : Icons.music_note_rounded,
                          label: '${p.name} (${p.tracks.length})',
                          onTap: () async {
                            await playlists.addTrack(p.id, track);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// دیالوگ ساخت پلی‌لیست جدید.
Future<void> showCreatePlaylistDialog(
  BuildContext context, {
  Track? initialTrack,
}) {
  final controller = TextEditingController();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'پلی‌لیست جدید',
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
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppColors.ink,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                    hintText: 'نام پلی‌لیست…',
                    hintStyle: TextStyle(
                      color: AppColors.inkSecondary,
                      fontSize: 13.5,
                    ),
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
                    label: 'ایجاد',
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 26),
                    fontSize: 14,
                    onTap: () async {
                      final playlists =
                          dialogContext.read<PlaylistsProvider>();
                      await playlists.create(
                        controller.text,
                        withTrack: initialTrack,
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
      );
    },
  );
}
