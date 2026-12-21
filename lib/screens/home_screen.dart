import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../core/app_shadows.dart';
import '../core/formatters.dart';
import '../core/jalali_date.dart';
import '../screens/now_playing_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/liquid_slider.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/peanut_controls.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sheets.dart';
import '../widgets/sleep_ripple.dart';
import '../widgets/track_artwork.dart';
import 'drive_screen.dart';

/// صفحه‌ی اصلی — بازآفرینی چیدمان bento طرح مرجع:
/// هدر + ساعت آنالوگ + کارت تیره‌ی آلبوم + کپسول وضعیت + شبکه‌ی ویجت‌ها.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// پرش به تب دیگر (خانه → کتابخانه/تنظیمات).
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderCard(onNavigate: onNavigate),
            const SizedBox(height: 18),
            const _DialRow(),
            const SizedBox(height: 18),
            const _StatusRow(),
            const SizedBox(height: 18),
            // «گوش دوباره» — در صورتی که چیزی پخش شده باشد
            const _RecentsStrip(),
            const SizedBox(height: 18),
            const _DriveCard(),
            const SizedBox(height: 18),
            _BentoGrid(
              favoriteCount: library.favorites.length,
              totalTracks: library.allTracks.length,
              onOpenFavorites: () {
                library.setFavoritesOnly(true);
                onNavigate?.call(1);
              },
            ),
            const SizedBox(height: 22),
            // امضای سازنده
            const Center(
              child: Text(
                'طراحی و توسعه: $kDeveloperName',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------
// کارت ورود به «حالت رانندگی»
// --------------------------------------------------------------------

class _DriveCard extends StatelessWidget {
  const _DriveCard();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(DriveScreen.route()),
      child: NeuCard(
        style: NeuStyle.raised,
        radius: 30,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.accentGradient,
                shape: BoxShape.circle,
                boxShadow: AppShadows.glow(blur: 12),
              ),
              child: const Icon(
                Icons.directions_car_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'حالت رانندگی',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'دکمه‌های بزرگ، کنترل با کشیدن انگشت، حالت شب',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.inkSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۱) کارت هدر — مثل «Current block» طرح مرجع
// --------------------------------------------------------------------

class _HeaderCard extends StatefulWidget {
  const _HeaderCard({this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  State<_HeaderCard> createState() => _HeaderCardState();
}

class _HeaderCardState extends State<_HeaderCard> {
  DateTime _now = DateTime.now();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String get _greeting {
    final h = _now.hour;
    if (h < 5) return 'شب آرام';
    if (h < 12) return 'صبح بخیر';
    if (h < 17) return 'ظهر بخیر';
    if (h < 20) return 'عصر بخیر';
    return 'شب بخیر';
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final jalali = JalaliDate.fromDateTime(_now);

    return NeuCard(
      style: NeuStyle.raised,
      radius: 32,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${jalali.formatFull(_now)} · ${formatClock(_now)} ${meridiemFa(_now)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NeuButton(
                icon: Icons.favorite_rounded,
                size: 44,
                iconSize: 19,
                iconColor: AppColors.accent,
                tooltip: 'علاقه‌مندی‌ها',
                onTap: () {
                  context.read<LibraryProvider>().setFavoritesOnly(true);
                  widget.onNavigate?.call(1);
                },
              ),
              const SizedBox(width: 10),
              NeuButton(
                icon: Icons.tune_rounded,
                size: 44,
                iconSize: 20,
                tooltip: 'تنظیمات',
                onTap: () => widget.onNavigate?.call(3),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // قرص «در حال پخش» — با لمس، صفحه‌ی پخش باز می‌شود
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openNowPlaying(context, player.currentTrack != null),
            child: NeuCard(
            style: NeuStyle.recessed,
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'در حال پخش',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        player.currentTrack?.title ?? 'یک آهنگ انتخاب کنید',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: player.currentTrack != null
                              ? AppColors.ink
                              : AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ModeChip(player: player),
                const SizedBox(width: 8),
                NeuButton(
                  icon: player.volume > 0
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  size: 40,
                  iconSize: 18,
                  onTap: player.toggleMute,
                ),
              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// بازکردن صفحه‌ی پخش — فقط وقتی آهنگی لود شده (وگرنه هیچ).
void _openNowPlaying(BuildContext context, bool hasTrack) {
  if (!hasTrack) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const NowPlayingScreen()),
  );
}

/// اعلان کوتاه تم‌دار.
void _homeToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.charcoal,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(milliseconds: 1600),
      ),
    );
}

/// چیپ حالت پخش (معادل تگ «DEEP» طرح مرجع).
class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.player});

  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch ((player.shuffle, player.repeatMode)) {
      (true, _) => ('تصادفی', Icons.shuffle_rounded),
      (false, final r) => switch (r) {
          RepeatState.one => ('تکرار آهنگ', Icons.repeat_one_rounded),
          RepeatState.all => ('تکرار همه', Icons.repeat_rounded),
          RepeatState.off => ('خطی', Icons.linear_scale_rounded),
        },
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppShadows.small(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۲) ردیف وسط: ساعت آنالوگ + کارت تیره‌ی آلبوم
// --------------------------------------------------------------------

class _DialRow extends StatelessWidget {
  const _DialRow();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    // ارتفاع ردیف باید مشخص باشد (داخل اسکرول ارتفاع بی‌نهایت است و
    // کارت آلبوم که Expanded دارد درست چیده نمی‌شد).
    return LayoutBuilder(builder: (context, cons) {
      final side = (cons.maxWidth - 14) * 11 / 20;
      return SizedBox(
        height: side,
        child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 11,
          child: AspectRatio(
            aspectRatio: 1,
            child: NeuCard(
              style: NeuStyle.raised,
              radius: 30,
              padding: const EdgeInsets.all(10),
              child: Center(
                child: StreamBuilder<Duration>(
                  stream: player.positionStream,
                  builder: (context, snap) {
                    final pos = snap.data ?? Duration.zero;
                    final total =
                        player.currentTrack?.duration ?? Duration.zero;
                    final progress = total.inMilliseconds == 0
                        ? 0.0
                        : (pos.inMilliseconds / total.inMilliseconds)
                            .clamp(0.0, 1.0);
                    var remaining = total - pos;
                    if (remaining.isNegative) remaining = Duration.zero;

                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ProgressRing(
                        size: 205,
                        progress: progress,
                        stroke: 11,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              total == Duration.zero
                                  ? '--:--'
                                  : formatDuration(remaining),
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              total == Duration.zero
                                  ? 'آماده‌ی پخش'
                                  : 'از ${formatDuration(total)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(flex: 9, child: _AlbumCard()),
      ],
        ),
      );
    });
  }
}

/// کارت تیره‌ی آلبوم — تنها عنصر تیره‌ی صفحه، مثل طرح مرجع.
/// لمس کاور = باز شدن صفحه‌ی پخش؛ حالت خالی = شروع پخش تصادفی.
class _AlbumCard extends StatelessWidget {
  const _AlbumCard();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;

    return NeuCard(
      style: NeuStyle.dark,
      radius: 28,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Expanded(
            child: Center(
              // اگر جا کم بود، کاور کوچک می‌شود (به‌جای سرریز روی بقیه‌ی کارت)
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (track != null) {
                      _openNowPlaying(context, true);
                    } else if (library.allTracks.isNotEmpty) {
                      player.togglePlay(); // شروع پخش تصادفی کتابخانه
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (track != null)
                        Hero(
                          tag: 'currentArtwork',
                          child: PlayingArtwork(
                            track: track,
                            playing: player.isPlaying,
                            size: 116,
                          ),
                        )
                      else
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EmptyArtwork(size: 96),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppColors.accentGlow,
                                  size: 17,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  library.allTracks.isEmpty
                                      ? 'کتابخانه آماده نیست'
                                      : 'برای شروع، لمس کنید',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onDarkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      // نشان قطره‌ای (مثل بج نارنجی طرح مرجع)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            gradient: AppColors.accentGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            track == null
                ? 'yona Player'
                : (track.album.isEmpty
                    ? track.artist
                    : '${track.artist} / ${track.album}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.onDarkSecondary,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: PeanutControls(
              compact: true,
              isPlaying: player.isPlaying,
              onPrevious: player.previous,
              onPlayPause: player.togglePlay,
              onNext: player.next,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۳) ردیف وضعیت — کپسول گرادیانی + دکمه‌ی +
// --------------------------------------------------------------------

class _StatusRow extends StatelessWidget {
  const _StatusRow();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;

    return Row(
      children: [
        Expanded(
          child: NeuCard(
            style: NeuStyle.flat,
            radius: 30,
            padding: const EdgeInsets.all(6),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: CapsuleButton(
                  label: player.isPlaying
                      ? 'در حال پخش · ${track?.artist ?? ''}'
                      : (track != null ? 'ادامه‌ی پخش' : 'پخش تصادفی کتابخانه'),
                  icon: player.isPlaying
                      ? Icons.pause_rounded
                      : Icons.shuffle_rounded,
                  trailing: player.isPlaying ? const StatusDot() : null,
                  height: 52,
                  fontSize: 14,
                  onTap: () {
                    if (player.currentTrack != null) {
                      player.togglePlay();
                    } else if (library.allTracks.isNotEmpty) {
                      player.playQueue(library.allTracks, shuffle: true);
                    } else if (library.status == LibraryStatus.noPermission) {
                      _homeToast(
                        context,
                        'برای خواندن آهنگ‌ها، اجازه‌ی دسترسی به موزیک را بدهید'
                        ' (تب کتابخانه)',
                      );
                    } else if (library.status == LibraryStatus.loading) {
                      _homeToast(context, '…در حال خواندن آهنگ‌ها');
                    } else {
                      _homeToast(context, 'هنوز آهنگی روی گوشی نیست');
                    }
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        NeuButton(
          icon: Icons.add_rounded,
          size: 56,
          iconSize: 26,
          iconColor: AppColors.accent,
          tooltip: 'افزودن به پلی‌لیست',
          onTap: track != null
              ? () => showAddToPlaylistSheet(context, track)
              : () => showCreatePlaylistDialog(context),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------
// «گوش دوباره» — نوار افقی آهنگ‌های اخیر؛ ادامه از همان‌جایی که بود.
// --------------------------------------------------------------------

class _RecentsStrip extends StatelessWidget {
  const _RecentsStrip();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();
    final recents = library.homeRecents;

    if (recents.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 17,
                color: AppColors.accent,
              ),
              const SizedBox(width: 7),
              const Text(
                'گوش دوباره',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaDigits('${recents.length}')} آهنگ اخیر',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            itemCount: recents.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final track = recents[index];
              final isCurrent = player.currentTrack?.id == track.id;
              return GestureDetector(
                onTap: () => player.playQueue(
                  recents,
                  startIndex: index,
                ),
                child: NeuCard(
                  style: isCurrent ? NeuStyle.recessed : NeuStyle.flat,
                  radius: 22,
                  width: 92,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TrackArtwork(track: track, size: 46),
                      const SizedBox(height: 7),
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? AppColors.accent
                              : AppColors.ink,
                        ),
                      ),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 8.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------
// ۴) شبکه‌ی bento پایین
// --------------------------------------------------------------------

class _BentoGrid extends StatelessWidget {
  const _BentoGrid({
    required this.favoriteCount,
    required this.totalTracks,
    required this.onOpenFavorites,
  });

  final int favoriteCount;
  final int totalTracks;
  final VoidCallback onOpenFavorites;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    // ردیف ۱: صدا (عمودی) + تایمر خواب ؛ ردیف ۲: تکرار + علاقه‌مندی‌ها
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 212,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _VolumeCard(player: player),
              const SizedBox(width: 12),
              Expanded(child: _SleepCard(player: player)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 104,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 10, child: _RepeatCard(player: player)),
              const SizedBox(width: 12),
              Expanded(
                flex: 12,
                child: _FavoritesCard(
                  count: favoriteCount,
                  ratio: totalTracks == 0
                      ? 0.0
                      : (favoriteCount / totalTracks).clamp(0.0, 1.0),
                  onTap: onOpenFavorites,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VolumeCard extends StatelessWidget {
  const _VolumeCard({required this.player});

  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    return NeuCard(
      style: NeuStyle.raised,
      radius: 26,
      width: 96,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        children: [
          NeuButton(
            icon: player.volume > 0
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            size: 34,
            iconSize: 17,
            onTap: player.toggleMute,
          ),
          const SizedBox(height: 8),
          Text(
            '${(player.volume * 100).round()}%',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'صدا',
            style: TextStyle(fontSize: 10.5, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: LiquidSlider(
                  value: player.volume,
                  onChanged: player.setVolume,
                  length: 118,
                  thickness: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SleepCard extends StatelessWidget {
  const _SleepCard({required this.player});

  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final remaining = player.sleepRemaining;
    final active = remaining != null;

    String big;
    String caption;
    if (active) {
      final m = remaining.inMinutes;
      final s = remaining.inSeconds % 60;
      big = '$m:${s.toString().padLeft(2, '0')}';
      caption = 'تا توقف پخش';
    } else {
      big = 'خاموش';
      caption = 'لمس: تایمر خواب';
    }

    return GestureDetector(
      onTap: player.cycleSleepTimer,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: 26,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'خواب آرام',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'تایمر توقف پخش',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.inkSecondary,
              ),
            ),
            Expanded(
              child: Center(
                child: SleepRipple(
                  size: 140,
                  active: active,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        big,
                        style: TextStyle(
                          fontSize: active ? 22 : 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        caption,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepeatCard extends StatelessWidget {
  const _RepeatCard({required this.player});

  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final mode = player.repeatMode;
    final label = switch (mode) {
      RepeatState.off => 'خاموش',
      RepeatState.all => 'همه',
      RepeatState.one => 'این آهنگ',
    };
    final icon = switch (mode) {
      RepeatState.off => Icons.repeat_rounded,
      RepeatState.all => Icons.repeat_rounded,
      RepeatState.one => Icons.repeat_one_rounded,
    };
    final active = mode != RepeatState.off;

    return GestureDetector(
      onTap: player.cycleRepeat,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: 26,
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: active ? AppColors.accent : AppColors.inkSecondary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'تکرار',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 44,
                height: 24,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.accent.withValues(alpha: 0.22)
                      : AppColors.recessed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 200),
                  alignment: active
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    width: 19,
                    height: 19,
                    decoration: BoxDecoration(
                      gradient:
                          active ? AppColors.accentGradient : null,
                      color: active ? null : AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.small(blur: 5, offset: 2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesCard extends StatelessWidget {
  const _FavoritesCard({
    required this.count,
    required this.ratio,
    required this.onTap,
  });

  final int count;

  /// سهم واقعی علاقه‌مندی‌ها از کل کتابخانه (قبلش عدد تزئینی ثابت بود).
  final double ratio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: 26,
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            ProgressRing(
              size: 56,
              progress: ratio <= 0.01 ? 0.03 : ratio,
              stroke: 5,
              showTicks: false,
              showHand: false,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'علاقه‌مندی‌ها',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'آهنگ نشان‌شده',
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
