import 'dart:async';

import '../../../../core/data/guard_result.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/office.dart';
import '../../domain/entities/room.dart';
import '../../domain/repositories/room_repository.dart';
import '../datasources/room_local_data_source.dart';
import '../datasources/room_remote_data_source.dart';

class RoomRepositoryImpl implements RoomRepository {
  RoomRepositoryImpl(this._remote, this._local);

  final RoomRemoteDataSource _remote;
  final RoomLocalDataSource _local;

  @override
  Future<Result<List<Room>>> getRooms({bool forceServer = false}) async {
    if (!forceServer) {
      List<Room>? cachedRooms;
      try {
        final cached = await _local.getCachedRooms();
        if (cached.isNotEmpty) cachedRooms = cached;
      } on CacheException {
        cachedRooms = null;
      }
      if (cachedRooms != null) return Success(cachedRooms);
    }

    try {
      final rooms = await _remote.getRooms();
      unawaited(_local.cacheRooms(rooms).catchError((Object _) {}));
      return Success(rooms);
    } on NetworkException catch (e) {
      List<Room>? cachedRooms;
      try {
        final cached = await _local.getCachedRooms();
        if (cached.isNotEmpty) cachedRooms = cached;
      } on CacheException {
        cachedRooms = null;
      }
      if (cachedRooms != null) return Success(cachedRooms);
      return Fail(NetworkFailure(e.message));
    } on AppException catch (e) {
      return Fail(failureFromException(e));
    } catch (_) {
      return const Fail(UnknownFailure());
    }
  }

  @override
  Future<Result<Office>> getOffice(String officeId) =>
      guardResult(() => _remote.getOffice(officeId));

  @override
  Future<Result<List<Office>>> getOwnedOffices(
    String ownerId, {
    bool forceServer = false,
  }) async {
    if (!forceServer) {
      List<Office>? cachedOffices;
      try {
        cachedOffices = await _local.getCachedOwnedOffices(ownerId);
      } on CacheException {
        cachedOffices = null;
      }
      if (cachedOffices != null) return Success(cachedOffices);
    }

    final result = await guardResult(() => _remote.getOwnedOffices(ownerId));
    if (result is Success<List<Office>>) {
      unawaited(
        _local
            .cacheOwnedOffices(ownerId, result.value)
            .catchError((Object _) {}),
      );
    }
    return result;
  }

  @override
  Future<Result<Room>> addRoom(Room room) async {
    final result = await guardResult(() => _remote.addRoom(room));
    if (result is Success<Room>) await _local.upsertRoom(result.value);
    return result;
  }

  @override
  Future<Result<Room>> updateRoom(Room room) async {
    final result = await guardResult(() => _remote.updateRoom(room));
    if (result is Success<Room>) await _local.upsertRoom(result.value);
    return result;
  }
}
