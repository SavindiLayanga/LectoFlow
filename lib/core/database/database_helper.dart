import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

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
      version: 9,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  // Create Database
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
        batchNumber TEXT NOT NULL DEFAULT '',
        hallNumber TEXT NOT NULL DEFAULT '',
        classDate TEXT,
        startTime TEXT,
        endTime TEXT,
        isCancelled INTEGER DEFAULT 0,
        mongoId TEXT,
        dailyFee REAL DEFAULT 0,
        isSynced INTEGER DEFAULT 1
      )
    ''');

    await _createAttendanceAndFeeTables(db);
  }

  Future<void> _createAttendanceAndFeeTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attendance_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentMongoId TEXT NOT NULL,
        classMongoId TEXT NOT NULL,
        sessionId TEXT,
        sessionDate TEXT NOT NULL,
        status TEXT NOT NULL,
        isSynced INTEGER DEFAULT 0,
        updatedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_attendance_unique
      ON attendance_records(studentMongoId, classMongoId, sessionDate)
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS fee_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentMongoId TEXT NOT NULL,
        classMongoId TEXT NOT NULL,
        sessionId TEXT,
        sessionDate TEXT NOT NULL,
        amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'Unpaid',
        isSynced INTEGER DEFAULT 0,
        updatedAt TEXT
      )
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_fee_unique
      ON fee_records(studentMongoId, classMongoId, sessionDate)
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
      if (!await _columnExists(db, 'mongoId')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN mongoId TEXT',
        );
      }
    }

    if (oldVersion < 4) {
      if (!await _columnExists(db, 'dailyFee')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN dailyFee REAL DEFAULT 0',
        );
      }
    }

    if (!await _columnExists(db, 'grade')) {
      await db.execute(
        "ALTER TABLE classes ADD COLUMN grade TEXT NOT NULL DEFAULT ''",
      );
    }

    if (!await _columnExists(db, 'isCancelled')) {
      await db.execute(
        'ALTER TABLE classes ADD COLUMN isCancelled INTEGER DEFAULT 0',
      );
    }

    if (!await _columnExists(db, 'isSynced')) {
      await db.execute(
        'ALTER TABLE classes ADD COLUMN isSynced INTEGER DEFAULT 1',
      );
    }

    if (oldVersion < 7) {
      await _rebuildClassesTable(db);
    }

    if (oldVersion < 9) {
      await _createAttendanceAndFeeTables(db);
    }
  }

  Future<void> _rebuildClassesTable(Database db) async {
    final result = await db.rawQuery(
      'PRAGMA table_info(classes)',
    );

    final existingColumns = result
        .map((column) => column['name'].toString())
        .toSet();

    await db.execute('''
      CREATE TABLE classes_new (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        className TEXT NOT NULL,
        classId TEXT NOT NULL,
        studentsCount INTEGER NOT NULL,
        grade TEXT NOT NULL DEFAULT '',
        batchNumber TEXT NOT NULL DEFAULT '',
        hallNumber TEXT NOT NULL DEFAULT '',
        classDate TEXT,
        startTime TEXT,
        endTime TEXT,
        isCancelled INTEGER DEFAULT 0,
        mongoId TEXT,
        dailyFee REAL DEFAULT 0,
        isSynced INTEGER DEFAULT 1
      )
    ''');

    final expressions = <String, String>{
      'id': existingColumns.contains('id') ? 'id' : 'NULL',
      'className': existingColumns.contains('className')
          ? 'className'
          : "''",
      'classId': existingColumns.contains('classId')
          ? 'classId'
          : "''",
      'studentsCount': existingColumns.contains('studentsCount')
          ? 'studentsCount'
          : '0',
      'grade': existingColumns.contains('grade')
          ? "COALESCE(grade, '')"
          : "''",
      'batchNumber': existingColumns.contains('batchNumber')
          ? "COALESCE(batchNumber, '')"
          : "''",
      'hallNumber': existingColumns.contains('hallNumber')
          ? "COALESCE(hallNumber, '')"
          : "''",
      'classDate': existingColumns.contains('classDate')
          ? 'classDate'
          : 'NULL',
      'startTime': existingColumns.contains('startTime')
          ? 'startTime'
          : 'NULL',
      'endTime': existingColumns.contains('endTime')
          ? 'endTime'
          : 'NULL',
      'isCancelled': existingColumns.contains('isCancelled')
          ? 'COALESCE(isCancelled, 0)'
          : '0',
      'mongoId': existingColumns.contains('mongoId')
          ? 'mongoId'
          : 'NULL',
      'dailyFee': existingColumns.contains('dailyFee')
          ? 'COALESCE(dailyFee, 0)'
          : '0',
      'isSynced': existingColumns.contains('isSynced')
          ? 'COALESCE(isSynced, 1)'
          : '1',
    };

    final columns = expressions.keys.join(', ');
    final values = expressions.values.join(', ');

    await db.execute('''
      INSERT INTO classes_new ($columns)
      SELECT $values FROM classes
    ''');

    await db.execute('DROP TABLE classes');

    await db.execute(
      'ALTER TABLE classes_new RENAME TO classes',
    );
  }

  Future<int> insertClass(Map<String, dynamic> data) async {
    final db = await database;

    return await db.insert(
      'classes',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getClasses() async {
    final db = await database;

    return await db.query(
      'classes',
      orderBy: 'id DESC',
    );
  }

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

  Future<int> deleteClass(int id) async {
    final db = await database;

    return await db.delete(
      'classes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------------- Attendance (local, offline-first) ----------------

  Future<List<Map<String, dynamic>>> getAttendanceForSession({
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    return db.query(
      'attendance_records',
      where: 'classMongoId = ? AND sessionDate = ?',
      whereArgs: [classMongoId, sessionDate],
    );
  }

  Future<void> upsertAttendance(Map<String, dynamic> data) async {
    final db = await database;
    final row = {
      ...data,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await db.insert(
      'attendance_records',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    // conflictAlgorithm.replace works with UNIQUE index; ensures no duplicates.
  }

  Future<void> markAttendanceSynced({
    required String studentMongoId,
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    await db.update(
      'attendance_records',
      {'isSynced': 1},
      where: 'studentMongoId = ? AND classMongoId = ? AND sessionDate = ?',
      whereArgs: [studentMongoId, classMongoId, sessionDate],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedAttendanceForSession({
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    return db.query(
      'attendance_records',
      where: 'classMongoId = ? AND sessionDate = ? AND isSynced = 0',
      whereArgs: [classMongoId, sessionDate],
    );
  }

  // ---------------- Fees (local, offline-first) ----------------

  Future<List<Map<String, dynamic>>> getFeesForSession({
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    return db.query(
      'fee_records',
      where: 'classMongoId = ? AND sessionDate = ?',
      whereArgs: [classMongoId, sessionDate],
    );
  }

  Future<void> upsertFee(Map<String, dynamic> data) async {
    final db = await database;
    final row = {
      ...data,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await db.insert(
      'fee_records',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> markFeeSynced({
    required String studentMongoId,
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    await db.update(
      'fee_records',
      {'isSynced': 1},
      where: 'studentMongoId = ? AND classMongoId = ? AND sessionDate = ?',
      whereArgs: [studentMongoId, classMongoId, sessionDate],
    );
  }

  Future<List<Map<String, dynamic>>> getUnsyncedFeesForSession({
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    return db.query(
      'fee_records',
      where: 'classMongoId = ? AND sessionDate = ? AND isSynced = 0',
      whereArgs: [classMongoId, sessionDate],
    );
  }

  Future<void> deleteFeeForSessionRecord({
    required String studentMongoId,
    required String classMongoId,
    required String sessionDate,
  }) async {
    final db = await database;
    await db.delete(
      'fee_records',
      where: 'studentMongoId = ? AND classMongoId = ? AND sessionDate = ?',
      whereArgs: [studentMongoId, classMongoId, sessionDate],
    );
  }
}
