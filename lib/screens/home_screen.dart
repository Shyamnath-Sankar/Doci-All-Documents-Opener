import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/recent_files_service.dart';
import '../services/refresh_notifier.dart';
import '../utils/app_theme.dart';
import '../utils/file_type_detector.dart';
import '../widgets/add_to_category_sheet.dart';
import '../widgets/file_icon_widget.dart';
import 'category_files_screen.dart';
import 'files_screen.dart';
import 'viewer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<RecentFile> _recents = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    refreshNotifier.addListener(_onRefresh);
  }

  @override
  void dispose() {
    refreshNotifier.removeListener(_onRefresh);
    super.dispose();
  }

  void _onRefresh() => _load();

  Future<void> _load() async {
    final r = await RecentFilesService.getRecentFiles();
    if (!mounted) return;
    setState(() {
      _recents = r;
      _loading = false;
    });
  }

  Map<String, int> get _counts {
    final m = {'PDF': 0, 'Word': 0, 'Excel': 0, 'Images': 0, 'Others': 0};
    for (final f in _recents) {
      final t = FileTypeDetector.detect(f.path);
      final e = FileTypeDetector.getExtension(f.path);
      if (t == ViewerType.pdf) {
        m['PDF'] = m['PDF']! + 1;
      } else if (t == ViewerType.office && !['pptx','ppt','odp'].contains(e)) {
        m['Word'] = m['Word']! + 1;
      } else if (t == ViewerType.excel) {
        m['Excel'] = m['Excel']! + 1;
      } else if (t == ViewerType.image) {
        m['Images'] = m['Images']! + 1;
      } else {
        m['Others'] = m['Others']! + 1;
      }
    }
    return m;
  }

  Future<void> _open(String path) async {
    await RecentFilesService.addRecentFile(path);
    if (!mounted) return;
    await Navigator.push(context,
      MaterialPageRoute(builder: (_) => ViewerScreen(filePath: path)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final counts = _counts;
    final recent = _recents.take(4).toList();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppTheme.primary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          children: [
            _buildHeader(context),
            const SizedBox(height: 20),
            _buildHeroCard(context, isDark),
            const SizedBox(height: 20),
            _buildCategoriesCard(context, isDark, counts),
            const SizedBox(height: 16),
            _buildRecentsCard(context, isDark, recent),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('All Documents',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800, fontSize: 26, letterSpacing: -0.5,
                    )),
                  const SizedBox(height: 3),
                  Text('View, search and manage your files',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: isDark ? AppTheme.darkCard : Colors.white,
              shape: const CircleBorder(),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FilesScreen(initialSearch: true))),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.search_rounded, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Hero card ─────────────────────────────────────────────────────────────
  Widget _buildHeroCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2742) : const Color(0xFFEEF3FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('Welcome back!',
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    )),
                  const SizedBox(width: 4),
                  const Text('👋', style: TextStyle(fontSize: 14)),
                ]),
                const SizedBox(height: 8),
                Text('All your documents,\none place.',
                  style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w800,
                    height: 1.25, letterSpacing: -0.4,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  )),
                const SizedBox(height: 8),
                Text('Quickly access and organize\nyour files anytime, anywhere.',
                  style: TextStyle(
                    fontSize: 12.5, height: 1.5,
                    color: isDark ? Colors.grey[400] : const Color(0xFF64748B),
                  )),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const _HeroIllustration(),
        ],
      ),
    );
  }

  // ── Categories card ───────────────────────────────────────────────────────
  Widget _buildCategoriesCard(BuildContext context, bool isDark, Map<String, int> counts) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('File Types', style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800, fontSize: 17,
              )),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FilesScreen())),
                child: Text('View All',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _CategoryTile(label: 'PDF', count: counts['PDF']!,
                color: AppTheme.pdfColor, icon: Icons.picture_as_pdf_rounded,
                onTap: () => _openCategory('PDF')),
              _CategoryTile(label: 'Word', count: counts['Word']!,
                color: AppTheme.wordColor, icon: Icons.description_rounded,
                onTap: () => _openCategory('Word')),
              _CategoryTile(label: 'Excel', count: counts['Excel']!,
                color: AppTheme.excelColor, icon: Icons.table_chart_rounded,
                onTap: () => _openCategory('Excel')),
              _CategoryTile(label: 'Images', count: counts['Images']!,
                color: AppTheme.imageColor, icon: Icons.image_rounded,
                onTap: () => _openCategory('Images')),
              _CategoryTile(label: 'Others', count: counts['Others']!,
                color: AppTheme.unknownColor, icon: Icons.more_horiz_rounded,
                onTap: () => _openCategory('Others')),
            ],
          ),
        ],
      ),
    );
  }

  void _openCategory(String name) {
    Navigator.push(context,
      MaterialPageRoute(builder: (_) => CategoryFilesScreen(category: name)));
  }

  // ── Recent docs card ──────────────────────────────────────────────────────
  Widget _buildRecentsCard(BuildContext context, bool isDark, List<RecentFile> recent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Text('Recent Documents', style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800, fontSize: 17,
                )),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FilesScreen())),
                  child: Text('View All',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.inbox_rounded, size: 48,
                      color: isDark ? Colors.grey[700] : Colors.grey[300]),
                    const SizedBox(height: 12),
                    Text('No documents yet',
                      style: TextStyle(fontSize: 13,
                        color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    const SizedBox(height: 4),
                    Text('Tap + to open one',
                      style: TextStyle(fontSize: 12,
                        color: isDark ? Colors.grey[600] : Colors.grey[400])),
                  ],
                ),
              ),
            )
          else
            ...recent.map((f) => _RecentRow(
              file: f,
              onTap: () => _open(f.path),
              onMore: () => _showMore(f),
            )),
        ],
      ),
    );
  }

  void _showMore(RecentFile file) {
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
              title: Text(file.name, style: const TextStyle(fontWeight: FontWeight.w700),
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
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              title: const Text('Remove from recents', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(ctx);
                await RecentFilesService.removeRecentFile(file.path);
                _load();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Hero illustration ──────────────────────────────────────────────────────
class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 110, height: 110,
      child: Stack(
        children: [
          Positioned(
            top: 4, left: 8,
            child: Transform.rotate(
              angle: -0.18,
              child: _MiniDoc(label: 'PDF', color: AppTheme.pdfColor, w: 36, h: 44),
            ),
          ),
          Positioned(
            top: 8, left: 30,
            child: Container(
              width: 50, height: 64,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(4, (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1.5),
                    child: Container(
                      height: 2,
                      width: i == 3 ? 22 : 36,
                      color: const Color(0xFFE5E7EB),
                    ),
                  )),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0, right: 0,
            child: Transform.rotate(
              angle: 0.18,
              child: _MiniDoc(label: 'W', color: AppTheme.wordColor, w: 32, h: 38),
            ),
          ),
          Positioned(
            bottom: 0, right: 14,
            child: Container(
              width: 56, height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(color: AppTheme.primary.withValues(alpha: 0.4),
                    blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: const Icon(Icons.description_rounded, color: Colors.white, size: 22),
            ),
          ),
          Positioned(
            bottom: 4, left: 0,
            child: _MiniDoc(label: 'X', color: AppTheme.excelColor, w: 28, h: 32),
          ),
          const Positioned(
            top: 10, right: 38,
            child: Icon(Icons.auto_awesome_rounded, size: 8, color: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}

class _MiniDoc extends StatelessWidget {
  final String label; final Color color; final double w, h;
  const _MiniDoc({required this.label, required this.color, required this.w, required this.h});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: w, height: h,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.4),
            blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(label,
        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
    );
  }
}

// ── Category tile ──────────────────────────────────────────────────────────
class _CategoryTile extends StatelessWidget {
  final String label; final int count;
  final Color color; final IconData icon;
  final VoidCallback onTap;
  const _CategoryTile({
    required this.label, required this.count,
    required this.color, required this.icon, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('$count files',
                style: TextStyle(fontSize: 10,
                  color: isDark ? Colors.grey[500] : Colors.grey[500])),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Recent row ─────────────────────────────────────────────────────────────
class _RecentRow extends StatelessWidget {
  final RecentFile file;
  final VoidCallback onTap, onMore;
  const _RecentRow({required this.file, required this.onTap, required this.onMore});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Row(
          children: [
            FileIconWidget(filePath: file.path, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(file.name,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${file.formattedSize} • ${_relTime(file.lastOpened)}',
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
    );
  }

  String _relTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inHours < 24) return 'Today, ${DateFormat('h:mm a').format(date)}';
    if (diff.inDays == 1)  return 'Yesterday, ${DateFormat('h:mm a').format(date)}';
    if (diff.inDays < 7)   return '${diff.inDays} days ago';
    return DateFormat('MMM d, yyyy').format(date);
  }
}
