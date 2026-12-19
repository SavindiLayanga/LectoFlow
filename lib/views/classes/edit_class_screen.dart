import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../services/enrollment_service.dart';

class EditClassScreen extends StatefulWidget {
  final ClassModel classData;

  const EditClassScreen({
    super.key,
    required this.classData,
  });

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  final _formKey = GlobalKey<FormState>();
  final EnrollmentService _enrollmentService = EnrollmentService();

  late TextEditingController _classNameController;
  late TextEditingController _classIdController;
  late TextEditingController _dailyFeeController;

  late Future<List<dynamic>> _enrollmentFuture;

  String? _selectedGrade;

  final List<String> grades = List.generate(
    13,
    (index) => 'Grade ${index + 1}',
  );

  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();

    final mongoId = widget.classData.mongoId;

    _enrollmentFuture = mongoId == null || mongoId.isEmpty
        ? Future.value([])
        : _enrollmentService.getEnrollmentsByClass(mongoId);

    _classNameController = TextEditingController(
      text: widget.classData.className,
    );

    _classIdController = TextEditingController(
      text: widget.classData.classId,
    );

    _dailyFeeController = TextEditingController(
      text: widget.classData.dailyFee.toString(),
    );

    if (grades.contains(widget.classData.grade)) {
      _selectedGrade = widget.classData.grade;
    }
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _classIdController.dispose();
    _dailyFeeController.dispose();
    super.dispose();
  }

  Widget buildField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    bool isReadOnly = false,
    bool isNumber = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          readOnly: isReadOnly,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: label,
            prefixText: isNumber ? 'Rs. ' : null,
            filled: true,
            fillColor: isReadOnly
                ? const Color(0xFFF1F5F9)
                : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Required';
            }

            if (isNumber) {
              final fee = double.tryParse(value.trim());

              if (fee == null || fee < 0) {
                return 'Please enter a valid fee';
              }
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget buildGradeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Grade',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        DropdownButtonFormField<String>(
          value: _selectedGrade,
          hint: const Text('Select Grade'),
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ),
            ),
          ),
          items: grades.map((grade) {
            return DropdownMenuItem<String>(
              value: grade,
              child: Text(grade),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedGrade = value;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select grade';
            }

            return null;
          },
        ),
      ],
    );
  }

  Future<void> updateClass() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final updatedClass = ClassModel(
      id: widget.classData.id,
      mongoId: widget.classData.mongoId,
      className: _classNameController.text.trim(),
      classId: widget.classData.classId,
      studentsCount: widget.classData.studentsCount,
      grade: _selectedGrade!,
      hallNumber: widget.classData.hallNumber,
      classDate: widget.classData.classDate,
      startTime: widget.classData.startTime,
      endTime: widget.classData.endTime,
      dailyFee: double.parse(
        _dailyFeeController.text.trim(),
      ),
      isSynced: widget.classData.isSynced,
    );

    try {
      final success = await context
          .read<ClassViewModel>()
          .updateClass(updatedClass);

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class updated successfully!'),
            backgroundColor: AppColors.success,
          ),
        );

        Navigator.pop(context, updatedClass);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.read<ClassViewModel>().errorMessage ??
                  'Failed to update class.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Delete Class?'),
          content: const Text(
            'Are you sure you want to delete this class? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _isDeleting
                  ? null
                  : () {
                      Navigator.pop(dialogContext);
                      deleteClass();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Future<void> deleteClass() async {
    final id = widget.classData.id;

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class ID not found.'),
        ),
      );

      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      final success = await context
          .read<ClassViewModel>()
          .deleteClass(id);

      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class deleted successfully!'),
            backgroundColor: AppColors.success,
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.read<ClassViewModel>().errorMessage ??
                  'Failed to delete class.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget buildEnrolledStudents() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enrolled Students',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 12),

        FutureBuilder<List<dynamic>>(
          future: _enrollmentFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                ),
              );
            }

            final enrollments = snapshot.data ?? [];

            final students = enrollments
                .map((enrollment) => enrollment['studentId'])
                .where((student) => student is Map)
                .toList();

            if (students.isEmpty) {
              return const Text(
                'No students enrolled in this class yet.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              );
            }

            return Column(
              children: students.map<Widget>((student) {
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: Text(
                      student['studentName']?.toString() ??
                          'Unknown Student',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      'Student ID: ${student['studentId'] ?? '-'}',
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text('Edit Class'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Form(
          key: _formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildField(
                'Class Name',
                _classNameController,
              ),

              const SizedBox(height: 20),

              buildField(
                'Class ID',
                _classIdController,
                isReadOnly: true,
              ),

              const SizedBox(height: 20),

              buildGradeDropdown(),

              const SizedBox(height: 20),

              buildField(
                'Daily Fee',
                _dailyFeeController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isNumber: true,
              ),

              const SizedBox(height: 24),

              buildEnrolledStudents(),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_isSaving || _isDeleting)
                      ? null
                      : updateClass,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.classes,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: (_isSaving || _isDeleting)
                      ? null
                      : confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(
                      color: AppColors.error,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isDeleting
                      ? const CircularProgressIndicator()
                      : const Text(
                          'Delete Class',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
