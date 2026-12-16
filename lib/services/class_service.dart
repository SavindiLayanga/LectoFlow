
import '../core/database/database_helper.dart';
import '../models/class_model.dart';
import 'api_service.dart';

class ClassService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final ApiService _apiService = ApiService();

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
      mongoId: mongoId.toString(),
    );

    return await _databaseHelper.insertClass(
      updatedClass.toMap(),
    );
  }

  Future<List<ClassModel>> getAllClasses() async {
    List<ClassModel> classList = await _getLocalClasses();

    try {
      final response = await _apiService.get('/api/classes');

      final List<dynamic> mongoClasses = response;

      for (var localClass in classList) {
        if (localClass.mongoId != null &&
            localClass.mongoId!.isNotEmpty) {
          continue;
        }

        final matchingClasses = mongoClasses.where((item) {
          return item['classId'] == localClass.classId;
        }).toList();

        String? mongoId;

        if (matchingClasses.isNotEmpty) {
          mongoId = matchingClasses.first['_id']?.toString();
        } else {
          
          if (localClass.classDate == null ||
              localClass.startTime == null ||
              localClass.endTime == null) {
            continue;
          }

          final newResponse = await _apiService.post(
            '/api/classes',
            localClass.toJson(),
          );

          mongoId = newResponse['_id']?.toString();

          if (mongoId != null) {
            mongoClasses.add(newResponse);
          }
        }

        if (mongoId != null && localClass.id != null) {
          await _databaseHelper.updateClass(
            localClass.id!,
            {
              'mongoId': mongoId,
            },
          );
        }
      }
    } catch (e) {
      print('Class sync error: $e');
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
