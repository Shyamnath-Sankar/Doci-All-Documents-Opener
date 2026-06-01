import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../services/recent_files_service.dart';
import '../services/refresh_notifier.dart';
import '../utils/app_theme.dart';
import '../utils/file_type_detector.dart';
import '../viewers/pdf_viewer_clean.dart';
import '../viewers/excel_viewer.dart';
import '../viewers/office_viewer.dart';
import '../viewers/image_viewer.dart';
import '../viewers/text_viewer.dart';

class ViewerScreen extends StatefulWidget {
  final String filePath;
  const ViewerScreen({super.key, required this.filePath});
  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  bool _appBarVisible = true;

  @override
  void initState() {
    super.initState();
    // Add to recents and notify home screen immediately on open
    RecentFilesService.addRecentFile(widget.filePath).then((_) => triggerRefresh());
  }

  String get _fileName => widget.filePath.split('/').last;
  String get _ext => FileTypeDetector.getExtension(widget.filePath);
  ViewerType get _type => FileTypeDetector.detect(widget.filePath);

  Color get _typeColor {
    switch (_type) {
      case ViewerType.pdf:    return AppTheme.pdfColor;
      case ViewerType.excel:  return AppTheme.excelColor;
      case ViewerType.office: return ['pptx','ppt','odp'].contains(_ext) ? AppTheme.pptColor : AppTheme.wordColor;
      case ViewerType.image:  return AppTheme.imageColor;
      case ViewerType.text:   return AppTheme.textColor;
      case ViewerType.unsupported: return AppTheme.unknownColor;
    }
  }

  IconData get _typeIcon {
    switch (_type) {
      case ViewerType.pdf:    return Icons.picture_as_pdf_rounded;
      case ViewerType.excel:  return Icons.table_chart_rounded;
      case ViewerType.office: return ['pptx','ppt','odp'].contains(_ext) ? Icons.slideshow_rounded : Icons.description_rounded;
      case ViewerType.image:  return Icons.image_rounded;
      case ViewerType.text:   return Icons.text_snippet_rounded;
      case ViewerType.unsupported: return Icons.insert_drive_file_rounded;
    }
  }

  void _toggleAppBar() {
    if (_type == ViewerType.image) {
      setState(() => _appBarVisible = !_appBarVisible);
    }
  }

  Future<void> _share() async {
    try {
      await Share.shareXFiles([XFile(widget.filePath)], subject: _fileName);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  void _showInfo() {
    final file = File(widget.filePath);
    int size = 0; DateTime? modified;
    try { size = file.lengthSync(); modified = file.lastModifiedSync(); } catch (_) {}

    String fmt;
    if (size < 1024) fmt = '$size B';
    else if (size < 1024 * 1024) fmt = '${(size / 1024).toStringAsFixed(1)} KB';
    else fmt = '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [_typeColor, _typeColor.withValues(alpha: 0.7)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: _typeColor.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Icon(_typeIcon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_fileName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _typeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(FileTypeDetector.getViewerLabel(_type),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _typeColor)),
                    ),
                  ],
                )),
              ]),
              const SizedBox(height: 24),
              const Divider(height: 1),
              const SizedBox(height: 16),
              _InfoRow(Icons.label_outline_rounded, 'Format', '.${_ext.toUpperCase()}'),
              _InfoRow(Icons.data_usage_rounded, 'Size', fmt),
              if (modified != null)
                _InfoRow(Icons.calendar_today_rounded, 'Modified', DateFormat('MMM d, yyyy • HH:mm').format(modified)),
              _InfoRow(Icons.folder_outlined, 'Path', widget.filePath, mono: true),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () { Navigator.pop(ctx); _share(); },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share File'),
                ),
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _type == ViewerType.image
          ? SystemUiOverlayStyle.light
          : (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark),
      child: Scaffold(
        backgroundColor: _type == ViewerType.image ? Colors.black : null,
        appBar: _appBarVisible
            ? AppBar(
                backgroundColor: _type == ViewerType.image
                    ? Colors.black.withValues(alpha: 0.7)
                    : null,
                foregroundColor: _type == ViewerType.image ? Colors.white : null,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Row(
                  children: [
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_typeColor, _typeColor.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(_typeIcon, color: Colors.white, size: 16),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_fileName,
                            style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700,
                              color: _type == ViewerType.image ? Colors.white : null,
                            ),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(_ext.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w600,
                              color: _typeColor,
                            )),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(icon: const Icon(Icons.info_outline_rounded), onPressed: _showInfo, tooltip: 'Info'),
                  IconButton(icon: const Icon(Icons.share_rounded), onPressed: _share, tooltip: 'Share'),
                  const SizedBox(width: 4),
                ],
              )
            : null,
        body: GestureDetector(
          onTap: _toggleAppBar,
          child: _buildViewer(),
        ),
      ),
    );
  }

  Widget _buildViewer() {
    switch (_type) {
      case ViewerType.pdf:         return PdfViewerClean(filePath: widget.filePath);
      case ViewerType.excel:       return ExcelViewerWidget(filePath: widget.filePath);
      case ViewerType.office:      return OfficeViewerWidget(filePath: widget.filePath);
      case ViewerType.image:       return ImageViewerWidget(filePath: widget.filePath);
      case ViewerType.text:        return TextViewerWidget(filePath: widget.filePath);
      case ViewerType.unsupported: return _UnsupportedView(ext: _ext);
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String label, value; final bool mono;
  const _InfoRow(this.icon, this.label, this.value, {this.mono = false});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: isDark ? Colors.grey[500] : Colors.grey[500]),
          const SizedBox(width: 10),
          SizedBox(width: 72, child: Text(label,
            style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[500] : Colors.grey[500]))),
          Expanded(child: SelectableText(value,
            style: TextStyle(fontSize: mono ? 11 : 13, fontWeight: FontWeight.w600,
              fontFamily: mono ? 'monospace' : null))),
        ],
      ),
    );
  }
}

class _UnsupportedView extends StatelessWidget {
  final String ext;
  const _UnsupportedView({required this.ext});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110, height: 110,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A1830) : const Color(0xFFF0EFFE),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.help_outline_rounded, size: 52,
                color: isDark ? Colors.grey[600] : Colors.grey[400]),
            ),
            const SizedBox(height: 28),
            Text('Unsupported Format',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text('.${ext.toUpperCase()} files cannot be opened with AllDocViewer.',
              textAlign: TextAlign.center,
              style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
            const SizedBox(height: 28),
            Wrap(
              spacing: 6, runSpacing: 6, alignment: WrapAlignment.center,
              children: ['PDF','DOCX','XLSX','PPTX','TXT','MD','JPG','PNG','CSV']
                .map((f) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(f, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary)),
                )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
