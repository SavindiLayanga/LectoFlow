import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';
import 'dashboard/dashboard_screen.dart';
import '../widgets/app_header.dart';
import 'classes/classes_screen.dart';
import 'students/students_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const ClassesScreen(),
    const StudentsScreen(),
    const Center(child: Text('Timetable')),
    const Center(child: Text('Profile')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: const AppHeader(),

        body: IndexedStack(
            index: _currentIndex,
            children: _screens,
        ),
        
        bottomNavigationBar: AppBottomNav(
            currentIndex: _currentIndex,
            onTap: (index) {
             setState(() {
                _currentIndex = index;
             });
            },
        ),
    );
  }
}