import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'room_image.dart';

class RoomImageFrame extends StatelessWidget {
  const RoomImageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.core + 8),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppShadows.level1,
      ),
      child: Padding(padding: const EdgeInsets.all(8), child: child),
    );
  }
}

class RoomImageGallery extends StatefulWidget {
  const RoomImageGallery({
    super.key,
    required this.images,
    this.height = 180,
    this.cacheWidth = 1080,
    this.onTap,
  });

  final List<String> images;
  final double height;
  final int cacheWidth;

  final void Function(int index)? onTap;

  @override
  State<RoomImageGallery> createState() => _RoomImageGalleryState();
}

class _RoomImageGalleryState extends State<RoomImageGallery> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(RoomImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = widget.images.isEmpty ? 0 : widget.images.length - 1;
    if (_page > last) {
      _page = last;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) _controller.jumpToPage(_page);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return GestureDetector(
      onTap: onTap == null || widget.images.isEmpty ? null : () => onTap(_page),
      child: _content(),
    );
  }

  Widget _content() {
    final images = widget.images;
    if (images.length <= 1) {
      return RoomImage(
        imageBase64: images.isEmpty ? null : images.first,
        width: double.infinity,
        height: widget.height,
        cacheWidth: widget.cacheWidth,
      );
    }
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final image in images)
                _KeepAlive(
                  child: RoomImage(
                    imageBase64: image,
                    width: double.infinity,
                    height: widget.height,
                    cacheWidth: widget.cacheWidth,
                  ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black38,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < images.length; i++)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _page ? Colors.white : Colors.white54,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
