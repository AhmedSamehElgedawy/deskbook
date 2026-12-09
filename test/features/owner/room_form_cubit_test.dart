import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/owner/presentation/cubit/room_form_cubit.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_image_picker.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';
import 'package:deskbook/features/rooms/domain/room_image_policy.dart';
import 'package:deskbook/features/rooms/domain/usecases/manage_room.dart';
import 'package:deskbook/features/rooms/domain/usecases/pick_room_images.dart';

class QueuePicker implements RoomImagePicker {
  QueuePicker(this.queue);

  final List<Result<List<Uint8List>>> queue;
  int calls = 0;

  @override
  Future<Result<List<Uint8List>>> pickImages(int limit) async => queue[calls++];
}

class FakeRooms implements RoomRepository {
  Room? added;
  Room? updated;

  @override
  Future<Result<Room>> addRoom(Room room) async {
    added = room;
    return Success<Room>(room);
  }

  @override
  Future<Result<Room>> updateRoom(Room room) async {
    updated = room;
    return Success<Room>(room);
  }

  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) =>
      throw UnimplementedError();
  @override
  Future<Result<Office>> getOffice(String officeId) =>
      throw UnimplementedError();
  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) => throw UnimplementedError();
}

Result<List<Uint8List>> pick(List<int> sizes, {int fill = 1}) =>
    Success<List<Uint8List>>([
      for (var i = 0; i < sizes.length; i++)
        Uint8List.fromList(List.filled(sizes[i], fill + i)),
    ]);

RoomFormCubit cubitWith(QueuePicker picker, FakeRooms rooms) =>
    RoomFormCubit(AddRoom(rooms), UpdateRoom(rooms), PickRoomImages(picker));

void main() {
  test('form: several pictures at once, up to the free slots; a full room opens no picker', () async {
    final picker = QueuePicker([
      pick([1000, 1000, 1000], fill: 1),
      pick([1000, 1000], fill: 10),
    ]);
    final cubit = cubitWith(picker, FakeRooms())..start(const []);
    await cubit.pickImages();
    expect(cubit.state.images.length, 3);
    expect(cubit.state.imageError, isNull);
    await cubit.pickImages();
    expect(cubit.state.images.length, 5);
    expect(cubit.state.imageError, isNull);
    await cubit.pickImages();
    expect(cubit.state.images.length, 5);
    expect(cubit.state.imageError, contains('at most 5'));
    expect(picker.calls, 2);
    await cubit.close();
  });

  test('form: cancelled picker changes nothing; too-large and failing pictures show a message', () async {
    final picker = QueuePicker([
      pick([1000]),
      const Success<List<Uint8List>>([]),
      pick([RoomImagePolicy.maxBytes + 1]),
      pick([1000, RoomImagePolicy.maxBytes + 1, 2000], fill: 5),
      const Fail<List<Uint8List>>(UnknownFailure('Could not open the image')),
    ]);
    final cubit = cubitWith(picker, FakeRooms())..start(const []);
    await cubit.pickImages();
    final afterFirst = cubit.state.images;
    expect(afterFirst.length, 1);
    await cubit.pickImages();
    expect(cubit.state.images, afterFirst);
    expect(cubit.state.imageError, isNull);
    expect(cubit.state.isPickingImage, isFalse);
    await cubit.pickImages();
    expect(cubit.state.images, afterFirst);
    expect(cubit.state.imageError, contains('too large'));
    await cubit.pickImages();
    expect(cubit.state.images.length, 3);
    expect(cubit.state.imageError, contains('2 added'));
    expect(cubit.state.imageError, contains('1 could not be added'));
    await cubit.pickImages();
    expect(cubit.state.images.length, 3);
    expect(cubit.state.imageError, 'Could not open the image');
    await cubit.close();
  });

  test('form: the 900000-character total is checked, the pictures that fit are added', () async {
    final picker = QueuePicker([
      pick([140000, 140000, 140000, 140000, 140000]),
    ]);
    final cubit = cubitWith(picker, FakeRooms())..start(const []);
    await cubit.pickImages();
    expect(cubit.state.images.length, 4);
    expect(cubit.state.imageError, contains('4 added'));
    await cubit.close();
  });

  test('form: remove, drag to reorder (first picture is the cover), 0 pictures is allowed', () async {
    final picker = QueuePicker([
      pick([1000, 1000, 1000]),
    ]);
    final cubit = cubitWith(picker, FakeRooms())..start(const []);
    await cubit.pickImages();
    final ids =
        cubit.state.images;
    cubit.reorderImage(0, 1);
    expect(cubit.state.images, [ids[1], ids[0], ids[2]]);
    cubit.reorderImage(0, 2);
    expect(cubit.state.images, [ids[0], ids[2], ids[1]]);
    cubit.reorderImage(
      2,
      0,
    );
    expect(cubit.state.images, [ids[1], ids[0], ids[2]]);
    cubit.reorderImage(1, 1);
    cubit.reorderImage(1, 3);
    cubit.reorderImage(5, 0);
    expect(cubit.state.images, [ids[1], ids[0], ids[2]]);
    cubit.removeImageAt(1);
    expect(cubit.state.images, [ids[1], ids[2]]);
    cubit.removeImageAt(7);
    expect(cubit.state.images, [ids[1], ids[2]]);
    cubit.removeImageAt(0);
    cubit.removeImageAt(0);
    expect(cubit.state.images, isEmpty);
    await cubit.close();
  });

  test('form: saving keeps the order, an edit keeps existing pictures, 0 pictures is allowed', () async {
    final rooms = FakeRooms();
    final picker = QueuePicker([
      pick([1000, 1000]),
    ]);
    final cubit = cubitWith(picker, rooms)..start(const []);
    await cubit.pickImages();
    final two = cubit.state.images;
    cubit.reorderImage(1, 0);
    await cubit.submit(
      officeId: 'o1',
      name: 'New room',
      type: RoomType.desk,
      capacityText: '2',
      amenitiesText: 'wifi',
      priceText: '100',
      isActive: true,
    );
    expect(rooms.added!.images, [two[1], two[0]]);
    expect(cubit.state.saved, isTrue);
    await cubit.close();

    const existing = Room(
      id: 'r1',
      officeId: 'o1',
      name: 'Old',
      type: RoomType.desk,
      capacity: 1,
      amenities: [],
      isActive: true,
      images: ['p', 'q'],
    );
    final edit = cubitWith(QueuePicker(const []), rooms)
      ..start(existing.images);
    await edit.submit(
      existing: existing,
      officeId: 'o1',
      name: 'Renamed',
      type: RoomType.desk,
      capacityText: '1',
      amenitiesText: '',
      priceText: '100',
      isActive: true,
    );
    expect(rooms.updated!.images, ['p', 'q']);
    expect(rooms.updated!.name, 'Renamed');
    await edit.close();

    final clear = cubitWith(QueuePicker(const []), rooms)
      ..start(existing.images);
    clear.removeImageAt(0);
    clear.removeImageAt(0);
    await clear.submit(
      existing: existing,
      officeId: 'o1',
      name: 'Renamed',
      type: RoomType.desk,
      capacityText: '1',
      amenitiesText: '',
      priceText: '100',
      isActive: true,
    );
    expect(rooms.updated!.images, isEmpty);
    await clear.close();
  });

  test('use cases refuse a gallery the rules would refuse, and do not call the repository', () async {
    final rooms = FakeRooms();
    final tooMany = Room(
      id: '',
      officeId: 'o1',
      name: 'Room',
      type: RoomType.desk,
      capacity: 1,
      amenities: const [],
      isActive: true,
      images: List.filled(6, 'AAAA'),
    );
    final added = await AddRoom(rooms)(tooMany);
    expect((added as Fail<Room>).failure, isA<ValidationFailure>());
    expect(rooms.added, isNull);
    final updated = await UpdateRoom(rooms)(
      tooMany.copyWith(images: List.filled(5, 'A' * 180001)),
    );
    expect((updated as Fail<Room>).failure, isA<ValidationFailure>());
    expect(rooms.updated, isNull);
  });

  group('price', () {
    Future<RoomFormCubit> submitted(
      FakeRooms rooms,
      String priceText, {
      Room? existing,
    }) async {
      final cubit = cubitWith(QueuePicker([]), rooms)..start(const []);
      await cubit.submit(
        existing: existing,
        officeId: 'o1',
        name: 'Room',
        type: RoomType.desk,
        capacityText: '2',
        amenitiesText: '',
        priceText: priceText,
        isActive: true,
      );
      return cubit;
    }

    test(
      'form: a whole-number price of 25 or more is saved with the room; 0 to 24 are refused',
      () async {
        final rooms = FakeRooms();
        final cubit = await submitted(rooms, ' 150 ');
        expect(rooms.added!.pricePerHour, 150);
        await cubit.close();

        final five = FakeRooms();
        final fiveCubit = await submitted(five, '25');
        expect(five.added!.pricePerHour, 25);
        await fiveCubit.close();

        for (final low in ['24', '5', '1', '0']) {
          final refused = FakeRooms();
          final lowCubit = await submitted(refused, low);
          expect(lowCubit.state.saved, isFalse, reason: low);
          expect(lowCubit.state.errorMessage, isNotNull, reason: low);
          expect(refused.added, isNull, reason: low);
          await lowCubit.close();
        }
      },
    );

    test('form: the price is required; an empty field saves nothing, also when editing', () async {
      final rooms = FakeRooms();
      final cubit = await submitted(rooms, '  ');
      expect(cubit.state.saved, isFalse);
      expect(cubit.state.errorMessage, isNotNull);
      expect(rooms.added, isNull);
      await cubit.close();

      final edits = FakeRooms();
      const priced = Room(
        id: 'r1',
        officeId: 'o1',
        name: 'Room',
        type: RoomType.desk,
        capacity: 2,
        amenities: [],
        isActive: true,
        pricePerHour: 90,
      );
      final keep = await submitted(edits, '90', existing: priced);
      expect(edits.updated!.pricePerHour, 90);
      await keep.close();
      final clear = await submitted(FakeRooms(), '', existing: priced);
      expect(clear.state.saved, isFalse);
      expect(clear.state.errorMessage, isNotNull);
      await clear.close();
    });

    test('form: text that is not a whole number, or out of range, is refused and nothing is saved', () async {
      for (final bad in ['abc', '150.5', '-1', '0', '24', '100001']) {
        final rooms = FakeRooms();
        final cubit = await submitted(rooms, bad);
        expect(cubit.state.saved, isFalse, reason: bad);
        expect(cubit.state.errorMessage, isNotNull, reason: bad);
        expect(rooms.added, isNull, reason: bad);
        await cubit.close();
      }
      final rooms = FakeRooms();
      final cubit = await submitted(rooms, '100000');
      expect(rooms.added!.pricePerHour, 100000);
      await cubit.close();
    });
  });
}
