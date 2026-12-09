import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'deskbook.db');
    return openDatabase(
      path,
      version: 7,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE rooms_cache (
            id TEXT PRIMARY KEY,
            office_id TEXT NOT NULL,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            capacity INTEGER NOT NULL,
            amenities TEXT NOT NULL,
            is_active INTEGER NOT NULL,
            image_base64 TEXT,
            images_json TEXT,
            price_per_hour INTEGER
          )''');
        await db.execute('''
          CREATE TABLE favourites (
            user_id TEXT NOT NULL,
            room_id TEXT NOT NULL,
            note TEXT,
            PRIMARY KEY (user_id, room_id)
          )''');
        await db.execute('''
          CREATE TABLE offices_cache (
            id TEXT PRIMARY KEY,
            owner_id TEXT NOT NULL,
            name TEXT NOT NULL,
            address TEXT NOT NULL,
            opening_minutes INTEGER NOT NULL,
            closing_minutes INTEGER NOT NULL,
            city TEXT,
            latitude REAL,
            longitude REAL,
            cover_base64 TEXT
          )''');
        await db.execute('''
          CREATE TABLE offices_cache_state (
            owner_id TEXT PRIMARY KEY,
            cached_at TEXT NOT NULL
          )''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE rooms_cache ADD COLUMN image_base64 TEXT',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE rooms_cache ADD COLUMN images_json TEXT',
          );
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE rooms_cache ADD COLUMN price_per_hour INTEGER',
          );
        }
        if (oldVersion < 5) {
          await db.execute('''
            CREATE TABLE favourites_new (
              user_id TEXT NOT NULL,
              room_id TEXT NOT NULL,
              note TEXT,
              PRIMARY KEY (user_id, room_id)
            )''');
          await db.execute(
            "INSERT INTO favourites_new (user_id, room_id, note) SELECT '', room_id, note FROM favourites",
          );
          await db.execute('DROP TABLE favourites');
          await db.execute('ALTER TABLE favourites_new RENAME TO favourites');
        }
        if (oldVersion < 6) {
          await db.execute('''
            CREATE TABLE offices_cache (
              id TEXT PRIMARY KEY,
              owner_id TEXT NOT NULL,
              name TEXT NOT NULL,
              address TEXT NOT NULL,
              opening_minutes INTEGER NOT NULL,
              closing_minutes INTEGER NOT NULL,
              city TEXT,
              latitude REAL,
              longitude REAL
            )''');
          await db.execute('''
            CREATE TABLE offices_cache_state (
              owner_id TEXT PRIMARY KEY,
              cached_at TEXT NOT NULL
            )''');
        }
        if (oldVersion < 7) {
          await db.execute(
            'ALTER TABLE offices_cache ADD COLUMN cover_base64 TEXT',
          );
        }
      },
    );
  }
}
