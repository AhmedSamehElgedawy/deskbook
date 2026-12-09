import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/office.dart';
import '../../domain/entities/room.dart';
import '../models/office_model.dart';
import '../models/room_model.dart';

abstract class RoomLocalDataSource {
  Future<void> cacheRooms(List<Room> rooms);
  Future<List<Room>> getCachedRooms();
  Future<void> cacheOwnedOffices(String ownerId, List<Office> offices);

  Future<List<Office>?> getCachedOwnedOffices(String ownerId);


  Future<void> upsertRoom(Room room);

  Future<void> removeRoom(String roomId);

  Future<void> removeRoomsOfOffice(String officeId);

  Future<void> upsertOwnedOffice(String ownerId, Office office);

  Future<void> removeOffice(String officeId);
}

class RoomLocalDataSourceImpl implements RoomLocalDataSource {
  RoomLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  @override
  Future<void> cacheRooms(List<Room> rooms) async {
    try {
      final db = await _database.database;
      await db.transaction((txn) async {
        await txn.delete('rooms_cache');
        for (final room in rooms) {
          await txn.insert('rooms_cache', RoomModel.toRow(room));
        }
      });
    } on DatabaseException {
      throw const CacheException('Could not save rooms on this device');
    }
  }

  @override
  Future<List<Room>> getCachedRooms() async {
    try {
      final db = await _database.database;
      final rows = await db.query('rooms_cache', orderBy: 'name');
      return rows.map(RoomModel.fromRow).toList();
    } on DatabaseException {
      throw const CacheException('Could not read rooms from this device');
    }
  }

  @override
  Future<void> cacheOwnedOffices(String ownerId, List<Office> offices) async {
    try {
      final db = await _database.database;
      await db.transaction((txn) async {
        await txn.delete(
          'offices_cache',
          where: 'owner_id = ?',
          whereArgs: [ownerId],
        );
        for (final office in offices) {
          await txn.insert('offices_cache', OfficeModel.toRow(office));
        }
        await txn.insert('offices_cache_state', {
          'owner_id': ownerId,
          'cached_at': DateTime.now().toIso8601String(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      });
    } on DatabaseException {
      throw const CacheException('Could not save offices on this device');
    }
  }

  @override
  Future<List<Office>?> getCachedOwnedOffices(String ownerId) async {
    try {
      final db = await _database.database;
      final marker = await db.query(
        'offices_cache_state',
        columns: ['owner_id'],
        where: 'owner_id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (marker.isEmpty) return null;
      final rows = await db.query(
        'offices_cache',
        where: 'owner_id = ?',
        whereArgs: [ownerId],
        orderBy: 'name',
      );
      return rows.map(OfficeModel.fromRow).toList();
    } on DatabaseException {
      throw const CacheException('Could not read offices from this device');
    }
  }

  @override
  Future<void> upsertRoom(Room room) async {
    try {
      final db = await _database.database;
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM rooms_cache'),
      );
      if (count == null || count == 0) return;
      await db.insert(
        'rooms_cache',
        RoomModel.toRow(room),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
    }
  }

  @override
  Future<void> removeRoom(String roomId) async {
    try {
      final db = await _database.database;
      await db.delete('rooms_cache', where: 'id = ?', whereArgs: [roomId]);
    } catch (_) {
    }
  }

  @override
  Future<void> removeRoomsOfOffice(String officeId) async {
    try {
      final db = await _database.database;
      await db.delete(
        'rooms_cache',
        where: 'office_id = ?',
        whereArgs: [officeId],
      );
    } catch (_) {
    }
  }

  @override
  Future<void> upsertOwnedOffice(String ownerId, Office office) async {
    try {
      final db = await _database.database;
      final marker = await db.query(
        'offices_cache_state',
        columns: ['owner_id'],
        where: 'owner_id = ?',
        whereArgs: [ownerId],
        limit: 1,
      );
      if (marker.isEmpty) return;
      await db.insert(
        'offices_cache',
        OfficeModel.toRow(office),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {
    }
  }

  @override
  Future<void> removeOffice(String officeId) async {
    try {
      final db = await _database.database;
      await db.delete('offices_cache', where: 'id = ?', whereArgs: [officeId]);
    } catch (_) {
    }
  }
}
