import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/app_header.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppColors.background,
        appBar: const AppHeader(),

        body: const SafeArea(
          child: Center(
          child: Text('LectoFlow Dashboard'),
        ),
      ),
    );
  }
}