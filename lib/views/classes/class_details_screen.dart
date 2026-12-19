import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../services/session_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/student_service.dart';
import '../students/edit_student_screen.dart';
import 'add_session_screen.dart';
import 'edit_class_screen.dart';
import 'session_attendance_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classData;

  const ClassDetailsScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ClassDetailsScreen> createState() =>
      _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {
  final SessionService _sessionService = SessionService();
  final EnrollmentService _enrollmentService = EnrollmentService();
  final StudentService _studentService = StudentService();

  final TextEditingController _searchController =
      TextEditingController();

  late Future<List<dynamic>> _sessionsFuture;
  late Future<List<dynamic>> _studentsFuture;
  late ClassModel _classData;

  String _searchQuery = '';
  int _totalStudents = 0;
  bool _isAddingStudent = false;

  @override
  void initState() {
    super.initState();
    _classData = widget.classData;
    _loadSessions();
    _loadStudents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadSessions() {
    final mongoId = _classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      _sessionsFuture = Future.error(
        Exception('Class ID not found.'),
      );
      return;
    }

    _sessionsFuture =
        _sessionService.getSessionsByClass(mongoId);
  }

  void _loadStudents() {
    final classMongoId = _classData.mongoId;

    if (classMongoId == null || classMongoId.isEmpty) {
      _studentsFuture = Future.error(
        Exception('Class ID not found.'),
      );
      return;
    }

    _studentsFuture =
        _enrollmentService.getEnrollmentsByClass(classMongoId);

    _studentsFuture.then((enrollments) {
      if (!mounted) return;
      final validCount = enrollments
          .where((item) => _getStudentData(item) != null)
          .length;
      setState(() {
        _totalStudents = validCount;
      });
    }).catchError((_) {
      // Error is handled by FutureBuilder.
    });
  }
// data refresh
  Future<void> _refreshData() async {
    setState(() {
      _loadSessions();
      _loadStudents();
    });

    await Future.wait([
      _sessionsFuture,
      _studentsFuture,
    ]);
  }

  Future<void> _openEditClass() async {
    final updated = await Navigator.push<ClassModel>(
      context,
      MaterialPageRoute(
        builder: (context) => EditClassScreen(
          classData: _classData,
        ),
      ),
    );

    if (!mounted) return;

    if (updated != null) {
      setState(() {
        _classData = updated;
      });
      // Refresh related lists; class info is already updated locally.
      _loadSessions();
      _loadStudents();
      return;
    }

    setState(() {});
  }

  Future<void> _openAddSession() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: _classData,
        ),
      ),
    );

    if (mounted) {
      _refreshData();
    }
  }

  Future<void> _openEditSession(dynamic session) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSessionScreen(
          classData: _classData,
          sessionData: session,
        ),
      ),
    );

    if (mounted) {
      _refreshData();
    }
  }

  Future<void> _openSessionAttendance(dynamic session) async {
    if (session is! Map) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SessionAttendanceScreen(
          classData: _classData,
          sessionData: Map<String, dynamic>.from(session),
        ),
      ),
    );
  }

  Map<String, dynamic>? _getStudentData(dynamic enrollment) {
    if (enrollment is! Map) return null;

    final studentData = enrollment['studentId'];

    if (studentData is Map) {
      return Map<String, dynamic>.from(studentData);
    }

    return null;
  }

  List<dynamic> _filterStudents(List<dynamic> enrollments) {
    if (_searchQuery.isEmpty) {
      return enrollments;
    }

    return enrollments.where((enrollment) {
      final student = _getStudentData(enrollment);

      if (student == null) return false;

      final name =
          student['studentName']?.toString().toLowerCase() ?? '';

      final id =
          student['studentId']?.toString().toLowerCase() ?? '';

      return name.contains(_searchQuery) ||
          id.contains(_searchQuery);
    }).toList();
  }

  Future<void> _openStudentDetails(dynamic enrollment) async {
    final studentMap = _getStudentData(enrollment);
    if (studentMap == null) return;

    final student = StudentModel.fromJson(studentMap);

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditStudentScreen(
          studentData: student,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _refreshData();
    }
  }

  Future<void> _openAddStudentToClass() async {
    final classMongoId = _classData.mongoId;

    if (classMongoId == null || classMongoId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class ID not found. Please sync this class first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isAddingStudent = true;
    });

    try {
      final allStudents = await _studentService.getAllStudents();
      final enrollments =
          await _enrollmentService.getEnrollmentsByClass(classMongoId);

      final enrolledIds = enrollments
          .map((e) => _getStudentData(e)?['_id']?.toString())
          .whereType<String>()
          .toSet();

      final availableStudents = allStudents
          .where((s) =>
              s.mongoId != null &&
              s.mongoId!.isNotEmpty &&
              !enrolledIds.contains(s.mongoId))
          .toList();

      if (!mounted) return;

      setState(() {
        _isAddingStudent = false;
      });

      if (availableStudents.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No available students to add to this class.'),
          ),
        );
        return;
      }

      final selectedStudent = await showDialog<StudentModel>(
        context: context,
        builder: (dialogContext) {
          String query = '';
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final filtered = availableStudents.where((s) {
                if (query.isEmpty) return true;
                final q = query.toLowerCase();
                return s.studentName.toLowerCase().contains(q) ||
                    s.studentId.toLowerCase().contains(q);
              }).toList();

              return AlertDialog(
                title: const Text('Add Student to Class'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        onChanged: (value) {
                          setDialogState(() {
                            query = value.trim();
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search by name or ID',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Flexible(
                        child: filtered.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'No matching students found.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final student = filtered[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          AppColors.primary.withOpacity(0.1),
                                      child: Text(
                                        student.studentName.isNotEmpty
                                            ? student.studentName[0]
                                                .toUpperCase()
                                            : 'S',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      student.studentName,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    subtitle: Text(
                                      student.studentId,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onTap: () {
                                      Navigator.pop(dialogContext, student);
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (selectedStudent == null || !mounted) return;

      await _enrollmentService.addEnrollment(
        selectedStudent.mongoId!,
        classMongoId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${selectedStudent.studentName} added to class.'),
          backgroundColor: AppColors.success,
        ),
      );

      _refreshData();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isAddingStudent = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add student: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';

    final date = DateTime.tryParse(dateValue.toString());

    if (date == null) return dateValue.toString();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatTime(dynamic timeValue) {
    if (timeValue == null) return 'N/A';

    final time = timeValue.toString();

    if (time.isEmpty) return 'N/A';

    return time;
  }

  String _getSessionStatus(dynamic session) {
    if (session is! Map) return 'Upcoming';

    final status = session['status']?.toString() ?? '';

    if (status.toLowerCase() == 'cancelled') {
      return 'Cancelled';
    }

    final dateValue = session['sessionDate'];
    final startValue = session['startTime']?.toString();
    final endValue = session['endTime']?.toString();

    if (dateValue == null ||
        startValue == null ||
        endValue == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final date = DateTime.tryParse(dateValue.toString());

    if (date == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startParts = startValue.split(':');
    final endParts = endValue.split(':');

    if (startParts.length < 2 || endParts.length < 2) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startHour = int.tryParse(startParts[0]);
    final startMinute = int.tryParse(startParts[1]);
    final endHour = int.tryParse(endParts[0]);
    final endMinute = int.tryParse(endParts[1]);

    if (startHour == null ||
        startMinute == null ||
        endHour == null ||
        endMinute == null) {
      return status.isEmpty ? 'Upcoming' : status;
    }

    final startDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      startHour,
      startMinute,
    );

    final endDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      endHour,
      endMinute,
    );

    final now = DateTime.now();

    if (now.isBefore(startDateTime)) {
      return 'Upcoming';
    }

    if (now.isBefore(endDateTime)) {
      return 'Ongoing';
    }

    return 'Completed';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Upcoming':
        return AppColors.primary;
      case 'Ongoing':
        return AppColors.success;
      case 'Completed':
        return AppColors.textSecondary;
      case 'Cancelled':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  Widget _buildDetail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value.isEmpty ? 'N/A' : value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(dynamic enrollment) {
    final student = _getStudentData(enrollment);

    if (student == null) {
      return const SizedBox.shrink();
    }

    final studentName =
        student['studentName']?.toString() ?? 'Unknown Student';

    final studentId =
        student['studentId']?.toString() ?? 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openStudentDetails(enrollment),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor:
                    AppColors.primary.withOpacity(0.1),
                child: Text(
                  studentName.isNotEmpty
                      ? studentName[0].toUpperCase()
                      : 'S',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      studentId,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStudentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Students List',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: _refreshData,
              icon: const Icon(
                Icons.refresh,
                color: AppColors.primary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        FutureBuilder<List<dynamic>>(
          future: _studentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(25),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: AppColors.warning,
                      size: 35,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Failed to load students.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    TextButton(
                      onPressed: _refreshData,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              );
            }

            final enrollments = snapshot.data ?? [];

            final validEnrollments = enrollments
                .where(
                  (item) => _getStudentData(item) != null,
                )
                .toList();

            final filteredStudents =
                _filterStudents(validEnrollments);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Students (${validEnrollments.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase().trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search by name or ID...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            icon: const Icon(Icons.close),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                if (validEnrollments.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 45,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No students enrolled in this class.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (filteredStudents.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No matching students found.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...filteredStudents.map(_buildStudentCard),
              ],
            );
          },
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isAddingStudent ? null : _openAddStudentToClass,
            icon: _isAddingStudent
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.person_add_alt_1),
            label: Text(
              _isAddingStudent ? 'Loading...' : 'Add Student to Class',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCard(dynamic session) {
    final sessionMap = session is Map
        ? Map<String, dynamic>.from(session)
        : <String, dynamic>{};

    final status = _getSessionStatus(sessionMap);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDate(sessionMap['sessionDate']),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _statusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 17,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${_formatTime(sessionMap['startTime'])} - '
                  '${_formatTime(sessionMap['endTime'])}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openSessionAttendance(sessionMap),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('Attendance & Fees'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => _openEditSession(sessionMap),
                  child: const Text('Edit Session'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: 16,
        color: AppColors.primary,
      ),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.primary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(
          color: AppColors.primary,
          width: 1.2,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Class Details'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Class information
            Card(
              color: AppColors.surface,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _classData.className,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 18),

                    _buildDetail(
                      'Class ID',
                      _classData.classId,
                    ),

                    _buildDetail(
                      'Grade',
                      _classData.grade,
                    ),

                    _buildDetail(
                      'Total Students',
                      '$_totalStudents',
                    ),

                    _buildDetail(
                      'Daily Fee',
                      'Rs. ${_classData.dailyFee.toStringAsFixed(2)}',
                    ),

                    Align(
                      alignment: Alignment.centerRight,
                      child: _buildActionButton(
                        label: 'Edit Class',
                        icon: Icons.edit_outlined,
                        onPressed: _openEditClass,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            _buildStudentsSection(),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Class Sessions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  onPressed: _refreshData,
                  icon: const Icon(
                    Icons.refresh,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            FutureBuilder<List<dynamic>>(
              future: _sessionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text(
                          'Failed to load sessions.',
                          style: TextStyle(
                            color: AppColors.warning,
                          ),
                        ),
                        TextButton(
                          onPressed: _refreshData,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  );
                }

                final sessions = snapshot.data ?? [];

                if (sessions.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No sessions added yet.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }

                return Column(
                  children: sessions
                      .map(_buildSessionCard)
                      .toList(),
                );
              },
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openAddSession,
                icon: const Icon(Icons.add),
                label: const Text('Add Session'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.classes,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
