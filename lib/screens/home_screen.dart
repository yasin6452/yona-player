import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_shadows.dart';
import '../core/formatters.dart';
import '../core/jalali_date.dart';
import '../screens/drive_screen.dart';
import '../screens/now_playing_screen.dart';
import '../screens/source_portal_screen.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/liquid_slider.dart';
import '../widgets/neu_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/sheets.dart';
import '../widgets/sleep_ripple.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/track_artwork.dart';

/// صفحه‌ی اصلی — همان طراحی اولیه‌ی اسکرولی، این‌بار با **چینش واکنش‌گرا**.
///
/// ساختار (به‌ترتیب از بالا — دقیقاً مثل نسخه‌ی اولیه):
///
///   ۱) کارت هدر: سلام + تاریخ/ساعت شمسی + دکمه‌های علاقه‌مندی/تنظیمات
///   ۲) ردیف وسط: حلقه‌ی پیشرفت + کارت تیره‌ی آلبوم (لمس = صفحه‌ی پخش)
///   ۳) کپسول وضعیت: شروع/ادامه‌ی پخش + دکمه‌ی افزودن
///   ۴) نوار «گوش دوباره»: آهنگ‌های اخیر (اگر پخشی بوده باشد)
///   ۵) ردیف ابزار: حالت رانندگی · ملودی فای · سانگ‌سرا (وب‌اپ داخل خود اپ)
///   ۶) شبکه‌ی bento: صدا + تایمر خواب / تکرار + علاقه‌مندی‌ها
///
/// ## چطور «متناسب با هر موبایل» می‌شود؟
///
/// تمام اندازه‌ها (فونت، فاصله، شعاع، دکمه‌ها، کاورها…) بر حسب **طرح مرجع**
/// نوشته شده‌اند و در زمان اجرا در `HomeMetrics.s()` با نسبت ابعاد واقعیِ
/// همان دستگاه ضرب می‌شوند:
///
///   ۱) مقیاس پایه = min(ارتفاع صفحه ÷ ۷۱۵ ، عرض صفحه ÷ ۳۹۰)
///   ۲) بعد از اولین چیدمان، ارتفاع واقعی محتوا اندازه‌گیری می‌شود
///      (`_scheduleFit`) و ضریب `_fit` طوری اصلاح می‌شود که محتوا **دقیقاً
///      یک صفحه‌ی کامل** را پر کند؛ نه جای خالی، نه اسکرول.
///
/// نتیجه: روی هر گوشی — کوچک یا بزرگ — عناصر تا بزرگ‌ترین اندازه‌ی ممکن
/// بزرگ می‌شوند و کل صفحه را پر می‌کنند. اگر گوشی خیلی کوتاه بود، صفحه به‌آرامی
/// اسکرول می‌شود (همان رفتار آشنای طرح اولیه؛ هیچ عنصری هرگز قیچی یا نامرئی
/// نمی‌شود).
class HomeMetrics {
  const HomeMetrics(this.scale);

  /// نسبت مقیاس این دستگاه نسبت به طرح مرجع (۳۹۰ × ۷۱۵).
  final double scale;

  /// تبدیل یک مقدار مرجع به مقدار واقعیِ این دستگاه.
  double s(num v) => v * scale;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onNavigate});

  /// پرش به تب دیگر (خانه → کتابخانه/تنظیمات).
  final ValueChanged<int>? onNavigate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// طرح مرجع: اندازه‌ها طوری انتخاب شده‌اند که با مقیاس ۱ روی یک صفحه‌ی
  /// ۳۹۰×۷۱۵ (گوشی معمولی) تقریباً بدون اسکرول جا شوند؛ خودتنظیم، بقیه را
  /// دقیق می‌کند.
  static const double _kRefHeight = 715;
  static const double _kRefWidth = 390;

  /// کف و سقف مقیاس. کف پایین است تا حتی روی گوشی‌های کوتاه هم تا جایی که
  /// ممکن باشد بدون اسکرول بچینیم؛ سقف جلوی غول‌ شدن عناصر روی تبلت را می‌گیرد.
  static const double _kMinScale = 0.72;
  static const double _kMaxScale = 1.45;

  /// تلورانس «جا شدن» (پیکسل) — بعد از رسیدن به این نزدیکی، تنظیم تمام است.
  static const double _kFitEps = 6;

  /// نفسِ امن (پیکسل): محتوا کمی کوتاه‌تر از صفحه می‌شود تا با گردکردن
  /// اعداد، هرگز حتی ۱ پیکسل اسکرول هم ظاهر نشود.
  static const double _kComfortPx = 4;

  /// سقف اصلاحات پیاپی — ضد حلقه‌ی بی‌نهایت.
  static const int _kMaxTunes = 8;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _contentKey = GlobalKey();

  /// ضریب خودتنظیم: بعد از هر چیدمان، ارتفاع واقعی محتوا اندازه‌گیری و این
  /// ضریب طوری اصلاح می‌شود که محتوا دقیقاً هم‌اندازه‌ی صفحه شود.
  double _fit = 1.0;

  /// شمارشگر اصلاحات پیاپی در یک نوبت تنظیم.
  int _tunes = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// بعد از هر فریم، ارتفاع واقعی محتوا را می‌سنجد و در صورت نیاز `_fit` را
  /// اصلاح می‌کند تا محتوا دقیقاً یک صفحه شود (بزرگ‌ترین مقیاس ممکن).
  void _scheduleFit(double vw, double vh, double padV) {
    if (vw <= 0 || vh <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box = _contentKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final contentH = box.size.height; // ستون، بدون پدینگ اسکرول
      if (contentH <= 0) return;

      // کل ارتفاع مصرفی = ستون + پدینگ عمودی اسکرول (هر دو با مقیاس).
      // شرط «بدون اسکرول»: total ≤ vh — پس مقیاس ایده‌آل از حل مستقیم
      // همین معادله به‌دست می‌آید (نه حدس تکراری):
      //   (contentH + padV) × (ideal / effective) = vh − comfort
      final total = contentH + padV;
      final targetTotal = vh - _kComfortPx;
      final diff = total - targetTotal;
      if (diff.abs() <= _kFitEps) {
        _tunes = 0; // جا شد — تنظیم تمام
        return;
      }
      if (_tunes >= _kMaxTunes) return; // ضد حلقه

      final base = (math.min(vh / _kRefHeight, vw / _kRefWidth))
          .clamp(_kMinScale, _kMaxScale);
      final effective = (base * _fit).clamp(_kMinScale, _kMaxScale);
      final idealRaw = effective * (targetTotal / total);
      final target = idealRaw.clamp(_kMinScale, _kMaxScale);

      // اگر مقیاس ایده‌آل روی کف/سقف مجاز قفل شده، دیگر نمی‌توان تنظیم کرد؛
      // اسکرول ملایم همان رفتار امن طرح اولیه است.
      if (target <= _kMinScale + 0.002 || target >= _kMaxScale - 0.002) {
        _tunes = 0;
        return;
      }

      // حرکت به سمت هدف: در کوچک‌کردن دقیق (۱۰۰٪ مسیر)، در بزرگ‌کردن ۹۰٪
      // مسیر — تا از پرش و نوسان جلوگیری شود.
      final step = diff > 0 ? 1.0 : 0.90;
      final nextScale = effective + (target - effective) * step;
      final nextFit = _fit * (nextScale / effective);
      if ((nextFit - _fit).abs() < 0.0005) {
        _tunes = 0;
        return;
      }
      setState(() {
        _fit = nextFit;
        _tunes++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return LayoutBuilder(builder: (context, cons) {
      final vw = cons.maxWidth;
      final vh = cons.maxHeight;
      final base = (math.min(vh / _kRefHeight, vw / _kRefWidth))
          .clamp(_kMinScale, _kMaxScale);
      final scale = (base * _fit).clamp(_kMinScale, _kMaxScale);
      final m = HomeMetrics(scale);
      _scheduleFit(vw, vh, m.s(18));

      return SingleChildScrollView(
        controller: _scroll,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(m.s(16), m.s(8), m.s(16), m.s(10)),
        child: Column(
          key: _contentKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderCard(metrics: m, onNavigate: widget.onNavigate),
            SizedBox(height: m.s(8)),
            _DialRow(metrics: m),
            SizedBox(height: m.s(8)),
            _StatusRow(metrics: m),
            SizedBox(height: m.s(8)),
            _RecentsStrip(metrics: m),
            SizedBox(height: m.s(8)),
            _ToolsRow(metrics: m),
            SizedBox(height: m.s(8)),
            _BentoGrid(
              metrics: m,
              favoriteCount: library.favorites.length,
              totalTracks: library.allTracks.length,
              onOpenFavorites: () {
                library.setFavoritesOnly(true);
                widget.onNavigate?.call(1);
              },
            ),
          ],
        ),
      );
    });
  }
}

// --------------------------------------------------------------------
// ۱) کارت هدر — سلام + تاریخ شمسی + دکمه‌های علاقه‌مندی/تنظیمات
// --------------------------------------------------------------------

class _HeaderCard extends StatefulWidget {
  const _HeaderCard({required this.metrics, this.onNavigate});

  final HomeMetrics metrics;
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
    final m = widget.metrics;
    final jalali = JalaliDate.fromDateTime(_now);

    return NeuCard(
      style: NeuStyle.raised,
      radius: m.s(24),
      padding: EdgeInsets.fromLTRB(m.s(14), m.s(10), m.s(12), m.s(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: TextStyle(
                    fontSize: m.s(16.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: m.s(2)),
                Text(
                  '${jalali.formatFull(_now)} · ${formatClock(_now)} ${meridiemFa(_now)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: m.s(10.5),
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: m.s(8)),
          NeuButton(
            icon: Icons.favorite_rounded,
            size: m.s(40),
            iconSize: m.s(17),
            iconColor: AppColors.accent,
            tooltip: 'علاقه‌مندی‌ها',
            onTap: () {
              context.read<LibraryProvider>().setFavoritesOnly(true);
              widget.onNavigate?.call(1);
            },
          ),
          SizedBox(width: m.s(6)),
          NeuButton(
            icon: Icons.tune_rounded,
            size: m.s(40),
            iconSize: m.s(18),
            tooltip: 'تنظیمات',
            onTap: () => widget.onNavigate?.call(3),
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

// --------------------------------------------------------------------
// ۲) ردیف وسط: حلقه‌ی پیشرفت + کارت تیره‌ی آلبوم
// --------------------------------------------------------------------

class _DialRow extends StatelessWidget {
  const _DialRow({required this.metrics});

  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final player = context.watch<PlayerProvider>();

    // قطر حلقه از عرض صفحه می‌آید؛ کف و سقفِ محدودکننده هم مقیاس‌پذیرند تا
    // روی هر گوشی متناسب همان دستگاه بزرگ/کوچک شود.
    return LayoutBuilder(builder: (context, cons) {
      final side = ((cons.maxWidth - m.s(10)) * 11 / 20)
          .clamp(m.s(96), m.s(150));
      return SizedBox(
        height: side,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 11,
              child: NeuCard(
                style: NeuStyle.raised,
                radius: m.s(26),
                padding: EdgeInsets.all(m.s(8)),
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

                      return ProgressRing(
                        size: side - m.s(18),
                        progress: progress,
                        stroke: m.s(9),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              total == Duration.zero
                                  ? '--:--'
                                  : formatDuration(remaining),
                              style: TextStyle(
                                fontSize:
                                    side < m.s(118) ? m.s(15.5) : m.s(19),
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                                color: AppColors.ink,
                              ),
                            ),
                            SizedBox(height: m.s(3)),
                            Text(
                              total == Duration.zero
                                  ? 'آماده‌ی پخش'
                                  : 'از ${formatDuration(total)}',
                              style: TextStyle(
                                fontSize:
                                    side < m.s(118) ? m.s(9.5) : m.s(10.5),
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            SizedBox(width: m.s(10)),
            Expanded(flex: 9, child: _AlbumCard(metrics: m)),
          ],
        ),
      );
    });
  }
}

/// کارت تیره‌ی آلبوم — تنها عنصر تیره‌ی صفحه، مثل طرح مرجع.
/// لمس کاور = باز شدن صفحه‌ی پخش؛ حالت خالی = شروع پخش تصادفی.
class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.metrics});

  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;

    return NeuCard(
      style: NeuStyle.dark,
      radius: m.s(26),
      padding: EdgeInsets.all(m.s(10)),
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
                            size: m.s(110),
                          ),
                        )
                      else
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EmptyArtwork(size: m.s(82)),
                            SizedBox(height: m.s(6)),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppColors.accentGlow,
                                  size: m.s(15),
                                ),
                                SizedBox(width: m.s(4)),
                                Text(
                                  library.allTracks.isEmpty
                                      ? 'کتابخانه آماده نیست'
                                      : 'برای شروع، لمس کنید',
                                  style: TextStyle(
                                    fontSize: m.s(10),
                                    color: AppColors.onDarkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      // نشان قطره‌ای (مثل بج نارنجی طرح مرجع)
                      Positioned(
                        top: m.s(5),
                        right: m.s(5),
                        child: Container(
                          width: m.s(22),
                          height: m.s(22),
                          decoration: const BoxDecoration(
                            gradient: AppColors.accentGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.music_note_rounded,
                            size: m.s(12),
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
          SizedBox(height: m.s(5)),
          Text(
            track == null
                ? 'yona Player'
                : (track.album.isEmpty
                    ? track.artist
                    : '${track.artist} / ${track.album}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: m.s(10),
              color: AppColors.onDarkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۳) کپسول وضعیت — دکمه‌ی اصلی شروع/ادامه‌ی پخش + افزودن به پلی‌لیست
// --------------------------------------------------------------------

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.metrics});

  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();
    final track = player.currentTrack;

    return Row(
      children: [
        Expanded(
          child: NeuCard(
            style: NeuStyle.flat,
            radius: m.s(24),
            padding: EdgeInsets.all(m.s(6)),
            child: CapsuleButton(
              label: player.isPlaying
                  ? 'در حال پخش · ${track?.artist ?? ''}'
                  : (track != null ? 'ادامه‌ی پخش' : 'پخش تصادفی کتابخانه'),
              icon: player.isPlaying
                  ? Icons.pause_rounded
                  : Icons.shuffle_rounded,
              trailing: player.isPlaying ? const StatusDot() : null,
              height: m.s(44),
              fontSize: m.s(13.5),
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
        SizedBox(width: m.s(8)),
        NeuButton(
          icon: Icons.add_rounded,
          size: m.s(54),
          iconSize: m.s(25),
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
// ۴) «گوش دوباره» — نوار افقی آهنگ‌های اخیر (اگر پخشی بوده باشد)
// --------------------------------------------------------------------

class _RecentsStrip extends StatelessWidget {
  const _RecentsStrip({required this.metrics});

  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final library = context.watch<LibraryProvider>();
    final player = context.watch<PlayerProvider>();
    final recents = library.homeRecents;

    if (recents.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: m.s(4)),
          child: Row(
            children: [
              Icon(
                Icons.history_rounded,
                size: m.s(15),
                color: AppColors.accent,
              ),
              SizedBox(width: m.s(6)),
              Text(
                'گوش دوباره',
                style: TextStyle(
                  fontSize: m.s(12.5),
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${toFaDigits('${recents.length}')} آهنگ اخیر',
                style: TextStyle(
                  fontSize: m.s(10),
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: m.s(5)),
        SizedBox(
          height: m.s(84),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: m.s(2), vertical: m.s(2)),
            itemCount: recents.length,
            separatorBuilder: (_, __) => SizedBox(width: m.s(9)),
            itemBuilder: (context, index) {
              final track = recents[index];
              final isCurrent = player.currentTrack?.id == track.id;
              return PressableScale(
                squash: 0.12,
                onTap: () => player.playQueue(
                  recents,
                  startIndex: index,
                ),
                child: NeuCard(
                  style: isCurrent ? NeuStyle.recessed : NeuStyle.flat,
                  radius: m.s(18),
                  width: m.s(90),
                  padding: EdgeInsets.symmetric(
                      horizontal: m.s(7), vertical: m.s(6)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TrackArtwork(track: track, size: m.s(32)),
                      SizedBox(height: m.s(3)),
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: m.s(9.5),
                          height: 1.15,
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
                        style: TextStyle(
                          fontSize: m.s(8.5),
                          height: 1.15,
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
// ۵) ردیف ابزار: حالت رانندگی + ملودی فای + سانگ‌سرا
//    (ملودی فای/سانگ‌سرا با لمس، وب‌اپ رسمی داخل خود اپ باز می‌شود)
// --------------------------------------------------------------------

class _ToolsRow extends StatelessWidget {
  const _ToolsRow({required this.metrics});

  final HomeMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    // بدون stretch: داخل Column اسکرولی ارتفاع نامحدود است و stretch
    // خطای «ارتفاع بی‌نهایت» می‌دهد؛ کاشی‌ها ارتفاع طبیعی خود را می‌گیرند.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: _ToolTile(
            metrics: m,
            title: 'حالت رانندگی',
            subtitle: 'دکمه‌های بزرگ',
            icon: Icons.directions_car_rounded,
            colors: const [Color(0xFFFF7A45), Color(0xFFFFB25E)],
            onTap: () => Navigator.of(context).push(DriveScreen.route()),
          ),
        ),
        SizedBox(width: m.s(8)),
        // ملودی فای — وب‌اپ رسمی با ورود ماندگار
        Expanded(
          child: _ToolTile(
            metrics: m,
            title: 'ملودی فای',
            subtitle: 'پخش و دانلود',
            icon: Icons.music_note_rounded,
            colors: const [Color(0xFF8E5BFF), Color(0xFFB18CFF)],
            onTap: () => _ToolsRow._openPortal(
              context,
              title: 'ملودی فای',
              homeUrl: 'https://pwa.melodify.app',
              accentColor: const Color(0xFF8E5BFF),
              emojiIcon: Icons.music_note_rounded,
            ),
          ),
        ),
        SizedBox(width: m.s(8)),
        // سانگ‌سرا — پورتال وب با ورود ماندگار و شکار دانلود
        Expanded(
          child: _ToolTile(
            metrics: m,
            title: 'سانگ‌سرا',
            subtitle: 'موزیک بی‌کلام',
            icon: Icons.graphic_eq_rounded,
            colors: const [Color(0xFF27B5A6), Color(0xFF5FD7C9)],
            onTap: () => _ToolsRow._openPortal(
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

/// کاشی ابزار — حباب گرادیانی + نام + توضیح کوتاه؛ با لمس ژله‌ای می‌شود.
class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.metrics,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  final HomeMetrics metrics;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    return PressableScale(
      squash: 0.1,
      onTap: onTap,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: m.s(20),
        padding: EdgeInsets.fromLTRB(m.s(8), m.s(6), m.s(8), m.s(6)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: m.s(28),
              height: m.s(28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withValues(alpha: 0.38),
                    blurRadius: m.s(8),
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: m.s(14)),
            ),
            SizedBox(height: m.s(4)),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: m.s(12),
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: m.s(2)),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: m.s(9.5),
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------
// ۶) شبکه‌ی bento پایین — صدا + تایمر خواب / تکرار + علاقه‌مندی‌ها
// --------------------------------------------------------------------
class _BentoGrid extends StatelessWidget {
  const _BentoGrid({
    required this.metrics,
    required this.favoriteCount,
    required this.totalTracks,
    required this.onOpenFavorites,
  });

  final HomeMetrics metrics;
  final int favoriteCount;
  final int totalTracks;
  final VoidCallback onOpenFavorites;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final player = context.watch<PlayerProvider>();

    // ردیف ۱: صدا + تایمر خواب ؛ ردیف ۲: تکرار + علاقه‌مندی‌ها
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: m.s(104),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _VolumeCard(metrics: m, player: player),
              SizedBox(width: m.s(8)),
              Expanded(child: _SleepCard(metrics: m, player: player)),
            ],
          ),
        ),
        SizedBox(height: m.s(8)),
        SizedBox(
          height: m.s(60),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 10, child: _RepeatCard(metrics: m, player: player)),
              SizedBox(width: m.s(8)),
              Expanded(
                flex: 12,
                child: _FavoritesCard(
                  metrics: m,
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
  const _VolumeCard({required this.metrics, required this.player});

  final HomeMetrics metrics;
  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    return NeuCard(
      style: NeuStyle.raised,
      radius: m.s(22),
      width: m.s(92),
      padding: EdgeInsets.fromLTRB(m.s(10), m.s(7), m.s(10), m.s(7)),
      child: Column(
        children: [
          NeuButton(
            icon: player.volume > 0
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            size: m.s(28),
            iconSize: m.s(14),
            onTap: player.toggleMute,
          ),
          SizedBox(height: m.s(1)),
          Text(
            '${(player.volume * 100).round()}%',
            style: TextStyle(
              fontSize: m.s(13),
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: m.s(1)),
          Text(
            'صدا',
            style: TextStyle(fontSize: m.s(9.5), color: AppColors.inkSecondary),
          ),
          SizedBox(height: m.s(5)),
          // اسلایدر افقی جمع‌وجور — برای چیدمان یک‌صفحه‌ای
          LiquidSlider(
            value: player.volume,
            onChanged: player.setVolume,
            axis: Axis.horizontal,
            length: m.s(62),
            thickness: m.s(15),
          ),
        ],
      ),
    );
  }
}

class _SleepCard extends StatelessWidget {
  const _SleepCard({required this.metrics, required this.player});

  final HomeMetrics metrics;
  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    final remaining = player.sleepRemaining;
    final active = remaining != null;

    String big;
    String caption;
    if (active) {
      final mins = remaining.inMinutes;
      final secs = remaining.inSeconds % 60;
      big = '$mins:${secs.toString().padLeft(2, '0')}';
      caption = 'تا توقف پخش';
    } else {
      big = 'خاموش';
      caption = 'لمس: تایمر خواب';
    }

    return PressableScale(
      squash: 0.06,
      onTap: () => showSleepTimerSheet(context),
      child: NeuCard(
        style: NeuStyle.raised,
        radius: m.s(22),
        padding: EdgeInsets.fromLTRB(m.s(12), m.s(7), m.s(12), m.s(7)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'خواب آرام',
                  style: TextStyle(
                    fontSize: m.s(12.5),
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                Text(
                  'تایمر توقف پخش',
                  style: TextStyle(
                    fontSize: m.s(9.5),
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SleepRipple(
                  size: m.s(56),
                  active: active,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        big,
                        style: TextStyle(
                          fontSize: m.s(active ? 13.5 : 12),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.ink,
                        ),
                      ),
                      SizedBox(height: m.s(2)),
                      Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: m.s(8.5),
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
  const _RepeatCard({required this.metrics, required this.player});

  final HomeMetrics metrics;
  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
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

    return PressableScale(
      squash: 0.06,
      onTap: player.cycleRepeat,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: m.s(22),
        padding: EdgeInsets.fromLTRB(m.s(10), m.s(7), m.s(10), m.s(7)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: m.s(15),
                  color: active ? AppColors.accent : AppColors.inkSecondary,
                ),
                SizedBox(width: m.s(5)),
                Text(
                  'تکرار',
                  style: TextStyle(
                    fontSize: m.s(11.5),
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const Spacer(),
                // کلید کوچک وضعیت
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: m.s(28),
                  height: m.s(15),
                  padding: EdgeInsets.all(m.s(1.5)),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.accent.withValues(alpha: 0.22)
                        : AppColors.recessed,
                    borderRadius: BorderRadius.circular(m.s(9)),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: active
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    child: Container(
                      width: m.s(11),
                      height: m.s(11),
                      decoration: BoxDecoration(
                        gradient:
                            active ? AppColors.accentGradient : null,
                        color: active ? null : AppColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: AppShadows.small(blur: 4, offset: 1),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              style: TextStyle(
                fontSize: m.s(10),
                color: AppColors.inkSecondary,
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
    required this.metrics,
    required this.count,
    required this.ratio,
    required this.onTap,
  });

  final HomeMetrics metrics;
  final int count;

  /// سهم واقعی علاقه‌مندی‌ها از کل کتابخانه.
  final double ratio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    return PressableScale(
      squash: 0.06,
      onTap: onTap,
      child: NeuCard(
        style: NeuStyle.raised,
        radius: m.s(22),
        padding: EdgeInsets.all(m.s(8)),
        child: Row(
          children: [
            ProgressRing(
              size: m.s(40),
              progress: ratio <= 0.01 ? 0.03 : ratio,
              stroke: m.s(4.5),
              showTicks: false,
              showHand: false,
              child: Text(
                count > 99 ? '99+' : '$count',
                style: TextStyle(
                  fontSize: m.s(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            SizedBox(width: m.s(8)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'علاقه‌مندی‌ها',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: m.s(11),
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: m.s(2)),
                  Text(
                    'آهنگ نشان‌شده',
                    style: TextStyle(
                      fontSize: m.s(9.5),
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

