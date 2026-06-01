import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/device_files_service.dart';
import '../services/recent_files_service.dart';
import '../utils/app_theme.dart';
import '../widgets/add_to_category_sheet.dart';
import '../widgets/file_icon_widget.dart';
import 'viewer_screen.dart';

class FilesScreen extends StatefulWidget {
  final bool initialSearch;
  const FilesScreen({super.key, this.initialSearch = false});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  List<DeviceFile> _files = [];
  bool _loading = true;
  bool _permissionDenied = false;
  String _query = '';
  String _filter = 'All';
  String _sort = 'Recent';
  bool _grid = false;
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  static const _filters = ['All', 'PDF', 'Word', 'Excel', 'PPT', 'Images', 'Text'];
  static const _sorts = ['Recent', 'Name', 'Size'];

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.initialSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _searchFocus.requestFocus());
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    setState(() { _loading = true; _permissionDenied = false; });
    final files = await DeviceFilesService.getAllFiles(forceRefresh: forceRefresh);
    if (!mounted) return;
    if (files.isEmpty && !forceRefresh) {
      // Could be permission denied
      setState(() { _files = files; _loading = false; _permissionDenied = true; });
    } else {
      setState(() { _files = files; _loading = false; });
    }
  }

  Future<void> _open(String path) async {
    await RecentFilesService.addRecentFile(path);
    if (!mounted) return;
    await Navigator.push(context,
      MaterialPageRoute(builder: (_) => ViewerScreen(filePath: path)));
  }

  List<DeviceFile> get _filtered {
    var list = DeviceFilesService.filterByType(_files, _filter);
    if (_query.isNotEmpty) {
      list = list.where((f) =>
        f.name.toLowerCase().contains(_query.toLowerCase())).toList();
    }
    switch (_sort) {
      case 'Name': list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())); break;
      case 'Size': list.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes)); break;
      default:     list.sort((a, b) => b.modified.compareTo(a.modified));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filtered;
    final isRoot = ModalRoute.of(context)?.isFirst ?? false;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !isRoot,
        title: const Text('Files', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
            onPressed: () => setState(() => _grid = !_grid),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => _sorts.map((s) => PopupMenuItem(
              value: s,
              child: Row(children: [
                Icon(_sort == s ? Icons.check_rounded : Icons.sort, size: 18,
                  color: _sort == s ? AppTheme.primary : Colors.grey),
                const SizedBox(width: 8),
                Text(s),
              ]),
            )).toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search all files on device',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () { _searchCtrl.clear(); setState(() => _query = ''); },
                    )
                  : null,
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _filters.length,
              itemBuilder: (_, i) {
                final f = _filters[i];
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    selected: selected,
                    label: Text(f),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = f),
                    backgroundColor: isDark ? AppTheme.darkCard : Colors.white,
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[700]),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    side: BorderSide(
                      color: selected ? AppTheme.primary
                        : (isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB)),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _permissionDenied
                ? _buildPermissionDenied(context, isDark)
                : filtered.isEmpty
                  ? _buildEmpty(context, isDark)
                  : RefreshIndicator(
                      onRefresh: () => _load(forceRefresh: true),
                      color: AppTheme.primary,
                      child: _grid ? _buildGrid(filtered) : _buildList(filtered),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<DeviceFile> files) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      itemCount: files.length,
      itemBuilder: (_, i) => _FileTile(
        file: files[i],
        onTap: () => _open(files[i].path),
        onMore: () => _showMenu(files[i]),
      ),
    );
  }

  Widget _buildGrid(List<DeviceFile> files) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.92,
      ),
      itemCount: files.length,
      itemBuilder: (_, i) => _FileGridCard(
        file: files[i],
        onTap: () => _open(files[i].path),
        onMore: () => _showMenu(files[i]),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96, height: 96,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : const Color(0xFFEEF3FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _query.isNotEmpty ? Icons.search_off_rounded : Icons.folder_off_outlined,
                size: 44,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _query.isNotEmpty ? 'No results for "$_query"'
              : _filter != 'All' ? 'No $_filter files found'
              : 'No files found',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              _query.isNotEmpty
                ? 'Try a different search term'
                : 'Pull down to refresh',
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDenied(BuildContext context, bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96, height: 96,
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.folder_off_rounded, size: 44, color: Colors.orange),
            ),
            const SizedBox(height: 20),
            const Text('Storage permission needed',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text('Allow storage access to browse all files on your device',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _load(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showMenu(DeviceFile file) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[400], borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: FileIconWidget(filePath: file.path, size: 42),
              title: Text(file.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(file.formattedSize),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded),
              title: const Text('Open'),
              onTap: () { Navigator.pop(ctx); _open(file.path); },
            ),
            ListTile(
              leading: const Icon(Icons.folder_special_rounded),
              title: const Text('Add to Category'),
              onTap: () {
                Navigator.pop(ctx);
                showAddToCategorySheet(context, file.path);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Tile ───────────────────────────────────────────────────────────────────
class _FileTile extends StatelessWidget {
  final DeviceFile file;
  final VoidCallback onTap, onMore;
  const _FileTile({required this.file, required this.onTap, required this.onMore});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onLongPress: onMore,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                FileIconWidget(filePath: file.path, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(file.name,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text('${file.formattedSize} • ${DateFormat('MMM d, yyyy').format(file.modified)}',
                        style: TextStyle(fontSize: 11.5,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.more_vert_rounded,
                    color: isDark ? Colors.grey[600] : Colors.grey[400], size: 22),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Grid card ──────────────────────────────────────────────────────────────
class _FileGridCard extends StatelessWidget {
  final DeviceFile file;
  final VoidCallback onTap, onMore;
  const _FileGridCard({required this.file, required this.onTap, required this.onMore});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppTheme.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        onLongPress: onMore,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FileIconWidget(filePath: file.path, size: 44),
                  const Spacer(),
                  GestureDetector(
                    onTap: onMore,
                    child: Icon(Icons.more_vert_rounded,
                      color: isDark ? Colors.grey[600] : Colors.grey[400], size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(file.name,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                maxLines: 2, overflow: TextOverflow.ellipsis),
              const Spacer(),
              Text(file.formattedSize,
                style: TextStyle(fontSize: 11,
                  color: isDark ? Colors.grey[500] : Colors.grey[500])),
              const SizedBox(height: 2),
              Text(DateFormat('MMM d').format(file.modified),
                style: TextStyle(fontSize: 11,
                  color: isDark ? Colors.grey[600] : Colors.grey[400])),
            ],
          ),
        ),
      ),
    );
  }
}
