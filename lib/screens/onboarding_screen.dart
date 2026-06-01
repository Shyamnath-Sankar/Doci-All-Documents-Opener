import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_theme.dart';
import 'home_screen.dart';

class _Page {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final List<_Feat> features;
  const _Page(this.title, this.subtitle, this.icon, this.color, this.features);
}

class _Feat {
  final IconData icon; final String label;
  const _Feat(this.icon, this.label);
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _ctrl = PageController();
  int _page = 0;
  bool _busy = false;

  static const _pages = [
    _Page(
      'All Your Docs,\nOne Place',
      'Open PDFs, Word, Excel, PowerPoint, images and text files — all rendered natively on your device.',
      Icons.folder_open_rounded, AppTheme.primary,
      [_Feat(Icons.bolt_rounded,'Fast'), _Feat(Icons.wifi_off_rounded,'Offline'), _Feat(Icons.lock_rounded,'Private')],
    ),
    _Page(
      'Open From\nAnywhere',
      'Tap any document in your file manager and AllDocViewer appears in the "Open With" dialog automatically.',
      Icons.open_in_new_rounded, Color(0xFF00B4D8),
      [_Feat(Icons.picture_as_pdf_rounded,'PDF'), _Feat(Icons.description_rounded,'Word'),
       _Feat(Icons.table_chart_rounded,'Excel'), _Feat(Icons.slideshow_rounded,'PPT'),
       _Feat(Icons.image_rounded,'Images'), _Feat(Icons.text_snippet_rounded,'Text')],
    ),
    _Page(
      'Smart\nViewers',
      'PDFs with zoom & search. Spreadsheets as interactive tables. Images with pinch-to-zoom. Beautiful Markdown.',
      Icons.auto_awesome_rounded, Color(0xFF27AE60),
      [_Feat(Icons.search_rounded,'Search'), _Feat(Icons.zoom_in_rounded,'Zoom'),
       _Feat(Icons.share_rounded,'Share'), _Feat(Icons.history_rounded,'Recents')],
    ),
    _Page(
      'Quick\nPermission',
      'AllDocViewer needs storage access to read your files. Nothing is uploaded — everything stays on your device.',
      Icons.shield_rounded, Color(0xFFFF6B35),
      [_Feat(Icons.folder_rounded,'Read files'), _Feat(Icons.no_accounts_rounded,'No tracking'),
       _Feat(Icons.wifi_off_rounded,'100% offline')],
    ),
  ];

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _finish() async {
    setState(() => _busy = true);
    if (Platform.isAndroid) {
      try {
        await [Permission.photos, Permission.videos, Permission.audio, Permission.storage].request();
        if (!(await Permission.manageExternalStorage.isGranted)) {
          await Permission.manageExternalStorage.request();
        }
      } catch (_) { await Permission.storage.request(); }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, a, __) => FadeTransition(opacity: a, child: const HomeScreen()),
      transitionDuration: const Duration(milliseconds: 500),
    ));
  }

  void _next() {
    if (_page < _pages.length - 1) {
      _ctrl.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    } else { _finish(); }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = _pages[_page];
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      body: Stack(
        children: [
          // Gradient background blob
          Positioned(
            top: -80, right: -80,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.color.withValues(alpha: isDark ? 0.08 : 0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -60, left: -60,
            child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.color.withValues(alpha: isDark ? 0.05 : 0.07),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      AnimatedOpacity(
                        opacity: _page > 0 ? 1 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: _page > 0 ? () => _ctrl.previousPage(
                            duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic) : null,
                        ),
                      ),
                      const Spacer(),
                      if (!isLast)
                        TextButton(
                          onPressed: _finish,
                          child: Text('Skip', style: TextStyle(
                            color: isDark ? Colors.grey[400] : Colors.grey[500],
                            fontWeight: FontWeight.w600,
                          )),
                        ),
                    ],
                  ),
                ),

                // Pages
                Expanded(
                  child: PageView.builder(
                    controller: _ctrl,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (_, i) => _PageView(page: _pages[i]),
                  ),
                ),

                // Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == i ? 32 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? p.color : (isDark ? Colors.grey[700] : Colors.grey[300]),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )),
                ),

                const SizedBox(height: 32),

                // CTA button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.color,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                        shadowColor: p.color.withValues(alpha: 0.5),
                      ),
                      onPressed: _busy ? null : _next,
                      child: _busy
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isLast ? 'Grant Permission & Start' : 'Continue',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.2),
                                ),
                                const SizedBox(width: 8),
                                Icon(isLast ? Icons.shield_rounded : Icons.arrow_forward_rounded, size: 18),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageView extends StatelessWidget {
  final _Page page;
  const _PageView({required this.page});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon hero with layered glow
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: page.color.withValues(alpha: isDark ? 0.08 : 0.07),
                ),
              ),
              Container(
                width: 130, height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: page.color.withValues(alpha: isDark ? 0.14 : 0.12),
                ),
              ),
              Container(
                width: 90, height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [page.color, page.color.withValues(alpha: 0.75)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  boxShadow: [BoxShadow(color: page.color.withValues(alpha: 0.45), blurRadius: 28, spreadRadius: 2)],
                ),
                child: Icon(page.icon, size: 44, color: Colors.white),
              ),
            ],
          ),

          const SizedBox(height: 44),

          Text(page.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800, height: 1.15, letterSpacing: -0.8,
            )),

          const SizedBox(height: 16),

          Text(page.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15, height: 1.6,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            )),

          const SizedBox(height: 32),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8, runSpacing: 8,
            children: page.features.map((f) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: page.color.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: page.color.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(f.icon, size: 13, color: page.color),
                  const SizedBox(width: 6),
                  Text(f.label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: page.color)),
                ],
              ),
            )).toList(),
          ),
        ],
      ),
    );
  }
}
