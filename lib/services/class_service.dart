import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/database/database_helper.dart';
import '../models/class_model.dart';
import 'api_service.dart';

class ClassService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final ApiService _apiService = ApiService();

  static bool _isSyncing = false;

  Future<String> getNextClassId() async {
    try {
      final response = await _apiService.get('/api/classes/next-id');
      final classId = response['classId'];
      if (classId == null || classId.toString().isEmpty) {
        throw Exception('Class ID was not returned by backend.');
      }
      return classId.toString();
    } catch (e) {
      // Offline fallback: generate a temporary unique local class ID.
      // It will be replaced with a real server ID during sync.
      final ts = DateTime.now().millisecondsSinceEpoch;
      return 'OFF$ts';
    }
  }

  /// Local-first add.
  /// Online: save to MongoDB, then store locally as synced.
  /// Offline/API failure: save locally as pending (no error to user).
  Future<ClassModel> addClass(ClassModel classModel) async {
    // Try online first.
    try {
      final response = await _apiService.post(
        '/api/classes',
        classModel.toJson(),
      );

      final mongoId = response['_id']?.toString();
      final saved = classModel.copyWith(
        classId: response['classId']?.toString() ?? classModel.classId,
        mongoId: mongoId,
        isSynced: true,
        syncStatus: 'synced',
        isDeleted: false,
      );
      final localId = await _databaseHelper.insertClass(saved.toMap());
      return saved.copyWith(id: localId);
    } catch (e) {
      debugPrint('Add class API failed, saving locally as pending: $e');
      final localPending = classModel.copyWith(
        mongoId: null,
        isSynced: false,
        syncStatus: 'pending',
        isDeleted: false,
      );
      final localId = await _databaseHelper.insertClass(localPending.toMap());
      return localPending.copyWith(id: localId);
    }
  }

  /// Local-first read. Returns local data immediately; call sync when online.
  Future<List<ClassModel>> getLocalClasses() async {
    final classList = await _databaseHelper.getClasses(includeDeleted: false);
    return classList.map((data) => ClassModel.fromMap(data)).toList();
  }

  /// Full refresh: sync pending local changes, then pull/merge from server.
  /// If offline/unreachable, returns local data.
  Future<List<ClassModel>> getAllClasses() async {
    await syncPendingClasses();
    await _pullFromServerAndMerge();
    return await getLocalClasses();
  }

  Future<void> _pullFromServerAndMerge() async {
    try {
      final response = await _apiService.get('/api/classes');
      final List<dynamic> mongoClasses = response is List ? response : [];
      final localClasses = (await _databaseHelper.getClasses(
        includeDeleted: true,
      )).map((e) => ClassModel.fromMap(e)).toList();

      for (final item in mongoClasses) {
        try {
          final remoteClass = ClassModel.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (remoteClass.classId.trim().isEmpty) continue;

          final existing = localClasses.where((l) {
            // Match by mongoId first, then by classId.
            final sameMongo =
                l.mongoId != null &&
                l.mongoId!.isNotEmpty &&
                l.mongoId == remoteClass.mongoId;
            final sameClassId = l.classId.trim() == remoteClass.classId.trim();
            return sameMongo || sameClassId;
          }).toList();

          if (existing.isEmpty) {
            await _databaseHelper.insertClass(
              remoteClass
                  .copyWith(
                    isSynced: true,
                    syncStatus: 'synced',
                    isDeleted: false,
                  )
                  .toMap(),
            );
            continue;
          }

          final local = existing.first;
          if (local.id == null) continue;

          // If local is pending/failed (has unsynced local change), do NOT overwrite.
          // Pending changes will be pushed by syncPendingClasses().
          if (local.syncStatus != 'synced' || local.isDeleted) {
            // But if we can link mongoId safely, do it.
            if ((local.mongoId == null || local.mongoId!.isEmpty) &&
                remoteClass.mongoId != null) {
              await _databaseHelper.updateClass(local.id!, {
                'mongoId': remoteClass.mongoId,
              });
            }
            continue;
          }

          // Safe to merge server-managed fields; preserve local-only schedule fields.
          final merged = local.copyWith(
            mongoId: remoteClass.mongoId ?? local.mongoId,
            className: remoteClass.className,
            classId: remoteClass.classId,
            studentsCount: remoteClass.studentsCount,
            grade: remoteClass.grade,
            hallNumber: remoteClass.hallNumber,
            dailyFee: remoteClass.dailyFee,
            isSynced: true,
            syncStatus: 'synced',
            isDeleted: false,
          );
          final map = merged.toMap();
          map.remove('id');
          await _databaseHelper.updateClass(local.id!, map);
        } catch (e) {
          debugPrint('Failed to import/merge one class: $e');
        }
      }
    } catch (e) {
      debugPrint('Pull from server skipped (offline/unreachable): $e');
    }
  }

  /// Sync pending local changes (add/update/delete) to MongoDB.
  /// Safe to call multiple times; guarded against concurrent runs.
  Future<void> syncPendingClasses() async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final pendingRows = await _databaseHelper.getPendingClasses();
      final pending = pendingRows.map((e) => ClassModel.fromMap(e)).toList();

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
          debugPrint('Sync failed for class ${local.classId}: $e');
          // Mark as failed so UI can show it; will retry later.
          await _databaseHelper.updateClass(local.id!, {
            'syncStatus': 'failed',
            'isSynced': 0,
          });
        }
      }
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncPendingCreate(ClassModel local) async {
    // If temp offline ID was used, get a real server ID now that we're online.
    String classIdToSend = local.classId;
    if (classIdToSend.startsWith('OFF')) {
      try {
        final idResp = await _apiService.get('/api/classes/next-id');
        final serverId = idResp['classId']?.toString();
        if (serverId != null && serverId.isNotEmpty) {
          classIdToSend = serverId;
        }
      } catch (_) {
        // Keep temp; backend may still accept/generate.
      }
    }

    final payload = local.copyWith(classId: classIdToSend).toJson();
    final response = await _apiService.post('/api/classes', payload);
    final mongoId = response['_id']?.toString();
    final finalClassId = response['classId']?.toString() ?? classIdToSend;

    await _databaseHelper.updateClass(local.id!, {
      'mongoId': mongoId,
      'classId': finalClassId,
      'syncStatus': 'synced',
      'isSynced': 1,
      'isDeleted': 0,
    });
  }

  Future<void> _syncPendingUpdate(ClassModel local) async {
    await _apiService.put('/api/classes/${local.mongoId}', local.toJson());
    await _databaseHelper.updateClass(local.id!, {
      'syncStatus': 'synced',
      'isSynced': 1,
    });
  }

  Future<void> _syncPendingDelete(ClassModel local) async {
    final mongoId = local.mongoId;
    if (mongoId != null && mongoId.isNotEmpty) {
      try {
        await _apiService.delete('/api/classes/$mongoId');
      } catch (e) {
        // If it's already gone on server, treat as success; otherwise rethrow.
        final msg = e.toString().toLowerCase();
        if (msg.contains('not found') || msg.contains('404')) {
          // ok to remove locally
        } else {
          rethrow;
        }
      }
    }
    // Never-synced local-only record, or server delete succeeded: remove locally.
    await _databaseHelper.deleteClass(local.id!);
  }

  /// Local-first update.
  Future<ClassModel> updateClass(ClassModel classModel) async {
    if (classModel.id == null) {
      throw Exception('Local class ID not found.');
    }

    // Save locally immediately as pending.
    final localPending = classModel.copyWith(
      isSynced: false,
      syncStatus: 'pending',
      isDeleted: false,
    );
    final localMap = localPending.toMap();
    localMap.remove('id');
    await _databaseHelper.updateClass(classModel.id!, localMap);

    // Try to sync now (best-effort).
    final mongoId = classModel.mongoId;
    if (mongoId != null && mongoId.isNotEmpty) {
      try {
        await _apiService.put('/api/classes/$mongoId', classModel.toJson());
        await _databaseHelper.updateClass(classModel.id!, {
          'isSynced': 1,
          'syncStatus': 'synced',
        });
        return localPending.copyWith(isSynced: true, syncStatus: 'synced');
      } catch (e) {
        debugPrint('Update sync deferred (kept locally): $e');
        return localPending;
      }
    }

    // No mongoId yet (pending create) - keep pending; create sync will send latest local data.
    return localPending;
  }

  /// Local-first delete.
  /// Returns the final sync status: 'deleted' if fully removed, 'pending' if waiting for sync.
  Future<String> deleteClass(ClassModel classModel) async {
    final id = classModel.id;
    if (id == null) {
      throw Exception('Local class ID not found.');
    }

    final mongoId = classModel.mongoId;
    // If never synced to server, just delete locally.
    if (mongoId == null || mongoId.isEmpty) {
      await _databaseHelper.deleteClass(id);
      return 'deleted';
    }

    // Soft-delete locally first.
    await _databaseHelper.markClassDeleted(id);

    // Try remote delete now.
    try {
      await _apiService.delete('/api/classes/$mongoId');
      await _databaseHelper.deleteClass(id);
      return 'deleted';
    } catch (e) {
      debugPrint('Delete sync deferred (soft-deleted locally): $e');
      // leave as pending soft-deleted
      return 'pending';
    }
  }

  // Backward-compatible helper for old call sites passing only local id.
  Future<int> deleteClassById(int id) async {
    final locals = await _databaseHelper.getClasses(includeDeleted: true);
    final match = locals.where((m) => m['id'] == id).toList();
    if (match.isEmpty) throw Exception('Class not found.');
    final model = ClassModel.fromMap(match.first);
    await deleteClass(model);
    return 1;
  }

  Future<bool> hasPendingSync() async {
    final pending = await _databaseHelper.getPendingClasses();
    return pending.isNotEmpty;
  }
}
