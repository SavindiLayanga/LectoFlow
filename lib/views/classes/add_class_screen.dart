import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AddClassScreen extends StatelessWidget {
  const AddClassScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.Background,
      appBar: AppBar(
        title: const Text('Add New Class'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: const Center(
        child: Text(
          'Add New Class Details',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
