import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/removal_repository.dart';
import '../../../rooms/data/datasources/room_local_data_source.dart';
import '../datasources/removal_remote_data_source.dart';

class RemovalRepositoryImpl implements RemovalRepository {
  RemovalRepositoryImpl(this._remote, [this._local]);

  final RemovalRemoteDataSource _remote;

  final RoomLocalDataSource? _local;

  @override
  Future<Result<void>> deleteRoom(String roomId) async {
    final result = await guardResult<void>(() => _remote.deleteRoom(roomId));
    if (result is Success<void>) await _local?.removeRoom(roomId);
    return result;
  }

  @override
  Future<Result<void>> deleteOffice(String officeId) async {
    final result = await guardResult<void>(
      () => _remote.deleteOffice(officeId),
    );
    if (result is Success<void>) {
      await _local?.removeRoomsOfOffice(officeId);
      await _local?.removeOffice(officeId);
    }
    return result;
  }
}
