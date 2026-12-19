import 'package:flutter/foundation.dart';
import '../core/database/database_helper.dart';
import 'api_service.dart';

class AttendanceService {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ApiService _api = ApiService();

  String _dateKey(String sessionDate) {
    final dt = DateTime.tryParse(sessionDate);
    if (dt == null) return sessionDate.split('T').first;
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<Map<String, String>> getAttendanceMap({
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
  }) async {
    final keyDate = _dateKey(sessionDate);
    final local = await _db.getAttendanceForSession(
      classMongoId: classMongoId,
      sessionDate: keyDate,
    );
    final map = <String, String>{};
    for (final row in local) {
      final sid = row['studentMongoId']?.toString();
      final status = row['status']?.toString();
      if (sid != null && sid.isNotEmpty && status != null && status.isNotEmpty) {
        map[sid] = status;
      }
    }

    // Best-effort remote fetch/sync (online). Does not overwrite unsynced local records.
    if (sessionId.isEmpty) return map;
    try {
      final response = await _api.get('/api/attendance/class?sessionId=$sessionId');
      if (response is List) {
        final unsyncedIds = local
            .where((r) => r['isSynced'] == 0 || r['isSynced'] == false)
            .map((r) => r['studentMongoId']?.toString())
            .whereType<String>()
            .toSet();
        for (final item in response) {
          if (item is! Map) continue;
          final student = item['studentId'];
          final studentMongoId = student is Map ? student['_id']?.toString() : student?.toString();
          final status = item['status']?.toString();
          if (studentMongoId == null || studentMongoId.isEmpty || status == null) continue;
          if (unsyncedIds.contains(studentMongoId)) continue; // keep local unsynced edit
          await _db.upsertAttendance({
            'studentMongoId': studentMongoId,
            'classMongoId': classMongoId,
            'sessionId': sessionId,
            'sessionDate': keyDate,
            'status': status,
            'isSynced': 1,
          });
          map[studentMongoId] = status;
        }
      }
    } catch (e) {
      debugPrint('Attendance remote load skipped: $e');
    }

    return map;
  }

  Future<void> saveAttendance({
    required String studentMongoId,
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
    required String status, // Present/Absent
  }) async {
    final keyDate = _dateKey(sessionDate);
    await _db.upsertAttendance({
      'studentMongoId': studentMongoId,
      'classMongoId': classMongoId,
      'sessionId': sessionId,
      'sessionDate': keyDate,
      'status': status,
      'isSynced': 0,
    });

    if (sessionId.isEmpty) return; // local-only until sessionId is available
    try {
      await _api.post('/api/attendance', {
        'studentId': studentMongoId,
        'sessionId': sessionId,
        'status': status,
      });
      await _db.markAttendanceSynced(
        studentMongoId: studentMongoId,
        classMongoId: classMongoId,
        sessionDate: keyDate,
      );
    } catch (e) {
      debugPrint('Attendance saved locally (sync pending): $e');
    }
  }

  Future<void> syncPendingForSession({
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
  }) async {
    if (sessionId.isEmpty) return;
    final keyDate = _dateKey(sessionDate);
    final pending = await _db.getUnsyncedAttendanceForSession(
      classMongoId: classMongoId,
      sessionDate: keyDate,
    );
    for (final row in pending) {
      final studentMongoId = row['studentMongoId']?.toString();
      final status = row['status']?.toString();
      if (studentMongoId == null || status == null) continue;
      try {
        await _api.post('/api/attendance', {
          'studentId': studentMongoId,
          'sessionId': sessionId,
          'status': status,
        });
        await _db.markAttendanceSynced(
          studentMongoId: studentMongoId,
          classMongoId: classMongoId,
          sessionDate: keyDate,
        );
      } catch (e) {
        debugPrint('Pending attendance sync failed: $e');
      }
    }
  }
}
