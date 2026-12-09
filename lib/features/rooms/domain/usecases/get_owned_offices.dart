import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';

class GetOwnedOffices extends UseCase<List<Office>, String> {
  const GetOwnedOffices(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<List<Office>>> call(String params) =>
      _rooms.getOwnedOffices(params);

  Future<Result<List<Office>>> callFresh(String ownerId) =>
      _rooms.getOwnedOffices(ownerId, forceServer: true);
}
