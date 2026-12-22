import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../models/track.dart';

/// مغز پخش: [AudioPlayer] (just_audio) را مدیریت می‌کند و وضعیتش را برای
/// اعلان اندروید / صفحه‌ی قفل (audio_service) آینه می‌کند.
///
/// این کلاس یک [BaseAudioHandler] است؛ یعنی دکمه‌های اعلان سیستم مستقیماً
/// متدهای `play`/`pause`/`skipToNext` همین کلاس را صدا می‌زنند.
class AudioController extends BaseAudioHandler {
  AudioController() {
    _init();
  }

  /// پخش‌کننده‌ی اصلی (برای استریم‌های وضعیت در UI).
  final AudioPlayer player = AudioPlayer();

  /// صف پخش به ترتیب اصلی (قبل از شافل).
  final List<Track> queueTracks = <Track>[];

  /// ترک جاری برای مصرف UI.
  final ValueNotifier<Track?> currentTrack = ValueNotifier<Track?>(null);

  /// جهت آخرین تعویض ترک: +۱ = آهنگ بعدی، -۱ = قبلی.
  /// برای انیمیشن جهت‌دارِ «حباب‌ترکی» در UI مصرف می‌شود.
  final ValueNotifier<int> transitionDirection = ValueNotifier<int>(1);

  /// بارگذار کاور برای اعلان سیستم؛ از بیرون (LibraryService) تزریق می‌شود.
  Future<Uint8List?> Function(int trackId)? artworkLoader;

  Future<void> _init() async {
    // تعامل با فکوس صدا (مثلاً کم‌شدن صدا هنگام تماس یا اعلان‌های دیگر)
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('AudioSession config failed: $e');
    }

    // آینه‌کردن وضعیت پخش در اعلان/قفل صفحه
    player.playbackEventStream
        .map(_transformEvent)
        .handleError((Object e) => debugPrint('playbackEvent error: $e'))
        .pipe(playbackState);

    // تغییر حالت تصادفی/تکرار/پخش در رخداد پخش نمی‌آید؛ اعلان را دستی تازه کن
    player.shuffleModeEnabledStream.listen((_) => _broadcast());
    player.loopModeStream.listen((_) => _broadcast());
    player.playingStream.listen((_) => _broadcast());

    // با جدا شدن هدفون از جک، پخش مثل همه‌ی پلیرها متوقف شود
    try {
      final session = await AudioSession.instance;
      session.becomingNoisyEventStream.listen((_) {
        player.pause();
      });
    } catch (_) {}

    // همگام‌سازی ترک جاری با UI و اعلان
    player.sequenceStateStream.listen((state) {
      final tag = state.currentSource?.tag;
      if (tag is Track) {
        if (currentTrack.value?.id != tag.id) {
          currentTrack.value = tag;
          mediaItem.add(_mediaItemOf(tag));
          unawaited(_attachNotificationArtwork(tag));
        }
      }
    });
  }

  // ------------------------------------------------------------------
  // صف پخش
  // ------------------------------------------------------------------

  /// پخش یک لیست از اندیس مشخص (با/بدون شافل).
  Future<void> playQueue(
    List<Track> tracks, {
    int startIndex = 0,
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    var index = startIndex;
    if (index < 0 || index >= tracks.length) index = 0;

    queueTracks
      ..clear()
      ..addAll(tracks);
    queue.add(queueTracks.map(_mediaItemOf).toList());

    try {
      await player.stop();
      await player.setAudioSources(
        tracks.map(_sourceOf).toList(),
        initialIndex: index,
        initialPosition: Duration.zero,
      );
      if (shuffle) {
        await player.setShuffleModeEnabled(true);
      } else {
        await player.setShuffleModeEnabled(false);
      }
      await player.play();
    } catch (e) {
      debugPrint('playQueue failed: $e');
    }
  }

  /// پخش این ترک بعد از ترک جاری.
  Future<void> playNext(Track track) async {
    if (queueTracks.isEmpty) {
      await playQueue([track]);
      return;
    }
    var insertAt = (player.currentIndex ?? 0) + 1;
    if (insertAt > queueTracks.length) insertAt = queueTracks.length;
    queueTracks.insert(insertAt, track);
    queue.add(queueTracks.map(_mediaItemOf).toList());
    try {
      await player.insertAudioSource(insertAt, _sourceOf(track));
    } catch (e) {
      debugPrint('playNext failed: $e');
    }
  }

  /// افزودن به انتهای صف.
  Future<void> addToQueue(Track track) async {
    queueTracks.add(track);
    queue.add(queueTracks.map(_mediaItemOf).toList());
    try {
      await player.addAudioSource(_sourceOf(track));
    } catch (e) {
      debugPrint('addToQueue failed: $e');
    }
  }

  /// حذف از صف.
  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= queueTracks.length) return;
    queueTracks.removeAt(index);
    queue.add(queueTracks.map(_mediaItemOf).toList());
    try {
      await player.removeAudioSourceAt(index);
    } catch (e) {
      debugPrint('removeFromQueue failed: $e');
    }
  }

  // ------------------------------------------------------------------
  // ویرایش/حذف فایل آهنگ (از شیت «ویرایش اطلاعات»)
  // ------------------------------------------------------------------

  /// بعد از ویرایش تگ‌های فایل، نسخه‌ی تازه‌ی ترک جای نسخه‌ی قدیمی را در
  /// صف می‌گیرد تا UI و اعلان اندروید عنوان/خواننده‌ی جدید را نشان بدهند.
  void applyTrackEdit(Track updated) {
    final i = queueTracks.indexWhere((t) => t.id == updated.id);
    if (i == -1) return;
    queueTracks[i] = updated;
    queue.add(queueTracks.map(_mediaItemOf).toList());
    if (currentTrack.value?.id == updated.id) {
      currentTrack.value = updated;
      mediaItem.add(_mediaItemOf(updated));
      unawaited(_attachNotificationArtwork(updated));
    }
  }

  /// کاور کش‌شده‌ی اعلان برای این ترک را پاک می‌کند تا بعد از تعویض کاور،
  /// اعلان کاور تازه را نشان دهد (نه نسخه‌ی کش‌شده‌ی قبلی را).
  Future<void> invalidateNotificationArtwork(int trackId) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/yona_art_$trackId.jpg');
      if (await file.exists()) await file.delete();
    } catch (_) {}
    final track = currentTrack.value;
    if (track != null && track.id == trackId) {
      unawaited(_attachNotificationArtwork(track));
    }
  }

  /// حذف دائمی فایل آهنگ از حافظه — صف پخش هم تمیز می‌شود.
  ///
  /// اگر همان آهنگِ «در حال پخش» حذف شود، فوراً به آهنگ بعدی می‌رویم:
  /// UI و اعلان همان لحظه آهنگ بعدی را نشان می‌دهند (قبل از اینکه
  /// پخش‌کننده کاملاً بازسازی شود) تا صفحه روی آهنگِ حذف‌شده نماند.
  ///
  /// همه‌ی کارهای پخش‌کننده timeout دارند؛ اگر just_audio بعد از حذفِ
  /// فایل در وضعیت بن‌بست افتاد، UI هرگز منتظر نمی‌ماند و گیر نمی‌کند.
  Future<void> handleTrackDeleted(Track track) async {
    final i = queueTracks.indexWhere((t) => t.id == track.id);
    if (i == -1) return;
    final wasCurrent = currentTrack.value?.id == track.id;
    queueTracks.removeWhere((t) => t.id == track.id);
    queue.add(queueTracks.map(_mediaItemOf).toList());

    try {
      if (queueTracks.isEmpty) {
        currentTrack.value = null;
        mediaItem.add(const MediaItem(id: 'yona_none', title: ''));
        try {
          await player.stop().timeout(const Duration(seconds: 3));
        } catch (_) {}
        try {
          await stop().timeout(const Duration(seconds: 3)); // سرویس/اعلان خاموش
        } catch (_) {}
        return;
      }

      if (!wasCurrent) {
        // آهنگِ حذف‌شده در حال پخش نبود؛ فقط از صف برداشته می‌شود.
        // اگر برداشتن درست نشد، صف از سالم‌ها از نو ساخته می‌شود.
        try {
          await player
              .removeAudioSourceAt(i)
              .timeout(const Duration(seconds: 4));
        } catch (_) {
          final cur = (player.currentIndex ?? 0)
              .clamp(0, queueTracks.length - 1)
              .toInt();
          await _safeRebuildQueue(startIndex: cur);
        }
        return;
      }

      // آهنگِ در حال پخش حذف شد: فوراً آهنگ بعدی را نشان بده؛ سپس صفِ
      // پاک‌شده از نو ساخته می‌شود تا پخش از همان‌جا ادامه یابد.
      var idx = i;
      if (idx >= queueTracks.length) idx = queueTracks.length - 1;
      final upcoming = queueTracks[idx];
      transitionDirection.value = 1;
      currentTrack.value = upcoming;
      mediaItem.add(_mediaItemOf(upcoming));
      unawaited(_attachNotificationArtwork(upcoming));
      await _safeRebuildQueue(startIndex: idx);
    } catch (e) {
      debugPrint('handleTrackDeleted failed: $e');
    }
  }

  /// بازسازی امن صف پخش: هر مرحله timeout دارد تا اگر پخش‌کننده گیر
  /// کرد، فراخواننده (شیت حذف و UI) برای همیشه منتظر نماند.
  Future<void> _safeRebuildQueue({required int startIndex}) async {
    try {
      await playQueue(
        List<Track>.of(queueTracks),
        startIndex: startIndex,
        shuffle: player.shuffleModeEnabled,
      ).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('safe rebuild after delete failed: $e');
    }
  }

  /// پرش به اندیس مشخص صف (از UI — مثلاً شیت «صف پخش»).
  Future<void> jumpTo(int index) async {
    if (index < 0 || index >= queueTracks.length) return;
    transitionDirection.value =
        index >= (player.currentIndex ?? 0) ? 1 : -1;
    try {
      await player.seek(Duration.zero, index: index);
      await player.play();
    } catch (e) {
      debugPrint('jumpTo failed: $e');
    }
  }

  // ------------------------------------------------------------------
  // پیاده‌سازی دستورهای سیستم (اعلان اندروید / هدفون)
  // ------------------------------------------------------------------

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    transitionDirection.value = 1;
    try {
      await player.seekToNext();
    } catch (e) {
      debugPrint('skipToNext failed: $e');
    }
  }

  @override
  Future<void> skipToPrevious() async {
    transitionDirection.value = -1;
    try {
      await player.seekToPrevious();
    } catch (e) {
      debugPrint('skipToPrevious failed: $e');
    }
  }

  @override
  Future<void> stop() async {
    await player.pause();
    await super.stop();
  }

  /// با بسته‌شدن تسک (رومی کردن از «مشارک‌ها» / آزاماد رام):
  /// اگر چیزی پخش نمی‌شود سرویس را کامل خاموش می‌کنیم تا اعلانِ بی‌کار
  /// روی صفحه نماند؛ اگر پخش جریان دارد کاری نمی‌کنیم (استاندارد پخش‌کننده‌ها).
  @override
  Future<void> onTaskRemoved() async {
    if (!player.playing) {
      await stop();
    }
  }

  /// روشن/خاموش کردن شافل — از سمت UI صدا زده می‌شود.
  Future<void> setShuffleEnabled(bool value) async {
    await player.setShuffleModeEnabled(value);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await player.setShuffleModeEnabled(shuffleMode != AudioServiceShuffleMode.none);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    switch (repeatMode) {
      case AudioServiceRepeatMode.one:
        await player.setLoopMode(LoopMode.one);
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        await player.setLoopMode(LoopMode.all);
      case _:
        await player.setLoopMode(LoopMode.off);
    }
  }

  // ------------------------------------------------------------------
  // داخلی
  // ------------------------------------------------------------------

  // ترک‌های منابع آنلاین (مثل ملودیفای) به‌جای مسیر فایل، آدرس http
  // دارند — همان صف و همان اعلان، فقط منبعِ پخش فرق می‌کند.
  AudioSource _sourceOf(Track t) => AudioSource.uri(
        t.data.startsWith('http') ? Uri.parse(t.data) : Uri.file(t.data),
        tag: t,
      );

  MediaItem _mediaItemOf(Track t) => MediaItem(
        id: 'yona_track_${t.id}',
        album: t.album.isEmpty ? null : t.album,
        title: t.title,
        artist: t.artist,
        duration: t.duration,
      );

  /// کاور ترک جاری را کش می‌کند و به MediaItem اضافه می‌کند
  /// تا در اعلان اندروید نمایش داده شود.
  Future<void> _attachNotificationArtwork(Track track) async {
    if (artworkLoader == null) return;
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/yona_art_${track.id}.jpg');
      if (!await file.exists()) {
        final bytes = await artworkLoader!(track.id);
        if (bytes == null || bytes.isEmpty) return;
        await file.writeAsBytes(bytes, flush: true);
      }
      // فقط اگر هنوز همان ترک در حال پخش است
      if (currentTrack.value?.id == track.id) {
        mediaItem.add(_mediaItemOf(track).copyWith(artUri: file.uri));
      }
    } catch (e) {
      debugPrint('artwork cache failed: $e');
    }
  }

  /// وضعیت فعلی را دوباره به اعلان می‌فرستد.
  void _broadcast() {
    try {
      playbackState.add(_transformEvent(player.playbackEvent));
    } catch (e) {
      debugPrint('broadcast failed: $e');
    }
  }

  /// دکمه‌های سفارشی اعلان: «تصادفی» و «تکرار».
  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    switch (name) {
      case 'yona_shuffle':
        await setShuffleEnabled(!player.shuffleModeEnabled);
        return null;
      case 'yona_repeat':
        // خاموش → همه → یکی → خاموش
        final next = switch (player.loopMode) {
          LoopMode.off => LoopMode.all,
          LoopMode.all => LoopMode.one,
          LoopMode.one => LoopMode.off,
        };
        await player.setLoopMode(next);
        return null;
    }
    return super.customAction(name, extras);
  }

  MediaControl get _shuffleControl => MediaControl.custom(
        androidIcon: player.shuffleModeEnabled
            ? 'drawable/ic_shuffle_on'
            : 'drawable/ic_shuffle_off',
        label: 'تصادفی',
        name: 'yona_shuffle',
      );

  MediaControl get _repeatControl => MediaControl.custom(
        androidIcon: switch (player.loopMode) {
          LoopMode.off => 'drawable/ic_repeat_off',
          LoopMode.all => 'drawable/ic_repeat_all',
          LoopMode.one => 'drawable/ic_repeat_one',
        },
        label: 'تکرار',
        name: 'yona_repeat',
      );

  /// تبدیل رخدادهای just_audio به وضعیت اعلان سیستم.
  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        _shuffleControl,
        MediaControl.skipToPrevious,
        if (player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        _repeatControl,
      ],
      systemActions: const <MediaAction>{
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
      },
      // ⚠ مهم‌ترین خط کل پروژه:
      // بدون `playing: true` سمت اندروید هرگز startForeground() را صدا نمی‌زند؛
      // یعنی نه اعلانی ساخته می‌شود، نه سرویس پیش‌زمینه، نه WakeLock —
      // دقیقاً علتِ «نوتیف نیامدن» و «قطع‌شدن پخش بعد از چند دقیقه» بود.
      playing: player.playing,
      // نمای جمع‌شده‌ی اعلان: قبلی، پخش/توقف، بعدی
      androidCompactActionIndices: const <int>[1, 2, 3],
      processingState: _mapProcessingState(player.processingState),
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: event.currentIndex,
    );
  }

  static AudioProcessingState _mapProcessingState(ProcessingState state) =>
      switch (state) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      };
}
