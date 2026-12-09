import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class RoomImageViewer extends StatefulWidget {
  const RoomImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  final List<String> images;
  final int initialIndex;

  @override
  State<RoomImageViewer> createState() => _RoomImageViewerState();
}

class _RoomImageViewerState extends State<RoomImageViewer> {
  late final PageController _pages;
  late int _page;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    final last = widget.images.isEmpty ? 0 : widget.images.length - 1;
    final start = widget.initialIndex;
    _page = start < 0 ? 0 : (start > last ? last : start);
    _pages = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _onZoomChanged(bool zoomed) {
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: images.length,
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => _ZoomPage(
              imageBase64: images[index],
              onZoomChanged: _onZoomChanged,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Text(
                        '${_page + 1} / ${images.length}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({required this.imageBase64, required this.onZoomChanged});

  final String imageBase64;
  final void Function(bool zoomed) onZoomChanged;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> {
  final TransformationController _zoom = TransformationController();

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_report);
  }

  @override
  void dispose() {
    _zoom.removeListener(_report);
    _zoom.dispose();
    super.dispose();
  }

  void _report() =>
      widget.onZoomChanged(_zoom.value.getMaxScaleOnAxis() > 1.01);

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _zoom,
      minScale: 1,
      maxScale: 4,
      child: Center(child: _ViewerImage(widget.imageBase64)),
    );
  }
}

class _ViewerImage extends StatefulWidget {
  const _ViewerImage(this.imageBase64);

  final String imageBase64;

  @override
  State<_ViewerImage> createState() => _ViewerImageState();
}

class _ViewerImageState extends State<_ViewerImage> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    try {
      _bytes = base64Decode(widget.imageBase64);
    } on FormatException {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    const fallback = Icon(
      Icons.broken_image_outlined,
      color: Colors.white54,
      size: 64,
    );
    final bytes = _bytes;
    if (bytes == null) return fallback;
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
