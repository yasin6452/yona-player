import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../models/track.dart';
import '../widgets/track_artwork.dart' show ArtworkCache;
import 'audio_controller.dart';
import 'preferences_service.dart';

/// پل بین اپ اصلی و «جزیره‌ی پویا» (اورلی شناور دور دوربین).
///
/// - با هر تغییر ترک/وضعیت پخش، وضعیت را با shareData برای جزیره می‌فرستد.
/// - پیام‌های لمسی جزیره (پخش/توقف، بعدی، قبلی) را به [AudioController]
///   برمی‌گرداند — حتی وقتی کاربر در اپِ دیگری است.
/// - جزیره فقط روی اندروید کار می‌کند و اگر مجوز «نمایش روی دیگر اپ‌ها»
///   داده نشده باشد بی‌صدا غیرفعال می‌ماند (از تنظیمات می‌توان مجوز داد).
class IslandService {
  IslandService({
    required AudioController controller,
    required PreferencesService preferences,
  }) : _controller = controller,
       _preferences = preferences;

  final AudioController _controller;
  final PreferencesService _preferences;

  StreamSubscription<bool>? _playingSub;
  StreamSubscription<dynamic>? _overlaySub;
  bool _started = false;
  late final void Function() _trackListener;

  /// آخرین ترکی که برایش payload فرستادیم (از ارسال تکراری جلوگیری).
  int? _lastSyncTrackId;
  bool? _lastSyncPlaying;

  /// کش base64 کاورها (فقط برای جزیره؛ حجم کم).
  final Map<int, String> _artCache = <int, String>{};

  static bool get supported => Platform.isAndroid;

  bool get enabled => _preferences.loadIslandEnabled();

  // ------------------------------------------------------------------
  // چرخه‌ی حیات
  // ------------------------------------------------------------------

  /// اتصال به جریان‌ها؛ در main بعد از AudioService.init صدا زده می‌شود.
  void start() {
    if (!supported || _started) return;
    _started = true;

    _trackListener = _onTrackChanged;
    _controller.currentTrack.addListener(_trackListener);
    _playingSub = _controller.player.playingStream.listen((_) => _onTrackChanged());

    // پیام‌های لمس جزیره
    _overlaySub = FlutterOverlayWindow.overlayListener.listen((message) {
      if (message is! String) return;
      switch (message) {
        case 'playPause':
          if (_controller.player.playing) {
            _controller.pause();
          } else {
            _controller.play();
          }
        case 'next':
          _controller.skipToNext();
        case 'prev':
          _controller.skipToPrevious();
      }
    });

    _onTrackChanged();
  }

  void _onTrackChanged() {
    unawaited(_sync());
  }

  Future<void> dispose() async {
    if (supported && _started) {
      _controller.currentTrack.removeListener(_trackListener);
    }
    await _playingSub?.cancel();
    await _overlaySub?.cancel();
  }

  // ------------------------------------------------------------------
  // روشن/خاموش از تنظیمات
  // ------------------------------------------------------------------

  Future<void> setEnabled(bool value) async {
    await _preferences.saveIslandEnabled(value);
    await _sync(force: true);
  }

  /// آیا مجوز «نمایش روی دیگر اپ‌ها» داده شده؟
  static Future<bool> isOverlayPermissionGranted() async {
    if (!supported) return false;
    try {
      return await FlutterOverlayWindow.isPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  /// باز کردن صفحه‌ی مجوز اورلی در تنظیمات گوشی (خروجی: داده شد؟).
  static Future<bool> requestOverlayPermission() async {
    if (!supported) return false;
    try {
      return await FlutterOverlayWindow.requestPermission() ?? false;
    } catch (e) {
      debugPrint('overlay permission failed: $e');
      return false;
    }
  }

  // ------------------------------------------------------------------
  // همگام‌سازی
  // ------------------------------------------------------------------

  Future<void> _sync({bool force = false}) async {
    if (!supported) return;
    final track = _controller.currentTrack.value;
    final playing = _controller.player.playing;

    // خاموش/بدون ترک → جزیره را ببند
    if (!enabled || track == null) {
      await _hideIfShown();
      _lastSyncTrackId = null;
      _lastSyncPlaying = null;
      return;
    }

    final sameTrack = _lastSyncTrackId == track.id;
    final samePlaying = _lastSyncPlaying == playing;
    if (!force && sameTrack && samePlaying) return;
    _lastSyncTrackId = track.id;
    _lastSyncPlaying = playing;

    try {
      if (!await FlutterOverlayWindow.isPermissionGranted()) return;
      if (!await FlutterOverlayWindow.isActive()) {
        await _show();
      }
      await _sendPayload(track, playing);
    } on PlatformException catch (e) {
      debugPrint('island sync failed: $e');
    } catch (e) {
      debugPrint('island sync error: $e');
    }
  }

  Future<void> _show() async {
    // پنجره: ۳۰۰×۷۶ dp، وسطِ بالا. پلاگین پنجره را با آفست منفیِ
    // نوار وضعیت می‌نشانَد، پس لبه‌ی بالای کپسول دقیقاً دور سوراخ
    // دوربین (دات‌نات وسط نوار) قرار می‌گیرد — سبک Dynamic Island.
    await FlutterOverlayWindow.showOverlay(
      height: 76,
      width: 300,
      alignment: OverlayAlignment.topCenter,
      flag: OverlayFlag.defaultFlag,
      visibility: NotificationVisibility.visibilitySecret,
      overlayTitle: 'yona Player',
      overlayContent: 'جزیره‌ی پویای yona فعال است',
      enableDrag: true,
      positionGravity: PositionGravity.none,
      notificationIcon: 'ic_stat_yona',
    );
  }

  Future<void> _hideIfShown() async {
    if (!supported) return;
    try {
      if (await FlutterOverlayWindow.isActive()) {
        await FlutterOverlayWindow.closeOverlay();
      }
    } catch (_) {}
  }

  Future<void> _sendPayload(Track track, bool playing) async {
    // اول بدون کاور بفرست تا جزیره فوراً به‌روز شود؛
    // کاور آماده که شد دوباره فرستاده می‌شود.
    await FlutterOverlayWindow.shareData(<String, dynamic>{
      't': track.title,
      'a': track.artist,
      'p': playing,
      's': track.id % 997 + 5,
      'art': _artCache[track.id],
    });

    if (!_artCache.containsKey(track.id)) {
      unawaited(_loadArtwork(track.id));
    }
  }

  Future<void> _loadArtwork(int trackId) async {
    if (_artCache.length > 60) return; // سقف کش
    try {
      final bytes = await ArtworkCache.load(trackId);
      if (bytes == null ||
          bytes.isEmpty ||
          bytes.length > 300 * 1024) {
        _artCache[trackId] = '';
        return;
      }
      _artCache[trackId] = base64Encode(bytes);
    } catch (e) {
      debugPrint('island artwork failed: $e');
      _artCache[trackId] = '';
      return;
    }
    // اگر هنوز همان ترک جاری است، payload کامل را دوباره بفرست
    final current = _controller.currentTrack.value;
    if (current != null && current.id == trackId) {
      try {
        await FlutterOverlayWindow.shareData(<String, dynamic>{
          't': current.title,
          'a': current.artist,
          'p': _controller.player.playing,
          's': current.id % 997 + 5,
          'art': _artCache[trackId],
        });
      } catch (_) {}
    }
  }
}
