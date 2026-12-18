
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
            await _databaseHelper.insertClass(remoteClass.toMap());
            localClasses.add(remoteClass);

            debugPrint(
              'Imported ${remoteClass.className} from MongoDB',
            );
          } else {
            final localClass = existingLocal.first;
            final mongoId = remoteClass.mongoId;

            if (localClass.id != null &&
                mongoId != null &&
                mongoId.isNotEmpty) {
              await _databaseHelper.updateClass(
                localClass.id!,
                {
                  'mongoId': mongoId,
                },
              );
            }
          }
        } catch (e) {
          debugPrint('Failed to import one class: $e');
        }
      }

      final updatedLocalClasses = await _getLocalClasses();

      for (final localClass in updatedLocalClasses) {
        if (localClass.mongoId != null &&
            localClass.mongoId!.isNotEmpty) {
          continue;
        }

        final matchingRemote = mongoClasses.where((item) {
          return item['classId'].toString().trim() ==
              localClass.classId.trim();
        }).toList();

        if (matchingRemote.isNotEmpty) {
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
              {'mongoId': mongoId},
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
    return await _databaseHelper.updateClass(
      classModel.id!,
      classModel.toMap(),
    );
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
