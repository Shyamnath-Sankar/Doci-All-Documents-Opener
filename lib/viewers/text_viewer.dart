import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import '../utils/app_theme.dart';

class TextViewerWidget extends StatefulWidget {
  final String filePath;
  const TextViewerWidget({super.key, required this.filePath});

  @override
  State<TextViewerWidget> createState() => _TextViewerWidgetState();
}

class _TextViewerWidgetState extends State<TextViewerWidget> {
  String _content = '';
  bool _loading = true;
  String? _error;
  bool _editMode = false;
  bool _unsaved = false;
  double _fontSize = 14.0;
  late TextEditingController _editCtrl;
  late ScrollController _scrollCtrl;

  String get _ext => p.extension(widget.filePath).toLowerCase().replaceAll('.', '');
  bool get _isMarkdown => _ext == 'md' || _ext == 'markdown';
  bool get _isHtml => _ext == 'html' || _ext == 'htm';

  @override
  void initState() {
    super.initState();
    _editCtrl = TextEditingController();
    _scrollCtrl = ScrollController();
    _load();
  }

  @override
  void dispose() {
    _editCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final content = await File(widget.filePath).readAsString();
      setState(() {
        _content = content;
        _editCtrl.text = content;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load: $e';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    try {
      await File(widget.filePath).writeAsString(_editCtrl.text);
      setState(() {
        _content = _editCtrl.text;
        _unsaved = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('File saved'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $e'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<bool> _onWillPop() async {
    if (!_unsaved) return true;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Unsaved changes',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Do you want to save before leaving?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('Discard', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == 'save') {
      await _save();
      return true;
    }
    return result == 'discard';
  }

  void _toggleEdit() {
    if (_editMode && _unsaved) {
      // switching from edit to view — ask to save
      _onWillPop().then((ok) {
        if (ok) setState(() { _editMode = false; _content = _editCtrl.text; });
      });
    } else {
      setState(() {
        _editMode = !_editMode;
        if (_editMode) _editCtrl.text = _content;
      });
    }
  }

  void _copyAll() {
    Clipboard.setData(ClipboardData(text: _editMode ? _editCtrl.text : _content));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _share() async {
    await Share.shareXFiles([XFile(widget.filePath)],
        subject: p.basename(widget.filePath));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          final ok = await _onWillPop();
          if (ok && mounted) Navigator.pop(context);
        }
      },
      child: Column(
        children: [
          _buildToolbar(),
          Expanded(child: _editMode ? _buildEditor() : _buildViewer()),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF1A1830) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          // File type badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.textColor.withValues(alpha: isDark ? 0.18 : 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _ext.toUpperCase(),
              style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w800,
                color: AppTheme.textColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (_unsaved)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text('Unsaved',
                  style: TextStyle(fontSize: 10, color: Colors.orange,
                      fontWeight: FontWeight.w700)),
            ),
          const Spacer(),
          // Font size controls (view mode only)
          if (!_editMode) ...[
            IconButton(
              icon: const Icon(Icons.text_decrease_rounded, size: 18),
              onPressed: () => setState(() =>
                  _fontSize = (_fontSize - 1).clamp(10.0, 28.0)),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Smaller text',
            ),
            Text('${_fontSize.toInt()}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            IconButton(
              icon: const Icon(Icons.text_increase_rounded, size: 18),
              onPressed: () => setState(() =>
                  _fontSize = (_fontSize + 1).clamp(10.0, 28.0)),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Larger text',
            ),
            const SizedBox(width: 4),
          ],
          // Copy
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18),
            onPressed: _copyAll,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Copy all',
          ),
          // Share
          IconButton(
            icon: const Icon(Icons.share_rounded, size: 18),
            onPressed: _share,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Share',
          ),
          // Save (edit mode)
          if (_editMode)
            IconButton(
              icon: Icon(Icons.save_rounded, size: 20,
                  color: _unsaved ? AppTheme.primary : Colors.grey),
              onPressed: _unsaved ? _save : null,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Save',
            ),
          // Edit / View toggle
          IconButton(
            icon: Icon(
              _editMode ? Icons.visibility_rounded : Icons.edit_rounded,
              size: 18,
              color: _editMode ? AppTheme.primary : null,
            ),
            onPressed: _toggleEdit,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: _editMode ? 'View mode' : 'Edit mode',
          ),
        ],
      ),
    );
  }

  Widget _buildViewer() {
    if (_isMarkdown) return _buildMarkdown();
    if (_isHtml) return _buildHtml();
    return _buildPlainText();
  }

  Widget _buildPlainText() {
    return Scrollbar(
      controller: _scrollCtrl,
      child: SingleChildScrollView(
        controller: _scrollCtrl,
        padding: const EdgeInsets.all(16),
        child: SelectableText(
          _content,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: _fontSize,
            height: 1.65,
          ),
        ),
      ),
    );
  }

  Widget _buildMarkdown() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Markdown(
      data: _content,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: TextStyle(fontSize: _fontSize, height: 1.65),
        h1: TextStyle(fontSize: _fontSize + 10, fontWeight: FontWeight.w800),
        h2: TextStyle(fontSize: _fontSize + 7, fontWeight: FontWeight.w700),
        h3: TextStyle(fontSize: _fontSize + 4, fontWeight: FontWeight.w700),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: _fontSize - 1,
          backgroundColor: isDark
              ? const Color(0xFF2A2744)
              : const Color(0xFFF1F5F9),
        ),
        blockquote: TextStyle(
          fontSize: _fontSize,
          color: isDark ? Colors.grey[400] : Colors.grey[600],
          fontStyle: FontStyle.italic,
        ),
      ),
      padding: const EdgeInsets.all(16),
    );
  }

  Widget _buildHtml() {
    // Render HTML as styled text — basic tag stripping + formatting
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scrollbar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: isDark ? 0.18 : 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.code_rounded, size: 14, color: Colors.orange),
                  const SizedBox(width: 6),
                  Text('HTML source view — tap Edit to modify',
                      style: TextStyle(fontSize: 11, color: Colors.orange,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              _content,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: _fontSize,
                height: 1.65,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditor() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF0F0E1A) : const Color(0xFFFAFAFA),
      child: TextField(
        controller: _editCtrl,
        maxLines: null,
        expands: true,
        keyboardType: TextInputType.multiline,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          fontFamily: _isMarkdown || _isHtml ? 'monospace' : null,
          fontSize: _fontSize,
          height: 1.65,
          color: isDark ? Colors.white : const Color(0xFF1A1A2E),
        ),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.all(16),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          hintText: 'Start typing...',
          hintStyle: TextStyle(
            color: isDark ? Colors.grey[600] : Colors.grey[400],
          ),
          filled: false,
        ),
        onChanged: (v) {
          if (!_unsaved) setState(() => _unsaved = true);
        },
      ),
    );
  }
}
