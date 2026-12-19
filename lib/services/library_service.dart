import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/track.dart';

/// لایه‌ی دسترسی به آهنگ‌های دستگاه (on_audio_query).
class LibraryService {
  final OnAudioQuery _query = OnAudioQuery();

  /// بایت‌های کاور یک آهنگ (برای اعلان اندروید).
  Future<Uint8List?> artworkBytes(int trackId) async {
    try {
      return await _query.queryArtwork(
        trackId,
        ArtworkType.AUDIO,
        format: ArtworkFormat.JPEG,
        size: 400,
        quality: 90,
      );
    } catch (e) {
      debugPrint('queryArtwork($trackId) failed: $e');
      return null;
    }
  }

  /// مجوز موزیک (اجباری) + مجوز اعلان (برای کنترل پخش در نوتیفیکیشن).
  Future<bool> _ensurePermissions() async {
    try {
      // اعلان پخش (اندروید ۱۳+)؛ رد شدنش مانع پخش نیست.
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }

      // اندروید ۱۳+: READ_MEDIA_AUDIO ؛ نسخه‌های پایین‌تر: READ_EXTERNAL_STORAGE
      var status = await Permission.audio.request();
      if (!status.isGranted) {
        status = await Permission.storage.request();
      }
      if (status.isPermanentlyDenied) {
        // کاربر قبلاً «رد» زده؛ به تنظیمات برنامه برده می‌شود.
        await openAppSettings();
      }
      return status.isGranted;
    } catch (e) {
      debugPrint('permission request failed: $e');
      return false;
    }
  }

  /// آیا مجوز خواندن موزیک از قبل داده شده؟ (بدون هیچ پنجره‌ای)
  Future<bool> _hasPermission() async {
    try {
      return await Permission.audio.isGranted ||
          await Permission.storage.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// اسکن همه‌ی آهنگ‌های دستگاه.
  ///
  /// خروجی: (ترک‌ها، مجوز). اگر مجوز رد شده باشد لیست خالی است.
  ///
  /// [askPermission] = false → فقط وضعیت مجوز بررسی می‌شود و هیچ پنجره‌ای
  /// باز نمی‌شود (برای اسکن‌های خودکار پس‌زمینه).
  Future<(List<Track> tracks, bool granted)> loadTracks({
    bool askPermission = true,
  }) async {
    final granted =
        askPermission ? await _ensurePermissions() : await _hasPermission();
    if (!granted) return (<Track>[], false);

    try {
      final songs = await _query.querySongs(
        sortType: SongSortType.DATE_ADDED,
        orderType: OrderType.DESC_OR_GREATER,
        uriType: UriType.EXTERNAL,
      );
      final tracks = songs
          .where(
            (s) => (s.duration ?? 0) > 20000 && s.data.isNotEmpty,
          )
          .map(Track.fromSongModel)
          .toList(growable: false);
      return (tracks, true);
    } catch (e) {
      debugPrint('querySongs failed: $e');
      return (<Track>[], true);
    }
  }
}
