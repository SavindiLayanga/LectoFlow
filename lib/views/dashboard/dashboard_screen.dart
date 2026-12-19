import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/quick_action_card.dart';
import '../../viewmodels/dashboard_viewmodel.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardViewModel viewModel = DashboardViewModel();

  late Future<String> totalClassesFuture;

  @override
  void initState() {
    super.initState();
    totalClassesFuture = viewModel.getTotalClasses();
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

              // Welcome message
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
                      String classCount = '...';

                      if (snapshot.hasData) {
                        classCount = snapshot.data!;
                      } else if (snapshot.hasError) {
                        classCount = '0';
                      }

                      return DashboardStatCard(
                        title: 'Total Classes',
                        value: classCount,
                        icon: Icons.menu_book_rounded,
                        color: AppColors.classes,
                      );
                    },
                  ),

                  DashboardStatCard(
                    title: 'Total Students',
                    value: viewModel.totalStudents,
                    icon: Icons.people_rounded,
                    color: AppColors.students,
                  ),

                  DashboardStatCard(
                    title: "Today's Lectures",
                    value: viewModel.todayLectures,
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.timetable,
                  ),

                  DashboardStatCard(
                    title: 'Attendance',
                    value: viewModel.attendance,
                    icon: Icons.fact_check_rounded,
                    color: AppColors.attendance,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Quick actions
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
                        onTap: () {},
                      ),
                    ),

                    Expanded(
                      child: QuickActionCard(
                        title: 'Add Student',
                        icon: Icons.person_add_rounded,
                        color: AppColors.students,
                        onTap: () {},
                      ),
                    ),

                    Expanded(
                      child: QuickActionCard(
                        title: 'Attendance',
                        icon: Icons.fact_check_rounded,
                        color: AppColors.attendance,
                        onTap: () {},
                      ),
                    ),

                    Expanded(
                      child: QuickActionCard(
                        title: 'Add Marks',
                        icon: Icons.edit_note_rounded,
                        color: AppColors.marks,
                        onTap: () {},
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
