import 'dart:io';
import 'package:flutter/material.dart';
import '../services/categories_service.dart';
import '../services/device_files_service.dart';
import '../services/recent_files_service.dart';
import '../utils/app_theme.dart';
import '../widgets/file_icon_widget.dart';
import 'viewer_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<UserCategory> _cats = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cats = await CategoriesService.getAll();
    if (!mounted) return;
    setState(() { _cats = cats; _loading = false; });
  }

  Future<void> _createCategory() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const _CategoryDialog(),
    );
    if (result == null) return;
    await CategoriesService.create(
      name: result['name']!,
      icon: result['icon']!,
      color: result['color']!,
    );
    _load();
  }

  Future<void> _deleteCategory(UserCategory cat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete category?', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Delete "${cat.name}"? Files are not deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await CategoriesService.delete(cat.id);
      _load();
    }
  }

  Future<void> _editCategory(UserCategory cat) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _CategoryDialog(existing: cat),
    );
    if (result == null) return;
    await CategoriesService.update(cat.copyWith(
      name: result['name'],
      icon: result['icon'],
      color: result['color'],
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Categories',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800, fontSize: 28, letterSpacing: -0.6,
                          )),
                        const SizedBox(height: 4),
                        Text('Organize your files your way',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  _AddButton(onTap: _createCategory),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _cats.isEmpty
                  ? _buildEmpty(context, isDark)
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppTheme.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        itemCount: _cats.length,
                        itemBuilder: (_, i) => _CategoryCard(
                          cat: _cats[i],
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => CategoryDetailScreen(category: _cats[i]),
                          )).then((_) => _load()),
                          onEdit: () => _editCategory(_cats[i]),
                          onDelete: () => _deleteCategory(_cats[i]),
                        ),
                      ),
                    ),
            ),
          ],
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
                color: AppTheme.primary.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.folder_special_rounded,
                color: AppTheme.primary, size: 50),
            ),
            const SizedBox(height: 24),
            const Text('No categories yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Tap + to create your first category',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _createCategory,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Category'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category card ──────────────────────────────────────────────────────────
class _CategoryCard extends StatelessWidget {
  final UserCategory cat;
  final VoidCallback onTap, onEdit, onDelete;
  const _CategoryCard({
    required this.cat, required this.onTap,
    required this.onEdit, required this.onDelete,
  });

  Color get _color {
    try {
      final hex = cat.color.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final count = cat.filePaths.length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Material(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: _color.withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(cat.icon, style: const TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cat.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 3),
                      Text('$count ${count == 1 ? 'file' : 'files'}',
                        style: TextStyle(fontSize: 12,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded,
                    color: isDark ? Colors.grey[600] : Colors.grey[400], size: 20),
                  onSelected: (v) {
                    if (v == 'edit') onEdit();
                    if (v == 'delete') onDelete();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit',
                      child: Row(children: [
                        Icon(Icons.edit_rounded, size: 18),
                        SizedBox(width: 10),
                        Text('Edit'),
                      ])),
                    const PopupMenuItem(value: 'delete',
                      child: Row(children: [
                        Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                        SizedBox(width: 10),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ])),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Add button ─────────────────────────────────────────────────────────────
class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppTheme.darkCard : Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(Icons.add_rounded, size: 22),
        ),
      ),
    );
  }
}

// ── Create/Edit dialog ─────────────────────────────────────────────────────
class _CategoryDialog extends StatefulWidget {
  final UserCategory? existing;
  const _CategoryDialog({this.existing});

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late TextEditingController _nameCtrl;
  late String _icon;
  late String _color;

  static const _icons = ['📁','💼','🏠','📚','🎓','🎨','💡','🔧','📊','📝','🎵','📷','🏋️','🌍','❤️','⭐'];
  static const _colors = [
    '#2F6BFF','#EF4444','#22C55E','#F97316',
    '#F59E0B','#06B6D4','#8B5CF6','#EC4899',
    '#14B8A6','#64748B',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _icon = widget.existing?.icon ?? '📁';
    _color = widget.existing?.color ?? '#2F6BFF';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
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
    final isEdit = widget.existing != null;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(isEdit ? 'Edit Category' : 'New Category',
        style: const TextStyle(fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Category name',
                hintText: 'e.g. Work, Office, Personal',
              ),
            ),
            const SizedBox(height: 20),
            const Text('Icon', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _icons.map((ic) {
                final sel = _icon == ic;
                return GestureDetector(
                  onTap: () => setState(() => _icon = ic),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: sel ? _parseColor(_color).withValues(alpha: 0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: sel ? _parseColor(_color) : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(ic, style: const TextStyle(fontSize: 22)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _colors.map((c) {
                final sel = _color == c;
                final col = _parseColor(c);
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 32, height: 32,
                    decoration: BoxDecoration(
                      color: col,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: sel ? Colors.white : Colors.transparent,
                        width: 2.5,
                      ),
                      boxShadow: sel ? [
                        BoxShadow(color: col.withValues(alpha: 0.5),
                          blurRadius: 8, spreadRadius: 1),
                      ] : null,
                    ),
                    child: sel
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                      : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, {'name': name, 'icon': _icon, 'color': _color});
          },
          child: Text(isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}

// ── Category detail screen ─────────────────────────────────────────────────
class CategoryDetailScreen extends StatefulWidget {
  final UserCategory category;
  const CategoryDetailScreen({super.key, required this.category});

  @override
  State<CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<CategoryDetailScreen> {
  late UserCategory _cat;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _cat = widget.category;
  }

  Future<void> _reload() async {
    final cats = await CategoriesService.getAll();
    final updated = cats.firstWhere((c) => c.id == _cat.id, orElse: () => _cat);
    if (!mounted) return;
    setState(() => _cat = updated);
  }

  Future<void> _open(String path) async {
    await RecentFilesService.addRecentFile(path);
    if (!mounted) return;
    await Navigator.push(context,
      MaterialPageRoute(builder: (_) => ViewerScreen(filePath: path)));
    _reload();
  }

  Future<void> _removeFile(String path) async {
    await CategoriesService.removeFile(_cat.id, path);
    _reload();
  }

  Future<void> _addFiles() async {
    setState(() => _loading = true);
    final allFiles = await DeviceFilesService.getAllFiles();
    setState(() => _loading = false);
    if (!mounted) return;

    final existing = Set<String>.from(_cat.filePaths);
    final available = allFiles.where((f) => !existing.contains(f.path)).toList();

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _AddFilesSheet(
        files: available,
        onAdd: (path) async {
          await CategoriesService.addFile(_cat.id, path);
          _reload();
        },
      ),
    );
  }

  Color get _color {
    try {
      return Color(int.parse('FF${_cat.color.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paths = _cat.filePaths;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(_cat.icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(_cat.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: _addFiles,
            tooltip: 'Add files',
          ),
        ],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : paths.isEmpty
          ? _buildEmpty(context, isDark)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              itemCount: paths.length,
              itemBuilder: (_, i) {
                final path = paths[i];
                final file = File(path);
                final exists = file.existsSync();
                final name = path.split('/').last;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Material(
                    color: isDark ? AppTheme.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: exists ? () => _open(path) : null,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Opacity(
                              opacity: exists ? 1.0 : 0.4,
                              child: FileIconWidget(filePath: path, size: 44),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 13.5,
                                      color: exists ? null : Colors.grey,
                                    ),
                                    maxLines: 1, overflow: TextOverflow.ellipsis),
                                  if (!exists)
                                    const Text('File not found',
                                      style: TextStyle(fontSize: 11, color: Colors.red)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline_rounded,
                                color: Colors.red, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _removeFile(path),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addFiles,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Files'),
        backgroundColor: _color,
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
            Text(_cat.icon, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text('No files in ${_cat.name}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Tap "Add Files" to add files to this category',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
          ],
        ),
      ),
    );
  }
}

// ── Add files bottom sheet ─────────────────────────────────────────────────
class _AddFilesSheet extends StatefulWidget {
  final List<DeviceFile> files;
  final Future<void> Function(String path) onAdd;
  const _AddFilesSheet({required this.files, required this.onAdd});

  @override
  State<_AddFilesSheet> createState() => _AddFilesSheetState();
}

class _AddFilesSheetState extends State<_AddFilesSheet> {
  String _query = '';
  final _ctrl = TextEditingController();
  final _added = <String>{};

  List<DeviceFile> get _filtered {
    if (_query.isEmpty) return widget.files;
    return widget.files.where((f) =>
      f.name.toLowerCase().contains(_query.toLowerCase())).toList();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filtered;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Text('Add Files',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _ctrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search files...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () { _ctrl.clear(); setState(() => _query = ''); },
                    )
                  : null,
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
              ? Center(
                  child: Text('No files found',
                    style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[500])),
                )
              : ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final f = filtered[i];
                    final added = _added.contains(f.path);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      leading: FileIconWidget(filePath: f.path, size: 40),
                      title: Text(f.name,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(f.formattedSize,
                        style: TextStyle(fontSize: 11,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                      trailing: added
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppTheme.primary, size: 24)
                        : OutlinedButton(
                            onPressed: () async {
                              await widget.onAdd(f.path);
                              setState(() => _added.add(f.path));
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Add', style: TextStyle(fontSize: 12)),
                          ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
