import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../core/app_colors.dart';
import '../widgets/blob.dart';
import '../widgets/playing_indicator.dart';

/// اپ «جزیره‌ی پویا» — در موتور/ایزوله‌ی جدا از اپ اصلی اجرا می‌شود
/// (نقطه‌ی ورود: overlayMain در main.dart).
///
/// کپسول شناور چارکول با هاله‌ی نارنجی، درست دور سوراخ دوربین
/// (نوار وضعیت) می‌نشیند: کاور حبابی چرخان + عنوان + اکولایزر +
/// کنترل پخش. وضعیت از اپ اصلی از طریق shareData می‌رسد.
Future<void> runYonaIsland() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _IslandApp());
}

class _IslandApp extends StatelessWidget {
  const _IslandApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Vazirmatn', useMaterial3: true),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: _IslandHome(),
      ),
    );
  }
}

/// وضعیت جزیره — همان payloadی که از اپ اصلی می‌آید.
class _IslandData {
  const _IslandData({
    this.title = '',
    this.artist = '',
    this.playing = false,
    this.seed = 7,
    this.art,
  });

  final String title;
  final String artist;
  final bool playing;
  final int seed;
  final String? art; // base64 JPEG
}

class _IslandHome extends StatefulWidget {
  const _IslandHome();

  @override
  State<_IslandHome> createState() => _IslandHomeState();
}

class _IslandHomeState extends State<_IslandHome>
    with TickerProviderStateMixin {
  _IslandData _data = const _IslandData();

  /// انیمیشن ظاهرشدن (pop جزیره‌ای).
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  )..forward();

  /// چرخش آرام کاور.
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  /// نبض هاله (هماهنگ با تم اپ: ۲.۴ ثانیه).
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    FlutterOverlayWindow.overlayListener.listen((message) {
      if (message is Map) {
        setState(() {
          _data = _IslandData(
            title: (message['t'] as String?) ?? '',
            artist: (message['a'] as String?) ?? '',
            playing: message['p'] == true,
            seed: (message['s'] as num?)?.toInt() ?? 7,
            art: message['art'] as String?,
          );
        });
        _syncLoops();
      }
    });
  }

  void _syncLoops() {
    if (_data.playing) {
      _spin.repeat();
      _pulse.repeat(reverse: true);
    } else {
      _spin.stop();
      _pulse.animateTo(
        0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _send(String action) => FlutterOverlayWindow.shareData(action);

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _pop,
        builder: (context, _) {
          final popT = Curves.easeOutBack.transform(_pop.value);
          return Align(
            alignment: Alignment.topCenter,
            child: Transform.scale(
              alignment: Alignment.topCenter,
              scaleY: 0.18 + 0.82 * popT,
              scaleX: 0.85 + 0.15 * popT,
              child: Opacity(
                opacity: _pop.value.clamp(0.0, 1.0),
                child: _buildPill(),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPill() {
    final d = _data;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _send('playPause'),
      onDoubleTap: () => _send('next'),
      onLongPress: () => _send('prev'),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final b = Curves.easeInOut.transform(_pulse.value);
          return Container(
            margin: const EdgeInsets.only(top: 6),
            width: 300,
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.charcoalLight, AppColors.charcoal],
              ),
              border: Border.all(
                color: d.playing
                    ? AppColors.accentGlow
                        .withValues(alpha: 0.22 + 0.30 * b)
                    : Colors.white.withValues(alpha: 0.10),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
                if (d.playing)
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.35 * b),
                    blurRadius: 18,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Column(
              children: [
                // بالای کپسول: قلمروی دوربین — سوراخِ وسطِ نوار وضعیت داخل
                // همین ناحیه می‌افتد و کپسول دورش را قاب می‌گیرد.
                const SizedBox(height: 22),
                SizedBox(
                  height: 42,
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      _buildArtwork(d),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTexts(d)),
                      const SizedBox(width: 8),
                      EqualizerBars(
                        size: 15,
                        barCount: 3,
                        playing: d.playing,
                        dimmed: true,
                      ),
                      const SizedBox(width: 6),
                      _buildPlayIcon(d),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// کاور حبابی چرخان با دو مدارگرد کوچک.
  Widget _buildArtwork(_IslandData d) {
    final bytes = islandArtDecode(d.art);
    return SizedBox(
      width: 36,
      height: 36,
      child: AnimatedBuilder(
        animation: _spin,
        builder: (context, _) {
          return Transform.rotate(
            angle: _spin.value * 2 * math.pi,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(scale: anim, child: child),
                    ),
                    // کلید شامل «آیا کاور واقعی داریم» است تا جابه‌جایی
                    // کاور↔حباب نارنجی نرم کراس‌فید شود.
                    child: bytes != null
                        ? ClipPath(
                            key: ValueKey<String>('art_${d.seed}'),
                            clipper: BlobClipper(seed: d.seed),
                            child: Image.memory(
                              bytes,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                            ),
                          )
                        : GradientBlob(
                            key: ValueKey<String>('blob_${d.seed}'),
                            seed: d.seed,
                          ),
                  ),
                ),
                // مدارگرد کوچک — فقط وقتی پخش جریان دارد
                if (d.playing)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _MiniOrbitPainter(_spin.value),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTexts(_IslandData d) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerRight,
        children: [
          ...previous.map((it) => Positioned(child: it)),
          if (current != null) Positioned(child: current),
        ],
      ),
      transitionBuilder: (child, anim) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.35, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Column(
        key: ValueKey<String>('t_${d.title}_${d.artist}'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            d.title.isEmpty ? 'yona Player' : d.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.onDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            d.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              color: AppColors.onDarkSecondary.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayIcon(_IslandData d) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: anim,
        child: child,
      ),
      child: Icon(
        d.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
        key: ValueKey<bool>(d.playing),
        size: 20,
        color: AppColors.accentLight,
      ),
    );
  }
}

/// دو حباب ریز که دور کاور می‌چرخند (امضای «حباب» تم).
class _MiniOrbitPainter extends CustomPainter {
  const _MiniOrbitPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 2; i++) {
      final angle = t * 2 * math.pi + i * math.pi;
      final pos = center +
          Offset(math.cos(angle), math.sin(angle) * 0.72) * (size.width / 2);
      canvas.drawCircle(
        pos,
        1.6,
        Paint()..color = AppColors.accentLight.withValues(alpha: 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniOrbitPainter old) => old.t != t;
}

/// decode امن — رشته‌ی خالی/خراب یعنی «کاور ندارد» (بدون crash).
Uint8List? islandArtDecode(String? source) {
  if (source == null || source.isEmpty) return null;
  try {
    final bytes = base64Decode(source);
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}
