import 'package:intl/intl.dart';

class DashboardViewModel {
  String getCurrentDate() {
    return DateFormat('EEEE, MMMM d, y').format(DateTime.now());
  }

  String totalClasses = '06';
  String totalStudents = '120';
  String todayLectures = '05';
  String attendance = '92%';
}
