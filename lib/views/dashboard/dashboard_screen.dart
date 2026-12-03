import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/dashboard_stat_card.dart';
import '../../widgets/quick_action_card.dart';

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

              //quick action cards
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),

            

              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 150,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: const [

                  DashboardStatCard(
                    title: 'Total Classes',
                    value: '06',
                    icon: Icons.menu_book_rounded,
                    color: AppColors.primary,
                  ),

                  DashboardStatCard(
                    title: 'Total Students',
                    value: '120',
                    icon: Icons.people_rounded,
                    color: AppColors.secondary,
                  ),

                  DashboardStatCard(
                    title: "Today's Lectures",
                    value: '04',
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.warning,
                  ),

                  DashboardStatCard(
                    title: 'Attendance',
                    value: '93%',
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