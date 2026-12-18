import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/enrollment_service.dart';

class ViewClassStudentsScreen extends StatefulWidget {
  final ClassModel classData;

  const ViewClassStudentsScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ViewClassStudentsScreen> createState() =>
      _ViewClassStudentsScreenState();
}

class _ViewClassStudentsScreenState
    extends State<ViewClassStudentsScreen> {
  final EnrollmentService _enrollmentService = EnrollmentService();

  late Future<List<dynamic>> _studentsFuture;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  void _loadStudents() {
    final classMongoId = widget.classData.mongoId;

    if (classMongoId == null || classMongoId.isEmpty) {
      _studentsFuture = Future.error(
        Exception('Class ID not found.'),
      );
      return;
    }

    _studentsFuture =
        _enrollmentService.getEnrollmentsByClass(classMongoId);
  }

  Future<void> _refreshStudents() async {
    setState(() {
      _loadStudents();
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

  Widget _buildStudentCard(dynamic enrollment) {
    final student = _getStudentData(enrollment);

    if (student == null) {
      return const SizedBox.shrink();
    }

    final studentName =
        student['studentName']?.toString() ?? 'Unknown Student';
    final studentId = student['studentId']?.toString() ?? 'N/A';
    final email = student['email']?.toString() ?? '';
    final phoneNumber = student['phoneNumber']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.primary.withOpacity(0.1),
              child: Text(
                studentName.isNotEmpty
                    ? studentName[0].toUpperCase()
                    : 'S',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Student ID: $studentId',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                  if (phoneNumber.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      phoneNumber,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Class Students'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshStudents,
        child: FutureBuilder<List<dynamic>>(
          future: _studentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 150),
                  const Icon(
                    Icons.error_outline,
                    size: 50,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text('Failed to load students.'),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        setState(_loadStudents);
                      },
                      child: const Text('Try Again'),
                    ),
                  ),
                ],
              );
            }

            final enrollments = snapshot.data ?? [];

            final validEnrollments = enrollments
                .where((item) => _getStudentData(item) != null)
                .toList();

            if (validEnrollments.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 150),
                  Icon(
                    Icons.people_outline,
                    size: 60,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 12),
                  Center(
                    child: Text(
                      'No students enrolled in this class.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  widget.classData.className,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Total Students: ${validEnrollments.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 18),
                ...validEnrollments.map(_buildStudentCard),
              ],
            );
          },
        ),
      ),
    );
  }
}
