import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/dashboard_stat_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Welcome section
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

              // Dashboard statistics
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 150,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: const [

                  // Total classes
                  DashboardStatCard(
                    title: 'Total Classes',
                    value: '06',
                    icon: Icons.menu_book_rounded,
                    color: AppColors.primary,
                  ),

                  // Total students
                  DashboardStatCard(
                    title: 'Total Students',
                    value: '120',
                    icon: Icons.people_rounded,
                    color: AppColors.secondary,
                  ),

                  // Today's lectures
                  DashboardStatCard(
                    title: "Today's Lectures",
                    value: '04',
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.warning,
                  ),

                  // Attendance
                  DashboardStatCard(
                    title: 'Attendance',
                    value: '92%',
                    icon: Icons.fact_check_rounded,
                    color: AppColors.success,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}