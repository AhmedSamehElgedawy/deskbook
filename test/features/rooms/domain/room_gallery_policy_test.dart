import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/features/rooms/domain/room_image_policy.dart';

String chars(int n) => 'A' * n;

void main() {
  test(
    'gallery policy: count, item size and total size match the rules v3 limits',
    () {
      expect(RoomImagePolicy.validateGallery(const []), isNull);
      for (var n = 1; n <= 5; n++) {
        expect(
          RoomImagePolicy.validateGallery(List.filled(n, chars(1000))),
          isNull,
        );
      }
      expect(
        RoomImagePolicy.validateGallery(List.filled(6, chars(100))),
        isA<ValidationFailure>(),
      );

      expect(RoomImagePolicy.validateGallery([chars(200000)]), isNull);
      expect(
        RoomImagePolicy.validateGallery([chars(200001)]),
        isA<ValidationFailure>(),
      );

      expect(
        RoomImagePolicy.validateGallery(List.filled(5, chars(180000))),
        isNull,
      );
      expect(
        RoomImagePolicy.validateGallery([
          ...List.filled(4, chars(180000)),
          chars(180001),
        ]),
        isA<ValidationFailure>(),
      );
      expect(
        RoomImagePolicy.validateGallery([
          ...List.filled(4, chars(200000)),
          chars(100000),
        ]),
        isNull,
      );
      expect(
        RoomImagePolicy.validateGallery([
          ...List.filled(4, chars(200000)),
          chars(100001),
        ]),
        isA<ValidationFailure>(),
      );
    },
  );

  test('gallery policy: five pictures of the largest allowed single size are over the total', () {
    expect(RoomImagePolicy.maxBytes, 140000);
    expect(
      RoomImagePolicy.validateGallery(List.filled(4, chars(186668))),
      isNull,
    );
    expect(
      RoomImagePolicy.validateGallery(List.filled(5, chars(186668))),
      isA<ValidationFailure>(),
    );
  });
}
