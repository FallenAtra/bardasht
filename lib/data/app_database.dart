import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const int _schemaVersion = 1;

/// دیتابیس برنامه رو باز می‌کنه. توی تست‌ها [factory] و [path] عوض می‌شن.
Future<Database> openAppDatabase({DatabaseFactory? factory, String? path}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), 'bardasht.db');
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(version: _schemaVersion, onCreate: _onCreate),
  );
}

Future<void> _onCreate(Database db, int version) async {
  await db.execute('''
    CREATE TABLE value_lists (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      json TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE templates (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      json TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE meta (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
}
