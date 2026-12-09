import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/favourite.dart';

abstract class FavouriteLocalDataSource {
  Future<void> add(Favourite favourite);
  Future<List<Favourite>> getAll(String userId);
  Future<void> updateNote(String userId, String roomId, String? note);
  Future<void> remove(String userId, String roomId);
}

class FavouriteLocalDataSourceImpl implements FavouriteLocalDataSource {
  FavouriteLocalDataSourceImpl(this._database);

  final AppDatabase _database;

  static const _table = 'favourites';

  Future<T> _run<T>(Future<T> Function(Database db) action) async {
    try {
      return await action(await _database.database);
    } on DatabaseException {
      throw const CacheException('Could not use favourites on this device');
    }
  }

  @override
  Future<void> add(Favourite favourite) => _run(
    (db) => db.insert(_table, {
      'user_id': favourite.userId,
      'room_id': favourite.roomId,
      'note': favourite.note,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );

  @override
  Future<List<Favourite>> getAll(String userId) => _run((db) async {
    final rows = await db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return rows
        .map(
          (r) => Favourite(
            userId: userId,
            roomId: r['room_id'] as String,
            note: r['note'] as String?,
          ),
        )
        .toList();
  });

  @override
  Future<void> updateNote(String userId, String roomId, String? note) => _run(
    (db) => db.update(
      _table,
      {'note': note},
      where: 'user_id = ? AND room_id = ?',
      whereArgs: [userId, roomId],
    ),
  );

  @override
  Future<void> remove(String userId, String roomId) => _run(
    (db) => db.delete(
      _table,
      where: 'user_id = ? AND room_id = ?',
      whereArgs: [userId, roomId],
    ),
  );
}
