import 'package:flutter/material.dart';
import '../services/device_files_service.dart';
import '../services/file_service.dart';
import '../services/recent_files_service.dart';
import '../services/refresh_notifier.dart';
import '../utils/app_theme.dart';
import 'home_screen.dart';
import 'files_screen.dart';
import 'categories_screen.dart';
import 'settings_screen.dart';
import 'notepad_screen.dart';
import 'viewer_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  Future<void> _pickAndOpen() async {
    final path = await FileService.pickFile();
    if (path == null || !mounted) return;
    await RecentFilesService.addRecentFile(path);
    DeviceFilesService.invalidateCache();
    triggerRefresh();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ViewerScreen(filePath: path)),
    );
    triggerRefresh();
  }

  void _showFabMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _FabOption(
                icon: Icons.folder_open_rounded,
                color: AppTheme.primary,
                title: 'Open File',
                subtitle: 'Browse and open any document',
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndOpen();
                },
              ),
              const SizedBox(height: 8),
              _FabOption(
                icon: Icons.edit_note_rounded,
                color: AppTheme.textColor,
                title: 'New Note',
                subtitle: 'Create a note in any format',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const NotepadScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: const [
            HomeScreen(),
            FilesScreen(),
            CategoriesScreen(),
            SettingsScreen(),
          ],
        ),
      ),
      floatingActionButton: SizedBox(
        width: 64, height: 64,
        child: FloatingActionButton(
          onPressed: _showFabMenu,
          shape: const CircleBorder(),
          elevation: 6,
          child: const Icon(Icons.add_rounded, size: 30),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomNav(
        index: _index,
        onTap: (i) => setState(() => _index = i),
        isDark: isDark,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final bool isDark;
  const _BottomNav({required this.index, required this.onTap, required this.isDark});

  static const _items = [
    _NavItem(0, 'Home', Icons.home_rounded),
    _NavItem(1, 'Files', Icons.folder_rounded),
    _NavItem(-1, '', Icons.add),
    _NavItem(2, 'Categories', Icons.category_rounded),
    _NavItem(3, 'Settings', Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(
            children: _items.map((it) {
              if (it.value == -1) {
                return const Expanded(child: SizedBox.shrink());
              }
              final selected = index == it.value;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onTap(it.value),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        it.icon,
                        size: 24,
                        color: selected
                            ? AppTheme.primary
                            : (isDark ? Colors.grey[600] : Colors.grey[400]),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        it.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? AppTheme.primary
                              : (isDark ? Colors.grey[600] : Colors.grey[500]),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final int value;
  final String label;
  final IconData icon;
  const _NavItem(this.value, this.label, this.icon);
}

class _FabOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;

  const _FabOption({
    required this.icon, required this.color,
    required this.title, required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF1A1830) : const Color(0xFFF8F7FF),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                      style: TextStyle(fontSize: 12,
                        color: isDark ? Colors.grey[500] : Colors.grey[500])),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                color: isDark ? Colors.grey[600] : Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}
