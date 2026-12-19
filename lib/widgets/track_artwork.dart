import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/app_colors.dart';
import '../models/track.dart';
import '../core/dark_mode.dart';
import 'blob.dart';
import 'bubble_orbit.dart';

/// کش حافظه‌ی کاورها — جلوی بارگذاری دوباره (و در نتیجه چشمک زدن) را می‌گیرد.
///
/// علت چشمک: ویجت پیش‌فرض on_audio_query با هر rebuild دوباره کاور را
/// می‌خواند و تا رسیدن جواب، حباب نارنجی نشان می‌دهد. اینجا نتیجه یک بار
/// خوانده و نگه داشته می‌شود؛ rebuild‌ها دیگر روی تصویر اثر ندارند.
class ArtworkCache {
  ArtworkCache._();

  static const int _maxEntries = 150;
  static final OnAudioQuery _query = OnAudioQuery();

  // LinkedHashMap برای حذف قدیمی‌ترین (LRU ساده)
  static final LinkedHashMap<int, Uint8List?> _bytes =
      LinkedHashMap<int, Uint8List?>();
  static final Map<int, Future<Uint8List?>> _pending =
      <int, Future<Uint8List?>>{};

  /// آیا نتیجه (حتی «بدون کاور») قبلاً خوانده شده؟
  static bool has(int id) => _bytes.containsKey(id);

  static Uint8List? peek(int id) {
    if (!_bytes.containsKey(id)) return null;
    // به انتهای صف می‌بریم تا دیرتر حذف شود
    final value = _bytes.remove(id);
    _bytes[id] = value;
    return value;
  }

  static Future<Uint8List?> load(int id) {
    if (_bytes.containsKey(id)) return Future<Uint8List?>.value(peek(id));
    return _pending.putIfAbsent(id, () async {
      Uint8List? data;
      try {
        data = await _query.queryArtwork(
          id,
          ArtworkType.AUDIO,
          format: ArtworkFormat.JPEG,
          size: 400,
          quality: 90,
        );
        if (data != null && data.isEmpty) data = null;
      } catch (e) {
        debugPrint('artwork($id) failed: $e');
        data = null;
      }
      _bytes[id] = data;
      while (_bytes.length > _maxEntries) {
        _bytes.remove(_bytes.keys.first);
      }
      _pending.remove(id);
      return data;
    });
  }
}

/// کاور آهنگ در قالب حباب مایع:
/// اگر آهنگ آرت‌ورک داشته باشد تصویر (برش‌خورده به شکل حباب) و وگرنه
/// گرادیان نارنجی + آیکون نت.
class TrackArtwork extends StatefulWidget {
  const TrackArtwork({
    super.key,
    required this.track,
    this.size = 48,
    this.fallbackIcon = true,
    this.iconSize,
  });

  final Track track;
  final double size;

  /// نمایش آیکون نت روی کاور جایگزین.
  final bool fallbackIcon;
  final double? iconSize;

  @override
  State<TrackArtwork> createState() => _TrackArtworkState();
}

class _TrackArtworkState extends State<TrackArtwork> {
  Uint8List? _bytes;
  bool _fromCache = true;

  /// seed قطعی: هر آهنگ حباب مخصوص خودش را دارد.
  int get _seed => widget.track.id % 997 + 5;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant TrackArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id) {
      _resolve();
    }
  }

  void _resolve() {
    final id = widget.track.id;
    if (ArtworkCache.has(id)) {
      // هم‌زمان از کش: هیچ فریم خالی/حبابی دیده نمی‌شود.
      _bytes = ArtworkCache.peek(id);
      _fromCache = true;
      return;
    }
    _bytes = null;
    _fromCache = false;
    ArtworkCache.load(id).then((data) {
      if (!mounted || widget.track.id != id) return;
      setState(() => _bytes = data);
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final icon = Icon(
      Icons.music_note_rounded,
      size: widget.iconSize ?? size * 0.34,
      color: Colors.white.withValues(alpha: 0.85),
    );

    final Widget content;
    if (_bytes != null) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      content = Image.memory(
        _bytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * dpr).round(),
        // هنگام تعویض عکس، عکس قبلی تا آماده شدن عکس جدید می‌ماند
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
    } else {
      content = GradientBlob(
        seed: _seed,
        child: Center(child: widget.fallbackIcon ? icon : null),
      );
    }

    return UndoDark(
      child: SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: BlobClipper(seed: _seed),
        // اگر کاور از کش آمد، بدون انیمیشن و فوراً؛ فقط بارگذاری تازه نرم ظاهر می‌شود.
        child: AnimatedSwitcher(
          duration: _fromCache
              ? Duration.zero
              : const Duration(milliseconds: 180),
          child: SizedBox(
            key: ValueKey<bool>(_bytes != null),
            width: size,
            height: size,
            child: content,
          ),
        ),
      ),
      ),
    );
  }
}

/// نسخه‌ی ساده برای وقتی ترکی نداریم (مثلاً حالت خالی پخش‌کننده).
class EmptyArtwork extends StatelessWidget {
  const EmptyArtwork({super.key, this.size = 120, this.seed = 7});

  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: GradientBlob(
        seed: seed,
        child: Center(
          child: Icon(
            Icons.music_note_rounded,
            size: size * 0.3,
            color: AppColors.onDarkSecondary,
          ),
        ),
      ),
    );
  }
}

/// کاور زنده: وقتی آهنگ در حال پخش است آرام می‌چرخد، «نفس می‌کشد» و
/// هاله‌ی نارنجی ملایمی دارد؛ با توقف پخش، نرم می‌ایستد.
///
/// [bubbles]: حباب‌های مداری و صعودی امضای تم — فقط برای کاور بزرگ
/// صفحه‌ی پخش (به‌خاطر همسایگی اشیای بریده‌شونده در بقیه‌ی جاها خاموش است).
class PlayingArtwork extends StatefulWidget {
  const PlayingArtwork({
    super.key,
    required this.track,
    required this.playing,
    this.size = 48,
    this.glow = true,
    this.rotate = true,
    this.bubbles = false,
  });

  final Track track;

  /// آیا آهنگ در حال پخش است؟
  final bool playing;
  final double size;

  /// هاله‌ی نارنجی نبض‌دار پشت کاور.
  final bool glow;

  /// چرخش آرام کاور.
  final bool rotate;

  /// حباب‌های مداری/صعودی دور کاور (صفحه‌ی پخش).
  final bool bubbles;

  @override
  State<PlayingArtwork> createState() => _PlayingArtworkState();
}

class _PlayingArtworkState extends State<PlayingArtwork>
    with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant PlayingArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing ||
        oldWidget.rotate != widget.rotate) {
      _sync();
    }
  }

  void _sync() {
    if (widget.playing) {
      if (widget.rotate) _spin.repeat();
      _pulse.repeat(reverse: true);
      if (widget.bubbles) _orbit.repeat();
    } else {
      _spin.stop(); // زاویه‌ی فعلی حفظ می‌شود
      _orbit.stop();
      _pulse.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_spin, _pulse, _orbit]),
      // خود کاور هر فریم دوباره ساخته نمی‌شود
      child: TrackArtwork(track: widget.track, size: size),
      builder: (context, child) {
        final b = Curves.easeInOut.transform(_pulse.value);
        final artwork = Transform.scale(
          scale: 1 + 0.035 * b,
          child: Transform.rotate(
            angle: _spin.value * 2 * math.pi,
            child: child,
          ),
        );
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (widget.glow)
                Positioned.fill(
                  child: Transform.scale(
                    scale: 1 + 0.10 * b,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent
                                .withValues(alpha: 0.30 * b),
                            blurRadius: size * 0.28,
                            spreadRadius: size * 0.02 * b,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              artwork,
              // حباب‌های مداری (عقب→جلو دور کاور) + حباب‌های صعودی —
              // فقط وقتی پخش جریان دارد، با محوشدن نرم در pause.
              if (widget.bubbles)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      end: widget.playing ? 1.0 : 0.0,
                    ),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOut,
                    builder: (context, fade, _) => Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: RisingBubbles(
                            size: size,
                            t: _pulse.value,
                            opacity: 0.9 * fade,
                          ),
                        ),
                        Positioned.fill(
                          child: BubbleOrbit(
                            size: size,
                            t: _orbit.value,
                            pulse: b,
                            front: false,
                            opacity: fade,
                          ),
                        ),
                        Positioned.fill(
                          child: BubbleOrbit(
                            size: size,
                            t: _orbit.value,
                            pulse: b,
                            front: true,
                            opacity: fade,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
