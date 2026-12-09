import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/core/usecases/usecase.dart';
import 'package:deskbook/features/offices/domain/office_policy.dart';
import 'package:deskbook/features/offices/domain/repositories/office_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';

class AddOffice extends UseCase<Office, Office> {
  const AddOffice(this._offices);

  final OfficeRepository _offices;

  @override
  Future<Result<Office>> call(Office params) async {
    final office = _trimmed(params);
    final problem = OfficePolicy.validate(office);
    if (problem != null) return Fail<Office>(problem);
    return _offices.addOffice(office);
  }
}

class UpdateOffice extends UseCase<Office, Office> {
  const UpdateOffice(this._offices);

  final OfficeRepository _offices;

  @override
  Future<Result<Office>> call(Office params) async {
    final office = _trimmed(params);
    final problem = OfficePolicy.validate(office);
    if (problem != null) return Fail<Office>(problem);
    return _offices.updateOffice(office);
  }
}

Office _trimmed(Office o) => Office(
  id: o.id,
  name: o.name.trim(),
  address: o.address.trim(),
  ownerId: o.ownerId,
  openingMinutes: o.openingMinutes,
  closingMinutes: o.closingMinutes,
  city: o.city?.trim(),
  latitude: o.latitude,
  longitude: o.longitude,
  coverImage: o.coverImage,
);
