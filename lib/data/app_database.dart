import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const int _schemaVersion = 3;

/// دیتابیس برنامه رو باز می‌کنه. توی تست‌ها [factory] و [path] عوض می‌شن.
Future<Database> openAppDatabase({DatabaseFactory? factory, String? path}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), 'bardasht.db');
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: _schemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    ),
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
  await _createRecords(db);
  await _addProjects(db);
}

/// نسخه ۲: جدول برداشت‌ها. نسخه ۳: پروژه‌ها.
Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await _createRecords(db);
  }
  if (oldVersion < 3) {
    await _addProjects(db);
  }
}

Future<void> _addProjects(Database db) async {
  await db.execute('''
    CREATE TABLE projects (
      id TEXT PRIMARY KEY,
      json TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('ALTER TABLE records ADD COLUMN project_id TEXT');
}

Future<void> _createRecords(Database db) async {
  await db.execute('''
    CREATE TABLE records (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      template_id TEXT NOT NULL,
      json TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
  ''');
  await db.execute('CREATE INDEX idx_records_template ON records (template_id)');
}
