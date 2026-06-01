import 'package:flutter/material.dart';
import '../services/categories_service.dart';
import '../utils/app_theme.dart';

Future<void> showAddToCategorySheet(BuildContext context, String filePath) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AddToCategorySheet(filePath: filePath),
  );
}

class _AddToCategorySheet extends StatefulWidget {
  final String filePath;
  const _AddToCategorySheet({required this.filePath});

  @override
  State<_AddToCategorySheet> createState() => _AddToCategorySheetState();
}

class _AddToCategorySheetState extends State<_AddToCategorySheet> {
  List<UserCategory> _cats = [];
  bool _loading = true;
  final _inCats = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cats = await CategoriesService.getAll();
    if (!mounted) return;
    setState(() {
      _cats = cats;
      _inCats.addAll(
        cats.where((c) => c.filePaths.contains(widget.filePath)).map((c) => c.id),
      );
      _loading = false;
    });
  }

  Future<void> _toggle(UserCategory cat) async {
    if (_inCats.contains(cat.id)) {
      await CategoriesService.removeFile(cat.id, widget.filePath);
      setState(() => _inCats.remove(cat.id));
    } else {
      await CategoriesService.addFile(cat.id, widget.filePath);
      setState(() => _inCats.add(cat.id));
    }
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, scrollCtrl) => Column(
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[400], borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                const Text('Add to Category',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_cats.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_special_rounded, size: 48,
                        color: isDark ? Colors.grey[600] : Colors.grey[400]),
                      const SizedBox(height: 12),
                      const Text('No categories yet',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 6),
                      Text('Create a category first from the Categories tab',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: _cats.length,
                itemBuilder: (_, i) {
                  final cat = _cats[i];
                  final inCat = _inCats.contains(cat.id);
                  final color = _parseColor(cat.color);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    leading: Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(cat.icon, style: const TextStyle(fontSize: 22)),
                    ),
                    title: Text(cat.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text('${cat.filePaths.length} ${cat.filePaths.length == 1 ? 'file' : 'files'}',
                      style: TextStyle(fontSize: 12,
                        color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    trailing: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: inCat
                        ? Icon(Icons.check_circle_rounded, color: color, size: 26,
                            key: const ValueKey('checked'))
                        : Icon(Icons.add_circle_outline_rounded,
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                            size: 26, key: const ValueKey('unchecked')),
                    ),
                    onTap: () => _toggle(cat),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
