import '../../../../core/result/result.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/office.dart';
import '../repositories/room_repository.dart';

class GetOffice extends UseCase<Office, String> {
  const GetOffice(this._rooms);

  final RoomRepository _rooms;

  @override
  Future<Result<Office>> call(String params) => _rooms.getOffice(params);
}
