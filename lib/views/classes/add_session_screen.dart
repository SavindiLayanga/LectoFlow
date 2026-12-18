import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/enrollment_service.dart';
import '../../services/session_service.dart';

class AddSessionScreen extends StatefulWidget {
  final ClassModel classData;
  final Map<String, dynamic>? sessionData;

  const AddSessionScreen({
    super.key,
    required this.classData,
    this.sessionData,
  });

  @override
  State<AddSessionScreen> createState() => _AddSessionScreenState();
}

class _AddSessionScreenState extends State<AddSessionScreen> {
  final _formKey = GlobalKey<FormState>();

  final EnrollmentService _enrollmentService = EnrollmentService();
  final SessionService _sessionService = SessionService();

  late Future<List<dynamic>> _enrollmentFuture;

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool _isSaving = false;
  bool _isDeleting = false;

  bool get _isEditing => widget.sessionData != null;

  @override
  void initState() {
    super.initState();

    _enrollmentFuture = _loadEnrollments();

    if (_isEditing) {
      _loadSessionData();
    }
  }

  void _loadSessionData() {
    final session = widget.sessionData!;

    try {
      final date = session['date']?.toString();
      final startTime = session['startTime']?.toString();
      final endTime = session['endTime']?.toString();

      if (date != null && date.isNotEmpty) {
        _selectedDate = DateTime.parse(date);
      }

      if (startTime != null && startTime.isNotEmpty) {
        final parts = startTime.split(':');

        _startTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }

      if (endTime != null && endTime.isNotEmpty) {
        final parts = endTime.split(':');

        _endTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (e) {
      debugPrint('Error loading session details: $e');
    }
  }

  Future<List<dynamic>> _loadEnrollments() {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      return Future.error(
        Exception('Class MongoDB ID not found'),
      );
    }

    return _enrollmentService.getEnrollmentsByClass(mongoId);
  }

  Widget buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: value,
          readOnly: true,
          decoration: InputDecoration(
            hintText: label,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildPickerField(
    String label,
    String value,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      color: value.startsWith('Select')
                          ? Colors.grey
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Future<void> selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  Future<void> selectStartTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        _startTime = pickedTime;
      });
    }
  }

  Future<void> selectEndTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        _endTime = pickedTime;
      });
    }
  }

  String formatTimeForDatabase(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> saveSession() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null ||
        _startTime == null ||
        _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select session date and time.'),
        ),
      );
      return;
    }

    final startMinutes =
        _startTime!.hour * 60 + _startTime!.minute;

    final endMinutes =
        _endTime!.hour * 60 + _endTime!.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time.'),
        ),
      );
      return;
    }

    final date = DateFormat('yyyy-MM-dd').format(_selectedDate!);
    final startTime = formatTimeForDatabase(_startTime!);
    final endTime = formatTimeForDatabase(_endTime!);

    setState(() {
      _isSaving = true;
    });

    try {
      if (_isEditing) {
        final sessionId =
            widget.sessionData!['_id']?.toString();

        if (sessionId == null || sessionId.isEmpty) {
          throw Exception('Session ID not found.');
        }

        await _sessionService.updateSession(
          sessionId: sessionId,
          date: date,
          startTime: startTime,
          endTime: endTime,
        );
      } else {
        final mongoId = widget.classData.mongoId;

        if (mongoId == null || mongoId.isEmpty) {
          throw Exception('Class MongoDB ID not found.');
        }

        await _sessionService.addSession(
          classMongoId: mongoId,
          date: date,
          startTime: startTime,
          endTime: endTime,
        );
      }

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save session: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> deleteSession() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Session'),
          content: const Text(
            'Are you sure you want to delete this session? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final sessionId = widget.sessionData?['_id']?.toString();

    if (sessionId == null || sessionId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session ID not found.'),
        ),
      );
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await _sessionService.deleteSession(sessionId);

      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete session: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF059669),
                size: 55,
              ),
              const SizedBox(height: 15),
              Text(
                _isEditing
                    ? 'Session Updated Successfully!'
                    : 'Session Added Successfully!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isEditing
                    ? 'Your session details have been updated.'
                    : 'Your class session has been added successfully.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('OK'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final classData = widget.classData;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Session' : 'Add New Session',
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildSectionTitle('Class Details'),
              const SizedBox(height: 12),

              buildReadOnlyField(
                'Class Name',
                classData.className,
              ),
              const SizedBox(height: 16),

              buildReadOnlyField(
                'Class ID',
                classData.classId,
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: buildReadOnlyField(
                      'Grade',
                      classData.grade,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildReadOnlyField(
                      'Hall Number',
                      classData.hallNumber,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              buildSectionTitle('Session Schedule'),
              const SizedBox(height: 12),

              buildPickerField(
                'Session Date',
                _selectedDate == null
                    ? 'Select Session Date'
                    : DateFormat('dd MMM yyyy')
                        .format(_selectedDate!),
                Icons.calendar_today,
                selectDate,
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: buildPickerField(
                      'Start Time',
                      _startTime == null
                          ? 'Select Start Time'
                          : _startTime!.format(context),
                      Icons.access_time,
                      selectStartTime,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildPickerField(
                      'End Time',
                      _endTime == null
                          ? 'Select End Time'
                          : _endTime!.format(context),
                      Icons.access_time,
                      selectEndTime,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              buildReadOnlyField(
                'Number of Students',
                classData.studentsCount.toString(),
              ),

              const SizedBox(height: 24),

              buildSectionTitle('Enrolled Students'),
              const SizedBox(height: 12),

              FutureBuilder<List<dynamic>>(
                future: _enrollmentFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          const Text('Unable to load students.'),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _enrollmentFuture = _loadEnrollments();
                              });
                            },
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    );
                  }

                  final students = snapshot.data ?? [];

                  if (students.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text('No students enrolled.'),
                    );
                  }

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: List.generate(
                        students.length,
                        (index) {
                          final student =
                              students[index]['studentId'];

                          final name = student is Map
                              ? student['studentName']?.toString() ??
                                  'Unknown Student'
                              : 'Unknown Student';

                          final id = student is Map
                              ? student['studentId']?.toString() ?? ''
                              : '';

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.classes.withOpacity(0.12),
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: AppColors.classes,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Student ID: $id',
                              style: const TextStyle(fontSize: 12),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isSaving || _isDeleting)
                      ? null
                      : saveSession,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.classes,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Save Changes' : 'Save Session',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              if (_isEditing) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: (_isSaving || _isDeleting)
                        ? null
                        : deleteSession,
                    icon: _isDeleting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.red,
                            ),
                          )
                        : const Icon(Icons.delete_outline),
                    label: Text(
                      _isDeleting ? 'Deleting...' : 'Delete Session',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}