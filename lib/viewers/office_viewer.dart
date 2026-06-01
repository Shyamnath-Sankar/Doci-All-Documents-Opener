import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:microsoft_viewer/microsoft_viewer.dart';
import '../utils/app_theme.dart';

class OfficeViewerWidget extends StatefulWidget {
  final String filePath;
  const OfficeViewerWidget({super.key, required this.filePath});

  @override
  State<OfficeViewerWidget> createState() => _OfficeViewerWidgetState();
}

class _OfficeViewerWidgetState extends State<OfficeViewerWidget> {
  late Future<Uint8List> _bytesFuture;

  @override
  void initState() {
    super.initState();
    _bytesFuture = File(widget.filePath).readAsBytes();
  }

  void _retry() => setState(() {
        _bytesFuture = File(widget.filePath).readAsBytes();
      });

  bool get _isPpt {
    final ext = widget.filePath.split('.').last.toLowerCase();
    return ext == 'pptx' || ext == 'ppt' || ext == 'odp';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _LoadingView(filePath: widget.filePath);
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _ErrorView(
            message: 'Could not read file: ${snapshot.error}',
            onRetry: _retry,
          );
        }
        return _DocView(bytes: snapshot.data!, isPpt: _isPpt);
      },
    );
  }
}

// ── Document view ──────────────────────────────────────────────────────────
class _DocView extends StatefulWidget {
  final Uint8List bytes;
  final bool isPpt;
  const _DocView({required this.bytes, required this.isPpt});

  @override
  State<_DocView> createState() => _DocViewState();
}

class _DocViewState extends State<_DocView> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Toolbar(
          scale: _scale,
          onZoomIn:  () => setState(() => _scale = (_scale + 0.15).clamp(0.3, 4.0)),
          onZoomOut: () => setState(() => _scale = (_scale - 0.15).clamp(0.3, 4.0)),
          onReset:   () => setState(() => _scale = 1.0),
          isPpt: widget.isPpt,
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final sw = constraints.maxWidth;
              final sh = constraints.maxHeight;
              final docW = sw * _scale;
              final docH = widget.isPpt
                  ? docW * (9 / 16) * 8
                  : sh * _scale * 4;

              return SingleChildScrollView(
                scrollDirection: Axis.vertical,
                physics: const BouncingScrollPhysics(),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: docW,
                    height: docH,
                    child: ClipRect(
                      child: MicrosoftViewer(widget.bytes, true),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Toolbar ────────────────────────────────────────────────────────────────
class _Toolbar extends StatelessWidget {
  final double scale;
  final bool isPpt;
  final VoidCallback onZoomIn, onZoomOut, onReset;

  const _Toolbar({
    required this.scale,
    required this.isPpt,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isPpt ? AppTheme.pptColor : AppTheme.wordColor;

    return Container(
      color: isDark ? const Color(0xFF1A1830) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.18 : 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isPpt ? 'PPT' : 'DOCX',
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.remove_rounded, size: 20),
            onPressed: onZoomOut,
            tooltip: 'Zoom out',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          GestureDetector(
            onTap: onReset,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2744) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${(scale * 100).round()}%',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 20),
            onPressed: onZoomIn,
            tooltip: 'Zoom in',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          const Spacer(),
          Text(
            'Tap % to reset',
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

// ── Loading ────────────────────────────────────────────────────────────────
class _LoadingView extends StatelessWidget {
  final String filePath;
  const _LoadingView({required this.filePath});

  @override
  Widget build(BuildContext context) {
    final ext = filePath.split('.').last.toUpperCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPpt = ['PPTX', 'PPT', 'ODP'].contains(ext);
    final color = isPpt ? AppTheme.pptColor : AppTheme.wordColor;
    final icon = isPpt ? Icons.slideshow_rounded : Icons.description_rounded;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 40),
            ),
            const SizedBox(height: 24),
            Text('Loading $ext document',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Text('Please wait...',
                style: TextStyle(fontSize: 13,
                    color: isDark ? Colors.grey[500] : Colors.grey[500])),
            const SizedBox(height: 28),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error ──────────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  size: 40, color: Colors.red),
            ),
            const SizedBox(height: 20),
            const Text('Could not open document',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
