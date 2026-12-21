import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../core/app_shadows.dart';
import '../core/dark_mode.dart';
import '../core/formatters.dart';
import '../core/jalali_date.dart';
import '../models/track.dart';
import 'drive_screen.dart';
import 'now_playing_screen.dart';
import 'source_portal_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/online_source_card.dart';
import '../widgets/peanut_controls.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sheets.dart';
import '../widgets/track_artwork.dart';

/// صفحه‌ی اصلی — **طراحی اولیه (اسکرولی) بازگشت + چینش فشرده‌ی خودکار.**
///
/// ساختار، همان طرح اولیه‌ی آشناست (به‌ترتیب از بالا):
///
///   ۱) کارت هدر: سلام + تاریخ/ساعت شمسی + قرص «در حال پخش»
///   ۲) ردیف ساعت: حلقه‌ی پیشرفت با زمان باقی‌مانده + کارت تیره‌ی آلبوم
///   ۳) ردیف وضعیت: کپسول شروع/ادامه‌ی پخش + دکمه‌ی افزودن
///   ۴) ردیف ابزارها: حالت رانندگی · تایمر پخش · حالت خواب
///   ۵) نوار «گوش دوباره»: آهنگ‌های اخیر (اگر پخشی بوده)
///   ۶) منابع آنلاین: ملودی فای + سانگ‌سرا
///   ۷) امضای «یونا پلیر — ساخته‌شده و توسعه توسط Yasin»
///
/// **چرا این نسخه همیشه دیده می‌شود:** صفحه مثل قبل داخل
/// `SingleChildScrollView` است — هیچ عنصری هرگز «نامرئی» یا قیچی نمی‌شود؛
/// اگر جا کم آمد به‌آرامی اسکرول می‌شود (رفتار آشنای قبل). اما چینش با
/// سه سطح تراکم (به‌اندازه/فشرده/خیلی فشرده) بر اساس ارتفاعِ واقعیِ گوشی
/// خودکار جمع می‌شود تا روی گوشی‌های معمولی **اصلاً نیاز به اسکرول نباشد** —
/// نه `FittedBox`، نه ارتفاع ثابت ساختگی؛ فقط اندازه‌های واقعی و ساده.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// پرش به تب دیگر (خانه → کتابخانه/تنظیمات).
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final recents = library.homeRecents;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, cons) {
          // ارتفاع واقعیِ فضای صفحه (پس از مینی‌پلیر و منوی پایین).
          final h = cons.maxHeight;

          // سه سطح تراکم — تا صفحه بدون اسکرول جا شود:
          //   roomy  (ه >= ۷۳۰): گوشی‌های بلند → نفس‌دار
          //   mid    (۶۴۰..۷۳۰): بیشترِ گوشی‌ها → فشرده
          //   tight  (ه < ۶۴۰) : گوشی‌های کوتاه → خیلی فشرده
          final roomy = h >= 730;
          final tight = h < 640;
          final gap = roomy ? 14.0 : (tight ? 8.0 : 10.0);
          final dialMax = roomy ? 195.0 : (tight ? 145.0 : 155.0);
          final stripHeight = roomy ? 90.0 : (tight ? 72.0 : 76.0);

          return MediaQuery.withClampedTextScaling(
            // فونتِ سیستم تا ۱٫۲ برابر — چیدمان نترکد.
            maxScaleFactor: 1.2,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeaderCard(onNavigate: onNavigate),
                  SizedBox(height: gap),
                  _DialRow(maxSide: dialMax),
                  SizedBox(height: gap),
                  _StatusRow(compact: tight),
                  SizedBox(height: gap),
                  const _FeaturesRow(),
                  if (recents.isNotEmpty) ...[
                    SizedBox(height: gap),
                    _RecentsStrip(
                      recents: recents,
                      height: stripHeight,
                    ),
                  ],
                  SizedBox(height: gap),
                  const _OnlineSourcesRow(),
                  const SizedBox(height: 8),
                  const _Signature(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۱) کارت هدر — سلام + تاریخ/ساعت + قرص «در حال پخش»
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
      radius: 30,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _greeting,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${jalali.formatFull(_now)} · ${formatClock(_now)} ${meridiemFa(_now)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              NeuButton(
                icon: Icons.favorite_rounded,
                size: 42,
                iconSize: 18,
                iconColor: AppColors.accent,
                tooltip: 'علاقه‌مندی‌ها',
                onTap: () {
                  context.read<LibraryProvider>().setFavoritesOnly(true);
                  widget.onNavigate?.call(1);
                },
              ),
              const SizedBox(width: 8),
              NeuButton(
                icon: Icons.tune_rounded,
                size: 42,
                iconSize: 19,
                tooltip: 'تنظیمات',
                onTap: () => widget.onNavigate?.call(3),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // قرص «در حال پخش» — با لمس، صفحه‌ی پخش باز می‌شود
          PressableScale(
            squash: 0.06,
            onTap: () => _openNowPlaying(context, player.currentTrack != null),
            child: NeuCard(
              style: NeuStyle.recessed,
              radius: 20,
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'در حال پخش',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          player.currentTrack?.title ?? 'یک آهنگ انتخاب کنید',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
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
                    size: 36,
                    iconSize: 16,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.small(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.accent),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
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
// ۲) ردیف ساعت — حلقه‌ی پیشرفت (زمان باقی‌مانده) + کارت تیره‌ی آلبوم
// --------------------------------------------------------------------

class _DialRow extends StatelessWidget {
  const _DialRow({required this.maxSide});

  /// سقف ارتفاع ردیف — با تراکمِ صفحه تنظیم می‌شود.
  final double maxSide;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    // ارتفاع ردیف باید مشخص باشد (داخل اسکرول ارتفاع بی‌نهایت است و
    // کارت آلبوم که Expanded دارد درست چیده نمی‌شد) — همان ترفند قبل.
    return LayoutBuilder(builder: (context, cons) {
      final side =
          ((cons.maxWidth - 12) * 11 / 20).clamp(110.0, maxSide).toDouble();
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
                  radius: 26,
                  padding: const EdgeInsets.all(8),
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
                            size: 200,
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
                                    fontSize: 25,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  total == Duration.zero
                                      ? 'آماده‌ی پخش'
                                      : 'از ${formatDuration(total)}',
                                  style: const TextStyle(
                                    fontSize: 11,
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
            const SizedBox(width: 12),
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
      radius: 24,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              // اگر جا کم بود، کاور کوچک می‌شود (به‌جای سرریز روی بقیه‌ی کارت)
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: PressableScale(
                  squash: 0.08,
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
                            size: 104,
                          ),
                        )
                      else
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const EmptyArtwork(size: 78),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppColors.accentGlow,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  library.allTracks.isEmpty
                                      ? 'کتابخانه آماده نیست'
                                      : 'برای شروع، لمس کنید',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.onDarkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      // نشان قطره‌ای (بج آهنگ)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            gradient: AppColors.accentGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            size: 12,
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
          const SizedBox(height: 7),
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
              fontSize: 10.5,
              color: AppColors.onDarkSecondary,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: PeanutControls(
              isPlaying: player.isPlaying,
              onPrevious: player.previous,
              onPlayPause: player.togglePlay,
              onNext: player.next,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۳) ردیف وضعیت — کپسول شروع/ادامه‌ی پخش + دکمه‌ی +
// --------------------------------------------------------------------

class _StatusRow extends StatelessWidget {
  const _StatusRow({this.compact = false});

  final bool compact;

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
            radius: 24,
            padding: const EdgeInsets.all(4),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: CapsuleButton(
                  label: player.isPlaying
                      ? 'در حال پخش · ${track?.artist ?? ''}'
                      : (track != null ? 'ادامه‌ی پخش' : 'پخش تصادفی کتابخانه'),
                  icon: player.isPlaying
                      ? Icons.pause_rounded
                      : Icons.shuffle_rounded,
                  trailing: player.isPlaying ? const StatusDot() : null,
                  height: compact ? 42 : 46,
                  fontSize: compact ? 11.5 : 12.5,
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
          size: compact ? 48 : 52,
          iconSize: 22,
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
// ۴) ردیف ابزارها — حالت رانندگی · تایمر پخش · حالت خواب
// --------------------------------------------------------------------

class _FeaturesRow extends StatelessWidget {
  const _FeaturesRow();

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final dark = context.watch<DarkModeController>();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---- حالت رانندگی ----
        Expanded(
          child: _FeatureChip(
            icon: Icons.directions_car_rounded,
            label: 'حالت رانندگی',
            active: false,
            onTap: () => Navigator.of(context).push(DriveScreen.route()),
          ),
        ),
        const SizedBox(width: 10),
        // ---- تایمر پخش (خاموشی خودکار) ----
        Expanded(
          child: _FeatureChip(
            icon: Icons.timer_outlined,
            label: player.sleepActive
                ? toFaDigits(formatDuration(player.sleepRemaining!))
                : 'تایمر پخش',
            active: player.sleepActive,
            onTap: () {
              player.cycleSleepTimer();
              _homeToast(
                context,
                player.sleepActive
                    ? 'تایمر پخش: ${toFaDigits('${player.sleepSettingMinutes}')} دقیقه'
                    : 'تایمر پخش خاموش شد',
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        // ---- حالت خواب (کم‌نور کردن صفحه) ----
        Expanded(
          child: _FeatureChip(
            icon: Icons.bedtime_rounded,
            label: 'حالت خواب',
            active: dark.sleepMode,
            onTap: () {
              final turningOn = !dark.sleepMode;
              dark.setSleepMode(turningOn);
              _homeToast(
                context,
                turningOn
                    ? 'حالت خواب روشن شد — صفحه کم‌نور می‌شود'
                    : 'حالت خواب خاموش شد',
              );
            },
          ),
        ),
      ],
    );
  }
}

/// چیپ ابزار: حباب آیکن + عنوان یک‌خطی — با فشردن ژله‌ای جمع می‌شود.
class _FeatureChip extends StatelessWidget {
  const _FeatureChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      squash: 0.12,
      onTap: onTap,
      child: NeuCard(
        style: NeuStyle.flat,
        radius: 18,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                gradient: active ? AppColors.accentGradient : null,
                color: active ? null : AppColors.recessed,
                shape: BoxShape.circle,
                boxShadow: active
                    ? AppShadows.glow(blur: 9, offset: 3)
                    : AppShadows.small(),
              ),
              child: Icon(
                icon,
                size: 15,
                color: active ? Colors.white : AppColors.accent,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.ink : AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۵) «گوش دوباره» — نوار افقی آهنگ‌های اخیر؛ ادامه از همان‌جا که بود.
// --------------------------------------------------------------------

class _RecentsStrip extends StatelessWidget {
  const _RecentsStrip({required this.recents, this.height = 80});

  final List<Track> recents;
  final double height;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 15,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              const Text(
                'گوش دوباره',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaDigits('${recents.length}')} آهنگ اخیر',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            itemCount: recents.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final track = recents[index];
              final isCurrent = player.currentTrack?.id == track.id;
              return PressableScale(
                squash: 0.1,
                onTap: () => player.playQueue(
                  recents,
                  startIndex: index,
                ),
                child: NeuCard(
                  style: isCurrent ? NeuStyle.recessed : NeuStyle.flat,
                  radius: 18,
                  width: 82,
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TrackArtwork(track: track, size: 38),
                      const SizedBox(height: 4),
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: isCurrent ? AppColors.accent : AppColors.ink,
                        ),
                      ),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 8,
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
// ۶) منابع آنلاین — هر دو از طریق وب‌اپ رسمی داخل خود اپ
// --------------------------------------------------------------------

class _OnlineSourcesRow extends StatelessWidget {
  const _OnlineSourcesRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ملودی فای — وب‌اپ رسمی (pwa.melodify.app) با ورود ماندگار
        Expanded(
          child: OnlineSourceCard(
            title: 'ملودی فای',
            subtitle: 'پخش و دانلود',
            icon: Icons.music_note_rounded,
            color: const Color(0xFF8E5BFF),
            onTap: () => _openPortal(
              context,
              title: 'ملودی فای',
              homeUrl: 'https://pwa.melodify.app',
              accentColor: const Color(0xFF8E5BFF),
              emojiIcon: Icons.music_note_rounded,
            ),
          ),
        ),
        const SizedBox(width: 10),
        // سانگ‌سرا — پورتال وب با ورود ماندگار و شکار دانلود
        Expanded(
          child: OnlineSourceCard(
            title: 'سانگ‌سرا',
            subtitle: 'موزیک بی‌کلام',
            icon: Icons.graphic_eq_rounded,
            color: const Color(0xFF27B5A6),
            onTap: () => _openPortal(
              context,
              title: 'سانگ‌سرا',
              homeUrl: 'https://songsara.net',
              accentColor: const Color(0xFF27B5A6),
              emojiIcon: Icons.graphic_eq_rounded,
            ),
          ),
        ),
      ],
    );
  }

  static void _openPortal(
    BuildContext context, {
    required String title,
    required String homeUrl,
    required Color accentColor,
    required IconData emojiIcon,
  }) {
    Navigator.of(context).push(
      SourcePortalScreen.route(
        title: title,
        homeUrl: homeUrl,
        accentColor: accentColor,
        emojiIcon: emojiIcon,
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۷) امضای پایین صفحه — فقط همین دو خط، بدون اطلاعات اضافه
// --------------------------------------------------------------------

class _Signature extends StatelessWidget {
  const _Signature();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          kAppSignature,
          textDirection: TextDirection.rtl,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          kDeveloperLink,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 0.3,
            color: AppColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}
