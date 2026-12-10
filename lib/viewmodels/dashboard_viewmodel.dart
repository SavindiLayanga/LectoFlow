import 'package:intl/intl.dart';

class DashboardViewModel {
  String getCurrentDate() {
    return DateFormat('EEEE, MMMM d, y').format(DateTime.now());
  }
}