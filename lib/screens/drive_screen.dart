import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';
import '../core/dark_mode.dart';
import '../core/formatters.dart';
import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/track_artwork.dart';

/// حالت رانندگی — رابط ساده با دکمه‌های بزرگ و ژست‌های لمسی؛
/// تا راننده مجبور نباشد برای کارهای ساده چشم از جاده بردارد.
///
/// ژست‌ها (روی ناحیه‌ی کاور و عنوان):
///  • یک ضربه: پخش / توقف
///  • کشیدن به چپ: آهنگ بعدی      • کشیدن به راست: آهنگ قبلی
///  • کشیدن به بالا / پایین: بلند / کم کردن صدا
class DriveScreen extends StatefulWidget {
  const DriveScreen({super.key});

  /// مسیر ورود به این صفحه.
  static Route<void> route() => MaterialPageRoute<void>(
        builder: (_) => const DriveScreen(),
        fullscreenDialog: true,
      );

  @override
  State<DriveScreen> createState() => _DriveScreenState();
}

class _DriveScreenState extends State<DriveScreen> {
  late bool _night = _isNightNow();
  DateTime _now = DateTime.now();
  Timer? _clock;
  double _volumeAccum = 0;

  static bool _isNightNow() {
    final h = DateTime.now().hour;
    return h >= 19 || h < 6;
  }

  @override
  void initState() {
    super.initState();
    // تمام‌صفحه: نوار وضعیت و دکمه‌های سیستم مزاحم نباشند
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  bool _themeChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // اگر کل برنامه تیره است، حالت رانندگی هم از اول شب باشد
    if (!_themeChecked) {
      _themeChecked = true;
      if (DarkScope.of(context)) _night = true;
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _tick() => HapticFeedback.mediumImpact();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;
    final c = _DriveColors(night: _night);

    // رنگ‌های این صفحه خودشان شب/روز دارند؛ فقط فیلترِ «تیره» سراسری خنثی
    // می‌شود (در حالت روشن پوسته‌ی فعال — مثلاً Aurora — روی صفحه می‌ماند).
    return UndoDarkWhenDark(
      child: Scaffold(
      backgroundColor: c.backgroundTop,
      body: Container(
        decoration: BoxDecoration(gradient: c.background),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topBar(context, c),
                const SizedBox(height: 8),
                if (track == null)
                  Expanded(child: _emptyState(context, c, player, library))
                else ...[
                  Expanded(child: _nowPlaying(c, player, track)),
                  const SizedBox(height: 6),
                  _DriveProgress(player: player, track: track, colors: c),
                  const SizedBox(height: 8),
                  _mainControls(c, player),
                  const SizedBox(height: 12),
                  _volumeRow(c, player),
                  const SizedBox(height: 12),
                  _toggleRow(context, c, player, library, track),
                ],
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // نوار بالا: خروج، ساعت، شب/روز
  // ------------------------------------------------------------------

  Widget _topBar(BuildContext context, _DriveColors c) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          _DriveButton(
            icon: Icons.close_rounded,
            size: 60,
            iconSize: 30,
            colors: c,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatClock(_now),
                  style: TextStyle(
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: c.ink,
                  ),
                ),
                Text(
                  'حالت رانندگی · ${meridiemFa(_now)}',
                  style: TextStyle(fontSize: 12, color: c.secondary),
                ),
              ],
            ),
          ),
          _DriveButton(
            icon: _night ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            size: 60,
            iconSize: 28,
            colors: c,
            onTap: () => setState(() => _night = !_night),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // ناحیه‌ی کاور و عنوان (با ژست)
  // ------------------------------------------------------------------

  Widget _nowPlaying(_DriveColors c, PlayerProvider player, Track track) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _tick();
        player.togglePlay();
      },
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) {
          _tick();
          player.next();
        } else if (v > 250) {
          _tick();
          player.previous();
        }
      },
      onVerticalDragUpdate: (d) {
        // بالا = بلندتر. برای اینکه هر فریم روی دیسک ننویسیم، پله‌ای اعمال می‌شود.
        _volumeAccum += -d.delta.dy / 260;
        if (_volumeAccum.abs() >= 0.04) {
          player.setVolume(player.volume + _volumeAccum);
          _volumeAccum = 0;
        }
      },
      onVerticalDragEnd: (_) => _volumeAccum = 0,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedScale(
                  scale: player.isPlaying ? 1 : 0.92,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  child: SizedBox(
                    width: 230,
                    height: 230,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PlayingArtwork(
                          track: track,
                          playing: player.isPlaying,
                          size: 230,
                        ),
                        if (!player.isPlaying)
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.38),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 54,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            track.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            track.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: c.secondary),
          ),
          const SizedBox(height: 4),
          Text(
            'ضربه: پخش/توقف · کشیدن چپ و راست: آهنگ · بالا و پایین: صدا',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              color: c.secondary.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // دکمه‌های اصلی: قبلی / پخش / بعدی
  // ------------------------------------------------------------------

  Widget _mainControls(_DriveColors c, PlayerProvider player) {
    // همیشه چپ→راست: «قبلی» سمت چپ و «بعدی» سمت راست
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _DriveButton(
            icon: Icons.skip_previous_rounded,
            size: 96,
            iconSize: 50,
            colors: c,
            onTap: () {
              _tick();
              player.previous();
            },
          ),
          _DriveButton(
            icon: player.isPlaying
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
            size: 132,
            iconSize: 72,
            accent: true,
            colors: c,
            onTap: () {
              _tick();
              player.togglePlay();
            },
          ),
          _DriveButton(
            icon: Icons.skip_next_rounded,
            size: 96,
            iconSize: 50,
            colors: c,
            onTap: () {
              _tick();
              player.next();
            },
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // صدا: کم / زیاد
  // ------------------------------------------------------------------

  Widget _volumeRow(_DriveColors c, PlayerProvider player) {
    final vol = player.volume.clamp(0.0, 1.0).toDouble();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          _DriveButton(
            icon: Icons.volume_down_rounded,
            size: 72,
            iconSize: 34,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              player.setVolume(vol - 0.1);
            },
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  vol <= 0 ? 'بی‌صدا' : '${(vol * 100).round()}%',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: SizedBox(
                      height: 10,
                      child: Stack(
                        children: [
                          Container(color: c.track),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: vol,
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
                ),
              ],
            ),
          ),
          _DriveButton(
            icon: Icons.volume_up_rounded,
            size: 72,
            iconSize: 34,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              player.setVolume(vol + 0.1);
            },
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // کلیدهای میان‌بر: تصادفی، تکرار، علاقه‌مندی، خواب
  // ------------------------------------------------------------------

  Widget _toggleRow(
    BuildContext context,
    _DriveColors c,
    PlayerProvider player,
    LibraryProvider library,
    Track track,
  ) {
    final repeat = player.repeatMode;
    final fav = library.isFavorite(track.id);
    final sleepLeft = player.sleepRemaining;

    final repeatLabel = switch (repeat) {
      RepeatState.off => 'تکرار',
      RepeatState.all => 'همه',
      RepeatState.one => 'یکی',
    };

    return Row(
      children: [
        Expanded(
          child: _DriveTile(
            icon: Icons.shuffle_rounded,
            label: 'تصادفی',
            active: player.shuffle,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              player.toggleShuffle();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _DriveTile(
            icon: repeat == RepeatState.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            label: repeatLabel,
            active: repeat != RepeatState.off,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              player.cycleRepeat();
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _DriveTile(
            icon: fav
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            label: 'علاقه',
            active: fav,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              library.toggleFavorite(track);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _DriveTile(
            icon: Icons.bedtime_rounded,
            label: sleepLeft == null ? 'خواب' : '${sleepLeft.inMinutes + 1} د',
            active: sleepLeft != null,
            colors: c,
            onTap: () {
              HapticFeedback.selectionClick();
              // تعیین مدت با خود کاربر (دقیقه/ساعت دلخواه)
              showSleepTimerSheet(context);
            },
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------
  // وقتی هنوز آهنگی انتخاب نشده
  // ------------------------------------------------------------------

  Widget _emptyState(
    BuildContext context,
    _DriveColors c,
    PlayerProvider player,
    LibraryProvider library,
  ) {
    // بیشتر از ۳ آهنگ — تا ۸ آهنگ اخیر نشان داده می‌شود
    final recents = library.recents.take(8).toList();
    final hasLibrary = library.allTracks.isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Icon(Icons.directions_car_rounded, size: 72, color: AppColors.accent),
          const SizedBox(height: 16),
          Text(
            hasLibrary
                ? 'آماده‌ی رانندگی'
                : 'آهنگی پیدا نشد؛ ابتدا مجوز و کتابخانه را بررسی کنید',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 28),
          if (hasLibrary) ...[
            // صف = کل لیست (مثل قبل)؛ هم پخش مرتب، هم پخش تصادفی
            _BigCapsule(
              label: 'پخش همه‌ی آهنگ‌ها',
              icon: Icons.play_circle_fill_rounded,
              onTap: () {
                _tick();
                player.playQueue(library.allTracks);
              },
            ),
            const SizedBox(height: 10),
            _BigCapsule(
              label: 'پخش تصادفی همه‌ی آهنگ‌ها',
              icon: Icons.shuffle_rounded,
              onTap: () {
                _tick();
                player.playQueue(library.allTracks, shuffle: true);
              },
            ),
          ],
          if (recents.isNotEmpty) ...[
            const SizedBox(height: 26),
            Text(
              'آخرین پخش‌شده‌ها',
              style: TextStyle(fontSize: 14, color: c.secondary),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < recents.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecentTile(
                  track: recents[i],
                  colors: c,
                  onTap: () {
                    _tick();
                    // مثل قبل: صف = کل لیست؛ آهنگِ لمس‌شده فقط نقطه‌ی
                    // شروع است (نه صفِ ۳تاییِ آهنگ‌های اخیر).
                    final all = library.allTracks;
                    final idx =
                        all.indexWhere((t) => t.id == recents[i].id);
                    if (idx >= 0) {
                      player.playQueue(all, startIndex: idx);
                    } else {
                      player.playQueue(recents, startIndex: i);
                    }
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ======================================================================
// رنگ‌های شب/روز
// ======================================================================

class _DriveColors {
  const _DriveColors({required this.night});

  final bool night;

  Color get backgroundTop =>
      night ? const Color(0xFF16181A) : AppColors.background;

  LinearGradient get background => night
      ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF16181A), Color(0xFF0D0E0F)],
        )
      : AppColors.backgroundGradient;

  Color get ink => night ? AppColors.onDark : AppColors.ink;
  Color get secondary =>
      night ? const Color(0xFF9EA3A8) : AppColors.inkSecondary;
  Color get button => night ? const Color(0xFF26292C) : AppColors.surface;
  Color get track => night ? const Color(0xFF34373B) : AppColors.recessed;
  Color get icon => night ? AppColors.onDark : const Color(0xFF4A4F54);

  List<BoxShadow> get shadows => night
      ? <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            offset: const Offset(4, 5),
            blurRadius: 12,
          ),
        ]
      : AppShadows.raised(blur: 16, offset: 6);
}

// ======================================================================
// ویجت‌های بزرگ و لمس‌پسند
// ======================================================================

/// دکمه‌ی گرد بزرگ.
class _DriveButton extends StatefulWidget {
  const _DriveButton({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.colors,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final _DriveColors colors;
  final VoidCallback onTap;
  final bool accent;

  @override
  State<_DriveButton> createState() => _DriveButtonState();
}

class _DriveButtonState extends State<_DriveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: widget.accent ? AppColors.accentGradient : null,
            color: widget.accent ? null : c.button,
            boxShadow: widget.accent ? AppShadows.glow(blur: 22) : c.shadows,
          ),
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: widget.accent ? Colors.white : c.icon,
          ),
        ),
      ),
    );
  }
}

/// کاشی مربع‌گوشه‌گرد (تصادفی/تکرار/علاقه/خواب).
class _DriveTile extends StatefulWidget {
  const _DriveTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final _DriveColors colors;
  final VoidCallback onTap;

  @override
  State<_DriveTile> createState() => _DriveTileState();
}

class _DriveTileState extends State<_DriveTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final active = widget.active;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 84,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: active ? AppColors.accentGradient : null,
            color: active ? null : c.button,
            boxShadow: active ? AppShadows.glow(blur: 14) : c.shadows,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 32,
                color: active ? Colors.white : c.icon,
              ),
              const SizedBox(height: 4),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : c.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نوار پیشرفت ضخیم؛ با لمس یا کشیدن، به آن نقطه می‌پرد.
class _DriveProgress extends StatelessWidget {
  const _DriveProgress({
    required this.player,
    required this.track,
    required this.colors,
  });

  final PlayerProvider player;
  final Track track;
  final _DriveColors colors;

  @override
  Widget build(BuildContext context) {
    final total = track.durationMs <= 0 ? Duration.zero : track.duration;

    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final pos = snap.data ?? Duration.zero;
        final p = total.inMilliseconds == 0
            ? 0.0
            : (pos.inMilliseconds / total.inMilliseconds)
                .clamp(0.0, 1.0)
                .toDouble();
        var remaining = total - pos;
        if (remaining.isNegative) remaining = Duration.zero;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(
              builder: (context, cons) {
                void seekTo(double dx) {
                  if (total.inMilliseconds == 0 || cons.maxWidth <= 0) return;
                  final f = (dx / cons.maxWidth).clamp(0.0, 1.0).toDouble();
                  player.seek(
                    Duration(milliseconds: (total.inMilliseconds * f).round()),
                  );
                }

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => seekTo(d.localPosition.dx),
                  onHorizontalDragUpdate: (d) => seekTo(d.localPosition.dx),
                  child: SizedBox(
                    height: 40,
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 16,
                          child: Stack(
                            children: [
                              Container(color: colors.track),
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
                    ),
                  ),
                );
              },
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(pos),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.secondary,
                    ),
                  ),
                  Text(
                    total == Duration.zero
                        ? '--:--'
                        : '-${formatDuration(remaining)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// کپسول نارنجی بزرگ.
class _BigCapsule extends StatelessWidget {
  const _BigCapsule({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.circular(46),
          boxShadow: AppShadows.glow(blur: 22),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 34, color: Colors.white),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ردیف بزرگ یک آهنگ اخیر.
class _RecentTile extends StatelessWidget {
  const _RecentTile({
    required this.track,
    required this.colors,
    required this.onTap,
  });

  final Track track;
  final _DriveColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 84,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: colors.button,
          borderRadius: BorderRadius.circular(26),
          boxShadow: colors.shadows,
        ),
        child: Row(
          children: [
            TrackArtwork(track: track, size: 58),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: colors.secondary),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.play_circle_fill_rounded,
              size: 40,
              color: AppColors.accent,
            ),
          ],
        ),
      ),
    );
  }
}
