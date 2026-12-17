
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {

  // Singleton
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // Get Database
  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'lectoflow.db');

    return await openDatabase(
      path,
      version: 6,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE classes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        className TEXT NOT NULL,
        classId TEXT NOT NULL,
        studentsCount INTEGER NOT NULL,
        grade TEXT NOT NULL DEFAULT '',
        hallNumber TEXT NOT NULL,
        classDate TEXT,
        startTime TEXT,
        endTime TEXT,
        isCancelled INTEGER DEFAULT 0,
        mongoId TEXT,
        dailyFee REAL DEFAULT 0
      )
    ''');
  }

  Future<bool> _columnExists(
    Database db,
    String columnName,
  ) async {
    final result = await db.rawQuery(
      'PRAGMA table_info(classes)',
    );

    return result.any(
      (column) => column['name'] == columnName,
    );
  }

  // Upgrade Database
  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {

    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE classes ADD COLUMN classDate TEXT',
      );

      await db.execute(
        'ALTER TABLE classes ADD COLUMN startTime TEXT',
      );

      await db.execute(
        'ALTER TABLE classes ADD COLUMN endTime TEXT',
      );
    }

    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE classes ADD COLUMN mongoId TEXT',
      );
    }

    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE classes ADD COLUMN dailyFee REAL DEFAULT 0',
      );
    }

    if (!await _columnExists(db, 'grade')) {
      await db.execute(
        "ALTER TABLE classes ADD COLUMN grade TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<int> insertClass(Map<String, dynamic> data) async {
    final db = await database;

    return await db.insert(
      'classes',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Get All Classes
  Future<List<Map<String, dynamic>>> getClasses() async {
    final db = await database;

    return await db.query(
      'classes',
      orderBy: 'id DESC',
    );
  }

  // Update Class
  Future<int> updateClass(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    return await db.update(
      'classes',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Delete Class
  Future<int> deleteClass(int id) async {
    final db = await database;

    return await db.delete(
      'classes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
