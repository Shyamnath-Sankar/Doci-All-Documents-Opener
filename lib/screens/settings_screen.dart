import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/favorites_service.dart';
import '../services/recent_files_service.dart';
import '../services/settings_service.dart';
import '../utils/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        children: [
          // App info card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primary, AppTheme.primaryDark],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(color: AppTheme.primary.withValues(alpha: 0.4),
                        blurRadius: 12, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Icon(Icons.folder_open_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AllDocViewer', style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Version 1.0.0',
                        style: TextStyle(fontSize: 12,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionHeader('Appearance'),
          _Card(children: [
            _ThemePicker(),
          ]),

          const SizedBox(height: 16),
          _SectionHeader('Storage'),
          _Card(children: [
            _Tile(
              icon: Icons.history_rounded, color: AppTheme.primary,
              title: 'Clear Recent Files',
              subtitle: 'Remove all entries from recents',
              onTap: () => _confirmClearRecents(context),
            ),
            const _Divider(),
            _Tile(
              icon: Icons.star_outline_rounded, color: Colors.amber,
              title: 'Clear Favorites',
              subtitle: 'Remove all favorite entries',
              onTap: () => _confirmClearFavorites(context),
            ),
            const _Divider(),
            _Tile(
              icon: Icons.cleaning_services_rounded, color: Colors.red,
              title: 'Clear All App Data',
              subtitle: 'Reset everything',
              onTap: () => _confirmClearAll(context),
              titleColor: Colors.red,
            ),
          ]),

          const SizedBox(height: 16),
          _SectionHeader('About'),
          _Card(children: [
            _Tile(
              icon: Icons.share_rounded, color: AppTheme.primary,
              title: 'Share App',
              subtitle: 'Tell your friends about AllDocViewer',
              onTap: () => Share.share(
                'Check out AllDocViewer — a beautiful universal document viewer for Android.'),
            ),
            const _Divider(),
            _Tile(
              icon: Icons.star_rate_rounded, color: Colors.amber,
              title: 'Rate App',
              subtitle: 'Show your support',
              onTap: () => _showRate(context),
            ),
            const _Divider(),
            _Tile(
              icon: Icons.privacy_tip_rounded, color: AppTheme.textColor,
              title: 'Privacy',
              subtitle: 'How we handle your data',
              onTap: () => _showPrivacy(context),
            ),
            const _Divider(),
            _Tile(
              icon: Icons.info_outline_rounded, color: AppTheme.unknownColor,
              title: 'About',
              subtitle: 'Open-source licenses & info',
              onTap: () => _showAbout(context),
            ),
          ]),

          const SizedBox(height: 24),
          Center(
            child: Text('Made with ❤️ — built fully offline',
              style: TextStyle(fontSize: 12,
                color: isDark ? Colors.grey[600] : Colors.grey[400])),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearRecents(BuildContext context) async {
    final ok = await _confirm(context, 'Clear all recent files?',
      'This removes all entries from the recent list. Files are not deleted.');
    if (ok) {
      await RecentFilesService.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recent files cleared'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _confirmClearFavorites(BuildContext context) async {
    final ok = await _confirm(context, 'Clear all favorites?',
      'This removes all favorite entries. Files are not deleted.');
    if (ok) {
      await FavoritesService.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Favorites cleared'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final ok = await _confirm(context, 'Clear all app data?',
      'This resets everything including recents, favorites, and settings. Files on your device are not deleted.');
    if (ok) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      // Re-mark onboarding as complete to skip it
      await prefs.setBool('onboarding_complete', true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App data cleared'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<bool> _confirm(BuildContext context, String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _showRate(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Rate AllDocViewer', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
          'If you enjoy using the app, please consider rating it on the Play Store. Thanks for the support!'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Later')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Rate Now'),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Privacy', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const SingleChildScrollView(
          child: Text(
            'AllDocViewer renders all documents fully on-device. '
            'No file contents, paths, or any other data ever leave your phone. '
            'There is no analytics, no tracking, no account.\n\n'
            'The only permissions requested are storage permissions, used solely '
            'to read the documents you choose to open.',
            style: TextStyle(height: 1.5),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'AllDocViewer',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 56, height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.folder_open_rounded, color: Colors.white, size: 30),
      ),
      children: const [
        SizedBox(height: 8),
        Text('A universal, fully offline document viewer for Android. Supports PDF, Word, Excel, PowerPoint, images, and text files.'),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Text(title.toUpperCase(),
        style: TextStyle(
          fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2,
          color: isDark ? Colors.grey[500] : Colors.grey[600])),
    );
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 64),
      child: Divider(
        height: 1, thickness: 1,
        color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF1F5F9),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? titleColor;
  const _Tile({
    required this.icon, required this.color,
    required this.title, required this.subtitle,
    required this.onTap, this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                      color: titleColor)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                    style: TextStyle(fontSize: 12,
                      color: isDark ? Colors.grey[500] : Colors.grey[500])),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
              color: isDark ? Colors.grey[600] : Colors.grey[400], size: 22),
          ],
        ),
      ),
    );
  }
}

class _ThemePicker extends StatefulWidget {
  @override
  State<_ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<_ThemePicker> {
  @override
  void initState() {
    super.initState();
    SettingsService.instance.addListener(_onChanged);
  }

  @override
  void dispose() {
    SettingsService.instance.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final mode = SettingsService.instance.themeMode;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _Option(label: 'System', icon: Icons.brightness_auto_rounded,
            selected: mode == ThemeMode.system,
            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.system)),
          const SizedBox(width: 8),
          _Option(label: 'Light', icon: Icons.light_mode_rounded,
            selected: mode == ThemeMode.light,
            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.light)),
          const SizedBox(width: 8),
          _Option(label: 'Dark', icon: Icons.dark_mode_rounded,
            selected: mode == ThemeMode.dark,
            onTap: () => SettingsService.instance.setThemeMode(ThemeMode.dark)),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _Option({
    required this.label, required this.icon,
    required this.selected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected
              ? AppTheme.primary
              : (isDark ? const Color(0xFF1F2937) : const Color(0xFFF1F5F9)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20,
                color: selected ? Colors.white
                  : (isDark ? Colors.grey[400] : Colors.grey[600])),
              const SizedBox(height: 6),
              Text(label,
                style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700,
                  color: selected ? Colors.white
                    : (isDark ? Colors.grey[300] : Colors.grey[700])),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
