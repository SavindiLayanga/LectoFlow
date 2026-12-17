import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';

import 'edit_class_screen.dart';
import 'add_session_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classData;

  const ClassDetailsScreen({
    super.key,
    required this.classData,
  });

  @override
  State<ClassDetailsScreen> createState() =>
      _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen> {

  @override
  Widget build(BuildContext context) {
    final classData = widget.classData;

    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text('Class Details'),
        backgroundColor: AppColors.classes,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Permanent Class Details
            Card(
              color: AppColors.surface,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),

              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      classData.className,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 16),

                    buildDetail(
                      'Class ID',
                      classData.classId,
                    ),

                    buildDetail(
                      'Grade',
                      classData.grade,
                    ),

                    buildDetail(
                      'Hall Number',
                      classData.hallNumber,
                    ),

                    const SizedBox(height: 8),

                    // Small Edit Button - Right Side
                    Align(
                      alignment: Alignment.centerRight,

                      child: OutlinedButton.icon(
                        onPressed: () async {

                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditClassScreen(
                                classData: classData,
                              ),
                            ),
                          );

                          if (!mounted) return;

                          Navigator.pop(context, true);
                        },

                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 16,
                        ),

                        label: const Text('Edit Class'),

                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.classes,

                          side: BorderSide(
                            color: AppColors.classes,
                            width: 1,
                          ),

                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),

                          minimumSize: Size.zero,

                          tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),

                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Sessions Section
            const Text(
              'Class Sessions',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),

            const SizedBox(height: 12),

            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),

                child: Text(
                  'Sessions will appear here.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Add Session Button
            SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                    onPressed: () async {
                    final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => AddSessionScreen(
                             classData: classData,
                            ),
                        ),
                    );

                    if (result == true && mounted) {
                        setState(() {});
                    }
                 },

                icon: const Icon(Icons.add),
                label: const Text('Add Session'),

                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.classes,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                    ),
                ),
            ),
            ),

          ],
        ),
      ),
    );
  }

  Widget buildDetail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Row(
        children: [

          SizedBox(
            width: 110,

            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),

        ],
      ),
    );
  }
}
