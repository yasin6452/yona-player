import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import 'blob.dart';
import 'playing_indicator.dart';
import 'sheets.dart';
import 'track_artwork.dart';
import 'track_edit_sheet.dart';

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
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.passthrough,
            alignment: AlignmentDirectional.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: isCurrent
                      ? AppColors.recessed.withValues(alpha: 0.9)
                      : Colors.transparent,
                  // ته‌رنگ نارنجیِ ملایم فقط برای ردیف جاری
                  gradient: isCurrent
                      ? LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            AppColors.accent.withValues(alpha: 0.14),
                            AppColors.accent.withValues(alpha: 0.03),
                          ],
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    _currentArtworkOverlay(player),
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
                              color:
                                  isCurrent ? AppColors.accent : AppColors.ink,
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
              // کپسول «مایع» لبه‌ی شروع — نشان ضربان‌دار آهنگ جاری
              if (isCurrent)
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  start: 2,
                  child: _LiquidTab(playing: player.isPlaying),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// کاور + پرده‌ی تیره‌ی «ردیف جاری» با اکولایزر (شکل حباب رعایت می‌شود).
  Widget _currentArtworkOverlay(PlayerProvider player) {
    final seed = track.id % 997 + 5;
    return Stack(
      children: [
        TrackArtwork(track: track, size: 46),
        if (isCurrent)
          Positioned.fill(
            child: ClipPath(
              clipper: BlobClipper(seed: seed),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: Container(
                  key: ValueKey<bool>(player.isPlaying),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal.withValues(
                      alpha: player.isPlaying ? 0.42 : 0.30,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: EqualizerBars(
                    size: 18,
                    playing: player.isPlaying,
                    dimmed: true,
                  ),
                ),
              ),
            ),
          ),
      ],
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
          case 'edit':
            showTrackEditSheet(context, track);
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
        const PopupMenuDivider(height: 6),
        const PopupMenuItem(
          value: 'edit',
          height: 44,
          child: Row(
            children: [
              Icon(Icons.edit_rounded,
                  size: 17, color: AppColors.accent),
              SizedBox(width: 10),
              Text(
                'ویرایش اطلاعات · حذف دائمی',
                style: TextStyle(fontSize: 13.5),
              ),
            ],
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

/// کپسول «مایع» لبه‌ی ردیف جاری — مثل قطره‌ی رنگ نارنجی، با ضربان
/// پخش بالا و پایین می‌رود؛ در pause کوتاه و ساکن می‌ماند.
class _LiquidTab extends StatefulWidget {
  const _LiquidTab({required this.playing});

  final bool playing;

  @override
  State<_LiquidTab> createState() => _LiquidTabState();
}

class _LiquidTabState extends State<_LiquidTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final b = Curves.easeInOut.transform(_pulse.value);
        return Container(
          width: 4,
          height: widget.playing ? 24 + 10 * b : 16,
          decoration: const ShapeDecoration(
            gradient: AppColors.accentGradient,
            shape: StadiumBorder(),
          ),
        );
      },
    );
  }
}
