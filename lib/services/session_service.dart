import 'package:flutter/foundation.dart';
import 'api_service.dart';

class SessionService {
  final ApiService _apiService = ApiService();

  Future<List<dynamic>> getSessionsByClass(
    String classMongoId,
  ) async {
    try {
      final response = await _apiService.get(
        '/api/sessions/class/$classMongoId',
      );

      if (response is List) {
        return response;
      }

      throw Exception('Invalid session response');
    } catch (e) {
      debugPrint('Error loading sessions: $e');
      rethrow;
    }
  }

  Future<void> addSession({
    required String classMongoId,
    required String date,
    required String startTime,
    required String endTime,
  }) async {
    try {
      await _apiService.post(
        '/api/sessions',
        {
          'classId': classMongoId,
          'date': date,
          'startTime': startTime,
          'endTime': endTime,
        },
      );

      debugPrint('Session added successfully');
    } catch (e) {
      debugPrint('Error adding session: $e');
      rethrow;
    }
  }
}
