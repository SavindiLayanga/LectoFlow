import 'package:flutter/material.dart';
import '../widgets/bottom_nav_bar.dart';
import 'dashboard/dashboard_screen.dart';
import '../widgets/app_header.dart';
import 'classes/classes_screen.dart';
import 'students/students_screen.dart';
import 'timetable/timetable_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _showProfile = false;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const ClassesScreen(),
    const StudentsScreen(),
    const TimetableScreen(),
    const Center(child: Text('Profile')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(
        onProfileTap: () {
          setState(() {
            _showProfile = true;
          });
        },
      ),

      body: _showProfile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showProfile = false;
                      });
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: Text('Profile'),
                  ),
                ),
              ],
            )
          : IndexedStack(
              index: _currentIndex,
              children: _screens.take(4).toList(),
            ),

      bottomNavigationBar: _showProfile
          ? null
          : AppBottomNav(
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
