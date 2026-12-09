import 'package:deskbook/core/error/failures.dart';
import 'package:deskbook/core/result/result.dart';
import 'package:deskbook/features/auth/domain/entities/app_user.dart';
import 'package:deskbook/features/offices/domain/repositories/office_repository.dart';
import 'package:deskbook/features/rooms/domain/entities/office.dart';
import 'package:deskbook/features/rooms/domain/entities/room.dart';
import 'package:deskbook/features/rooms/domain/repositories/room_repository.dart';

const validOffice = Office(
  id: '',
  name: 'Zamalek hub',
  address: 'Zamalek, Cairo',
  ownerId: 'ownerN',
  openingMinutes: 480,
  closingMinutes: 1200,
);

class FakeOffices implements OfficeRepository {
  FakeOffices({this.failure});

  final Failure? failure;
  final List<Office> added = [];
  final List<Office> updated = [];

  @override
  Future<Result<Office>> addOffice(Office office) async {
    if (failure != null) return Fail<Office>(failure!);
    added.add(office);
    return Success<Office>(office);
  }

  @override
  Future<Result<Office>> updateOffice(Office office) async {
    if (failure != null) return Fail<Office>(failure!);
    updated.add(office);
    return Success<Office>(office);
  }
}

const owner = AppUser(
  id: 'ownerN',
  name: 'N',
  email: 'n@test.dev',
  role: UserRole.owner,
);

class FakeRooms implements RoomRepository {
  FakeRooms(this.result);

  final Result<List<Office>> result;
  String? askedFor;

  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) async {
    askedFor = ownerId;
    return result;
  }

  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) =>
      throw UnimplementedError();
  @override
  Future<Result<Office>> getOffice(String officeId) =>
      throw UnimplementedError();
  @override
  Future<Result<Room>> addRoom(Room room) => throw UnimplementedError();
  @override
  Future<Result<Room>> updateRoom(Room room) => throw UnimplementedError();
}
