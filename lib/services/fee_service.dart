import 'package:flutter/foundation.dart';
import '../core/database/database_helper.dart';
import 'api_service.dart';

class FeeService {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final ApiService _api = ApiService();

  String _dateKey(String sessionDate) {
    final dt = DateTime.tryParse(sessionDate);
    if (dt == null) return sessionDate.split('T').first;
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<Map<String, Map<String, dynamic>>> getFeeMap({
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
  }) async {
    final keyDate = _dateKey(sessionDate);
    final local = await _db.getFeesForSession(
      classMongoId: classMongoId,
      sessionDate: keyDate,
    );
    final map = <String, Map<String, dynamic>>{};
    for (final row in local) {
      final sid = row['studentMongoId']?.toString();
      if (sid == null || sid.isEmpty) continue;
      map[sid] = {
        'status': row['status']?.toString() ?? 'Unpaid',
        'amount': (row['amount'] as num?)?.toDouble() ?? 0.0,
        'isSynced': row['isSynced'] == 1 || row['isSynced'] == true,
      };
    }

    // Best-effort remote fetch. Do not overwrite unsynced local records.
    if (sessionId.isEmpty) return map;
    try {
      final response = await _api.get('/api/fees/class?sessionId=$sessionId');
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
          if (studentMongoId == null || studentMongoId.isEmpty) continue;
          if (unsyncedIds.contains(studentMongoId)) continue;
          final status = item['status']?.toString() ?? 'Unpaid';
          final amount = (item['amount'] as num?)?.toDouble() ?? 0.0;
          await _db.upsertFee({
            'studentMongoId': studentMongoId,
            'classMongoId': classMongoId,
            'sessionId': sessionId,
            'sessionDate': keyDate,
            'amount': amount,
            'status': status,
            'isSynced': 1,
          });
          map[studentMongoId] = {'status': status, 'amount': amount, 'isSynced': true};
        }
      }
    } catch (e) {
      debugPrint('Fee remote load skipped: $e');
    }

    return map;
  }

  Future<void> saveFee({
    required String studentMongoId,
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
    required double amount,
    required String status, // Paid/Unpaid
  }) async {
    final keyDate = _dateKey(sessionDate);
    await _db.upsertFee({
      'studentMongoId': studentMongoId,
      'classMongoId': classMongoId,
      'sessionId': sessionId,
      'sessionDate': keyDate,
      'amount': amount,
      'status': status,
      'isSynced': 0,
    });

    if (sessionId.isEmpty) return;
    try {
      await _api.post('/api/fees', {
        'studentId': studentMongoId,
        'sessionId': sessionId,
        'status': status,
      });
      await _db.markFeeSynced(
        studentMongoId: studentMongoId,
        classMongoId: classMongoId,
        sessionDate: keyDate,
      );
    } catch (e) {
      debugPrint('Fee saved locally (sync pending): $e');
    }
  }

  Future<void> removeFeeForAbsent({
    required String studentMongoId,
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
  }) async {
    final keyDate = _dateKey(sessionDate);
    // Remove local fee record (absent = no fee record/charge)
    await _db.deleteFeeForSessionRecord(
      studentMongoId: studentMongoId,
      classMongoId: classMongoId,
      sessionDate: keyDate,
    );

    if (sessionId.isEmpty) return;
    try {
      await _api.delete('/api/fees/session?studentId=$studentMongoId&sessionId=$sessionId');
    } catch (e) {
      // If offline, absence means no fee; local already removed. Remote stale fee may remain
      // but we'll also handle on next sync by ensuring attendance is Absent; keep simple.
      debugPrint('Fee remote delete skipped: $e');
    }
  }

  Future<void> syncPendingForSession({
    required String classMongoId,
    required String sessionId,
    required String sessionDate,
  }) async {
    if (sessionId.isEmpty) return;
    final keyDate = _dateKey(sessionDate);
    final pending = await _db.getUnsyncedFeesForSession(
      classMongoId: classMongoId,
      sessionDate: keyDate,
    );
    for (final row in pending) {
      final studentMongoId = row['studentMongoId']?.toString();
      final status = row['status']?.toString() ?? 'Unpaid';
      if (studentMongoId == null) continue;
      try {
        await _api.post('/api/fees', {
          'studentId': studentMongoId,
          'sessionId': sessionId,
          'status': status,
        });
        await _db.markFeeSynced(
          studentMongoId: studentMongoId,
          classMongoId: classMongoId,
          sessionDate: keyDate,
        );
      } catch (e) {
        debugPrint('Pending fee sync failed: $e');
      }
    }
  }
}
