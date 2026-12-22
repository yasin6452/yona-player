import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/playlist.dart';
import '../models/track.dart';

/// ذخیره‌سازی سبک تنظیمات/داده‌ها با shared_preferences.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kFavorites = 'lull.favorites';
  static const _kRecents = 'lull.recents';
  static const _kPlayCounts = 'lull.play_counts';
  static const _kPlaylists = 'lull.playlists';
  static const _kVolume = 'lull.volume';
  static const _kSpeed = 'lull.speed';
  static const _kThemeMode = 'yona.theme_mode';
  static const _kThemeSkin = 'yona.theme_skin';

  // ---- پرچم‌های «یک بار پرسیده‌شده» برای مجوزها (کلید عمومی) ----
  static const String kNotifAskedKey = 'yona.perm.notif_asked';
  static const String kBatteryAskedKey = 'yona.perm.battery_asked';
  static const String kOverlayAskedKey = 'yona.perm.overlay_asked';

  // ---- علاقه‌مندی‌ها ----
  List<Track> loadFavorites() => _loadTrackList(_kFavorites);

  Future<void> saveFavorites(List<Track> tracks) =>
      _saveTrackList(_kFavorites, tracks);

  // ---- اخیراً پخش‌شده ----
  List<Track> loadRecents() => _loadTrackList(_kRecents);

  Future<void> saveRecents(List<Track> tracks) =>
      _saveTrackList(_kRecents, tracks);

  // ---- تعداد پخش هر آهنگ ----
  Map<int, int> loadPlayCounts() {
    final raw = _prefs.getString(_kPlayCounts);
    if (raw == null || raw.isEmpty) return <int, int>{};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
    } catch (_) {
      return <int, int>{};
    }
  }

  /// ذخیره‌ی شمارنده‌ی پخش — کلیدها باید رشته باشند؛ jsonEncode با
  /// کلیدِ int خطا می‌دهد (باگ قبلی: شمارنده هیچ‌وقت ذخیره نمی‌شد).
  Future<void> savePlayCounts(Map<int, int> counts) => _prefs.setString(
        _kPlayCounts,
        jsonEncode(counts.map((k, v) => MapEntry(k.toString(), v))),
      );

  // ---- پلی‌لیست‌ها ----
  List<Playlist> loadPlaylists() {
    final raw = _prefs.getString(_kPlaylists);
    if (raw == null || raw.isEmpty) return <Playlist>[];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Playlist.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <Playlist>[];
    }
  }

  Future<void> savePlaylists(List<Playlist> playlists) => _prefs.setString(
        _kPlaylists,
        jsonEncode(playlists.map((p) => p.toJson()).toList()),
      );

  // ---- تنظیمات پخش ----
  double loadVolume() => _prefs.getDouble(_kVolume) ?? 1.0;

  Future<void> saveVolume(double v) => _prefs.setDouble(_kVolume, v);

  double loadSpeed() => _prefs.getDouble(_kSpeed) ?? 1.0;

  Future<void> saveSpeed(double s) => _prefs.setDouble(_kSpeed, s);

  // ---- ظاهر برنامه (۰ سیستم، ۱ روشن، ۲ تیره) ----
  int loadThemeModeIndex() => _prefs.getInt(_kThemeMode) ?? 0;

  Future<void> saveThemeModeIndex(int index) =>
      _prefs.setInt(_kThemeMode, index);

  // ---- پوسته‌ی تم (۰ Liquid، ۱ Aurora) ----
  int loadSkinIndex() => _prefs.getInt(_kThemeSkin) ?? 0;

  Future<void> saveSkinIndex(int index) => _prefs.setInt(_kThemeSkin, index);

  // ---- حالت خواب (کم‌نور کردن صفحه) ----
  bool loadSleepMode() => _prefs.getBool('yona.sleep_mode') ?? false;

  Future<void> saveSleepMode(bool value) =>
      _prefs.setBool('yona.sleep_mode', value);

  // ---- پرچم‌های «یک بار پرسیده‌شده» برای مجوزها ----
  bool loadPermissionAsked(String key) => _prefs.getBool(key) ?? false;

  Future<void> savePermissionAsked(String key, {required bool value}) =>
      _prefs.setBool(key, value);

  // ---- ابزار داخلی ----
  List<Track> _loadTrackList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Track>[];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Track.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <Track>[];
    }
  }

  Future<void> _saveTrackList(String key, List<Track> tracks) =>
      _prefs.setString(
        key,
        jsonEncode(tracks.map((t) => t.toJson()).toList()),
      );
}
