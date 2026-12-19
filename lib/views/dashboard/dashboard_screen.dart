import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/quick_action_card.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../classes/add_class_screen.dart';
import '../classes/add_session_screen.dart';
import '../classes/classes_screen.dart';
import '../students/add_student_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardViewModel viewModel = DashboardViewModel();

  late Future<String> totalClassesFuture;
  late Future<String> totalStudentsFuture;
  late Future<String> totalSessionsFuture;
  late Future<String> attendanceFuture;

  @override
  void initState() {
    super.initState();

    loadDashboardData();
  }

  void loadDashboardData() {
    totalClassesFuture = viewModel.getTotalClasses();
    totalStudentsFuture = viewModel.getTotalStudents();
    totalSessionsFuture = viewModel.getTotalSessions();
    attendanceFuture = viewModel.getTodayAttendance();
  }

  void refreshDashboard() {
    setState(() {
      loadDashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentDate = viewModel.getCurrentDate();

    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),

                  const SizedBox(width: 8),

                  Text(
                    currentDate,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              const Text(
                'Welcome Back! 👋',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                "Here's your teaching overview for today.",
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 24),

              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 150,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  FutureBuilder<String>(
                    future: totalClassesFuture,
                    builder: (context, snapshot) {
                      return DashboardStatCard(
                        title: 'Total Classes',
                        value: snapshot.data ?? '...',
                        icon: Icons.menu_book_rounded,
                        color: AppColors.classes,
                      );
                    },
                  ),

                  FutureBuilder<String>(
                    future: totalStudentsFuture,
                    builder: (context, snapshot) {
                      return DashboardStatCard(
                        title: 'Total Students',
                        value: snapshot.data ?? '...',
                        icon: Icons.people_rounded,
                        color: AppColors.students,
                      );
                    },
                  ),

                  FutureBuilder<String>(
                    future: totalSessionsFuture,
                    builder: (context, snapshot) {
                      return DashboardStatCard(
                        title: 'Total Sessions',
                        value: snapshot.data ?? '...',
                        icon: Icons.calendar_month_rounded,
                        color: AppColors.timetable,
                      );
                    },
                  ),

                  FutureBuilder<String>(
                    future: attendanceFuture,
                    builder: (context, snapshot) {
                      return DashboardStatCard(
                        title: 'Attendance',
                        value: snapshot.data ?? '...',
                        icon: Icons.how_to_reg_rounded,
                        color: AppColors.success,
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.border,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: QuickActionCard(
                        title: 'Add Class',
                        icon: Icons.library_add_rounded,
                        color: AppColors.classes,
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const AddClassScreen(),
                            ),
                          );

                          if (!mounted) return;

                          if (result == true) {
                            refreshDashboard();
                          }
                        },
                      ),
                    ),

                    Expanded(
                      child: QuickActionCard(
                        title: 'Add Student',
                        icon: Icons.person_add_rounded,
                        color: AppColors.students,
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const AddStudentScreen(),
                            ),
                          );

                          if (!mounted) return;

                          if (result == true) {
                            refreshDashboard();
                          }
                        },
                      ),
                    ),

                    Expanded(
                      child: QuickActionCard(
                        title: 'Add Session',
                        icon: Icons.calendar_today_rounded,
                        color: AppColors.timetable,
                        onTap: () async {
                          final selectedClass =
                              await Navigator.push<ClassModel>(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ClassesScreen(
                                selectionMode: true,
                              ),
                            ),
                          );

                          if (!mounted) return;

                          if (selectedClass == null) return;

                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddSessionScreen(
                                classData: selectedClass,
                              ),
                            ),
                          );

                          if (!mounted) return;

                          if (result == true) {
                            refreshDashboard();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
