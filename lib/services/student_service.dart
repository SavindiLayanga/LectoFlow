import 'package:flutter/foundation.dart';

import '../core/database/database_helper.dart';
import '../models/student_model.dart';
import 'api_service.dart';

class StudentService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final ApiService _apiService = ApiService();

  static bool _isSyncing = false;

  /// Local-first read.
  Future<List<StudentModel>> getLocalStudents() async {
    final rows = await _databaseHelper.getStudents(includeDeleted: false);
    return rows.map((e) => StudentModel.fromMap(e)).toList();
  }

  /// Full refresh: sync pending local changes, then pull/merge from server.
  /// If offline/unreachable, returns local data.
  Future<List<StudentModel>> getAllStudents() async {
    await syncPendingStudents();
    await _pullFromServerAndMerge();
    return await getLocalStudents();
  }

  /// Local-first add.
  /// Online: save to MongoDB, then store locally as synced.
  /// Offline/API failure: save locally as pending.
  Future<StudentModel> addStudent(
    StudentModel student, {
    List<String> classMongoIds = const [],
  }) async {
    try {
      final response = await _apiService.post(
        '/api/students',
        student.toJson(),
      );
      final mongoId = response['_id']?.toString();
      final saved = student.copyWith(
        mongoId: mongoId,
        studentId: response['studentId']?.toString() ?? student.studentId,
        syncStatus: 'synced',
        isDeleted: false,
      );
      final localId = await _databaseHelper.insertStudent(saved.toMap());

      // Best-effort enrollments (only when student is synced and class IDs are Mongo IDs)
      for (final classMongoId in classMongoIds) {
        if (mongoId == null || mongoId.isEmpty) continue;
        try {
          await _apiService.post('/api/enrollments', {
            'studentId': mongoId,
            'classId': classMongoId,
          });
        } catch (e) {
          debugPrint('Enrollment sync after student add failed: $e');
        }
      }

      return saved.copyWith(id: localId);
    } catch (e) {
      debugPrint('Add student API failed, saving locally as pending: $e');
      final tempId = student.studentId.trim().isEmpty
          ? 'PENDING-${DateTime.now().millisecondsSinceEpoch}'
          : student.studentId;
      final localPending = student.copyWith(
        studentId: tempId,
        mongoId: null,
        syncStatus: 'pending',
        isDeleted: false,
      );
      final localId = await _databaseHelper.insertStudent(localPending.toMap());
      return localPending.copyWith(id: localId);
    }
  }

  /// Local-first update.
  Future<StudentModel> updateStudent(StudentModel student) async {
    if (student.id == null) {
      throw Exception('Local student ID not found.');
    }

    final localPending = student.copyWith(
      syncStatus: 'pending',
      isDeleted: false,
    );
    final map = localPending.toMap();
    map.remove('id');
    await _databaseHelper.updateStudent(student.id!, map);

    final mongoId = student.mongoId;
    if (mongoId != null && mongoId.isNotEmpty) {
      try {
        await _apiService.put('/api/students/$mongoId', student.toJson());
        await _databaseHelper.updateStudent(student.id!, {
          'syncStatus': 'synced',
          'isSynced': 1,
        });
        return localPending.copyWith(syncStatus: 'synced');
      } catch (e) {
        debugPrint('Update student sync deferred (kept locally): $e');
        return localPending;
      }
    }

    // No mongoId yet (pending create). Keep pending; create sync will send latest local data.
    return localPending;
  }

  /// Local-first delete.
  /// Returns 'deleted' when fully removed, 'pending' when waiting for sync.
  Future<String> deleteStudent(StudentModel student) async {
    final id = student.id;
    if (id == null) {
      throw Exception('Local student ID not found.');
    }

    final mongoId = student.mongoId;
    if (mongoId == null || mongoId.isEmpty) {
      await _databaseHelper.deleteStudent(id);
      return 'deleted';
    }

    await _databaseHelper.markStudentDeleted(id);

    try {
      await _apiService.delete('/api/students/$mongoId');
      await _databaseHelper.deleteStudent(id);
      return 'deleted';
    } catch (e) {
      debugPrint('Delete student sync deferred (soft-deleted locally): $e');
      return 'pending';
    }
  }

  // Backward-compatible for old callers passing mongoId.
  Future<void> deleteStudentByMongoId(String mongoId) async {
    final locals = await _databaseHelper.getStudents(includeDeleted: true);
    final match = locals
        .where((m) => m['mongoId']?.toString() == mongoId)
        .toList();
    if (match.isEmpty) {
      // If not in local DB, try remote delete directly.
      await _apiService.delete('/api/students/$mongoId');
      return;
    }
    await deleteStudent(StudentModel.fromMap(match.first));
  }

  Future<void> syncPendingStudents() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final pendingRows = await _databaseHelper.getPendingStudents();
      final pending = pendingRows.map((e) => StudentModel.fromMap(e)).toList();

      for (final local in pending) {
        if (local.id == null) continue;
        try {
          if (local.isDeleted) {
            await _syncPendingDelete(local);
          } else if (local.mongoId == null || local.mongoId!.isEmpty) {
            await _syncPendingCreate(local);
          } else {
            await _syncPendingUpdate(local);
          }
        } catch (e) {
          debugPrint('Sync failed for student ${local.studentId}: $e');
          await _databaseHelper.updateStudent(local.id!, {
            'syncStatus': 'failed',
            'isSynced': 0,
          });
        }
      }
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncPendingCreate(StudentModel local) async {
    final payload = local.toJson();
    // Backend generates studentId. Don't send temp offline IDs.
    if (local.studentId.startsWith('PENDING-') ||
        local.studentId.trim().isEmpty) {
      payload.remove('studentId');
    }

    final response = await _apiService.post('/api/students', payload);
    final mongoId = response['_id']?.toString();
    final serverStudentId =
        response['studentId']?.toString() ?? local.studentId;

    await _databaseHelper.updateStudent(local.id!, {
      'mongoId': mongoId,
      'studentId': serverStudentId,
      'syncStatus': 'synced',
      'isSynced': 1,
      'isDeleted': 0,
    });
  }

  Future<void> _syncPendingUpdate(StudentModel local) async {
    await _apiService.put('/api/students/${local.mongoId}', local.toJson());
    await _databaseHelper.updateStudent(local.id!, {
      'syncStatus': 'synced',
      'isSynced': 1,
    });
  }

  Future<void> _syncPendingDelete(StudentModel local) async {
    final mongoId = local.mongoId;
    if (mongoId != null && mongoId.isNotEmpty) {
      try {
        await _apiService.delete('/api/students/$mongoId');
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('not found') || msg.contains('404')) {
          // already deleted on server
        } else {
          rethrow;
        }
      }
    }
    await _databaseHelper.deleteStudent(local.id!);
  }

  Future<void> _pullFromServerAndMerge() async {
    try {
      final response = await _apiService.get('/api/students');
      final List<dynamic> remoteList = response is List ? response : [];
      final localStudents = (await _databaseHelper.getStudents(
        includeDeleted: true,
      )).map((e) => StudentModel.fromMap(e)).toList();

      for (final item in remoteList) {
        try {
          final remote = StudentModel.fromJson(Map<String, dynamic>.from(item));
          final remoteMongoId = remote.mongoId;
          if (remoteMongoId == null || remoteMongoId.isEmpty) continue;

          final existing = localStudents.where((l) {
            final sameMongo =
                l.mongoId != null &&
                l.mongoId!.isNotEmpty &&
                l.mongoId == remoteMongoId;
            final sameStudentId =
                l.studentId.trim().isNotEmpty &&
                !l.studentId.startsWith('PENDING-') &&
                l.studentId.trim() == remote.studentId.trim();
            return sameMongo || sameStudentId;
          }).toList();

          if (existing.isEmpty) {
            await _databaseHelper.insertStudent(
              remote.copyWith(syncStatus: 'synced', isDeleted: false).toMap(),
            );
            continue;
          }

          final local = existing.first;
          if (local.id == null) continue;

          // Don't overwrite unsynced local changes or pending deletes.
          if (local.syncStatus != 'synced' || local.isDeleted) {
            if ((local.mongoId == null || local.mongoId!.isEmpty) &&
                remote.mongoId != null) {
              await _databaseHelper.updateStudent(local.id!, {
                'mongoId': remote.mongoId,
              });
            }
            continue;
          }

          final merged = local.copyWith(
            mongoId: remote.mongoId ?? local.mongoId,
            studentName: remote.studentName,
            studentId: remote.studentId,
            email: remote.email,
            phoneNumber: remote.phoneNumber,
            address: remote.address,
            syncStatus: 'synced',
            isDeleted: false,
          );
          final map = merged.toMap();
          map.remove('id');
          await _databaseHelper.updateStudent(local.id!, map);
        } catch (e) {
          debugPrint('Failed to import/merge one student: $e');
        }
      }
    } catch (e) {
      debugPrint('Pull students from server skipped (offline/unreachable): $e');
    }
  }
}
