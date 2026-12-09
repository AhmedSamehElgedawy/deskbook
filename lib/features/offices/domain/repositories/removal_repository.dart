import 'package:deskbook/core/result/result.dart';

abstract class RemovalRepository {
  Future<Result<void>> deleteRoom(String roomId);

  Future<Result<void>> deleteOffice(String officeId);
}
