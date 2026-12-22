import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/bubble_cover.dart';
import '../widgets/bubble_pop.dart';
import '../widgets/liquid_slider.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/player_controls_row.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sheets.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/track_artwork.dart';
import '../widgets/track_edit_sheet.dart';

/// صفحه‌ی تمام‌صف پخش: کاور حبابی داخل حلقه‌ی پیشرفت + سیک مایع
/// + کنترل‌های پخش (قبلی/بعدی/تصادفی/تکرار) + ابزارها (علاقه‌مندی،
/// پلی‌لیست، سرعت، خواب).
class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  /// مقدار محلی هنگام درگ سیک‌بار (تا پرش‌های ناجور دیده نشود).
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: track == null
                ? _buildEmpty(context)
                : Column(
                    children: [
                      const SizedBox(height: 6),
                      _buildTopBar(context, player),
                      const SizedBox(height: 14),
                      Expanded(child: Center(child: _buildArtwork(context, player))),
                      const SizedBox(height: 18),
                      _buildSeekBar(player, track.duration),
                      const SizedBox(height: 14),
                      _buildControls(player),
                      const SizedBox(height: 16),
                      _buildToolsRow(context, player, library, track.id),
                      const SizedBox(height: 18),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const EmptyArtwork(size: 130),
          const SizedBox(height: 20),
          const Text(
            'هنوز چیزی پخش نمی‌شود',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 20),
          NeuButton(
            icon: Icons.keyboard_arrow_down_rounded,
            size: 52,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, PlayerProvider player) {
    return Row(
      children: [
        NeuButton(
          icon: Icons.keyboard_arrow_down_rounded,
          size: 50,
          iconSize: 28,
          iconColor: AppColors.ink,
          onTap: () => Navigator.of(context).pop(),
        ),
        const Spacer(),
        NeuCard(
          style: NeuStyle.recessed,
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: const Text(
            'در حال پخش',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        const Spacer(),
        NeuButton(
          icon: Icons.queue_music_rounded,
          size: 50,
          iconSize: 22,
          iconColor: AppColors.ink,
          tooltip: 'صف پخش',
          onTap: () => showQueueSheet(context),
        ),
      ],
    );
  }

  Widget _buildArtwork(BuildContext context, PlayerProvider player) {
    final track = player.currentTrack!;

    return NeuCard(
      style: NeuStyle.dark,
      radius: 40,
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // صحنه‌ی «حباب بترک»: با هر تعویض آهنگ، حبابِ قدیمی می‌ترکند
          // (قطره‌ها + حلقه‌های شوک) و حباب آهنگ تازه به‌سرعت باد می‌کند.
          BubblePopStage(
            trackKey: track.id,
            direction: player.switchDirection,
            child: StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (context, snap) {
                final pos = snap.data ?? Duration.zero;
                final total = track.duration;
                final progress = total.inMilliseconds == 0
                    ? 0.0
                    : (pos.inMilliseconds / total.inMilliseconds)
                        .clamp(0.0, 1.0);
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ProgressRing(
                    size: 228,
                    progress: _dragValue ?? progress,
                    stroke: 7,
                    showTicks: false,
                    showHand: false,
                    child: Hero(
                      tag: 'currentArtwork',
                      child: BubbleCover(
                        track: track,
                        playing: player.isPlaying,
                        size: 168,
                        // خط نازک نامظم دور کاور — امضای تم
                        ring: true,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          // تعویض نرم عنوان/خواننده هم‌جهت با دکمه‌ی بعدی/قبلی
          _AnimatedTrackText(
            text: track.title,
            direction: player.switchDirection,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.onDark,
            ),
          ),
          const SizedBox(height: 5),
          _AnimatedTrackText(
            text: track.artist,
            direction: player.switchDirection,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.onDarkSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeekBar(PlayerProvider player, Duration total) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final pos = snap.data ?? Duration.zero;
        final progress = total.inMilliseconds == 0
            ? 0.0
            : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
        final value = _dragValue ?? progress;

        return Directionality(
          // سیک‌بار همیشه چپ→راست (قرارداد پخش‌کننده‌ها)
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: LiquidSlider(
                  axis: Axis.horizontal,
                  value: value,
                  length: 320,
                  thickness: 28,
                  onChanged: (v) => setState(() => _dragValue = v),
                  onChangeEnd: (v) {
                    player.seek(
                      Duration(
                        milliseconds: (total.inMilliseconds * v).round(),
                      ),
                    );
                    setState(() => _dragValue = null);
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${formatDuration(pos)} / ${formatDuration(total)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 0.5,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControls(PlayerProvider player) {
    return PlayerControlsRow(
      isPlaying: player.isPlaying,
      onPrevious: player.previous,
      onPlayPause: player.togglePlay,
      onNext: player.next,
      shuffleEnabled: player.shuffle,
      onToggleShuffle: player.toggleShuffle,
      repeatState: player.repeatMode,
      onCycleRepeat: player.cycleRepeat,
    );
  }

  Widget _buildToolsRow(
    BuildContext context,
    PlayerProvider player,
    LibraryProvider library,
    int trackId,
  ) {
    final fav = library.isFavorite(trackId);
    final track = player.currentTrack!;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          NeuButton(
            icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 50,
            iconSize: 21,
            iconColor: fav ? AppColors.accent : AppColors.inkSecondary,
            tooltip: 'علاقه‌مندی',
            onTap: () => library.toggleFavorite(track),
          ),
          const SizedBox(width: 12),
          NeuButton(
            icon: Icons.edit_rounded,
            size: 50,
            iconSize: 20,
            iconColor: AppColors.inkSecondary,
            tooltip: 'ویرایش اطلاعات آهنگ',
            onTap: () => showTrackEditSheet(context, track),
          ),
          const SizedBox(width: 12),
          NeuButton(
            icon: Icons.playlist_add_rounded,
            size: 50,
            iconSize: 22,
            iconColor: AppColors.inkSecondary,
            tooltip: 'افزودن به پلی‌لیست',
            onTap: () => showAddToPlaylistSheet(context, track),
          ),
          const SizedBox(width: 12),
          NeuButton(
            size: 50,
            tooltip: 'سرعت پخش',
            onTap: player.cycleSpeed,
            child: Text(
              '${player.speed}×',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          NeuButton(
            icon: Icons.nights_stay_rounded,
            size: 50,
            iconSize: 21,
            iconColor:
                player.sleepActive ? AppColors.accent : AppColors.inkSecondary,
            tooltip: 'تایمر خواب',
            onTap: () => showSleepTimerSheet(context),
          ),
        ],
      ),
    );
  }
}

/// تعویض نرم و جهت‌دارِ متن عنوان/خواننده هنگام عوض شدن آهنگ.
class _AnimatedTrackText extends StatelessWidget {
  const _AnimatedTrackText({
    required this.text,
    required this.direction,
    required this.style,
  });

  final String text;
  final int direction;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: <Widget?>[
          ...previousChildren,
          if (currentChild != null) currentChild,
        ].cast<Widget>(),
      ),
      transitionBuilder: (child, anim) {
        final dir = direction >= 0 ? 1.0 : -1.0;
        return SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0.4 * dir, 0),
            end: Offset.zero,
          ).animate(anim),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}
