import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

abstract class OfficeDirectory {
  Future<Result<List<Office>>> getAllOffices();
}
