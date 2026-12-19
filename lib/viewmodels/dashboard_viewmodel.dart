import 'package:intl/intl.dart';
import '../services/class_service.dart';
import '../services/student_service.dart';
import '../services/session_service.dart';
import '../services/attendance_service.dart';
import '../services/enrollment_service.dart';

class DashboardViewModel {
  final ClassService _classService = ClassService();
  final StudentService _studentService = StudentService();
  final SessionService _sessionService = SessionService();
  final AttendanceService _attendanceService = AttendanceService();
  final EnrollmentService _enrollmentService = EnrollmentService();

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

  Future<String> getTodayAttendance() async {
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final sessions = await _sessionService.getAllSessions();

      int totalStudents = 0;
      int presentStudents = 0;

      for (final session in sessions) {
        final sessionDate = session['date']?.toString() ?? '';

        if (sessionDate.length < 10) continue;
        if (sessionDate.substring(0, 10) != today) continue;
        if (session['status']?.toString() == 'Cancelled') {
          continue;
        }

        final classData = session['classId'];

        if (classData is! Map) continue;

        final classMongoId = classData['_id']?.toString() ?? '';
        final sessionId = session['_id']?.toString() ?? '';

        if (classMongoId.isEmpty || sessionId.isEmpty) continue;

        final enrollments =
            await _enrollmentService.getEnrollmentsByClass(classMongoId);

        final attendanceMap =
            await _attendanceService.getAttendanceMap(
          classMongoId: classMongoId,
          sessionId: sessionId,
          sessionDate: sessionDate,
        );

        for (final enrollment in enrollments) {
          final studentData = enrollment['studentId'];

          if (studentData is! Map) continue;

          final studentMongoId =
              studentData['_id']?.toString() ?? '';

          if (studentMongoId.isEmpty) continue;

          totalStudents++;

          if (attendanceMap[studentMongoId] == 'Present') {
            presentStudents++;
          }
        }
      }

      if (totalStudents == 0) {
        return '0%';
      }

      final percentage =
          ((presentStudents / totalStudents) * 100).round();

      return '$percentage%';
    } catch (e) {
      return '0%';
    }
  }
}
