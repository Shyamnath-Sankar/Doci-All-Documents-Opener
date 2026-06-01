import 'dart:io';
import 'package:flutter/material.dart';

class ImageViewerWidget extends StatefulWidget {
  final String filePath;

  const ImageViewerWidget({super.key, required this.filePath});

  @override
  State<ImageViewerWidget> createState() => _ImageViewerWidgetState();
}

class _ImageViewerWidgetState extends State<ImageViewerWidget> {
  final TransformationController _transformationController =
      TransformationController();
  bool _showControls = true;

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  void _zoomIn() {
    final current = _transformationController.value.clone();
    current.multiply(Matrix4.diagonal3Values(1.25, 1.25, 1.0));
    _transformationController.value = current;
  }

  void _zoomOut() {
    final current = _transformationController.value.clone();
    current.multiply(Matrix4.diagonal3Values(0.8, 0.8, 1.0));
    _transformationController.value = current;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _showControls = !_showControls),
      child: Stack(
        children: [
          // Image with interactive viewer
          Container(
            color: Colors.black,
            child: InteractiveViewer(
              transformationController: _transformationController,
              minScale: 0.5,
              maxScale: 8.0,
              child: Center(
                child: Image.file(
                  File(widget.filePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image_rounded,
                              size: 64, color: Colors.white54),
                          SizedBox(height: 16),
                          Text(
                            'Could not load image',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Controls overlay
          if (_showControls)
            Positioned(
              bottom: 24,
              right: 16,
              child: Column(
                children: [
                  _ControlButton(
                    icon: Icons.zoom_in_rounded,
                    onPressed: _zoomIn,
                    tooltip: 'Zoom in',
                  ),
                  const SizedBox(height: 8),
                  _ControlButton(
                    icon: Icons.zoom_out_rounded,
                    onPressed: _zoomOut,
                    tooltip: 'Zoom out',
                  ),
                  const SizedBox(height: 8),
                  _ControlButton(
                    icon: Icons.fit_screen_rounded,
                    onPressed: _resetZoom,
                    tooltip: 'Reset zoom',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  const _ControlButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}
