import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/favorites_service.dart';
import '../services/recent_files_service.dart';
import '../utils/app_theme.dart';
import '../widgets/file_icon_widget.dart';
import 'viewer_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<_FavFile> _files = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final paths = await FavoritesService.getAll();
    final list = <_FavFile>[];
    for (final p in paths) {
      final f = File(p);
      if (!f.existsSync()) continue;
      int size = 0;
      DateTime modified = DateTime.now();
      try {
        size = await f.length();
        modified = await f.lastModified();
      } catch (_) {}
      list.add(_FavFile(
        path: p,
        name: p.split('/').last,
        sizeBytes: size,
        modified: modified,
      ));
    }
    if (!mounted) return;
    setState(() { _files = list; _loading = false; });
  }

  Future<void> _open(String path) async {
    await RecentFilesService.addRecentFile(path);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => ViewerScreen(filePath: path)));
    _load();
  }

  Future<void> _remove(String path) async {
    await FavoritesService.remove(path);
    _load();
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear all favorites?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('This removes all entries from favorites. Files are not deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FavoritesService.clearAll();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Favorites', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_files.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAll,
              tooltip: 'Clear all',
            ),
        ],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _files.isEmpty
          ? _buildEmpty(context, isDark)
          : RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                itemCount: _files.length,
                itemBuilder: (_, i) {
                  final f = _files[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Material(
                      color: isDark ? AppTheme.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _open(f.path),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              FileIconWidget(filePath: f.path, size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(f.name,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                      maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 3),
                                    Text('${_size(f.sizeBytes)} • ${DateFormat('MMM d, yyyy').format(f.modified)}',
                                      style: TextStyle(fontSize: 11.5,
                                        color: isDark ? Colors.grey[500] : Colors.grey[500])),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.star_rounded, color: Colors.amber, size: 22),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _remove(f.path),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildEmpty(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.star_rounded, color: Colors.amber, size: 50),
            ),
            const SizedBox(height: 24),
            const Text('No favorites yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Tap the star on any file to save it here',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
          ],
        ),
      ),
    );
  }

  String _size(int b) {
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)} KB';
    if (b < 1024 * 1024 * 1024) return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(b / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class _FavFile {
  final String path, name;
  final int sizeBytes;
  final DateTime modified;
  const _FavFile({
    required this.path, required this.name,
    required this.sizeBytes, required this.modified,
  });
}
