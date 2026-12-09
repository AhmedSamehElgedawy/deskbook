import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';

abstract class RoomRepository {
  Future<Result<List<Room>>> getRooms({bool forceServer = false});

  Future<Result<Office>> getOffice(String officeId);

  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  });

  Future<Result<Room>> addRoom(Room room);

  Future<Result<Room>> updateRoom(Room room);
}
