import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/track.dart';
import '../state/library_provider.dart';
import '../state/player_provider.dart';
import '../widgets/capsule_button.dart';
import '../widgets/neu_card.dart';
import '../widgets/pressable.dart';
import '../widgets/sleep_ripple.dart';
import '../widgets/song_tile.dart';

/// تب کتابخانه: جستجو، مرتب‌سازی، فیلتر علاقه‌مندی‌ها و لیست آهنگ‌ها.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final tracks = library.visibleTracks;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'کتابخانه',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    NeuCard(
                      style: NeuStyle.recessed,
                      radius: 18,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        '${toFaDigits('${library.allTracks.length}')} آهنگ',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SearchField(controller: _search),
                const SizedBox(height: 12),
                _SortChips(),
                const SizedBox(height: 6),
              ],
            ),
          ),
          Expanded(child: _buildBody(context, library, tracks)),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    LibraryProvider library,
    List<Track> tracks,
  ) {
    switch (library.status) {
      case LibraryStatus.loading:
        return Center(
          child: SleepRipple(
            size: 130,
            active: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  '…',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'در حال خواندن آهنگ‌ها',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      case LibraryStatus.noPermission:
        return _MessageCard(
          icon: Icons.folder_off_rounded,
          title: 'دسترسی به آهنگ‌ها داده نشد',
          body: 'برای دیدن کتابخانه، به yona Player اجازه‌ی خواندن موزیک‌ها را بدهید.',
          action: CapsuleButton(
            label: 'دادن مجوز',
            icon: Icons.lock_open_rounded,
            onTap: library.load,
          ),
        );
      case LibraryStatus.empty:
        return _MessageCard(
          icon: Icons.library_music_rounded,
          title: 'کتابخانه خالی است',
          body: 'چند فایل موزیک روی حافظه‌ی دستگاه بگذارید و دوباره تلاش کنید.',
          action: CapsuleButton(
            label: 'تلاش دوباره',
            icon: Icons.refresh_rounded,
            onTap: library.load,
          ),
        );
      case LibraryStatus.ready:
        if (tracks.isEmpty) {
          return const Center(
            child: Text(
              'چیزی پیدا نشد',
              style: TextStyle(color: AppColors.inkSecondary, fontSize: 14),
            ),
          );
        }
        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 110),
          itemCount: tracks.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
                child: _ShuffleCapsule(tracksCount: tracks.length),
              );
            }
            final track = tracks[index - 1];
            final i = index - 1;
            return SongTile(
              track: track,
              isCurrent:
                  context.watch<PlayerProvider>().currentTrack?.id == track.id,
              onPlay: () => context
                  .read<PlayerProvider>()
                  .playQueue(tracks, startIndex: i),
            );
          },
        );
    }
  }
}

class _ShuffleCapsule extends StatelessWidget {
  const _ShuffleCapsule({required this.tracksCount});

  final int tracksCount;

  @override
  Widget build(BuildContext context) {
    final library = context.read<LibraryProvider>();
    return CapsuleButton(
      label: 'پخش تصادفی ${toFaDigits('$tracksCount')} آهنگ',
      icon: Icons.shuffle_rounded,
      height: 46,
      fontSize: 13.5,
      onTap: () => context.read<PlayerProvider>().playQueue(
            library.visibleTracks,
            shuffle: true,
          ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return NeuCard(
      style: NeuStyle.recessed,
      radius: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 19, color: AppColors.inkSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: library.setQuery,
              style: const TextStyle(fontSize: 14, color: AppColors.ink),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
                hintText: 'جستجوی آهنگ، خواننده یا آلبوم…',
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
          ),
          if (library.query.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                library.setQuery('');
              },
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.inkSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SortChips extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    Widget chip(String label, SortMode? mode) {
      final selected = mode != null && library.sortMode == mode;
      return PressableScale(
        onTap: () {
          if (mode != null) library.setSort(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            gradient: selected ? AppColors.accentGradient : null,
            color: selected ? null : AppColors.recessed,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.inkSecondary,
            ),
          ),
        ),
      );
    }

    final fav = library.favoritesOnly;

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('جدیدترین', SortMode.recent),
          const SizedBox(width: 8),
          chip('عنوان', SortMode.title),
          const SizedBox(width: 8),
          chip('خواننده', SortMode.artist),
          const SizedBox(width: 8),
          chip('آلبوم', SortMode.album),
          const SizedBox(width: 8),
          PressableScale(
            onTap: () => library.setFavoritesOnly(!fav),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: fav ? AppColors.accentGradient : null,
                color: fav ? null : AppColors.recessed,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.favorite_rounded,
                    size: 13,
                    color: fav ? Colors.white : AppColors.inkSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'علاقه‌مندی‌ها',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: fav ? Colors.white : AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: NeuCard(
        style: NeuStyle.raised,
        radius: 30,
        padding: const EdgeInsets.all(28),
        margin: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.inkSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.7,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 20),
            action,
          ],
        ),
      ),
    );
  }
}
