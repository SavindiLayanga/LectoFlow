import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/database/database_helper.dart';
import '../../models/class_model.dart';
import '../../services/attendance_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/fee_service.dart';
import '../../widgets/app_message.dart';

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
  final AttendanceService _attendanceService = AttendanceService();
  final FeeService _feeService = FeeService();

  late Future<List<dynamic>> _studentsFuture;

  // Local state (loaded from DB / remote). Keyed by student Mongo _id.
  final Map<String, bool> _attendanceByStudentId = {}; // true=Present
  final Map<String, bool> _paidByStudentId = {}; // true=Paid (only meaningful when present)
  final Set<String> _attendanceSelected = {}; // tracks explicit selection/loaded record
  bool _isSaving = false;
  String? _loadNote;

  @override
  void initState() {
    super.initState();
    _studentsFuture = _loadStudents();
  }

  String? get _classMongoId => widget.classData.mongoId;
  String? get _sessionId => widget.sessionData['_id']?.toString();
  String get _sessionDate =>
      (widget.sessionData['date'] ?? widget.sessionData['sessionDate'] ?? '').toString();

  Future<List<dynamic>> _loadStudents() async {
    final classMongoId = _classMongoId;
    if (classMongoId == null || classMongoId.isEmpty) {
      throw Exception('Class ID not found.');
    }
    final enrollments = await _enrollmentService.getEnrollmentsByClass(classMongoId);

    // Load saved attendance/fees (local-first, then remote merge without overwriting unsynced)
    final sessionId = _sessionId;
    if (sessionId != null && sessionId.isNotEmpty && _sessionDate.isNotEmpty) {
      try {
        // Try syncing any pending local records first (best-effort)
        await _attendanceService.syncPendingForSession(
          classMongoId: classMongoId,
          sessionId: sessionId,
          sessionDate: _sessionDate,
        );
        await _feeService.syncPendingForSession(
          classMongoId: classMongoId,
          sessionId: sessionId,
          sessionDate: _sessionDate,
        );

        final attendanceMap = await _attendanceService.getAttendanceMap(
          classMongoId: classMongoId,
          sessionId: sessionId,
          sessionDate: _sessionDate,
        );
        final feeMap = await _feeService.getFeeMap(
          classMongoId: classMongoId,
          sessionId: sessionId,
          sessionDate: _sessionDate,
        );

        _attendanceByStudentId.clear();
        _paidByStudentId.clear();
        _attendanceSelected.clear();

        for (final entry in attendanceMap.entries) {
          _attendanceByStudentId[entry.key] = entry.value == 'Present';
          _attendanceSelected.add(entry.key);
        }
        for (final entry in feeMap.entries) {
          final key = entry.key;
          final isAbsent = _attendanceByStudentId[key] == false && _attendanceSelected.contains(key);
          if (isAbsent) {
            // Business rule: absent => no fee. Ignore stale fee record.
            continue;
          }
          // Fee record exists => present/chargeable; paid status from record
          _paidByStudentId[key] = (entry.value['status']?.toString() == 'Paid');
          // If fee exists but attendance missing locally, treat as Present for UI consistency
          _attendanceByStudentId.putIfAbsent(key, () => true);
          _attendanceSelected.add(key);
        }
        _loadNote = null;
      } catch (e) {
        _loadNote = 'Showing saved local data (sync pending).';
        debugPrint('Session attendance load note: $e');
      }
    } else {
      _loadNote = 'Session ID missing; records will be saved locally only.';
    }

    return enrollments;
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
      _attendanceSelected.add(key);
      if (!isPresent) {
        // Absent => no fee, cannot be marked paid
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

  Future<void> _saveAll({required bool markAction}) async {
    final classMongoId = _classMongoId;
    final sessionId = _sessionId;
    if (classMongoId == null || classMongoId.isEmpty) {
      _showMessage('Class ID not found. Cannot save.', isError: true);
      return;
    }
    if (_sessionDate.isEmpty) {
      _showMessage('Session date missing. Cannot save.', isError: true);
      return;
    }

    // Only save students that have an explicit attendance selection / loaded record
    final entries = _attendanceByStudentId.entries
        .where((e) => _attendanceSelected.contains(e.key))
        .toList();
    if (entries.isEmpty) {
      _showMessage('No attendance selections to save.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      for (final entry in entries) {
        final studentMongoId = entry.key;
        final isPresent = entry.value;
        final status = isPresent ? 'Present' : 'Absent';

        await _attendanceService.saveAttendance(
          studentMongoId: studentMongoId,
          classMongoId: classMongoId,
          sessionId: sessionId ?? '',
          sessionDate: _sessionDate,
          status: status,
        );

        if (isPresent) {
          final isPaid = _paidByStudentId[studentMongoId] ?? false;
          await _feeService.saveFee(
            studentMongoId: studentMongoId,
            classMongoId: classMongoId,
            sessionId: sessionId ?? '',
            sessionDate: _sessionDate,
            amount: widget.classData.dailyFee,
            status: isPaid ? 'Paid' : 'Unpaid',
          );
        } else {
          // Absent => no fee charged / not payable
          await _feeService.removeFeeForAbsent(
            studentMongoId: studentMongoId,
            classMongoId: classMongoId,
            sessionId: sessionId ?? '',
            sessionDate: _sessionDate,
          );
        }
      }

      final allSynced = await _isSessionFullySynced(classMongoId, _sessionDate);
      if (sessionId == null || sessionId.isEmpty || !allSynced) {
        _showMessage('Saved locally. Will sync when online.');
      } else {
        _showMessage('Attendance and fees saved successfully.');
      }
      if (mounted) {
        setState(() {
          _studentsFuture = _loadStudents(); // reload to reflect synced/saved state
        });
      }
    } catch (e) {
      _showMessage('Failed to save attendance.', isError: true);
      debugPrint('Save attendance/fees error: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }


  Future<bool> _isSessionFullySynced(String classMongoId, String sessionDate) async {
    try {
      final db = DatabaseHelper.instance;
      // normalize date key same as services
      final dt = DateTime.tryParse(sessionDate);
      final keyDate = dt == null
          ? sessionDate.split('T').first
          : '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      final pendingAttendance = await db.getUnsyncedAttendanceForSession(
        classMongoId: classMongoId,
        sessionDate: keyDate,
      );
      final pendingFees = await db.getUnsyncedFeesForSession(
        classMongoId: classMongoId,
        sessionDate: keyDate,
      );
      return pendingAttendance.isEmpty && pendingFees.isEmpty;
    } catch (_) {
      return false;
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (isError) {
      AppMessage.showError(context, message);
    } else {
      AppMessage.showSuccess(context, message);
    }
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

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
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

    // One parent horizontal layout (no separate Attendance/Payment rows/columns sections).
    // Horizontal scroll prevents wrapping/clipping on narrow screens.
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 140,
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
              const SizedBox(width: 10),
              _RadioOption(
                label: 'Present',
                selected: isPresent,
                color: AppColors.success,
                onTap: () => _setPresent(key, true),
              ),
              const SizedBox(width: 12),
              _RadioOption(
                label: 'Absent',
                selected: isAbsentSelected,
                color: AppColors.error,
                onTap: () => _setPresent(key, false),
              ),
              Container(
                width: 1,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: AppColors.border,
              ),
              _RadioOption(
                label: 'Paid',
                selected: isPresent && isPaid,
                color: AppColors.success,
                enabled: isPresent,
                onTap: () => _setPaid(key, true),
              ),
              const SizedBox(width: 12),
              _RadioOption(
                label: 'Unpaid',
                selected: isPresent && !isPaid,
                color: AppColors.warning,
                enabled: isPresent,
                onTap: () => _setPaid(key, false),
              ),
              if (isAbsentSelected) ...[
                const SizedBox(width: 12),
                const Text(
                  'No Fee',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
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
        backgroundColor: AppColors.timetable,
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

            // Initialize defaults for newly loaded students (do not overwrite loaded values)
            for (var i = 0; i < students.length; i++) {
              final key = _studentKey(students[i], i);
              _attendanceByStudentId.putIfAbsent(key, () => false);
              _paidByStudentId.putIfAbsent(key, () => false);
            }

            final totalStudents = students.length;
            int present = 0;
            int absent = 0;
            double todaysPaidFees = 0;
            double outstandingUnpaid = 0;
            for (var i = 0; i < students.length; i++) {
              final k = _studentKey(students[i], i);
              final isSelected = _attendanceSelected.contains(k);
              final isPresent = _attendanceByStudentId[k] == true;
              if (isSelected && isPresent) {
                present++;
                final paid = _paidByStudentId[k] == true;
                if (paid) {
                  todaysPaidFees += widget.classData.dailyFee;
                } else {
                  outstandingUnpaid += widget.classData.dailyFee;
                }
              } else if (isSelected && !isPresent) {
                absent++;
              }
            }
            final displayAbsent = absent;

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
                          '${widget.classData.classId} • ${widget.classData.grade}',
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildSummaryCard('Total Students', '$totalStudents', Icons.groups_outlined, AppColors.primary),
                    const SizedBox(width: 8),
                    _buildSummaryCard('Present', '$present', Icons.check_circle_outline, AppColors.success),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildSummaryCard('Absent', '$displayAbsent', Icons.cancel_outlined, AppColors.error),
                    const SizedBox(width: 8),
                    _buildSummaryCard(
                      "Today's Fees",
                      'Rs. ${todaysPaidFees.toStringAsFixed(0)}',
                      Icons.payments_outlined,
                      AppColors.classes,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Outstanding (unpaid, present): Rs. ${outstandingUnpaid.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
                if (_loadNote != null) ...[
                  const SizedBox(height: 6),
                  Text(_loadNote!, style: const TextStyle(fontSize: 11, color: AppColors.warning)),
                ],
                const SizedBox(height: 14),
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
                      '$totalStudents students',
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
                        onPressed: _isSaving ? null : () => _saveAll(markAction: false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(_isSaving ? 'Saving...' : 'Save'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : () => _saveAll(markAction: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.timetable,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(_isSaving ? 'Saving...' : 'Mark & Save'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Saved locally first. Syncs to server when online.',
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







