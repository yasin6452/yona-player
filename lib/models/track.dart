import 'package:on_audio_query/on_audio_query.dart';

/// مدل یک آهنگ — مشترک بین کتابخانه، صف پخش و پلی‌لیست‌ها.
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    required this.data,
    this.dateAdded = 0,
  });

  /// ساخت از نتیجه‌ی اسکن دستگاه (on_audio_query).
  factory Track.fromSongModel(SongModel song) => Track(
        id: song.id,
        title: song.title.trim().isEmpty ? song.displayNameWOExt : song.title,
        artist: (song.artist ?? '').trim().isEmpty
            ? unknownArtist
            : song.artist!.trim(),
        album: song.album ?? '',
        durationMs: song.duration ?? 0,
        data: song.data,
        dateAdded: song.dateAdded ?? 0,
      );

  factory Track.fromJson(Map<String, dynamic> json) => Track(
        id: json['id'] as int? ?? 0,
        title: json['title'] as String? ?? '',
        artist: json['artist'] as String? ?? unknownArtist,
        album: json['album'] as String? ?? '',
        durationMs: json['durationMs'] as int? ?? 0,
        data: json['data'] as String? ?? '',
        dateAdded: json['dateAdded'] as int? ?? 0,
      );

  static const String unknownArtist = 'هنرمند ناشناس';

  final int id;

  /// شناسه‌ی آهنگ در MediaStore — برای دریافت کاور.
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  /// مسیر فایل روی حافظه.
  final String data;
  final int dateAdded;

  Duration get duration => Duration(milliseconds: durationMs);

  /// نسخه‌ای با فیلدهای تغییر‌یافته — برای ویرایش اطلاعات آهنگ.
  Track copyWith({
    String? title,
    String? artist,
    String? album,
    int? durationMs,
    String? data,
  }) =>
      Track(
        id: id,
        title: title ?? this.title,
        artist: artist ?? this.artist,
        album: album ?? this.album,
        durationMs: durationMs ?? this.durationMs,
        data: data ?? this.data,
        dateAdded: dateAdded,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'durationMs': durationMs,
        'data': data,
        'dateAdded': dateAdded,
      };

  @override
  bool operator ==(Object other) => other is Track && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'Track($id, $title — $artist)';
}
