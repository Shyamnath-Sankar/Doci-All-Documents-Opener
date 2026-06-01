import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/file_type_detector.dart';

class FileIconWidget extends StatelessWidget {
  final String filePath;
  final double size;

  const FileIconWidget({super.key, required this.filePath, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final type = FileTypeDetector.detect(filePath);
    final ext = FileTypeDetector.getExtension(filePath);
    final color = _color(type, ext);
    final icon = _icon(type, ext);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.52),
    );
  }

  IconData _icon(ViewerType type, String ext) {
    switch (type) {
      case ViewerType.pdf:
        return Icons.picture_as_pdf_rounded;
      case ViewerType.excel:
        return Icons.table_chart_rounded;
      case ViewerType.office:
        if (['pptx', 'ppt', 'odp'].contains(ext)) return Icons.slideshow_rounded;
        return Icons.description_rounded;
      case ViewerType.image:
        return Icons.image_rounded;
      case ViewerType.text:
        if (['md', 'markdown'].contains(ext)) return Icons.article_rounded;
        return Icons.text_snippet_rounded;
      case ViewerType.unsupported:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _color(ViewerType type, String ext) {
    switch (type) {
      case ViewerType.pdf:    return AppTheme.pdfColor;
      case ViewerType.excel:  return AppTheme.excelColor;
      case ViewerType.office:
        if (['pptx', 'ppt', 'odp'].contains(ext)) return AppTheme.pptColor;
        return AppTheme.wordColor;
      case ViewerType.image:  return AppTheme.imageColor;
      case ViewerType.text:   return AppTheme.textColor;
      case ViewerType.unsupported: return AppTheme.unknownColor;
    }
  }
}
