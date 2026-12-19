import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/student_model.dart';
import '../../viewmodels/student_viewmodel.dart';
import 'add_student_screen.dart';
import 'edit_student_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<StudentViewModel>();
      vm.startConnectivitySync();
      vm.loadStudents();
    });
  }

  Future<void> addNewStudent() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddStudentScreen()),
    );

    if (!mounted) return;

    if (result == true) {
      await context.read<StudentViewModel>().loadStudents();
    }
  }

  Future<void> editStudent(StudentModel student) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditStudentScreen(studentData: student),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await context.read<StudentViewModel>().loadStudents();
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StudentViewModel>();
    final students = vm.students;

    final filteredStudents = students.where((student) {
      return student.studentName.toLowerCase().contains(searchQuery) ||
          student.studentId.toLowerCase().contains(searchQuery);
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Students',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Manage your students and their information.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _buildSyncStatusBanner(vm),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value.toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search students...',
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
                  onPressed: addNewStudent,
                  icon: const Icon(Icons.add),
                  label: const Text(
                    'Add New Student',
                    textAlign: TextAlign.center,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.students,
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
          const SizedBox(height: 24),
          if (vm.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (vm.errorMessage != null && students.isEmpty)
            Center(
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 50, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text('Failed to load students.'),
                  TextButton(
                    onPressed: () {
                      context.read<StudentViewModel>().loadStudents();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (filteredStudents.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 70,
                      color: AppColors.textSecondary.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      students.isEmpty
                          ? 'No Students Found'
                          : 'No Matching Students',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Students will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Column(
              children: filteredStudents.map((student) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 2,
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: AppColors.border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    onTap: () {
                      editStudent(student);
                    },
                    leading: CircleAvatar(
                      backgroundColor: AppColors.students.withOpacity(0.15),
                      child: const Icon(
                        Icons.person,
                        color: AppColors.students,
                      ),
                    ),
                    title: Text(
                      student.studentName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Student ID: ${student.studentId}'),
                          const SizedBox(height: 4),
                          Text(student.phoneNumber),
                          const SizedBox(height: 6),
                          _buildSyncChip(student, vm.isOffline),
                        ],
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildSyncStatusBanner(StudentViewModel vm) {
    final String label;
    final Color color;
    final IconData icon;

    if (vm.isOffline) {
      label = 'Offline mode • student changes will sync when internet returns';
      color = AppColors.textSecondary;
      icon = Icons.cloud_off;
    } else if (vm.isSyncing) {
      label = 'Syncing student changes...';
      color = AppColors.primary;
      icon = Icons.sync;
    } else if (vm.hasPendingSync) {
      label = 'Some student changes are waiting to sync';
      color = AppColors.warning;
      icon = Icons.sync_problem;
    } else {
      label = 'All students synced';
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

  Widget _buildSyncChip(StudentModel student, bool isOffline) {
    final String label;
    final Color color;
    final IconData icon;

    if (student.syncStatus == 'failed') {
      label = 'Sync Failed';
      color = AppColors.error;
      icon = Icons.error_outline;
    } else if (student.syncStatus == 'pending') {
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
}
