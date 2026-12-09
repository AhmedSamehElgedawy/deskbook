import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/rooms/data/models/room_model.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

const priced = Room(
  id: 'r1',
  officeId: 'o1',
  name: 'Room',
  type: RoomType.desk,
  capacity: 2,
  amenities: ['wifi'],
  isActive: true,
  pricePerHour: 150,
);

void main() {
  test('firestore: the price is written only when set; no currency key', () {
    expect(RoomModel.toFirestore(priced)['price_per_hour'], 150);
    final none = RoomModel.toFirestore(priced.copyWith(clearPrice: true));
    expect(none.containsKey('price_per_hour'), isFalse);
    expect(RoomModel.toFirestore(priced).keys, isNot(contains('currency')));
  });

  test('firestore: an old room without the field has no price; a non-int value or an old 0 is read as no price', () {
    final base = {
      'office_id': 'o1',
      'name': 'Room',
      'type': 'desk',
      'capacity': 2,
      'amenities': <String>[],
      'is_active': true,
    };
    expect(RoomModel.fromFirestore('r1', base).pricePerHour, isNull);
    expect(
      RoomModel.fromFirestore('r1', {
        ...base,
        'price_per_hour': 150,
      }).pricePerHour,
      150,
    );
    expect(
      RoomModel.fromFirestore('r1', {
        ...base,
        'price_per_hour': 0,
      }).pricePerHour,
      isNull,
    );
    expect(
      RoomModel.fromFirestore('r1', {
        ...base,
        'price_per_hour': '150',
      }).pricePerHour,
      isNull,
    );
    expect(
      RoomModel.fromFirestore('r1', {
        ...base,
        'price_per_hour': 150.5,
      }).pricePerHour,
      isNull,
    );
  });

  test('local row (database version 4): price round trip, null stays null', () {
    expect(RoomModel.fromRow(RoomModel.toRow(priced)).pricePerHour, 150);
    expect(
      RoomModel.fromRow(RoomModel.toRow(priced.copyWith(pricePerHour: 0)))
          .pricePerHour,
      isNull,
    );
    final none = RoomModel.toRow(priced.copyWith(clearPrice: true));
    expect(none['price_per_hour'], isNull);
    expect(RoomModel.fromRow(none).pricePerHour, isNull);
  });

  test('local row: a row saved before version 4 (no price column value) reads as no price', () {
    final oldRow = Map<String, Object?>.of(RoomModel.toRow(priced))
      ..remove('price_per_hour');
    expect(RoomModel.fromRow(oldRow).pricePerHour, isNull);
  });

  test('copyWith: keeps the price unless it is replaced or cleared', () {
    expect(priced.copyWith(name: 'New').pricePerHour, 150);
    expect(priced.copyWith(pricePerHour: 200).pricePerHour, 200);
    expect(priced.copyWith(clearPrice: true).pricePerHour, isNull);
  });
}
