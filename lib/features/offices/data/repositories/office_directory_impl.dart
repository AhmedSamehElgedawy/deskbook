import '../../../../core/data/guard_result.dart';
import '../../../../core/result/result.dart';
import '../../../rooms/domain/entities/office.dart';
import '../../domain/repositories/office_directory.dart';
import '../datasources/office_list_remote_data_source.dart';

class OfficeDirectoryImpl implements OfficeDirectory {
  OfficeDirectoryImpl(this._remote);

  final OfficeListRemoteDataSource _remote;

  @override
  Future<Result<List<Office>>> getAllOffices() =>
      guardResult(_remote.getAllOffices);
}
