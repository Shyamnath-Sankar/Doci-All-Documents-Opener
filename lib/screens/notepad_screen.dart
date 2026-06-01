import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/recent_files_service.dart';
import '../utils/app_theme.dart';

class NotepadScreen extends StatefulWidget {
  final String? filePath;
  const NotepadScreen({super.key, this.filePath});

  @override
  State<NotepadScreen> createState() => _NotepadScreenState();
}

class _NotepadScreenState extends State<NotepadScreen> {
  final _ctrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  bool _unsaved = false;
  bool _loading = true;
  bool _preview = false;
  double _fontSize = 14.0;
  String _format = 'txt';
  String? _savedPath;

  bool get _isMd => _format == 'md';
  bool get _isHtml => _format == 'html';

  // All supported save formats
  static const _formats = [
    _FormatOption('txt', 'Plain Text', Icons.text_snippet_rounded),
    _FormatOption('md', 'Markdown', Icons.article_rounded),
    _FormatOption('html', 'HTML', Icons.code_rounded),
    _FormatOption('json', 'JSON', Icons.data_object_rounded),
    _FormatOption('xml', 'XML', Icons.code_rounded),
    _FormatOption('yaml', 'YAML', Icons.settings_rounded),
    _FormatOption('csv', 'CSV', Icons.table_chart_rounded),
    _FormatOption('log', 'Log', Icons.list_alt_rounded),
    _FormatOption('js', 'JavaScript', Icons.javascript_rounded),
    _FormatOption('py', 'Python', Icons.terminal_rounded),
    _FormatOption('dart', 'Dart', Icons.flutter_dash_rounded),
    _FormatOption('css', 'CSS', Icons.style_rounded),
    _FormatOption('sh', 'Shell', Icons.terminal_rounded),
    _FormatOption('bat', 'Batch', Icons.terminal_rounded),
    _FormatOption('ini', 'INI', Icons.settings_rounded),
    _FormatOption('toml', 'TOML', Icons.settings_rounded),
    _FormatOption('sql', 'SQL', Icons.storage_rounded),
    _FormatOption('custom', 'Custom…', Icons.edit_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (widget.filePath != null) {
      final file = File(widget.filePath!);
      if (file.existsSync()) {
        final content = await file.readAsString();
        _ctrl.text = content;
        final ext = p.extension(widget.filePath!).replaceAll('.', '').toLowerCase();
        _format = ext.isEmpty ? 'txt' : ext;
        _titleCtrl.text = p.basenameWithoutExtension(widget.filePath!);
        _savedPath = widget.filePath;
      }
    } else {
      _titleCtrl.text = 'Untitled';
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim().isEmpty ? 'Untitled' : _titleCtrl.text.trim();
    final ext = _format == 'custom' ? 'txt' : _format;

    String savePath;
    if (_savedPath != null) {
      savePath = _savedPath!;
    } else {
      final dir = await getApplicationDocumentsDirectory();
      savePath = p.join(dir.path, '$title.$ext');
    }

    await File(savePath).writeAsString(_ctrl.text);
    _savedPath = savePath;
    await RecentFilesService.addRecentFile(savePath);
    setState(() => _unsaved = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved as ${p.basename(savePath)}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _saveAs() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => _SaveAsDialog(
        initialName: _titleCtrl.text,
        initialFormat: _format,
        formats: _formats,
      ),
    );
    if (result == null) return;
    _titleCtrl.text = result['name']!;
    _format = result['format']!;
    _savedPath = null;
    await _save();
  }

  Future<void> _share() async {
    if (_savedPath == null) await _save();
    if (_savedPath != null && mounted) {
      await Share.shareXFiles([XFile(_savedPath!)],
          subject: p.basename(_savedPath!));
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
        content: const Text('Save before leaving?'),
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
    if (result == 'save') { await _save(); return true; }
    return result == 'discard';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          final ok = await _onWillPop();
          if (ok && mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F0E1A) : const Color(0xFFFAFAFA),
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1A1830) : Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () async {
              final ok = await _onWillPop();
              if (ok && mounted) Navigator.pop(context);
            },
          ),
          title: _buildTitleField(isDark),
          titleSpacing: 0,
          actions: _buildActions(isDark),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _buildBody(isDark),
        bottomNavigationBar: _buildStatusBar(isDark),
      ),
    );
  }

  List<Widget> _buildActions(bool isDark) {
    return [
      // Format picker
      _FormatChip(
        format: _format,
        formats: _formats,
        onChanged: (f) => setState(() { _format = f; _unsaved = true; }),
      ),
      // Preview toggle (text-based formats)
      if (_isMd || _isHtml)
        IconButton(
          icon: Icon(
            _preview ? Icons.edit_rounded : Icons.visibility_rounded,
            size: 20,
            color: _preview ? AppTheme.primary : null,
          ),
          onPressed: () => setState(() => _preview = !_preview),
          tooltip: _preview ? 'Edit' : 'Preview',
        ),
      // Font size
      PopupMenuButton<double>(
        icon: const Icon(Icons.format_size_rounded, size: 20),
        tooltip: 'Font size',
        onSelected: (v) => setState(() => _fontSize = v),
        itemBuilder: (_) => [10, 12, 14, 16, 18, 20, 24]
            .map((s) => PopupMenuItem(
                  value: s.toDouble(),
                  child: Row(children: [
                    Icon(
                      _fontSize == s ? Icons.check_rounded : Icons.circle_outlined,
                      size: 14,
                      color: _fontSize == s ? AppTheme.primary : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text('$s pt'),
                  ]),
                ))
            .toList(),
      ),
      // Copy all
      IconButton(
        icon: const Icon(Icons.copy_rounded, size: 20),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: _ctrl.text));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Copied to clipboard'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        },
        tooltip: 'Copy all',
      ),
      // More actions
      PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, size: 20),
        onSelected: (v) {
          if (v == 'share') _share();
          if (v == 'save_as') _saveAs();
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'share',
            child: Row(children: [
              Icon(Icons.share_rounded, size: 18),
              SizedBox(width: 10),
              Text('Share'),
            ])),
          const PopupMenuItem(value: 'save_as',
            child: Row(children: [
              Icon(Icons.save_as_rounded, size: 18),
              SizedBox(width: 10),
              Text('Save As'),
            ])),
        ],
      ),
      // Save
      IconButton(
        icon: Icon(
          Icons.save_rounded,
          size: 20,
          color: _unsaved ? AppTheme.primary : Colors.grey,
        ),
        onPressed: _unsaved ? _save : null,
        tooltip: 'Save',
      ),
    ];
  }

  Widget _buildTitleField(bool isDark) {
    return TextField(
      controller: _titleCtrl,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: isDark ? Colors.white : const Color(0xFF0F172A),
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        filled: false,
      ),
      onChanged: (_) => setState(() => _unsaved = true),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_preview && _isMd) return _buildMarkdownPreview(isDark);
    if (_preview && _isHtml) return _buildHtmlPreview(isDark);
    return _buildEditor(isDark);
  }

  Widget _buildEditor(bool isDark) {
    return TextField(
      controller: _ctrl,
      maxLines: null,
      expands: true,
      keyboardType: TextInputType.multiline,
      textAlignVertical: TextAlignVertical.top,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: _fontSize,
        height: 1.7,
        color: isDark ? Colors.white : const Color(0xFF1A1A2E),
      ),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        hintText: _isMd
            ? '# Heading\n\nStart writing in Markdown...'
            : _isHtml
                ? '<!DOCTYPE html>\n<html>\n<body>\n\n</body>\n</html>'
                : 'Start typing...',
        hintStyle: TextStyle(
          color: isDark ? Colors.grey[700] : Colors.grey[400],
          fontFamily: 'monospace',
          fontSize: _fontSize,
        ),
        filled: false,
      ),
      onChanged: (_) {
        if (!_unsaved) setState(() => _unsaved = true);
      },
    );
  }

  Widget _buildMarkdownPreview(bool isDark) {
    return Markdown(
      data: _ctrl.text,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: TextStyle(fontSize: _fontSize, height: 1.65),
        h1: TextStyle(fontSize: _fontSize + 10, fontWeight: FontWeight.w800),
        h2: TextStyle(fontSize: _fontSize + 7, fontWeight: FontWeight.w700),
        h3: TextStyle(fontSize: _fontSize + 4, fontWeight: FontWeight.w700),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: _fontSize - 1,
          backgroundColor: isDark ? const Color(0xFF2A2744) : const Color(0xFFF1F5F9),
        ),
      ),
      padding: const EdgeInsets.all(16),
    );
  }

  Widget _buildHtmlPreview(bool isDark) {
    return SingleChildScrollView(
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
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.info_outline_rounded, size: 14, color: Colors.orange),
                SizedBox(width: 6),
                Flexible(child: Text('HTML preview shows source. Use a browser for full rendering.',
                    style: TextStyle(fontSize: 11, color: Colors.orange,
                        fontWeight: FontWeight.w600))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            _ctrl.text,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: _fontSize,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBar(bool isDark) {
    final words = _ctrl.text.trim().isEmpty
        ? 0
        : _ctrl.text.trim().split(RegExp(r'\s+')).length;
    final chars = _ctrl.text.length;
    final lines = _ctrl.text.isEmpty ? 1 : '\n'.allMatches(_ctrl.text).length + 1;

    return Container(
      color: isDark ? const Color(0xFF1A1830) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _StatChip('$words words', isDark),
          const SizedBox(width: 8),
          _StatChip('$chars chars', isDark),
          const SizedBox(width: 8),
          _StatChip('$lines lines', isDark),
          const Spacer(),
          if (_unsaved)
            const Text('● Unsaved',
                style: TextStyle(fontSize: 11, color: Colors.orange,
                    fontWeight: FontWeight.w600)),
          if (!_unsaved && _savedPath != null)
            const Text('✓ Saved',
                style: TextStyle(fontSize: 11, color: Colors.green,
                    fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final bool isDark;
  const _StatChip(this.label, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: TextStyle(fontSize: 11,
          color: isDark ? Colors.grey[500] : Colors.grey[500]));
  }
}

// ── Format option model ────────────────────────────────────────────────────
class _FormatOption {
  final String ext;
  final String label;
  final IconData icon;
  const _FormatOption(this.ext, this.label, this.icon);
}

// ── Format chip ────────────────────────────────────────────────────────────
class _FormatChip extends StatelessWidget {
  final String format;
  final List<_FormatOption> formats;
  final ValueChanged<String> onChanged;
  const _FormatChip({required this.format, required this.formats, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<String>(
      tooltip: 'Format',
      onSelected: (v) async {
        if (v == 'custom') {
          final ext = await _promptCustomExt(context);
          if (ext != null && ext.isNotEmpty) onChanged(ext);
        } else {
          onChanged(v);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.textColor.withValues(alpha: isDark ? 0.18 : 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          '.${format.toUpperCase()}',
          style: const TextStyle(
            fontSize: 11, fontWeight: FontWeight.w800,
            color: AppTheme.textColor,
          ),
        ),
      ),
      itemBuilder: (_) => formats.map((f) => PopupMenuItem<String>(
        value: f.ext,
        child: Row(children: [
          Icon(f.icon, size: 18,
              color: format == f.ext ? AppTheme.primary : Colors.grey),
          const SizedBox(width: 10),
          Text(f.label,
              style: TextStyle(
                fontWeight: format == f.ext ? FontWeight.w700 : FontWeight.normal,
                color: format == f.ext ? AppTheme.primary : null,
              )),
          if (format == f.ext) ...[
            const Spacer(),
            const Icon(Icons.check_rounded, size: 16, color: AppTheme.primary),
          ],
        ]),
      )).toList(),
    );
  }

  Future<String?> _promptCustomExt(BuildContext context) async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Custom Extension', style: TextStyle(fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Extension (without dot)',
            hintText: 'e.g. conf, env, ts',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim().toLowerCase()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim().toLowerCase()),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return result;
  }
}

// ── Save As dialog ─────────────────────────────────────────────────────────
class _SaveAsDialog extends StatefulWidget {
  final String initialName;
  final String initialFormat;
  final List<_FormatOption> formats;
  const _SaveAsDialog({
    required this.initialName,
    required this.initialFormat,
    required this.formats,
  });

  @override
  State<_SaveAsDialog> createState() => _SaveAsDialogState();
}

class _SaveAsDialogState extends State<_SaveAsDialog> {
  late TextEditingController _nameCtrl;
  late String _format;
  String _customExt = '';
  bool _showCustom = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _format = widget.initialFormat;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _effectiveExt => _format == 'custom' ? _customExt : _format;

  @override
  Widget build(BuildContext context) {
    // Show quick-pick for common formats + custom
    final quickFormats = widget.formats.take(6).toList();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Save As', style: TextStyle(fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'File name',
                hintText: 'my_document',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            const Text('Format', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6, runSpacing: 6,
              children: [
                ...quickFormats.map((f) {
                  final sel = _format == f.ext;
                  return GestureDetector(
                    onTap: () => setState(() { _format = f.ext; _showCustom = false; }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? AppTheme.primary
                            : Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('.${f.ext.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800,
                          color: sel ? Colors.white : Colors.grey,
                        )),
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () => setState(() { _format = 'custom'; _showCustom = true; }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _format == 'custom' ? AppTheme.primary
                          : Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Custom…',
                      style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700,
                        color: _format == 'custom' ? Colors.white : Colors.grey,
                      )),
                  ),
                ),
              ],
            ),
            if (_showCustom) ...[
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Custom extension',
                  hintText: 'e.g. conf, env, ts',
                  prefixText: '.',
                ),
                onChanged: (v) => setState(() => _customExt = v.trim().toLowerCase()),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _effectiveExt.isEmpty ? null : () => Navigator.pop(context, {
            'name': _nameCtrl.text.trim().isEmpty ? 'Untitled' : _nameCtrl.text.trim(),
            'format': _effectiveExt,
          }),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
