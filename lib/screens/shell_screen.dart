import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../widgets/mini_player.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'settings_screen.dart';

/// اسکلت اصلی: چهار تب پایین + مینی‌پلیر شناور.
class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  late final List<Widget> _pages = [
    HomeScreen(onNavigate: _go),
    const LibraryScreen(),
    const PlaylistsScreen(),
    const SettingsScreen(),
  ];

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(child: IndexedStack(index: _index, children: _pages)),
              const MiniPlayer(),
              // فاصله برای منوی پایین شناور
              const SizedBox(height: 86),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _SoftNavBar(
        index: _index,
        onTap: _go,
      ),
    );
  }
}

class _SoftNavBar extends StatelessWidget {
  const _SoftNavBar({required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _items = <(IconData, String)>[
    (Icons.cottage_rounded, 'خانه'),
    (Icons.library_music_rounded, 'کتابخانه'),
    (Icons.queue_music_rounded, 'پلی‌لیست'),
    (Icons.tune_rounded, 'تنظیمات'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        height: 66,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(33),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.9),
              offset: const Offset(-5, -5),
              blurRadius: 12,
            ),
            BoxShadow(
              color: const Color(0xFFA9ADB2).withValues(alpha: 0.45),
              offset: const Offset(5, 5),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _NavItem(
                  icon: _items[i].$1,
                  label: _items[i].$2,
                  selected: index == i,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: widget.selected ? AppColors.accentGradient : null,
            borderRadius: BorderRadius.circular(24),
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: AppColors.accentGlow.withValues(alpha: 0.5),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 22,
                color: widget.selected ? Colors.white : AppColors.inkSecondary,
              ),
              const SizedBox(height: 3),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.selected
                      ? Colors.white
                      : AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
