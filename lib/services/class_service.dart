
import 'package:flutter/foundation.dart';

import '../core/database/database_helper.dart';
import '../models/class_model.dart';
import 'api_service.dart';

class ClassService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final ApiService _apiService = ApiService();

  Future<String> getNextClassId() async {
    try {
      debugPrint('Generating next Class ID...');

      final response = await _apiService.get('/api/classes/next-id');

      debugPrint('Next Class ID response: $response');

      final classId = response['classId'];

      if (classId == null || classId.toString().isEmpty) {
        throw Exception('Class ID was not returned by backend.');
      }

      return classId.toString();
    } catch (e) {
      debugPrint('GET NEXT CLASS ID ERROR: $e');
      rethrow;
    }
  }

  Future<int> addClass(ClassModel classModel) async {
    final response = await _apiService.post(
      '/api/classes',
      classModel.toJson(),
    );

    final mongoId = response['_id'];

    if (mongoId == null) {
      throw Exception('MongoDB Class ID was not returned.');
    }

    final updatedClass = classModel.copyWith(
      classId: response['classId']?.toString() ?? classModel.classId,
      mongoId: mongoId.toString(),
      isSynced: true,
    );

    return await _databaseHelper.insertClass(
      updatedClass.toMap(),
    );
  }

  Future<List<ClassModel>> getAllClasses() async {
    try {
      final response = await _apiService.get('/api/classes');

      final List<dynamic> mongoClasses = response;

      final localClasses = await _getLocalClasses();

      for (final item in mongoClasses) {
        try {
          final remoteClass = ClassModel.fromJson(
            Map<String, dynamic>.from(item),
          );

          if (remoteClass.classId.trim().isEmpty) {
            debugPrint('Skipped a class with an empty Class ID');
            continue;
          }

          final existingLocal = localClasses.where(
            (local) => local.classId.trim() == remoteClass.classId.trim(),
          ).toList();

          if (existingLocal.isEmpty) {
            await _databaseHelper.insertClass(
              remoteClass.copyWith(isSynced: true).toMap(),
            );
            localClasses.add(remoteClass);

            debugPrint(
              'Imported ${remoteClass.className} from MongoDB',
            );
          } else {
            final localClass = existingLocal.first;

            // IMPORTANT:
            // - Never overwrite UNSYNCED local edits with remote data (prevents stale server
            //   data from wiping a just-saved Grade/Daily Fee when remote sync failed).
            // - Unsynced local edits are pushed to MongoDB in the next loop.
            // - For synced records, refresh local from MongoDB but preserve local-only
            //   schedule fields (classDate/startTime/endTime) which are not managed by this API.
            if (localClass.id != null) {
              if (!localClass.isSynced) {
                final remoteMongoId = remoteClass.mongoId;
                if ((localClass.mongoId == null || localClass.mongoId!.isEmpty) &&
                    remoteMongoId != null &&
                    remoteMongoId.isNotEmpty) {
                  await _databaseHelper.updateClass(
                    localClass.id!,
                    {'mongoId': remoteMongoId},
                  );
                }
              } else {
                final merged = localClass.copyWith(
                  mongoId: remoteClass.mongoId ?? localClass.mongoId,
                  className: remoteClass.className,
                  classId: remoteClass.classId,
                  studentsCount: remoteClass.studentsCount,
                  grade: remoteClass.grade,
                  hallNumber: remoteClass.hallNumber,
                  dailyFee: remoteClass.dailyFee,
                  isSynced: true,
                );
                final map = merged.toMap();
                map.remove('id');
                await _databaseHelper.updateClass(localClass.id!, map);
              }
            }
          }
        } catch (e) {
          debugPrint('Failed to import one class: $e');
        }
      }

      final updatedLocalClasses = await _getLocalClasses();

      for (final localClass in updatedLocalClasses) {
        // Push locally edited (unsynced) classes to MongoDB when linked.
        if (!localClass.isSynced &&
            localClass.mongoId != null &&
            localClass.mongoId!.isNotEmpty &&
            localClass.id != null) {
          try {
            await _apiService.put(
              '/api/classes/${localClass.mongoId}',
              localClass.toJson(),
            );
            await _databaseHelper.updateClass(localClass.id!, {'isSynced': 1});
            debugPrint('Synced pending local update: ${localClass.classId}');
          } catch (e) {
            debugPrint('Failed to sync pending class update ${localClass.classId}: $e');
          }
          continue;
        }

        if (localClass.mongoId != null &&
            localClass.mongoId!.isNotEmpty) {
          continue;
        }

        final matchingRemote = mongoClasses.where((item) {
          return item['classId'].toString().trim() ==
              localClass.classId.trim();
        }).toList();

        if (matchingRemote.isNotEmpty) {
          // Link mongoId locally. If there are unsynced local edits, push them (don't overwrite).
          final remote = Map<String, dynamic>.from(matchingRemote.first as Map);
          final remoteMongoId = remote['_id']?.toString();
          if (remoteMongoId != null && remoteMongoId.isNotEmpty && localClass.id != null) {
            if (!localClass.isSynced) {
              try {
                await _apiService.put(
                  '/api/classes/$remoteMongoId',
                  localClass.toJson(),
                );
                await _databaseHelper.updateClass(localClass.id!, {
                  'mongoId': remoteMongoId,
                  'isSynced': 1,
                });
                debugPrint('Linked and synced pending local update: ${localClass.classId}');
              } catch (e) {
                await _databaseHelper.updateClass(localClass.id!, {
                  'mongoId': remoteMongoId,
                });
                debugPrint('Linked mongoId but failed to sync pending update ${localClass.classId}: $e');
              }
            } else {
              await _databaseHelper.updateClass(localClass.id!, {
                'mongoId': remoteMongoId,
              });
            }
          }
          continue;
        }

        try {
          final newResponse = await _apiService.post(
            '/api/classes',
            localClass.toJson(),
          );

          final mongoId = newResponse['_id']?.toString();

          if (mongoId != null && localClass.id != null) {
            await _databaseHelper.updateClass(
              localClass.id!,
              {'mongoId': mongoId, 'isSynced': 1},
            );
          }
        } catch (e) {
          debugPrint(
            'Failed to sync ${localClass.className}: $e',
          );
        }
      }

      return await _getLocalClasses();
    } catch (e) {
      debugPrint('Class loading/sync failed: $e');

      return await _getLocalClasses();
    }
  }

  Future<List<ClassModel>> _getLocalClasses() async {
    final classList = await _databaseHelper.getClasses();

    return classList.map((data) {
      return ClassModel.fromMap(data);
    }).toList();
  }

  Future<int> updateClass(ClassModel classModel) async {
    if (classModel.id == null) {
      throw Exception('Local class ID not found.');
    }

    final mongoId = classModel.mongoId;
    final canSyncNow = mongoId != null && mongoId.isNotEmpty;

    // Save locally first so edits are not lost (offline-friendly).
    // Mark as unsynced until remote update succeeds (or if no Mongo link yet).
    final localMap = classModel.copyWith(isSynced: false).toMap();
    final rows = await _databaseHelper.updateClass(
      classModel.id!,
      localMap,
    );

    // Sync update to MongoDB when this class is already linked.
    if (canSyncNow) {
      try {
        await _apiService.put(
          '/api/classes/$mongoId',
          classModel.toJson(),
        );
        await _databaseHelper.updateClass(
          classModel.id!,
          {'isSynced': 1},
        );
      } catch (e) {
        // Keep local unsynced update; it will be retried during getAllClasses() sync.
        debugPrint('Failed to sync class update to MongoDB (kept locally): $e');
      }
    }

    return rows;
  }

  Future<int> deleteClass(int id) async {
    try {
      debugPrint('DELETE CLASS STARTED: $id');

      final localClasses = await _getLocalClasses();

      final classData = localClasses.firstWhere(
        (classItem) => classItem.id == id,
      );

      final mongoId = classData.mongoId;

      if (mongoId == null || mongoId.isEmpty) {
        throw Exception('MongoDB Class ID not found.');
      }

      final response = await _apiService.delete(
        '/api/classes/$mongoId',
      );

      debugPrint('MongoDB DELETE RESPONSE: $response');

      final deletedRows = await _databaseHelper.deleteClass(id);

      if (deletedRows == 0) {
        throw Exception('Failed to delete class from local database.');
      }

      debugPrint('CLASS DELETED SUCCESSFULLY');

      return deletedRows;
    } catch (e) {
      debugPrint('DELETE CLASS ERROR: $e');
      rethrow;
    }
  }
}
