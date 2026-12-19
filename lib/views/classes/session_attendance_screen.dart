import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/enrollment_service.dart';

class SessionAttendanceScreen extends StatefulWidget {
  final ClassModel classData;
  final Map<String, dynamic> sessionData;

  const SessionAttendanceScreen({
    super.key,
    required this.classData,
    required this.sessionData,
  });

  @override
  State<SessionAttendanceScreen> createState() =>
      _SessionAttendanceScreenState();
}

class _SessionAttendanceScreenState extends State<SessionAttendanceScreen> {
  final EnrollmentService _enrollmentService = EnrollmentService();

  late Future<List<dynamic>> _studentsFuture;

  // Local UI state only (no backend/DB yet)
  final Map<String, bool> _attendanceByStudentId = {};
  final Map<String, bool> _paidByStudentId = {};

  @override
  void initState() {
    super.initState();
    _studentsFuture = _loadStudents();
  }

  Future<List<dynamic>> _loadStudents() {
    final classMongoId = widget.classData.mongoId;
    if (classMongoId == null || classMongoId.isEmpty) {
      return Future.error(Exception('Class ID not found.'));
    }
    return _enrollmentService.getEnrollmentsByClass(classMongoId);
  }

  Future<void> _refresh() async {
    setState(() {
      _studentsFuture = _loadStudents();
    });
    await _studentsFuture;
  }

  Map<String, dynamic>? _getStudentData(dynamic enrollment) {
    if (enrollment is! Map) return null;
    final studentData = enrollment['studentId'];
    if (studentData is Map) {
      return Map<String, dynamic>.from(studentData);
    }
    return null;
  }

  String _studentKey(Map<String, dynamic> student, int index) {
    final mongoId = student['_id']?.toString();
    if (mongoId != null && mongoId.isNotEmpty) return mongoId;
    final studentId = student['studentId']?.toString();
    if (studentId != null && studentId.isNotEmpty) return studentId;
    return 'student_$index';
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';
    final raw = dateValue.toString();
    final date = DateTime.tryParse(raw);
    if (date == null) return raw;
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

  void _setPresent(String key, bool isPresent) {
    setState(() {
      _attendanceByStudentId[key] = isPresent;
      if (!isPresent) {
        // Business rule (UI): absent students have no fee and cannot be marked paid
        _paidByStudentId[key] = false;
      } else {
        _paidByStudentId.putIfAbsent(key, () => false);
      }
    });
  }

  void _setPaid(String key, bool isPaid) {
    final isPresent = _attendanceByStudentId[key] ?? false;
    if (!isPresent) return; // Disabled for absent students
    setState(() {
      _paidByStudentId[key] = isPaid;
    });
  }

  void _showUiOnlyMessage(String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$action (UI only). Backend/SQLite sync will be added next.',
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentRow({
    required Map<String, dynamic> student,
    required int index,
  }) {
    final key = _studentKey(student, index);
    final name = student['studentName']?.toString() ?? 'Unknown Student';
    final studentId = student['studentId']?.toString() ?? 'N/A';
    final isPresent = _attendanceByStudentId[key] ?? false;
    final isPaid = _paidByStudentId[key] ?? false;
    final hasSelection = _attendanceByStudentId.containsKey(key);
    final isAbsentSelected = hasSelection && !isPresent;

    // One parent horizontal layout (no separate Attendance/Payment rows).
    // If screen is narrow, the row scrolls horizontally instead of wrapping.
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.surface,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 150,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      studentId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _RadioOption(
                label: 'Present',
                selected: isPresent,
                color: AppColors.success,
                onTap: () => _setPresent(key, true),
              ),
              const SizedBox(width: 14),
              _RadioOption(
                label: 'Absent',
                selected: isAbsentSelected,
                color: AppColors.error,
                onTap: () => _setPresent(key, false),
              ),
              Container(
                width: 1,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: AppColors.border,
              ),
              _RadioOption(
                label: 'Paid',
                selected: isPresent && isPaid,
                color: AppColors.success,
                enabled: isPresent,
                onTap: () => _setPaid(key, true),
              ),
              const SizedBox(width: 14),
              _RadioOption(
                label: 'Unpaid',
                selected: isPresent && !isPaid,
                color: AppColors.warning,
                enabled: isPresent,
                onTap: () => _setPaid(key, false),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 52,
                child: !isPresent
                    ? const Text(
                        'No Fee',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.sessionData;
    final dateText = _formatDate(session['date'] ?? session['sessionDate']);
    final start = _formatTime(session['startTime']);
    final end = _formatTime(session['endTime']);
    final timeText = (start == 'N/A' && end == 'N/A') ? 'N/A' : '$start - $end';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Session Attendance & Fees'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<dynamic>>(
          future: _studentsFuture,
          builder: (context, snapshot) {
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting;
            final hasError = snapshot.hasError;
            final enrollments = snapshot.data ?? [];
            final students = <Map<String, dynamic>>[];

            for (final enrollment in enrollments) {
              final student = _getStudentData(enrollment);
              if (student != null) students.add(student);
            }

            // Initialize defaults for newly loaded students (UI state only)
            for (var i = 0; i < students.length; i++) {
              final key = _studentKey(students[i], i);
              _attendanceByStudentId.putIfAbsent(key, () => false);
              _paidByStudentId.putIfAbsent(key, () => false);
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                          widget.classData.className,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${widget.classData.classId} â€¢ ${widget.classData.grade}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildInfoChip(Icons.calendar_today_outlined, dateText),
                            _buildInfoChip(Icons.access_time, timeText),
                            _buildInfoChip(
                              Icons.payments_outlined,
                              'Daily Fee: Rs. ${widget.classData.dailyFee.toStringAsFixed(2)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Students (Attendance & Fees)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${students.length} students',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (hasError)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.warning,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Failed to load students.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  )
                else if (students.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No students enrolled in this class.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                else
                  ...List.generate(students.length, (index) {
                    return _buildStudentRow(
                      student: students[index],
                      index: index,
                    );
                  }),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showUiOnlyMessage('Saved'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Save'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showUiOnlyMessage('Marked & Saved'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.classes,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Mark & Save'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'UI only: attendance and fee selections are not saved yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RadioOption extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _RadioOption({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = enabled ? color : AppColors.textSecondary;
    final labelColor = !enabled
        ? AppColors.textSecondary.withOpacity(0.7)
        : (selected ? color : AppColors.textPrimary);

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? effectiveColor
                      : (enabled
                          ? AppColors.textSecondary.withOpacity(0.6)
                          : AppColors.border),
                  width: 1.8,
                ),
                color: Colors.white,
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: effectiveColor,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}



