import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';

class GetRooms extends UseCase<List<Room>, NoParams> {
  const GetRooms(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<List<Room>>> call(NoParams params) => _rooms.getRooms();

  Future<Result<List<Room>>> callFresh() => _rooms.getRooms(forceServer: true);
}
