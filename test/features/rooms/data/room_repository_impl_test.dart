import 'package:flutter_test/flutter_test.dart';

import 'package:deskbook/core/error/exceptions.dart';
import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/data/datasources/room_local_data_source.dart';
import 'package:deskbook/features/rooms/data/datasources/room_remote_data_source.dart';
import 'package:deskbook/features/rooms/data/repositories/room_repository_impl.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

class FakeRemote implements RoomRemoteDataSource {
  FakeRemote({this.rooms = const [], this.error});

  final List<Room> rooms;
  final AppException? error;

  @override
  Future<List<Room>> getRooms() async {
    if (error != null) throw error!;
    return rooms;
  }

  @override
  Future<Office> getOffice(String officeId) => throw UnimplementedError();
  @override
  Future<List<Office>> getOwnedOffices(String ownerId) =>
      throw UnimplementedError();
  @override
  Future<Room> addRoom(Room room) => throw UnimplementedError();
  @override
  Future<Room> updateRoom(Room room) => throw UnimplementedError();
}

class FakeLocal implements RoomLocalDataSource {
  FakeLocal([this.cached = const []]);

  List<Room> cached;

  @override
  Future<void> cacheRooms(List<Room> rooms) async => cached = rooms;

  @override
  Future<List<Room>> getCachedRooms() async => cached;

  @override
  Future<void> cacheOwnedOffices(String ownerId, List<Office> offices) async {}

  @override
  Future<List<Office>?> getCachedOwnedOffices(String ownerId) async => null;

  @override
  Future<void> upsertRoom(Room room) async {}
  @override
  Future<void> removeRoom(String roomId) async {}
  @override
  Future<void> removeRoomsOfOffice(String officeId) async {}
  @override
  Future<void> upsertOwnedOffice(String ownerId, Office office) async {}
  @override
  Future<void> removeOffice(String officeId) async {}
}

const roomA = Room(
  id: 'a',
  officeId: 'o1',
  name: 'Desk A',
  type: RoomType.desk,
  capacity: 1,
  amenities: ['wifi'],
  isActive: true,
);
const roomB = Room(
  id: 'b',
  officeId: 'o1',
  name: 'Meeting B',
  type: RoomType.meetingRoom,
  capacity: 6,
  amenities: [],
  isActive: true,
);

void main() {
  test('rooms: a saved local snapshot is used before the server', () async {
    final local = FakeLocal([roomA, roomB]);
    final repository = RoomRepositoryImpl(
      FakeRemote(error: const NetworkException()),
      local,
    );
    expect(
      await repository.getRooms(),
      const Success<List<Room>>([roomA, roomB]),
    );
  });

  test('rooms: online refreshes the cache, offline falls back to it', () async {
    final local = FakeLocal([roomA]);
    final online = RoomRepositoryImpl(FakeRemote(rooms: [roomA, roomB]), local);
    expect(
      await online.getRooms(forceServer: true),
      const Success<List<Room>>([roomA, roomB]),
    );
    expect(local.cached, [roomA, roomB]);

    final offline = RoomRepositoryImpl(
      FakeRemote(error: const NetworkException()),
      FakeLocal([roomA, roomB]),
    );
    expect(
      await offline.getRooms(forceServer: true),
      const Success<List<Room>>([roomA, roomB]),
    );

    final empty = RoomRepositoryImpl(
      FakeRemote(error: const NetworkException()),
      FakeLocal(),
    );
    final emptyResult = await empty.getRooms(forceServer: true);
    expect(emptyResult, isA<Fail<List<Room>>>());
    expect((emptyResult as Fail<List<Room>>).failure, isA<NetworkFailure>());

    final denied = RoomRepositoryImpl(
      FakeRemote(error: const PermissionException()),
      FakeLocal([roomA]),
    );
    final deniedResult = await denied.getRooms(forceServer: true);
    expect(
      (deniedResult as Fail<List<Room>>).failure,
      isA<PermissionFailure>(),
    );
  });
}
