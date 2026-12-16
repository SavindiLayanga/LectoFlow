import '../models/student_model.dart';
import 'api_service.dart';

class StudentService {
  final ApiService _apiService = ApiService();

  // Get all students
  Future<List<StudentModel>> getAllStudents() async {
    final response = await _apiService.get('/api/students');

    final List<dynamic> studentsJson = response;

    return studentsJson.map((student) {
      return StudentModel.fromJson(student);
    }).toList();
  }
}
