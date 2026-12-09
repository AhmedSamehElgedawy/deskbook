import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';
import 'package:deskbook/features/rooms/domain/room_image_policy.dart';
import 'package:deskbook/features/rooms/domain/room_price.dart';

Failure? _validateRoom(Room room) {
  if (room.name.trim().isEmpty) {
    return const ValidationFailure('Enter a room name');
  }
  if (room.capacity < 1) {
    return const ValidationFailure('Capacity must be at least 1');
  }
  final priceProblem = RoomPrice.validate(room.pricePerHour);
  if (priceProblem != null) return priceProblem;
  return RoomImagePolicy.validateGallery(room.images);
}

class AddRoom extends UseCase<Room, Room> {
  const AddRoom(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<Room>> call(Room params) async {
    final problem = _validateRoom(params);
    if (problem != null) return Fail<Room>(problem);
    return _rooms.addRoom(params);
  }
}

class UpdateRoom extends UseCase<Room, Room> {
  const UpdateRoom(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<Room>> call(Room params) async {
    final problem = _validateRoom(params);
    if (problem != null) return Fail<Room>(problem);
    return _rooms.updateRoom(params);
  }
}

class SetRoomActive extends UseCase<Room, SetRoomActiveParams> {
  const SetRoomActive(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<Room>> call(SetRoomActiveParams params) =>
      _rooms.updateRoom(params.room.copyWith(isActive: params.isActive));
}

class SetRoomActiveParams {
  const SetRoomActiveParams(this.room, {required this.isActive});

  final Room room;
  final bool isActive;
}
