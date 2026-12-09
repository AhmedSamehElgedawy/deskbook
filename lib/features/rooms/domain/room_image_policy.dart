import '../../../core/error/failures.dart';

class RoomImagePolicy {
  const RoomImagePolicy._();

  static const int maxBytes = 140000;

  static const int maxImages = 5;
  static const int maxItemChars = 200000;
  static const int maxTotalChars = 900000;

  static const double maxWidth = 600;
  static const int quality = 70;

  static Failure? validate(int byteLength) {
    if (byteLength <= 0) {
      return const ValidationFailure('The image could not be read');
    }
    if (byteLength > maxBytes) {
      return const ValidationFailure(
        'The image is too large (limit about 140 KB). Choose a smaller photo.',
      );
    }
    return null;
  }

  static Failure? validateGallery(List<String> images) {
    if (images.length > maxImages) {
      return const ValidationFailure('A room can have at most 5 pictures');
    }
    var total = 0;
    for (final image in images) {
      if (image.length > maxItemChars) {
        return const ValidationFailure(
          'One picture is too large. Remove it and choose a smaller photo.',
        );
      }
      total += image.length;
    }
    if (total > maxTotalChars) {
      return const ValidationFailure(
        'The pictures together are too large (limit about 900 KB). Remove one or choose smaller photos.',
      );
    }
    return null;
  }
}
