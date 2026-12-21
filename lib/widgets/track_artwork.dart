import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/app_colors.dart';
import '../models/track.dart';
import '../core/dark_mode.dart';
import 'blob.dart';
import 'bubble_cover.dart';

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

  /// بی‌اعتبارکردن کش (بعد از ویرایش/تعویض کاور یا حذف آهنگ).
  static void clear(int id) {
    _bytes.remove(id);
    _pending.remove(id);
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
/// اگر آهنگ آرت‌ورک داشته باشد تصویر و وگرنه گرادیان نارنجی + آیکون نت.
/// [circular] = برش دایره‌ای (برای «حباب صابون» در پخش‌کننده‌ی بزرگ)؛
/// پیش‌فرض برشِ حبابیِ ارگانیک امضای تم است.
class TrackArtwork extends StatefulWidget {
  const TrackArtwork({
    super.key,
    required this.track,
    this.size = 48,
    this.fallbackIcon = true,
    this.iconSize,
    this.circular = false,
  });

  final Track track;
  final double size;

  /// نمایش آیکون نت روی کاور جایگزین.
  final bool fallbackIcon;
  final double? iconSize;

  /// برش دایره‌ای (حباب صابون) به‌جای حباب ارگانیک.
  final bool circular;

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

    // اگر کاور از کش آمد، بدون انیمیشن و فوراً؛ فقط بارگذاری تازه نرم ظاهر می‌شود.
    final switcher = AnimatedSwitcher(
      duration: _fromCache
          ? Duration.zero
          : const Duration(milliseconds: 180),
      child: SizedBox(
        key: ValueKey<bool>(_bytes != null),
        width: size,
        height: size,
        child: content,
      ),
    );

    // برش: دایره‌ی کامل (حباب صابون) یا حباب ارگانیکِ امضای تم
    final Widget clipped = widget.circular
        ? ClipOval(
            clipBehavior: Clip.antiAlias,
            child: switcher,
          )
        : ClipPath(
            clipper: BlobClipper(seed: _seed),
            child: switcher,
          );

    return UndoDark(
      child: SizedBox(
        width: size,
        height: size,
        child: clipped,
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

/// کاور زنده‌ی «حباب صابون» — نمایِ همه‌ی مصرف‌کننده‌ها (مینی‌پلیر،
/// کارت آلبوم خانه، صفحه‌ی پخش). پیاده‌سازی کامل در [BubbleCover] است.
///
/// [bubbles]: قطره‌های مداری و صعودی امضای تم — فقط برای کاور بزرگ
/// صفحه‌ی پخش (به‌خاطر همسایگی اشیای بریده‌شونده در بقیه‌ی جاها خاموش است).
class PlayingArtwork extends StatelessWidget {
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

  /// هاله‌ی نارنجی نبض‌دار پشت حباب.
  final bool glow;

  /// چرخش آرام تصویر داخل حباب.
  final bool rotate;

  /// قطره‌های مداری/صعودی دور حباب (صفحه‌ی پخش).
  final bool bubbles;

  @override
  Widget build(BuildContext context) {
    return BubbleCover(
      track: track,
      playing: playing,
      size: size,
      glow: glow,
      rotate: rotate,
      bubbles: bubbles,
    );
  }
}
