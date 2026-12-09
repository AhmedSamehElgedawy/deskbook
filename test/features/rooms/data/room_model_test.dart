import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/features/rooms/data/models/room_model.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

Map<String, dynamic> base() => {
  'office_id': 'o1',
  'name': 'Room',
  'type': 'desk',
  'capacity': 2,
  'amenities': ['wifi'],
  'is_active': true,
};

const room = Room(
  id: 'r1',
  officeId: 'o1',
  name: 'Room',
  type: RoomType.desk,
  capacity: 2,
  amenities: ['wifi'],
  isActive: true,
);

void main() {
  test(
    'Firestore: gallery list, old single image, and no image are all read',
    () {
      expect(
        RoomModel.fromFirestore('r1', {
          ...base(),
          'images_base64': ['a', 'b', 'c'],
        }).images,
        ['a', 'b', 'c'],
      );
      final legacy = RoomModel.fromFirestore('r1', {
        ...base(),
        'image_base64': 'old',
      });
      expect(legacy.images, ['old']);
      expect(legacy.coverImage, 'old');
      final none = RoomModel.fromFirestore('r1', base());
      expect(none.images, isEmpty);
      expect(none.coverImage, isNull);
      expect(
        RoomModel.fromFirestore('r1', {
          ...base(),
          'images_base64': ['a', 5, null, 'b'],
        }).images,
        ['a', 'b'],
      );
    },
  );

  test('Firestore: only images_base64 is written, and only when there are pictures', () {
    final withImages = RoomModel.toFirestore(room.copyWith(images: ['a', 'b']));
    expect(withImages['images_base64'], ['a', 'b']);
    expect(withImages.containsKey('image_base64'), isFalse);
    final without = RoomModel.toFirestore(room);
    expect(without.containsKey('images_base64'), isFalse);
    expect(without.containsKey('image_base64'), isFalse);
    final migrated = RoomModel.toFirestore(
      RoomModel.fromFirestore('r1', {...base(), 'image_base64': 'old'}),
    );
    expect(migrated['images_base64'], ['old']);
    expect(migrated.containsKey('image_base64'), isFalse);
  });

  test('sqflite row: round trip keeps order, and a version 2 row is still readable', () {
    final original = room.copyWith(images: ['x', 'y', 'z']);
    expect(RoomModel.fromRow(RoomModel.toRow(original)), original);
    expect(RoomModel.fromRow(RoomModel.toRow(room)).images, isEmpty);
    final v2Row = {
      ...RoomModel.toRow(room),
      'images_json': null,
      'image_base64': 'old',
    };
    expect(RoomModel.fromRow(v2Row).images, ['old']);
    final v2None = {
      ...RoomModel.toRow(room),
      'images_json': null,
      'image_base64': null,
    };
    expect(RoomModel.fromRow(v2None).images, isEmpty);
  });
}
