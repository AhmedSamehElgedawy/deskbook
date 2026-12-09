import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../domain/repositories/office_repository.dart';
import '../../../rooms/data/datasources/room_local_data_source.dart';
import '../datasources/office_remote_data_source.dart';

class OfficeRepositoryImpl implements OfficeRepository {
  OfficeRepositoryImpl(this._remote, [this._local]);

  final OfficeRemoteDataSource _remote;

  final RoomLocalDataSource? _local;

  @override
  Future<Result<Office>> addOffice(Office office) async {
    final result = await guardResult(() => _remote.addOffice(office));
    if (result is Success<Office>) {
      await _local?.upsertOwnedOffice(result.value.ownerId, result.value);
    }
    return result;
  }

  @override
  Future<Result<Office>> updateOffice(Office office) async {
    final result = await guardResult(() => _remote.updateOffice(office));
    if (result is Success<Office>) {
      await _local?.upsertOwnedOffice(result.value.ownerId, result.value);
    }
    return result;
  }
}
