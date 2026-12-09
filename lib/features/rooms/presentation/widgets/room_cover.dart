import 'package:flutter/material.dart';

import 'room_image.dart';

class RoomCover extends StatelessWidget {
  const RoomCover({
    super.key,
    required this.images,
    required this.size,
    required this.cacheWidth,
  });

  final List<String> images;
  final double size;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    final extra = images.length - 1;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          RoomImage(
            imageBase64: images.isEmpty ? null : images.first,
            width: size,
            height: size,
            cacheWidth: cacheWidth,
          ),
          if (extra > 0)
            Positioned(
              right: 2,
              bottom: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  child: Text(
                    '+$extra',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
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
