
import 'package:flutter/foundation.dart';
import 'api_service.dart';

class EnrollmentService {
  final ApiService _apiService = ApiService();

  Future<List<dynamic>> getEnrollmentsByClass(
    String classMongoId,
  ) async {
    try {
      final response = await _apiService.get(
        '/api/enrollments/class/$classMongoId',
      );

      debugPrint('Class Enrollments: $response');

      if (response is List) {
        return response;
      }

      throw Exception('Invalid enrollment response');
    } catch (e) {
      debugPrint('Error loading class students: $e');
      rethrow;
    }
  }

  Future<List<dynamic>> getEnrollmentsByStudent(
    String studentMongoId,
  ) async {
    try {
      final response = await _apiService.get(
        '/api/enrollments/student/$studentMongoId',
      );

      debugPrint('Student Enrollments: $response');

      if (response is List) {
        return response;
      }

      throw Exception('Invalid enrollment response');
    } catch (e) {
      debugPrint('Error loading student classes: $e');
      rethrow;
    }
  }

  Future<void> addEnrollment(
    String studentMongoId,
    String classMongoId,
  ) async {
    try {
      await _apiService.post(
        '/api/enrollments',
        {
          'studentId': studentMongoId,
          'classId': classMongoId,
        },
      );

      debugPrint('Enrollment added successfully');
    } catch (e) {
      debugPrint('Error adding enrollment: $e');
      rethrow;
    }
  }
}
