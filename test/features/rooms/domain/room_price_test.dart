import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/features/rooms/domain/room_price.dart';

void main() {
  test('price: required, 25 to 100000; none, 0 to 24, -1 and 100001 are refused (same limits as the rules)', () {
    expect(RoomPrice.validate(null), isA<ValidationFailure>());
    expect(RoomPrice.validate(0), isA<ValidationFailure>());
    expect(RoomPrice.validate(1), isA<ValidationFailure>());
    expect(RoomPrice.validate(24), isA<ValidationFailure>());
    expect(RoomPrice.validate(5), isA<ValidationFailure>());
    expect(RoomPrice.validate(-1), isA<ValidationFailure>());
    expect(RoomPrice.validate(100001), isA<ValidationFailure>());
    expect(RoomPrice.validate(25), isNull);
    expect(RoomPrice.validate(150), isNull);
    expect(RoomPrice.validate(100000), isNull);
  });

  test('price: the hourly label is "150 EGP / hour"', () {
    expect(RoomPrice.hourLabel(150), '150 EGP / hour');
    expect(RoomPrice.hourLabel(1), '1 EGP / hour');
  });

  test(
    'estimated total = price x slots / 2, in whole half-units without rounding',
    () {
      expect(RoomPrice.estimatedTotalLabel(150, 3), '225 EGP');
      expect(RoomPrice.estimatedTotalLabel(150, 2), '150 EGP');
      expect(
        RoomPrice.estimatedTotalLabel(150, 8),
        '600 EGP',
      );
      expect(
        RoomPrice.estimatedTotalLabel(15, 1),
        '7.5 EGP',
      );
      expect(RoomPrice.estimatedTotalLabel(100000, 8), '400000 EGP');
    },
  );

  test('estimated total: a room without a price (or an old price of 0) has no total', () {
    expect(RoomPrice.estimatedTotalLabel(0, 4), isNull);
    expect(RoomPrice.estimatedTotalLabel(null, 4), isNull);
  });
}
