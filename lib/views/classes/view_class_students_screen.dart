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
  final EnrollmentService _enrollmentService =
      EnrollmentService();

  late Future<List<dynamic>> _studentsFuture;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  void _loadStudents() {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      _studentsFuture = Future.error(
        Exception('Class MongoDB ID not found.'),
      );
      return;
    }

    _studentsFuture =
        _enrollmentService.getEnrollmentsByClass(mongoId);
  }

  void _refreshStudents() {
    setState(() {
      _loadStudents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text('Class Students'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _refreshStudents,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Students',
          ),
        ],
      ),

      body: FutureBuilder<List<dynamic>>(
        future: _studentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 45,
                  ),
                  const SizedBox(height: 10),
                  const Text('Unable to load students.'),
                  TextButton.icon(
                    onPressed: _refreshStudents,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            );
          }

          final enrollments = snapshot.data ?? [];

          final students = enrollments
              .map((enrollment) => enrollment['studentId'])
              .where((student) => student is Map)
              .toList();

          if (students.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 55,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No students enrolled in this class yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.classData.className,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Class ID: ${widget.classData.classId}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  'Enrolled Students (${students.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 12),

                Expanded(
                  child: ListView.builder(
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final student = students[index];

                      return Card(
                        color: AppColors.surface,
                        elevation: 2,
                        margin: const EdgeInsets.only(
                          bottom: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFEDE9FE),
                            child: Icon(
                              Icons.person_outline,
                              color: AppColors.classes,
                            ),
                          ),
                          title: Text(
                            student['studentName']
                                    ?.toString() ??
                                'Unknown Student',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Student ID: ${student['studentId'] ?? '-'}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
