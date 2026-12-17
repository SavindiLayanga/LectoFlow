import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/enrollment_service.dart';
import '../../services/session_service.dart';

class AddSessionScreen extends StatefulWidget {
  final ClassModel classData;

  const AddSessionScreen({
    super.key,
    required this.classData,
  });

  @override
  State<AddSessionScreen> createState() => _AddSessionScreenState();
}

class _AddSessionScreenState extends State<AddSessionScreen> {
  final EnrollmentService _enrollmentService = EnrollmentService();
  final SessionService _sessionService = SessionService();

  late Future<List<dynamic>> _enrollmentFuture;

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _enrollmentFuture = _loadEnrollments();
  }

  Future<List<dynamic>> _loadEnrollments() async {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      throw Exception('Class MongoDB ID not found');
    }

    return _enrollmentService.getEnrollmentsByClass(mongoId);
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected != null) {
      setState(() {
        _selectedDate = selected;
      });
    }
  }

  Future<void> _selectStartTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );

    if (selected != null) {
      setState(() {
        _startTime = selected;
      });
    }
  }

  Future<void> _selectEndTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
    );

    if (selected != null) {
      setState(() {
        _endTime = selected;
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _displayDate(String? date) {
    if (date == null || date.isEmpty) return 'Not scheduled';

    try {
      final parts = date.split('-');
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    } catch (_) {
      return date;
    }
  }

  Future<void> _saveSession() async {
    if (_selectedDate == null ||
        _startTime == null ||
        _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select date and session times'),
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
          content: Text('End time must be after start time'),
        ),
      );
      return;
    }

    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class MongoDB ID not found'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _sessionService.addSession(
        classMongoId: mongoId,
        date: _formatDate(_selectedDate!),
        startTime: _formatTime(_startTime!),
        endTime: _formatTime(_endTime!),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session added successfully'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add session: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final classData = widget.classData;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add Session'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Class Details
            _buildSectionTitle('Class Details'),

            _buildCard(
              children: [
                Text(
                  classData.className,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),

                _buildDetail('Class ID', classData.classId),
                _buildDetail('Grade', classData.grade),
                _buildDetail('Hall Number', classData.hallNumber),
                _buildDetail(
                  'Number of Students',
                  classData.studentsCount.toString(),
                ),
              ],
            ),

            const SizedBox(height: 24),

            _buildSectionTitle('Current Class Schedule'),

            _buildCard(
              children: [
                _buildDetail(
                  'Date',
                  _displayDate(classData.classDate),
                ),
                _buildDetail(
                  'Start Time',
                  classData.startTime ?? 'Not scheduled',
                ),
                _buildDetail(
                  'End Time',
                  classData.endTime ?? 'Not scheduled',
                ),
              ],
            ),

            const SizedBox(height: 24),

            _buildSectionTitle('Enrolled Students'),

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
                  return _buildCard(
                    children: [
                      const Text(
                        'Failed to load enrolled students.',
                        style: TextStyle(color: Colors.red),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _enrollmentFuture = _loadEnrollments();
                          });
                        },
                        child: const Text('Try Again'),
                      ),
                    ],
                  );
                }

                final enrollments = snapshot.data ?? [];

                if (enrollments.isEmpty) {
                  return _buildCard(
                    children: const [
                      Text('No students enrolled in this class.'),
                    ],
                  );
                }

                return _buildCard(
                  children: [
                    ...List.generate(enrollments.length, (index) {
                      final enrollment = enrollments[index];

                      final student = enrollment['studentId'];

                      final studentName =
                          student is Map
                              ? student['studentName']?.toString() ??
                                  'Unknown Student'
                              : 'Unknown Student';

                      final studentId =
                          student is Map
                              ? student['studentId']?.toString() ?? ''
                              : '';

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: AppColors.classes
                              .withOpacity(0.12),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: AppColors.classes,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          studentName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text('Student ID: $studentId'),
                      );
                    }),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            _buildSectionTitle('New Session Schedule'),

            _buildCard(
              children: [
                _buildPickerTile(
                  title: 'Session Date',
                  value: _selectedDate == null
                      ? 'Select Date'
                      : _formatDate(_selectedDate!),
                  icon: Icons.calendar_month,
                  onTap: _selectDate,
                ),

                const Divider(),

                _buildPickerTile(
                  title: 'Start Time',
                  value: _startTime == null
                      ? 'Select Start Time'
                      : _formatTime(_startTime!),
                  icon: Icons.access_time,
                  onTap: _selectStartTime,
                ),

                const Divider(),

                _buildPickerTile(
                  title: 'End Time',
                  value: _endTime == null
                      ? 'Select End Time'
                      : _formatTime(_endTime!),
                  icon: Icons.access_time_filled,
                  onTap: _selectEndTime,
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveSession,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving ? 'Saving...' : 'Save Session',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.classes,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Card(
      color: AppColors.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _buildDetail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPickerTile({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: AppColors.classes,
      ),
      title: Text(title),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}
