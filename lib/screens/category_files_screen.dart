import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/recent_files_service.dart';
import '../utils/app_theme.dart';
import '../utils/file_type_detector.dart';
import '../widgets/file_icon_widget.dart';
import 'viewer_screen.dart';

class CategoryFilesScreen extends StatefulWidget {
  final String category; // PDF | Word | Excel | PPT | Images | Text | Others
  const CategoryFilesScreen({super.key, required this.category});

  @override
  State<CategoryFilesScreen> createState() => _CategoryFilesScreenState();
}

class _CategoryFilesScreenState extends State<CategoryFilesScreen> {
  List<RecentFile> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await RecentFilesService.getRecentFiles();
    if (!mounted) return;
    setState(() { _all = r; _loading = false; });
  }

  bool _matchesCategory(RecentFile f) {
    final t = FileTypeDetector.detect(f.path);
    final e = FileTypeDetector.getExtension(f.path);
    switch (widget.category) {
      case 'PDF':    return t == ViewerType.pdf;
      case 'Word':   return t == ViewerType.office && !['pptx','ppt','odp'].contains(e);
      case 'Excel':  return t == ViewerType.excel;
      case 'PPT':    return t == ViewerType.office && ['pptx','ppt','odp'].contains(e);
      case 'Images': return t == ViewerType.image;
      case 'Text':   return t == ViewerType.text;
      case 'Others': return t == ViewerType.unsupported;
      default:       return false;
    }
  }

  Color get _color {
    switch (widget.category) {
      case 'PDF':    return AppTheme.pdfColor;
      case 'Word':   return AppTheme.wordColor;
      case 'Excel':  return AppTheme.excelColor;
      case 'PPT':    return AppTheme.pptColor;
      case 'Images': return AppTheme.imageColor;
      case 'Text':   return AppTheme.textColor;
      default:       return AppTheme.unknownColor;
    }
  }

  IconData get _icon {
    switch (widget.category) {
      case 'PDF':    return Icons.picture_as_pdf_rounded;
      case 'Word':   return Icons.description_rounded;
      case 'Excel':  return Icons.table_chart_rounded;
      case 'PPT':    return Icons.slideshow_rounded;
      case 'Images': return Icons.image_rounded;
      case 'Text':   return Icons.text_snippet_rounded;
      default:       return Icons.insert_drive_file_rounded;
    }
  }

  Future<void> _open(String path) async {
    await RecentFilesService.addRecentFile(path);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => ViewerScreen(filePath: path)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final files = _all.where(_matchesCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: _color.withValues(alpha: isDark ? 0.18 : 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(_icon, color: _color, size: 18),
            ),
            const SizedBox(width: 10),
            Text('${widget.category} Files',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : files.isEmpty
          ? _buildEmpty(context, isDark)
          : RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.primary,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: files.length,
                itemBuilder: (_, i) {
                  final f = files[i];
                  return _CategoryRow(
                    file: f,
                    onTap: () => _open(f.path),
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
                color: _color.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, color: _color, size: 48),
            ),
            const SizedBox(height: 24),
            Text('No ${widget.category} files yet',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Open a ${widget.category} file to see it here',
              style: TextStyle(fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[500])),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final RecentFile file;
  final VoidCallback onTap;
  const _CategoryRow({required this.file, required this.onTap});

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
                      Text('${file.formattedSize} • ${DateFormat('MMM d, yyyy').format(file.lastOpened)}',
                        style: TextStyle(fontSize: 11.5,
                          color: isDark ? Colors.grey[500] : Colors.grey[500])),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                  color: isDark ? Colors.grey[600] : Colors.grey[300], size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
