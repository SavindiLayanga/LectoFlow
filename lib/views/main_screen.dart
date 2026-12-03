import 'package:flutter/material.dart';
import '../widgets/app_bottom_nav.dart';
import 'dashboard/dashboard_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const Center(child: Text('Classes')),
    const Center(child: Text('Students')),
    const Center(child: Text('Timetable')),
    const Center(child: Text('Profile')),
  ];


}