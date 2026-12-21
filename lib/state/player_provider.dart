import 'dart:async';

import 'package:audio_service/audio_service.dart'
    show AudioServiceRepeatMode;
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' show LoopMode;

import '../models/track.dart';
import '../services/audio_controller.dart';
import '../services/permissions_service.dart';
import '../services/preferences_service.dart';

/// حالت تکرار برای UI (نامش عمداً با RepeatMode خود فلاتر فرق دارد).
enum RepeatState { off, all, one }

/// وضعیت و کنترل‌های پخش — پل بین UI و [AudioController].
class PlayerProvider extends ChangeNotifier {
  PlayerProvider({required this.controller, required this.preferences}) {
    _restore();

    controller.player.playingStream.listen((_) => notifyListeners());
    controller.player.shuffleModeEnabledStream.listen((_) => notifyListeners());
    controller.player.loopModeStream.listen((_) => notifyListeners());
    controller.currentTrack.addListener(notifyListeners);
  }

  final AudioController controller;
  final PreferencesService preferences;

  /// منبع «آهنگ‌های پیش‌فرض» برای وقتی که کاربر دکمه‌ی پخش را می‌زند ولی
  /// هنوز چیزی در پخش‌کننده لود نشده (اولین ورود به اپ): کل کتابخانه
  /// به‌صورت تصادفی پخش می‌شود — همان رفتار همه‌ی پخش‌کننده‌ها.
  /// در main() به LibraryProvider وصل می‌شود.
  List<Track> Function()? defaultTracksProvider;

  // ---- وضعیت‌های آینه‌شده ----
  Track? get currentTrack => controller.currentTrack.value;
  bool get isPlaying => controller.player.playing;
  bool get shuffle => controller.player.shuffleModeEnabled;
  double get volume => controller.player.volume;
  double get speed => controller.player.speed;
  List<Track> get queue => controller.queueTracks;

  /// جهت آخرین تعویض ترک (+۱ بعدی / -۱ قبلی) برای انیمیشن‌های جهت‌دار.
  int get switchDirection => controller.transitionDirection.value;

  RepeatState get repeatMode {
    switch (controller.player.loopMode) {
      case LoopMode.one:
        return RepeatState.one;
      case LoopMode.all:
        return RepeatState.all;
      case LoopMode.off:
        return RepeatState.off;
    }
  }

  /// استریم موقعیت پخش (برای اسلایدر و حلقه‌ی پیشرفت).
  Stream<Duration> get positionStream => controller.player.positionStream;

  // ------------------------------------------------------------------
  // تایمر خواب
  // ------------------------------------------------------------------

  static const List<int> sleepOptions = <int>[15, 30, 45, 60];

  Duration? sleepRemaining;
  int _activeSleepMinutes = 0;
  Timer? _sleepTicker;

  bool get sleepActive => sleepRemaining != null;
  int get sleepSettingMinutes => _activeSleepMinutes;

  /// چرخه‌ی گزینه‌ها: خاموش → ۱۵ → ۳۰ → ۴۵ → ۶۰ → خاموش.
  void cycleSleepTimer() {
    if (sleepRemaining == null) {
      startSleepTimer(sleepOptions.first);
      return;
    }
    final next = sleepOptions.indexOf(_activeSleepMinutes) + 1;
    if (next >= sleepOptions.length) {
      _stopSleepTimer();
    } else {
      startSleepTimer(sleepOptions[next]);
    }
  }

  void startSleepTimer(int minutes) {
    _sleepTicker?.cancel();
    _activeSleepMinutes = minutes;
    sleepRemaining = Duration(minutes: minutes);
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = sleepRemaining;
      if (left == null) return;
      if (left.inSeconds <= 1) {
        controller.pause();
        _stopSleepTimer();
      } else {
        sleepRemaining = left - const Duration(seconds: 1);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void _stopSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    sleepRemaining = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // کنترل‌های پخش
  // ------------------------------------------------------------------

  Future<void> togglePlay() async {
    // اولین ورود به اپ: هیچ چیزی لود نیست؛ دکمه‌ی پخش بدون این، هیچ کاری
    // نمی‌کرد. کل کتابخانه (به‌صورت تصادفی) شروع می‌شود.
    if (currentTrack == null) {
      final tracks = defaultTracksProvider?.call() ?? const <Track>[];
      if (tracks.isEmpty) return;
      await playQueue(tracks, shuffle: true);
      return;
    }
    isPlaying ? await controller.pause() : await controller.play();
  }

  Future<void> pause() => controller.pause();

  Future<void> next() => controller.skipToNext();

  Future<void> previous() => controller.skipToPrevious();

  Future<void> seek(Duration position) => controller.seek(position);

  Future<void> jumpToQueueIndex(int index) => controller.jumpTo(index);

  Future<void> playQueue(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffle = false,
  }) {
    // سلامت پخش: مجوز اعلان (نوار اعلان + کنترل از قفل صفحه) و
    // استثنای باتری (دوام سرویس در پس‌زمینه روی MIUI/HyperOS).
    unawaited(PermissionsService.instance.ensureNotificationForPlayback());
    unawaited(PermissionsService.instance.ensureBatteryExemption());
    return controller.playQueue(
      tracks,
      startIndex: startIndex,
      shuffle: shuffle,
    );
  }

  Future<void> playNext(Track track) => controller.playNext(track);

  Future<void> addToQueue(Track track) => controller.addToQueue(track);

  Future<void> removeFromQueue(int index) => controller.removeFromQueue(index);

  Future<void> toggleShuffle() => controller.setShuffleEnabled(!shuffle);

  void cycleRepeat() {
    final next = switch (repeatMode) {
      RepeatState.off => RepeatState.all,
      RepeatState.all => RepeatState.one,
      RepeatState.one => RepeatState.off,
    };
    controller.setRepeatMode(
      switch (next) {
        RepeatState.off => AudioServiceRepeatMode.none,
        RepeatState.all => AudioServiceRepeatMode.all,
        RepeatState.one => AudioServiceRepeatMode.one,
      },
    );
  }

  // ---- صدا و سرعت ----

  Future<void> setVolume(double value) async {
    final v = value.clamp(0.0, 1.0);
    await controller.player.setVolume(v);
    await preferences.saveVolume(v);
    notifyListeners();
  }

  double _volumeBeforeMute = 1.0;

  Future<void> toggleMute() async {
    if (volume > 0) {
      _volumeBeforeMute = volume;
      await setVolume(0);
    } else {
      await setVolume(_volumeBeforeMute <= 0 ? 0.8 : _volumeBeforeMute);
    }
  }

  static const List<double> speedOptions = <double>[0.75, 1.0, 1.25, 1.5];

  Future<void> cycleSpeed() async {
    final idx = speedOptions.indexOf(speed);
    await setSpeed(speedOptions[(idx + 1) % speedOptions.length]);
  }

  Future<void> setSpeed(double value) async {
    await controller.player.setSpeed(value);
    await preferences.saveSpeed(value);
    notifyListeners();
  }

  // ---- بازیابی تنظیمات ----

  Future<void> _restore() async {
    await controller.player.setVolume(preferences.loadVolume());
    await controller.player.setSpeed(preferences.loadSpeed());
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTicker?.cancel();
    controller.currentTrack.removeListener(notifyListeners);
    super.dispose();
  }
}
