import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../screens/now_playing_screen.dart';
import '../state/player_provider.dart';
import 'neu_button.dart';
import 'neu_card.dart';
import 'pressable.dart';
import 'track_artwork.dart';

/// نوار پخش شناور — بالای منوی پایین، مثل طرح‌های مدرن.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: PressableScale(
        squash: 0.06,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()),
        ),
        child: NeuCard(
          style: NeuStyle.raised,
          radius: 26,
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // خط پیشرفت
              StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, snap) {
                  final pos = snap.data ?? Duration.zero;
                  final total = track.durationMs <= 0
                      ? Duration.zero
                      : track.duration;
                  final p = total.inMilliseconds == 0
                      ? 0.0
                      : (pos.inMilliseconds / total.inMilliseconds)
                          .clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: SizedBox(
                        height: 4,
                        child: Stack(
                          children: [
                            Container(color: AppColors.recessed),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: p,
                              child: Container(
                                decoration: const BoxDecoration(
                                  gradient: AppColors.accentGradient,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Hero(
                    tag: 'currentArtwork',
                    child: PlayingArtwork(
                      track: track,
                      playing: player.isPlaying,
                      size: 52,
                      glow: false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    // تعویض نرم عنوان در مینی‌پلیر — هم‌جهت با دکمه‌ی بعدی/قبلی
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) {
                        final dir = player.switchDirection >= 0 ? 1.0 : -1.0;
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(0.5 * dir, 0),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: anim,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                          child: FadeTransition(opacity: anim, child: child),
                        );
                      },
                      child: Column(
                        key: ValueKey<int>(track.id),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${track.artist} · ${formatDuration(track.duration)}',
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
                  ),
                  const SizedBox(width: 8),
                  NeuButton(
                    icon: player.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 44,
                    iconSize: 24,
                    iconColor: AppColors.ink,
                    onTap: player.togglePlay,
                  ),
                  const SizedBox(width: 8),
                  NeuButton(
                    icon: Icons.skip_next_rounded,
                    size: 44,
                    iconSize: 22,
                    iconColor: AppColors.ink,
                    onTap: player.next,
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
