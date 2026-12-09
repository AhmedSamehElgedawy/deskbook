import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_widgets.dart';

class RoomImage extends StatefulWidget {
  const RoomImage({
    super.key,
    this.imageBase64,
    this.width,
    this.height,
    this.cacheWidth,
    this.borderRadius = 16,
  });

  final String? imageBase64;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final double borderRadius;

  @override
  State<RoomImage> createState() => _RoomImageState();
}

class _RoomImageState extends State<RoomImage> {
  Uint8List? _bytes;
  ImageProvider? _provider;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(RoomImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageBase64 != widget.imageBase64) _decode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = _provider;
    if (provider != null) precacheImage(provider, context, onError: (_, _) {});
  }

  void _decode() {
    final data = widget.imageBase64;
    if (data == null || data.isEmpty) {
      _bytes = null;
      _provider = null;
      return;
    }
    try {
      _bytes = base64Decode(data);
      final memory = MemoryImage(_bytes!);
      final cacheWidth = widget.cacheWidth;
      _provider = cacheWidth == null
          ? memory
          : ResizeImage(memory, width: cacheWidth);
    } on FormatException {
      _bytes = null;
      _provider = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = LayoutBuilder(
      builder: (context, constraints) {
        final side = [
          if (widget.width != null) widget.width!,
          if (widget.height != null) widget.height!,
        ].fold<double>(double.infinity, (a, b) => b < a ? b : a);
        final glyph = side.isFinite
            ? (side * 0.42).clamp(20.0, 64.0).toDouble()
            : 32.0;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryContainer, Color(0xFFCFE8E3)],
            ),
          ),
          child: Center(child: DeskGlyph(size: glyph)),
        );
      },
    );
    final provider = _provider;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: provider == null
            ? placeholder
            : Image(
                image: provider,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
                    (wasSynchronouslyLoaded || frame != null)
                    ? child
                    : placeholder,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
      ),
    );
  }
}
