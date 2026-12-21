import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../models/track.dart';
import '../services/audio_controller.dart';
import '../services/library_service.dart';
import '../services/preferences_service.dart';
import '../widgets/track_artwork.dart' show ArtworkCache;

enum LibraryStatus { loading, noPermission, empty, ready }

enum SortMode { recent, title, artist, album }

/// کتابخانه‌ی آهنگ‌ها: اسکن، جستجو، مرتب‌سازی، علاقه‌مندی‌ها و تاریخچه.
class LibraryProvider extends ChangeNotifier with WidgetsBindingObserver {
  LibraryProvider({
    required this.library,
    required this.preferences,
    required this.controller,
  }) {
    _favorites = preferences.loadFavorites();
    _favoriteIds.addAll(_favorites.map((t) => t.id));
    _recents = preferences.loadRecents();
    _playCounts = preferences.loadPlayCounts();
    controller.currentTrack.addListener(_onTrackChanged);
    load();

    // اسکن خودکار: با برگشت به اپ و هر چند ثانیه (وقتی اپ جلوی چشم است)
    WidgetsBinding.instance.addObserver(this);
    _autoScan = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_foreground) refresh();
    });
  }

  Timer? _autoScan;
  bool _foreground = true;
  bool _refreshing = false;

  /// شناسه‌ی آهنگ‌های تازه حذف‌شده (این جلسه). اگر ردیفِ مرده‌ی
  /// MediaStore هنوز در دیتابیس مانده باشد، جلوی «برگشتن» آهنگ به
  /// لیست گرفته می‌شود — همان لوپی که بعد از حذف دیده می‌شد.
  final Set<int> _deletedIds = <int>{};

  /// ردیف‌های مرده‌ی آهنگ‌های تازه حذف‌شده را از نتیجه‌ی اسکن حذف می‌کند.
  /// اگر فایل واقعاً برگشته باشد (مثلاً دوباره دانلود شده) دوباره نشان داده می‌شود.
  List<Track> _stripDeleted(List<Track> tracks) {
    if (_deletedIds.isEmpty) return tracks;
    final kept = <Track>[];
    for (final t in tracks) {
      if (_deletedIds.contains(t.id)) {
        final exists =
            !t.data.startsWith('http') && File(t.data).existsSync();
        if (exists) {
          // فایل برگشته — آهنگ تازه است؛ دوباره نشانش بده
          _deletedIds.remove(t.id);
          kept.add(t);
        }
        continue;
      }
      kept.add(t);
    }
    return kept;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) refresh();
  }

  /// اسکن بی‌صدا: بدون نمایش «در حال خواندن» و بدون پنجره‌ی مجوز.
  /// آهنگ‌های تازه‌دانلودشده خودکار به لیست اضافه می‌شوند.
  Future<void> refresh() async {
    if (_refreshing || status == LibraryStatus.loading) return;
    _refreshing = true;
    try {
      final (raw, granted) = await library.loadTracks(askPermission: false);
      if (!granted) {
        // کاربر هنوز مجوز نداده؛ همان پیام «مجوز» می‌ماند
        return;
      }
      final tracks = _stripDeleted(raw);
      final changed = tracks.length != allTracks.length ||
          !_sameIds(tracks, allTracks) ||
          status != LibraryStatus.ready && tracks.isNotEmpty;
      if (!changed) return;
      allTracks = tracks;
      status = tracks.isEmpty ? LibraryStatus.empty : LibraryStatus.ready;
      notifyListeners();
    } finally {
      _refreshing = false;
    }
  }

  static bool _sameIds(List<Track> a, List<Track> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  final LibraryService library;
  final PreferencesService preferences;
  final AudioController controller;

  List<Track> allTracks = <Track>[];
  LibraryStatus status = LibraryStatus.loading;

  // ---- جستجو و مرتب‌سازی ----
  String _query = '';
  String get query => _query;
  SortMode sortMode = SortMode.recent;
  bool favoritesOnly = false;

  // ---- علاقه‌مندی‌ها ----
  List<Track> _favorites = <Track>[];
  final Set<int> _favoriteIds = <int>{};

  List<Track> get favorites => List<Track>.unmodifiable(_favorites);

  bool isFavorite(int id) => _favoriteIds.contains(id);

  // ---- تاریخچه ----
  List<Track> _recents = <Track>[];
  List<Track> get recents => List<Track>.unmodifiable(_recents);

  Map<int, int> _playCounts = <int, int>{};
  int playCountOf(int id) => _playCounts[id] ?? 0;

  /// آخرین ترکی که برایش تاریخچه/شمارنده ثبت شد — جلوی شمارش دوباره‌ی
  /// همان آهنگ (مثلاً بعد از ویرایش اطلاعات یا rebuild) را می‌گیرد.
  int? _lastHandledTrackId;

  // ------------------------------------------------------------------
  // ویرایش / حذف دائمی آهنگ
  // ------------------------------------------------------------------

  /// بعد از «ویرایش اطلاعات/کاور» فایل: نسخه‌ی تازه جای قدیمی در
  /// کتابخانه، علاقه‌مندی‌ها و تاریخچه می‌نشیند؛ صف پخش و اعلان هم
  /// هم‌زمان می‌شوند.
  Future<void> applyTrackEdit(Track updated) async {
    final i = allTracks.indexWhere((t) => t.id == updated.id);
    if (i != -1) allTracks[i] = updated;

    final fi = _favorites.indexWhere((t) => t.id == updated.id);
    if (fi != -1) _favorites[fi] = updated;

    final ri = _recents.indexWhere((t) => t.id == updated.id);
    if (ri != -1) _recents[ri] = updated;

    await preferences.saveFavorites(_favorites);
    await preferences.saveRecents(_recents);

    // کاور قدیمی در حافظه‌ی اپ و اعلان اندروید کش شده؛ بی‌اعتبار کن
    ArtworkCache.clear(updated.id);
    await controller.invalidateNotificationArtwork(updated.id);

    controller.applyTrackEdit(updated);
    notifyListeners();
  }

  /// بعد از «حذف دائمی» فایل از حافظه: از همه‌ی لیست‌ها و صف پخش پاک می‌شود.
  /// اگر همان آهنگ در حال پخش بود، پخش‌کننده خودش به آهنگ بعدی می‌رود
  /// (یا می‌ایستد اگر صف خالی شد).
  Future<void> removeTrack(Track track) async {
    // جلوگیری از «برگشتن» این آهنگ در اسکن‌های بعدی همین جلسه
    _deletedIds.add(track.id);
    allTracks.removeWhere((t) => t.id == track.id);
    _favorites.removeWhere((t) => t.id == track.id);
    _favoriteIds.remove(track.id);
    _recents.removeWhere((t) => t.id == track.id);
    _playCounts.remove(track.id);
    if (_lastHandledTrackId == track.id) _lastHandledTrackId = null;

    await preferences.saveFavorites(_favorites);
    await preferences.saveRecents(_recents);
    await preferences.savePlayCounts(_playCounts);

    ArtworkCache.clear(track.id);
    await controller.handleTrackDeleted(track);
    notifyListeners();
  }

  /// لیست «گوش دوباره» صفحه‌ی خانه — تا ۸ آهنگ اخیر.
  List<Track> get homeRecents =>
      List<Track>.unmodifiable(_recents.take(8));

  // ------------------------------------------------------------------

  /// اسکن/به‌روزرسانی کتابخانه.
  Future<void> load() async {
    status = LibraryStatus.loading;
    notifyListeners();

    final (raw, granted) = await library.loadTracks();
    allTracks = _stripDeleted(raw);

    if (!granted) {
      status = LibraryStatus.noPermission;
    } else if (allTracks.isEmpty) {
      status = LibraryStatus.empty;
    } else {
      status = LibraryStatus.ready;
    }
    notifyListeners();
  }

  void setQuery(String value) {
    _query = value.trim();
    notifyListeners();
  }

  void setSort(SortMode mode) {
    sortMode = mode;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    favoritesOnly = value;
    notifyListeners();
  }

  /// لیست نهایی برای نمایش (فیلتر + جستجو + مرتب‌سازی).
  List<Track> get visibleTracks {
    Iterable<Track> list = allTracks;
    if (favoritesOnly) {
      list = list.where((t) => _favoriteIds.contains(t.id));
    }
    final q = _query.toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
        (t) =>
            t.title.toLowerCase().contains(q) ||
            t.artist.toLowerCase().contains(q) ||
            t.album.toLowerCase().contains(q),
      );
    }
    final sorted = list.toList();
    switch (sortMode) {
      case SortMode.title:
        sorted.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case SortMode.artist:
        sorted.sort(
          (a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()),
        );
      case SortMode.album:
        sorted.sort(
          (a, b) => a.album.toLowerCase().compareTo(b.album.toLowerCase()),
        );
      case SortMode.recent:
        sorted.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    }
    return sorted;
  }

  Future<void> toggleFavorite(Track track) async {
    if (_favoriteIds.contains(track.id)) {
      _favorites.removeWhere((t) => t.id == track.id);
      _favoriteIds.remove(track.id);
    } else {
      _favorites.insert(0, track);
      _favoriteIds.add(track.id);
    }
    await preferences.saveFavorites(_favorites);
    notifyListeners();
  }

  /// با هر تعویض ترک: تاریخچه و شمارنده‌ی پخش را به‌روز کن.
  void _onTrackChanged() {
    final track = controller.currentTrack.value;
    if (track == null) return;
    // همان ترک؟ فقط رفرش رابط کاربری، نه شمارش دوباره
    if (_lastHandledTrackId == track.id) return;
    _lastHandledTrackId = track.id;

    _recents = _recents.where((t) => t.id != track.id).toList()
      ..insert(0, track);
    if (_recents.length > 50) {
      _recents = _recents.sublist(0, 50);
    }
    _playCounts[track.id] = (_playCounts[track.id] ?? 0) + 1;

    preferences.saveRecents(_recents);
    preferences.savePlayCounts(_playCounts);
    notifyListeners();
  }

  @override
  void dispose() {
    _autoScan?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.currentTrack.removeListener(_onTrackChanged);
    super.dispose();
  }
}
