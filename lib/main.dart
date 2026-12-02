import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'views/dashboard/dashboard_screen.dart';

void main() {
  WidgetFlutterBinding.ensureInitialized();
  runApp(const LectoFlowAppp());
}

class LectoFlowApp extends StatelessWidget {
  const LectoFlowApp ({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LectoFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const DashboardScreen(),
    );
  }
}