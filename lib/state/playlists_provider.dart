import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/playlist.dart';
import '../models/track.dart';
import '../services/preferences_service.dart';
import 'player_provider.dart';

/// مدیریت پلی‌لیست‌های محلی.
class PlaylistsProvider extends ChangeNotifier {
  PlaylistsProvider({required this.preferences, required this.player}) {
    _playlists = preferences.loadPlaylists();
  }

  final PreferencesService preferences;
  final PlayerProvider player;

  List<Playlist> _playlists = <Playlist>[];
  List<Playlist> get playlists => List<Playlist>.unmodifiable(_playlists);

  Playlist? byId(String id) {
    for (final p in _playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> create(String name, {Track? withTrack}) async {
    final trimmed = name.trim();
    final playlist = Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed.isEmpty ? 'پلی‌لیست' : trimmed,
      tracks: withTrack != null ? <Track>[withTrack] : <Track>[],
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, playlist);
    await _save();
  }

  Future<void> rename(String id, String name) async {
    final p = byId(id);
    if (p == null) return;
    p.name = name.trim().isEmpty ? p.name : name.trim();
    await _save();
  }

  Future<void> remove(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await _save();
  }

  Future<void> addTrack(String playlistId, Track track) async {
    final p = byId(playlistId);
    if (p == null || p.contains(track.id)) return;
    p.tracks.add(track);
    await _save();
  }

  Future<void> removeTrack(String playlistId, int trackId) async {
    final p = byId(playlistId);
    if (p == null) return;
    p.tracks.removeWhere((t) => t.id == trackId);
    await _save();
  }

  /// جابه‌جایی ترک داخل پلی‌لیست (بالا/پایین بردن).
  Future<void> moveTrack(String playlistId, int oldIndex, int newIndex) async {
    final p = byId(playlistId);
    if (p == null ||
        oldIndex < 0 ||
        oldIndex >= p.tracks.length ||
        newIndex < 0 ||
        newIndex >= p.tracks.length) {
      return;
    }
    final t = p.tracks.removeAt(oldIndex);
    p.tracks.insert(newIndex, t);
    await _save();
  }

  /// پخش کامل پلی‌لیست (خطی یا شافل از نقطه‌ای تصادفی).
  void play(Playlist playlist, {bool shuffle = false}) {
    if (playlist.tracks.isEmpty) return;
    final start = shuffle ? Random().nextInt(playlist.tracks.length) : 0;
    player.playQueue(
      playlist.tracks,
      startIndex: start,
      shuffle: shuffle,
    );
  }

  Future<void> _save() async {
    await preferences.savePlaylists(_playlists);
    notifyListeners();
  }
}
