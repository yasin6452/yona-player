import 'track.dart';

/// پلی‌لیست محلی (داخل حافظه‌ی برنامه ذخیره می‌شود).
class Playlist {
  Playlist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
  });

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? 'پلی‌لیست',
        tracks: ((json['tracks'] as List?) ?? const [])
            .map((e) => Track.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
                DateTime.now(),
      );

  final String id;
  String name;
  List<Track> tracks;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  bool contains(int trackId) => tracks.any((t) => t.id == trackId);

  @override
  String toString() => 'Playlist($name, ${tracks.length})';
}
