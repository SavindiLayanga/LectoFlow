
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../services/enrollment_service.dart';
import 'add_class_screen.dart';
import 'edit_class_screen.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  String searchQuery = '';

  final EnrollmentService _enrollmentService = EnrollmentService();

  final Map<String, Future<List<dynamic>>> _enrollmentFutures = {};

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClassViewModel>().loadClasses();
    });
  }

  Future<List<dynamic>> getClassEnrollments(String? mongoId) {
    if (mongoId == null || mongoId.isEmpty) {
      return Future.value([]);
    }

    return _enrollmentFutures.putIfAbsent(
      mongoId,
      () => _enrollmentService.getEnrollmentsByClass(mongoId),
    );
  }

  Future<void> refreshClasses() async {
    _enrollmentFutures.clear();

    await context.read<ClassViewModel>().loadClasses();

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final classViewModel = context.watch<ClassViewModel>();

    final filteredClasses = classViewModel.classes.where((classItem) {
      return classItem.className.toLowerCase().contains(
            searchQuery.toLowerCase(),
          ) ||
          classItem.classId.toLowerCase().contains(
            searchQuery.toLowerCase(),
          ) ||
          classItem.grade.toLowerCase().contains(
            searchQuery.toLowerCase(),
          );
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Classes',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Here are the classes you are currently teaching.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search classes...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                flex: 1,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddClassScreen(),
                      ),
                    );

                    if (!mounted) return;

                    await refreshClasses();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add New Class',
                    textAlign: TextAlign.center,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.classes,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          if (classViewModel.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            )

          else if (classViewModel.errorMessage != null)
            Center(
              child: Text(
                classViewModel.errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            )

          else if (filteredClasses.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 50,
                      color: AppColors.textSecondary,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      searchQuery.isEmpty
                          ? 'No classes added yet.'
                          : 'No matching classes found.',
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )

          else
            ...filteredClasses.map((classItem) {
              return buildClassCard(classItem);
            }),
        ],
      ),
    );
  }

  // Class status badge
  Widget buildStatusBadge(ClassModel classItem) {
    final status = classItem.classStatus;

    Color statusColor;

    switch (status) {
      case 'Upcoming':
        statusColor = Colors.blue;
        break;

      case 'Ongoing':
        statusColor = Colors.green;
        break;

      case 'Completed':
        statusColor = Colors.grey;
        break;

      case 'Cancelled':
        statusColor = Colors.red;
        break;

      default:
        statusColor = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: statusColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget buildClassCard(ClassModel classItem) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.classes,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    classItem.classId,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              classItem.className,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          buildStatusBadge(classItem),
                        ],
                      ),

                      const SizedBox(height: 3),

                      Text(
                        'Grade: ${classItem.grade} | Hall No: ${classItem.hallNumber}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (classItem.classDate != null &&
                classItem.classDate!.isNotEmpty)
              Row(
                children: [
                  const Icon(
                    Icons.calendar_month,
                    size: 18,
                    color: AppColors.classes,
                  ),

                  const SizedBox(width: 8),

                  Text(
                    'Date: ${classItem.classDate}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 8),

            if ((classItem.startTime != null &&
                    classItem.startTime!.isNotEmpty) ||
                (classItem.endTime != null &&
                    classItem.endTime!.isNotEmpty))
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 18,
                    color: AppColors.classes,
                  ),

                  const SizedBox(width: 8),

                  Text(
                    'Time: ${classItem.startTime ?? '--'} - ${classItem.endTime ?? '--'}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 8),

            Divider(
              color: AppColors.border,
            ),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'No. of Students',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 6),

                      FutureBuilder<List<dynamic>>(
                        future: getClassEnrollments(classItem.mongoId),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Text(
                              'Loading students...',
                              style: TextStyle(fontSize: 12),
                            );
                          }

                          if (snapshot.hasError) {
                            return const Text(
                              'Unable to load students',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                            );
                          }

                          final enrollments = snapshot.data ?? [];

                          final studentNames =
                              enrollments.map((enrollment) {
                            final student = enrollment['studentId'];

                            if (student is Map) {
                              return student['studentName']?.toString() ??
                                  '';
                            }

                            return '';
                          }).where((name) => name.isNotEmpty).toList();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${enrollments.length} Students',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),

                              const SizedBox(height: 6),

                              if (studentNames.isEmpty)
                                const Text(
                                  'No students enrolled yet.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                )
                              else
                                ...studentNames.map(
                                  (name) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.person_outline,
                                          size: 16,
                                          color: AppColors.classes,
                                        ),

                                        const SizedBox(width: 5),

                                        Expanded(
                                          child: Text(
                                            name,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),

                TextButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditClassScreen(
                          classData: classItem,
                        ),
                      ),
                    );

                    if (!mounted) return;

                    await refreshClasses();
                  },
                  child: const Row(
                    children: [
                      Text('View Details'),

                      SizedBox(width: 4),

                      Icon(
                        Icons.chevron_right,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
