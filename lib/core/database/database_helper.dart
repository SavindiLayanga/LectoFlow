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
      version: 11,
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
        isSynced INTEGER DEFAULT 1,
        syncStatus TEXT DEFAULT 'synced',
        isDeleted INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentName TEXT NOT NULL,
        studentId TEXT NOT NULL,
        email TEXT NOT NULL DEFAULT '',
        phoneNumber TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        mongoId TEXT,
        isSynced INTEGER DEFAULT 1,
        syncStatus TEXT DEFAULT 'synced',
        isDeleted INTEGER DEFAULT 0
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
    String tableName,
    String columnName,
  ) async {
    final result = await db.rawQuery(
      'PRAGMA table_info($tableName)',
    );

    return result.any(
      (column) => column['name'] == columnName,
    );
  }

  Future<bool> _tableExists(Database db, String tableName) async {
    final result = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [tableName],
    );
    return result.isNotEmpty;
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
      if (!await _columnExists(db, 'classes', 'mongoId')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN mongoId TEXT',
        );
      }
    }

    if (oldVersion < 4) {
      if (!await _columnExists(db, 'classes', 'dailyFee')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN dailyFee REAL DEFAULT 0',
        );
      }
    }

    if (await _tableExists(db, 'classes')) {
      if (!await _columnExists(db, 'classes', 'grade')) {
        await db.execute(
          "ALTER TABLE classes ADD COLUMN grade TEXT NOT NULL DEFAULT ''",
        );
      }

      if (!await _columnExists(db, 'classes', 'isCancelled')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN isCancelled INTEGER DEFAULT 0',
        );
      }

      if (!await _columnExists(db, 'classes', 'isSynced')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN isSynced INTEGER DEFAULT 1',
        );
      }
    }

    if (oldVersion < 7) {
      await _rebuildClassesTable(db);
    }

    if (oldVersion < 9) {
      await _createAttendanceAndFeeTables(db);
    }

    if (oldVersion < 10) {
      if (!await _columnExists(db, 'classes', 'syncStatus')) {
        await db.execute(
          "ALTER TABLE classes ADD COLUMN syncStatus TEXT DEFAULT 'synced'",
        );
      }
      if (!await _columnExists(db, 'classes', 'isDeleted')) {
        await db.execute(
          'ALTER TABLE classes ADD COLUMN isDeleted INTEGER DEFAULT 0',
        );
      }
      // Backfill syncStatus from existing isSynced values.
      await db.execute('''
        UPDATE classes
        SET syncStatus = CASE
          WHEN isSynced = 1 THEN 'synced'
          ELSE 'pending'
        END
        WHERE syncStatus IS NULL OR syncStatus = ''
      ''');
      await db.execute('UPDATE classes SET isDeleted = 0 WHERE isDeleted IS NULL');
    }

    if (oldVersion < 11) {
      await _createStudentsTableIfNeeded(db);
    }
  }

  Future<void> _createStudentsTableIfNeeded(Database db) async {
    if (!await _tableExists(db, 'students')) {
      await db.execute('''
        CREATE TABLE students (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          studentName TEXT NOT NULL,
          studentId TEXT NOT NULL,
          email TEXT NOT NULL DEFAULT '',
          phoneNumber TEXT NOT NULL DEFAULT '',
          address TEXT NOT NULL DEFAULT '',
          mongoId TEXT,
          isSynced INTEGER DEFAULT 1,
          syncStatus TEXT DEFAULT 'synced',
          isDeleted INTEGER DEFAULT 0
        )
      ''');
      return;
    }

    // Table exists (older dev builds) - add missing columns safely.
    if (!await _columnExists(db, 'students', 'mongoId')) {
      await db.execute('ALTER TABLE students ADD COLUMN mongoId TEXT');
    }
    if (!await _columnExists(db, 'students', 'isSynced')) {
      await db.execute('ALTER TABLE students ADD COLUMN isSynced INTEGER DEFAULT 1');
    }
    if (!await _columnExists(db, 'students', 'syncStatus')) {
      await db.execute("ALTER TABLE students ADD COLUMN syncStatus TEXT DEFAULT 'synced'");
    }
    if (!await _columnExists(db, 'students', 'isDeleted')) {
      await db.execute('ALTER TABLE students ADD COLUMN isDeleted INTEGER DEFAULT 0');
    }

    await db.execute('''
      UPDATE students
      SET syncStatus = CASE
        WHEN COALESCE(isSynced, 1) = 1 THEN 'synced'
        ELSE 'pending'
      END
      WHERE syncStatus IS NULL OR syncStatus = ''
    ''');
    await db.execute('UPDATE students SET isDeleted = 0 WHERE isDeleted IS NULL');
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
        isSynced INTEGER DEFAULT 1,
        syncStatus TEXT DEFAULT 'synced',
        isDeleted INTEGER DEFAULT 0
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
      'syncStatus': existingColumns.contains('syncStatus')
          ? "COALESCE(syncStatus, CASE WHEN COALESCE(isSynced,1)=1 THEN 'synced' ELSE 'pending' END)"
          : "CASE WHEN COALESCE(isSynced,1)=1 THEN 'synced' ELSE 'pending' END",
      'isDeleted': existingColumns.contains('isDeleted')
          ? 'COALESCE(isDeleted, 0)'
          : '0',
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

  Future<List<Map<String, dynamic>>> getClasses({bool includeDeleted = false}) async {
    final db = await database;

    return await db.query(
      'classes',
      where: includeDeleted ? null : 'isDeleted = 0',
      orderBy: 'id DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getPendingClasses() async {
    final db = await database;
    return await db.query(
      'classes',
      where: "syncStatus = ? OR syncStatus = ?",
      whereArgs: ['pending', 'failed'],
      orderBy: 'id ASC',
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

  Future<void> markClassDeleted(int id) async {
    final db = await database;
    await db.update(
      'classes',
      {
        'isDeleted': 1,
        'syncStatus': 'pending',
        'isSynced': 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------------- Students (local, offline-first) ----------------

  Future<int> insertStudent(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(
      'students',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getStudents({bool includeDeleted = false}) async {
    final db = await database;
    return await db.query(
      'students',
      where: includeDeleted ? null : 'isDeleted = 0',
      orderBy: 'id DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getPendingStudents() async {
    final db = await database;
    return await db.query(
      'students',
      where: "syncStatus = ? OR syncStatus = ?",
      whereArgs: ['pending', 'failed'],
      orderBy: 'id ASC',
    );
  }

  Future<int> updateStudent(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db.update(
      'students',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteStudent(int id) async {
    final db = await database;
    return await db.delete(
      'students',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markStudentDeleted(int id) async {
    final db = await database;
    await db.update(
      'students',
      {
        'isDeleted': 1,
        'syncStatus': 'pending',
        'isSynced': 0,
      },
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
