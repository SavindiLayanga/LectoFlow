import 'package:intl/intl.dart';
import '../services/class_service.dart';
import '../services/student_service.dart';
import '../services/session_service.dart';

class DashboardViewModel {
  final ClassService _classService = ClassService();
  final StudentService _studentService = StudentService();
  final SessionService _sessionService = SessionService();

  String getCurrentDate() {
    return DateFormat('EEEE, MMMM d, y').format(DateTime.now());
  }

  Future<String> getTotalClasses() async {
    try {
      final classes = await _classService.getAllClasses();
      return classes.length.toString();
    } catch (e) {
      return '0';
    }
  }

  Future<String> getTotalStudents() async {
    try {
      final students = await _studentService.getAllStudents();
      return students.length.toString();
    } catch (e) {
      return '0';
    }
  }

  Future<String> getTotalSessions() async {
    try {
      final sessions = await _sessionService.getAllSessions();
      return sessions.length.toString();
    } catch (e) {
      return '0';
    }
  }

  
  String attendance = '92%';
}
