import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/offices/domain/repositories/office_directory.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

class GetAllOffices extends UseCase<List<Office>, NoParams> {
  const GetAllOffices(this._offices);

  final OfficeDirectory _offices;

  @override
  Future<Result<List<Office>>> call(NoParams params) =>
      _offices.getAllOffices();
}
