import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:xml/xml.dart' as xml;
import '../utils/app_theme.dart';

class ExcelViewerWidget extends StatefulWidget {
  final String filePath;
  const ExcelViewerWidget({super.key, required this.filePath});

  @override
  State<ExcelViewerWidget> createState() => _ExcelViewerWidgetState();
}

class _ExcelViewerWidgetState extends State<ExcelViewerWidget>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  String? _error;
  List<_Sheet> _sheets = [];
  int _selectedSheet = 0;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final ext = widget.filePath.split('.').last.toLowerCase();
      if (ext == 'csv') {
        await _loadCsv();
      } else {
        await _loadXlsx();
      }
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  // ── CSV ──────────────────────────────────────────────────────────────────
  Future<void> _loadCsv() async {
    final content = await File(widget.filePath).readAsString();
    final rows = content
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .map(_parseCsvLine)
        .toList();
    setState(() {
      _sheets = [_Sheet('Sheet1', rows)];
      _loading = false;
    });
  }

  List<String> _parseCsvLine(String line) {
    final result = <String>[];
    final buf = StringBuffer();
    bool inQ = false;
    for (final ch in line.split('')) {
      if (ch == '"') { inQ = !inQ; }
      else if (ch == ',' && !inQ) { result.add(buf.toString().trim()); buf.clear(); }
      else { buf.write(ch); }
    }
    result.add(buf.toString().trim());
    return result;
  }

  // ── XLSX / XLS ────────────────────────────────────────────────────────────
  Future<void> _loadXlsx() async {
    final bytes = await File(widget.filePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(Uint8List.fromList(bytes));

    // 1. Shared strings
    final sharedStrings = <String>[];
    final ssFile = archive.findFile('xl/sharedStrings.xml');
    if (ssFile != null) {
      final doc = xml.XmlDocument.parse(
          String.fromCharCodes(ssFile.content as List<int>));
      for (final si in doc.findAllElements('si')) {
        final t = si.findAllElements('t').map((e) => e.innerText).join();
        sharedStrings.add(t);
      }
    }

    // 2. Sheet names from workbook
    final sheetNames = <String>[];
    final wbFile = archive.findFile('xl/workbook.xml');
    if (wbFile != null) {
      final doc = xml.XmlDocument.parse(
          String.fromCharCodes(wbFile.content as List<int>));
      for (final s in doc.findAllElements('sheet')) {
        sheetNames.add(s.getAttribute('name') ?? 'Sheet');
      }
    }

    // 3. Parse each sheet
    final sheets = <_Sheet>[];
    int idx = 1;
    while (true) {
      final f = archive.findFile('xl/worksheets/sheet$idx.xml');
      if (f == null) break;
      final name = idx <= sheetNames.length ? sheetNames[idx - 1] : 'Sheet$idx';
      final rows = _parseSheet(
          String.fromCharCodes(f.content as List<int>), sharedStrings);
      sheets.add(_Sheet(name, rows));
      idx++;
    }

    if (sheets.isEmpty) throw Exception('No sheets found in file');

    if (sheets.length > 1) {
      _tabController = TabController(length: sheets.length, vsync: this);
      _tabController!.addListener(() {
        if (!_tabController!.indexIsChanging) {
          setState(() => _selectedSheet = _tabController!.index);
        }
      });
    }

    setState(() { _sheets = sheets; _loading = false; });
  }

  List<List<String>> _parseSheet(String xmlStr, List<String> sharedStrings) {
    final doc = xml.XmlDocument.parse(xmlStr);
    final rows = <List<String>>[];

    for (final row in doc.findAllElements('row')) {
      final cells = <String>[];
      for (final c in row.findAllElements('c')) {
        final t = c.getAttribute('t');
        final v = c.findElements('v').firstOrNull?.innerText ?? '';
        if (t == 's') {
          final i = int.tryParse(v) ?? -1;
          cells.add(i >= 0 && i < sharedStrings.length ? sharedStrings[i] : '');
        } else if (t == 'inlineStr') {
          cells.add(c.findAllElements('t').map((e) => e.innerText).join());
        } else {
          cells.add(v);
        }
      }
      if (cells.any((c) => c.isNotEmpty)) rows.add(cells);
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorView(message: _error!, onRetry: () { setState(() { _loading = true; _error = null; }); _load(); });
    if (_sheets.isEmpty) return const Center(child: Text('No data found'));

    return Column(
      children: [
        if (_sheets.length > 1)
          _SheetTabBar(sheets: _sheets, controller: _tabController!),
        Expanded(child: _SheetTable(sheet: _sheets[_selectedSheet])),
      ],
    );
  }
}

// ── Sheet tab bar ─────────────────────────────────────────────────────────────
class _SheetTabBar extends StatelessWidget {
  final List<_Sheet> sheets;
  final TabController controller;
  const _SheetTabBar({required this.sheets, required this.controller});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? const Color(0xFF1A1830) : Colors.white,
      child: TabBar(
        controller: controller,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: AppTheme.excelColor,
        labelColor: AppTheme.excelColor,
        unselectedLabelColor: isDark ? Colors.grey[400] : Colors.grey[600],
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        tabs: sheets.map((s) => Tab(text: s.name)).toList(),
      ),
    );
  }
}

// ── Sheet data table ──────────────────────────────────────────────────────────
class _SheetTable extends StatelessWidget {
  final _Sheet sheet;
  const _SheetTable({required this.sheet});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rows = sheet.rows;
    if (rows.isEmpty) return const Center(child: Text('Empty sheet'));

    final maxCols = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
    if (maxCols == 0) return const Center(child: Text('No data'));

    final headers = rows.first;
    final dataRows = rows.length > 1 ? rows.sublist(1) : <List<String>>[];

    return Scrollbar(
      thumbVisibility: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              AppTheme.excelColor.withValues(alpha: isDark ? 0.2 : 0.1),
            ),
            headingTextStyle: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppTheme.excelColor,
            ),
            border: TableBorder(
              horizontalInside: BorderSide(
                color: isDark ? const Color(0xFF2A2744) : const Color(0xFFEEEEEE),
                width: 1,
              ),
              verticalInside: BorderSide(
                color: isDark ? const Color(0xFF2A2744) : const Color(0xFFEEEEEE),
                width: 1,
              ),
              top: BorderSide(color: isDark ? const Color(0xFF2A2744) : const Color(0xFFDDDDDD)),
              bottom: BorderSide(color: isDark ? const Color(0xFF2A2744) : const Color(0xFFDDDDDD)),
              left: BorderSide(color: isDark ? const Color(0xFF2A2744) : const Color(0xFFDDDDDD)),
              right: BorderSide(color: isDark ? const Color(0xFF2A2744) : const Color(0xFFDDDDDD)),
            ),
            columnSpacing: 20,
            dataRowMinHeight: 40,
            dataRowMaxHeight: 52,
            columns: List.generate(maxCols, (i) => DataColumn(
              label: Text(i < headers.length ? headers[i] : ''),
            )),
            rows: dataRows.asMap().entries.map((entry) {
              final isEven = entry.key.isEven;
              return DataRow(
                color: WidgetStateProperty.all(
                  isEven
                      ? Colors.transparent
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.02)
                          : Colors.black.withValues(alpha: 0.015)),
                ),
                cells: List.generate(maxCols, (i) => DataCell(
                  Text(
                    i < entry.value.length ? entry.value[i] : '',
                    style: const TextStyle(fontSize: 13),
                  ),
                )),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

// ── Error view ────────────────────────────────────────────────────────────────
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
              child: const Icon(Icons.error_outline_rounded, size: 40, color: Colors.red),
            ),
            const SizedBox(height: 20),
            const Text('Could not open spreadsheet',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center,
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

// ── Models ────────────────────────────────────────────────────────────────────
class _Sheet {
  final String name;
  final List<List<String>> rows;
  const _Sheet(this.name, this.rows);
}
