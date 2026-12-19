import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../services/enrollment_service.dart';

import 'add_class_screen.dart';
import 'class_details_screen.dart';

class ClassesScreen extends StatefulWidget {
  final bool selectionMode;

  const ClassesScreen({super.key, this.selectionMode = false});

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
      final vm = context.read<ClassViewModel>();
      vm.startConnectivitySync();
      vm.loadClasses();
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
          classItem.classId.toLowerCase().contains(searchQuery.toLowerCase()) ||
          classItem.grade.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.selectionMode ? 'Select a Class' : 'Classes',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            widget.selectionMode
                ? 'Choose a class to add a new session.'
                : 'Here are the classes you are currently teaching.',
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 12),

          if (!widget.selectionMode) _buildSyncStatusBanner(classViewModel),

          const SizedBox(height: 16),

          if (!widget.selectionMode) ...[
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
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
          ],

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
              return buildClassCard(classItem, classViewModel.isOffline);
            }),
        ],
      ),
    );
  }

  Widget _buildSyncStatusBanner(ClassViewModel vm) {
    final String label;
    final Color color;
    final IconData icon;

    if (vm.isOffline) {
      label = 'Offline mode • changes will sync when internet returns';
      color = AppColors.textSecondary;
      icon = Icons.cloud_off;
    } else if (vm.isSyncing) {
      label = 'Syncing class changes...';
      color = AppColors.primary;
      icon = Icons.sync;
    } else if (vm.hasPendingSync) {
      label = 'Some class changes are waiting to connection';
      color = AppColors.warning;
      icon = Icons.sync_problem;
    } else {
      label = 'All classes synced';
      color = const Color(0xFF059669);
      icon = Icons.cloud_done;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncChip(ClassModel classItem, bool isOffline) {
    final String label;
    final Color color;
    final IconData icon;

    if (classItem.syncStatus == 'failed') {
      label = 'Sync Failed';
      color = AppColors.error;
      icon = Icons.error_outline;
    } else if (classItem.syncStatus == 'pending') {
      label = isOffline ? 'Offline (Waiting to Sync)' : 'Waiting to Sync';
      color = isOffline ? AppColors.textSecondary : AppColors.warning;
      icon = isOffline ? Icons.cloud_off : Icons.schedule;
    } else {
      label = 'Synced';
      color = const Color(0xFF059669);
      icon = Icons.check_circle_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildClassCard(ClassModel classItem, bool isOffline) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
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
                      Text(
                        classItem.className,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        'Grade: ${classItem.grade}',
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

            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerLeft,
              child: _buildSyncChip(classItem, isOffline),
            ),

            const SizedBox(height: 12),

            Divider(color: AppColors.border),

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
                              'Loading...',
                              style: TextStyle(fontSize: 12),
                            );
                          }

                          if (snapshot.hasError) {
                            return const Text(
                              'Unavailable offline',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            );
                          }

                          final enrollments = snapshot.data ?? [];

                          return Text(
                            '${enrollments.length} Students',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                TextButton(
                  onPressed: () async {
                    // Class selection mode
                    if (widget.selectionMode) {
                      Navigator.pop<ClassModel>(context, classItem);
                      return;
                    }

                    // Normal class details navigation
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            ClassDetailsScreen(classData: classItem),
                      ),
                    );

                    if (!mounted) return;

                    await refreshClasses();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.selectionMode ? 'Select Class' : 'View Details',
                      ),

                      const SizedBox(width: 4),

                      Icon(
                        widget.selectionMode
                            ? Icons.check_circle_outline
                            : Icons.chevron_right,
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
