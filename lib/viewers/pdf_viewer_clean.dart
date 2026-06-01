import 'dart:io';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class PdfViewerClean extends StatefulWidget {
  final String filePath;

  const PdfViewerClean({super.key, required this.filePath});

  @override
  State<PdfViewerClean> createState() => _PdfViewerCleanState();
}

class _PdfViewerCleanState extends State<PdfViewerClean> {
  final PdfViewerController _controller = PdfViewerController();
  int _currentPage = 1;
  int _totalPages = 0;
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();
  PdfTextSearchResult? _searchResult;

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    _searchResult?.clear();
    super.dispose();
  }

  void _performSearch(String query) {
    if (query.isEmpty) return;
    _searchResult?.clear();
    _searchResult = _controller.searchText(query);
    setState(() {});
  }

  void _clearSearch() {
    _searchResult?.clear();
    _searchResult = null;
    _searchController.clear();
    setState(() => _showSearch = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Toolbar
        Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              if (_totalPages > 0)
                Text(
                  'Page $_currentPage / $_totalPages',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.zoom_out_rounded, size: 20),
                onPressed: () {
                  _controller.zoomLevel =
                      (_controller.zoomLevel - 0.25).clamp(0.5, 5.0);
                },
                tooltip: 'Zoom out',
              ),
              IconButton(
                icon: const Icon(Icons.zoom_in_rounded, size: 20),
                onPressed: () {
                  _controller.zoomLevel =
                      (_controller.zoomLevel + 0.25).clamp(0.5, 5.0);
                },
                tooltip: 'Zoom in',
              ),
              IconButton(
                icon: Icon(
                  _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
                  size: 20,
                ),
                onPressed: () {
                  if (_showSearch) {
                    _clearSearch();
                  } else {
                    setState(() => _showSearch = true);
                  }
                },
                tooltip: 'Search',
              ),
            ],
          ),
        ),

        // Search bar
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: _showSearch ? 56 : 0,
          child: _showSearch
              ? Container(
                  color: Theme.of(context).colorScheme.surface,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          decoration: InputDecoration(
                            hintText: 'Search in document...',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            isDense: true,
                          ),
                          onSubmitted: _performSearch,
                        ),
                      ),
                      if (_searchResult != null && _searchResult!.totalInstanceCount > 0) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.arrow_upward, size: 18),
                          onPressed: () => _searchResult?.previousInstance(),
                          tooltip: 'Previous',
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_downward, size: 18),
                          onPressed: () => _searchResult?.nextInstance(),
                          tooltip: 'Next',
                        ),
                      ],
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: _clearSearch,
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),

        // PDF content
        Expanded(
          child: SfPdfViewer.file(
            File(widget.filePath),
            controller: _controller,
            onPageChanged: (d) => setState(() => _currentPage = d.newPageNumber),
            onDocumentLoaded: (d) =>
                setState(() => _totalPages = d.document.pages.count),
            enableDoubleTapZooming: true,
            canShowScrollHead: true,
          ),
        ),
      ],
    );
  }
}
