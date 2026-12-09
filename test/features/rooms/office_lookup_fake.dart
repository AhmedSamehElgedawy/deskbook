import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';

const zamalekHub = Office(
  id: 'o1',
  name: 'Zamalek hub',
  address: 'Zamalek, Cairo',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
);

const meetingRoom = Room(
  id: 'r1',
  officeId: 'o1',
  name: 'Room 1',
  type: RoomType.meetingRoom,
  capacity: 6,
  amenities: ['wifi', 'projector'],
  isActive: true,
);

class FakeOfficeLookup implements RoomRepository {
  FakeOfficeLookup(this.result);

  Result<Office> result;
  int calls = 0;

  @override
  Future<Result<Office>> getOffice(String officeId) async {
    calls++;
    return result;
  }

  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) =>
      throw UnimplementedError();
  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) => throw UnimplementedError();
  @override
  Future<Result<Room>> addRoom(Room room) => throw UnimplementedError();
  @override
  Future<Result<Room>> updateRoom(Room room) => throw UnimplementedError();
}
