import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

abstract class OfficeRepository {
  Future<Result<Office>> addOffice(Office office);

  Future<Result<Office>> updateOffice(Office office);
}
