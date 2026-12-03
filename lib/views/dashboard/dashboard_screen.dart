import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/dashboard_stat_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppColors.background,

        body: const SafeArea(
          child: Center(
          child: Text('LectoFlow Dashboard'),
        ),
      ),
    );
  }
}