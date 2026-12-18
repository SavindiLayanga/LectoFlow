import 'package:flutter/foundation.dart';

import '../core/database/database_helper.dart';
import '../models/class_model.dart';
import 'api_service.dart';

class ClassService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final ApiService _apiService = ApiService();

  Future<String> getNextClassId() async {
    final response = await _apiService.get('/api/classes/next-id');

    final classId = response['classId'];

    if (classId == null || classId.toString().isEmpty) {
      throw Exception('Failed to generate Class ID.');
    }

    return classId.toString();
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
    final classList = await _getLocalClasses();

    try {
      final response = await _apiService.get('/api/classes');

      final List<dynamic> mongoClasses = response;

      for (final localClass in classList) {
        if (localClass.mongoId != null &&
            localClass.mongoId!.isNotEmpty) {
          continue;
        }

        final matchingClasses = mongoClasses.where((item) {
          return item['classId'].toString().trim() ==
              localClass.classId.trim();
        }).toList();

        String? mongoId;

        if (matchingClasses.isNotEmpty) {
          mongoId = matchingClasses.first['_id']?.toString();
        } else {
          if (localClass.classDate == null ||
              localClass.startTime == null ||
              localClass.endTime == null) {
            debugPrint(
              'Cannot sync ${localClass.className}: date/time missing',
            );
            continue;
          }

          final newResponse = await _apiService.post(
            '/api/classes',
            localClass.toJson(),
          );

          mongoId = newResponse['_id']?.toString();
        }

        if (mongoId != null && localClass.id != null) {
          final result = await _databaseHelper.updateClass(
            localClass.id!,
            {'mongoId': mongoId},
          );

          debugPrint(
            'Synced ${localClass.className}: $mongoId, updated rows: $result',
          );
        }
      }
    } catch (e) {
      debugPrint('Class sync failed: $e');
      rethrow;
    }

    return await _getLocalClasses();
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
    return await _databaseHelper.deleteClass(id);
  }
}
