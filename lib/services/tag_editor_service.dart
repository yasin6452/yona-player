import 'dart:io';
import 'dart:ui' as ui;

import 'package:audiotags/audiotags.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/track.dart';
import 'native_service.dart';

/// نتیجه‌ی یک عملیات فایل: موفق؟ + پیام فارسی + ترکِ به‌روزشده.
class TagEditResult {
  const TagEditResult({
    required this.ok,
    required this.message,
    this.updated,
  });

  final bool ok;
  final String message;
  final Track? updated;
}

/// ویرایش و حذف دائمی فایل‌های موزیک.
///
/// - نوشتن عنوان/خواننده/آلبوم/کاور داخل خودِ فایل (تگ ID3/MP4/FLAC/…)
///   با کتابخانه‌ی بومی audiotags (کرِیت lofty) — یعنی تغییرها در همه‌ی
///   پخش‌کننده‌های گوشی دیده می‌شوند، نه فقط در یونا.
/// - حذف دائمی فایل از حافظه.
/// - بعد از هر دو، MediaStore تازه‌سازی می‌شود تا کتابخانه فوراً درست شود.
class TagEditorService {
  TagEditorService._();

  static final TagEditorService instance = TagEditorService._();

  // ------------------------------------------------------------------
  // دسترسی
  // ------------------------------------------------------------------

  /// آیا اجازه‌ی نوشتن/حذف فایل موزیک‌ها را داریم؟
  /// اندروید ۱۱+ = «دسترسی به همه‌ی فایل‌ها»؛ اندروید ۱۰ و پایین‌تر = storage.
  Future<bool> hasFullAccess() async {
    if (!Platform.isAndroid) return true;
    try {
      if (await Permission.manageExternalStorage.isGranted) return true;
      // Android 10 و پایین‌تر
      final sdk = await _sdkInt();
      if (sdk != null && sdk < 30) {
        return Permission.storage.isGranted;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// درخواست دسترسی — خروجی: داده شد؟
  Future<bool> requestFullAccess() async {
    if (!Platform.isAndroid) return true;
    try {
      final sdk = await _sdkInt();
      if (sdk == null || sdk >= 30) {
        final s = await Permission.manageExternalStorage.request();
        return s.isGranted;
      }
      final s = await Permission.storage.request();
      return s.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<int?> _sdkInt() async {
    try {
      final v = Platform.operatingSystemVersion;
      // فقط برای تشخیص ۱۱+ لازم است؛ اگر نتوانستیم، مسیر اندروید ۱۱+ را می‌رویم
      final match = RegExp(r'^(\d+)').firstMatch(v);
      return match == null ? null : int.tryParse(match.group(1)!);
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------------
  // ویرایش
  // ------------------------------------------------------------------

  /// نوشتن اطلاعات تازه در فایل. فقط فیلدهایی که خالی نباشند تغییر می‌کنند.
  /// [artworkBytes] اگر داده شود، کاور فایل جابه‌جا می‌شود.
  Future<TagEditResult> editTrack(
    Track track, {
    String? title,
    String? artist,
    String? album,
    Uint8List? artworkBytes,
  }) async {
    if (!await hasFullAccess()) {
      return const TagEditResult(
        ok: false,
        message: 'دسترسی به فایل‌ها داده نشده است',
      );
    }

    final path = track.data;
    final newTitle = title?.trim() ?? '';
    final newArtist = artist?.trim() ?? '';
    final newAlbum = album?.trim() ?? '';
    if (newTitle.isEmpty && newArtist.isEmpty && newAlbum.isEmpty) {
      return const TagEditResult(
        ok: false,
        message: 'حداقل یک فیلد را پر کنید',
      );
    }

    try {
      // ۱) تگ فعلی را بخوان تا فیلدهایی که تغییر نمی‌کنند حفظ شوند
      //    (audiotags کل تگ را بازنویسی می‌کند).
      final old = await AudioTags.read(path);

      final mergedTitle =
          newTitle.isNotEmpty ? newTitle : (old?.title ?? track.title);
      final mergedArtist =
          newArtist.isNotEmpty ? newArtist : (old?.trackArtist ?? track.artist);
      final mergedAlbum =
          newAlbum.isNotEmpty ? newAlbum : (old?.album ?? track.album);

      final pictures = artworkBytes != null
          ? <Picture>[
              Picture(
                pictureType: PictureType.coverFront,
                mimeType: MimeType.png,
                bytes: artworkBytes,
              ),
            ]
          : (old?.pictures ?? <Picture>[]);

      final tag = Tag(
        title: mergedTitle,
        trackArtist: mergedArtist,
        album: mergedAlbum,
        albumArtist: old?.albumArtist,
        genre: old?.genre,
        year: old?.year,
        trackNumber: old?.trackNumber,
        trackTotal: old?.trackTotal,
        discNumber: old?.discNumber,
        discTotal: old?.discTotal,
        duration: old?.duration ?? track.durationMs,
        pictures: pictures,
      );

      // ۲) نوشتن روی فایل
      await AudioTags.write(path, tag);

      // ۳) تازه‌سازی MediaStore تا اسم/کاور تازه همه‌جا دیده شود
      await NativeService.scanFile(path);

      return TagEditResult(
        ok: true,
        message: 'ذخیره شد',
        updated: track.copyWith(
          title: mergedTitle,
          artist: mergedArtist,
          album: mergedAlbum,
        ),
      );
    } catch (e) {
      debugPrint('editTrack failed: $e');
      return TagEditResult(
        ok: false,
        message: 'نوشتن روی فایل ممکن نشد — ${_friendlyError(e)}',
      );
    }
  }

  // ------------------------------------------------------------------
  // حذف دائمی
  // ------------------------------------------------------------------

  /// حذف همیشگی فایل از حافظه‌ی گوشی. خروجی: موفق؟
  Future<TagEditResult> deleteTrack(Track track) async {
    if (!await hasFullAccess()) {
      return const TagEditResult(
        ok: false,
        message: 'دسترسی به فایل‌ها داده نشده است',
      );
    }
    try {
      final file = File(track.data);
      if (await file.exists()) {
        await file.delete();
      }
      // اسکن مسیرِ خالی، ردیف MediaStore را هم حذف می‌کند
      await NativeService.scanFile(track.data);
      return const TagEditResult(ok: true, message: 'آهنگ حذف شد');
    } catch (e) {
      debugPrint('deleteTrack failed: $e');
      return const TagEditResult(
        ok: false,
        message: 'حذف فایل ممکن نشد',
      );
    }
  }

  // ------------------------------------------------------------------
  // آماده‌سازی کاور انتخابی
  // ------------------------------------------------------------------

  /// هر تصویری از گالری (JPEG/PNG/WebP/HEIC…) را به PNG استاندارد تبدیل
  /// می‌کند تا تگ همیشه سالم نوشته شود (audiotags فقط png/jpeg/… می‌فهمد).
  Future<Uint8List?> normalizeArtwork(Uint8List source) async {
    try {
      final codec = await ui.instantiateImageCodec(
        source,
        targetWidth: 1000, // کاور بزرگ‌تر از این لازم نیست؛ حجم فایل نصف می‌شود
      );
      final frame = await codec.getNextFrame();
      final data =
          await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      return data.buffer.asUint8List();
    } catch (e) {
      debugPrint('normalizeArtwork failed: $e');
      return source; // شاید خودش PNG/JPEG سالم باشد
    }
  }

  static String _friendlyError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('read only') || s.contains('ero fs') || s.contains('permission')) {
      return 'فایل فقط‌خواندنی است یا دسترسی ناکافی است';
    }
    if (s.contains('notags')) {
      return 'این فایل تگ ندارد';
    }
    if (s.contains('format') || s.contains('unsupported')) {
      return 'فرمت این فایل پشتیبانی نمی‌شود';
    }
    return 'خطای فایل';
  }
}
