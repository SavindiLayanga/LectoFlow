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

  //update students
  Future<StudentModel> updateStudent(
    StudentModel student,
  ) async {
    final response = await _apiService.put(
      '/api/students/${student.mongoId}',
      student.toJson(),
    );
    return StudentModel.fromJson(response);
  }

  //delete student
  Future<void> deleteStudent(String mongoId) async {
    await _apiService.delete('/api/students/$mongoId');
  }
}
