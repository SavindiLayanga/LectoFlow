import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/enrollment_service.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../widgets/app_message.dart';

class EditClassScreen extends StatefulWidget {
  final ClassModel classData;

  const EditClassScreen({super.key, required this.classData});

  @override
  State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _classNameController;
  late TextEditingController _classIdController;
  late TextEditingController _dailyFeeController;

  final EnrollmentService _enrollmentService = EnrollmentService();

  String? _selectedGrade;
  late Future<List<dynamic>> _studentsFuture;

  final List<String> grades = List.generate(
    13,
    (index) => 'Grade ${index + 1}',
  );

  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();

    _classNameController = TextEditingController(
      text: widget.classData.className,
    );

    _classIdController = TextEditingController(text: widget.classData.classId);

    _dailyFeeController = TextEditingController(
      text: widget.classData.dailyFee.toStringAsFixed(0),
    );

    _selectedGrade = widget.classData.grade;

    _studentsFuture = _loadStudents();
  }

  Future<List<dynamic>> _loadStudents() {
    final mongoId = widget.classData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      return Future.value([]);
    }

    return _enrollmentService.getEnrollmentsByClass(mongoId);
  }

  Future<void> _refreshStudents() async {
    setState(() {
      _studentsFuture = _loadStudents();
    });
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
    bool isNumber = false,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: InputDecoration(
            hintText: label,
            prefixText: isNumber ? 'Rs. ' : null,
            filled: true,
            fillColor: readOnly ? const Color(0xFFF8FAFC) : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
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
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
          items: grades.map((grade) {
            return DropdownMenuItem<String>(value: grade, child: Text(grade));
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

  Future<void> saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final updatedClass = widget.classData.copyWith(
      className: _classNameController.text.trim(),
      classId: _classIdController.text.trim(),
      grade: _selectedGrade,
      dailyFee: double.parse(_dailyFeeController.text.trim()),
    );

    try {
      final success = await context.read<ClassViewModel>().updateClass(
        updatedClass,
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      if (success) {
        final vm = context.read<ClassViewModel>();
        final latest = vm.classes
            .where((c) => c.id == updatedClass.id)
            .toList();
        final pending =
            latest.isNotEmpty && latest.first.syncStatus != 'synced';
        final message = (vm.isOffline || pending)
            ? 'Class updated locally. It will sync when internet is available.'
            : 'Class updated and synced successfully.';
        AppMessage.showSuccess(context, message);
        Navigator.pop(context, updatedClass);
      } else {
        AppMessage.showError(
          context,
          context.read<ClassViewModel>().errorMessage ??
              'Failed to update class.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      AppMessage.showError(context, 'Failed to update class.');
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
    if (widget.classData.id == null) {
      AppMessage.showError(context, 'Class ID not found.');
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      final success = await context.read<ClassViewModel>().deleteClass(
        widget.classData,
      );

      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      if (success) {
        final vm = context.read<ClassViewModel>();
        final stillThere = vm.classes.any((c) => c.id == widget.classData.id);
        final message = (vm.isOffline || stillThere)
            ? 'Class deleted locally. It will sync when internet is available.'
            : 'Class deleted and synced successfully.';
        AppMessage.showSuccess(context, message);
        Navigator.pop(context, true);
      } else {
        AppMessage.showError(
          context,
          context.read<ClassViewModel>().errorMessage ??
              'Failed to delete class.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isDeleting = false;
      });

      AppMessage.showError(context, 'Failed to delete class.');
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
        const SizedBox(height: 10),
        FutureBuilder<List<dynamic>>(
          future: _studentsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Unable to load enrolled students.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _refreshStudents,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              );
            }

            final enrollments = snapshot.data ?? [];

            if (enrollments.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Text(
                  'No students enrolled in this class.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              );
            }

            final students = enrollments
                .map((enrollment) => enrollment['studentId'])
                .whereType<Map>()
                .toList();

            return Column(
              children: students.map((student) {
                final name =
                    student['studentName']?.toString() ?? 'Unknown Student';
                final studentId = student['studentId']?.toString() ?? 'N/A';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withOpacity(0.12),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : 'S',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              studentId,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
              buildField('Class Name', _classNameController),
              const SizedBox(height: 20),
              buildField('Class ID', _classIdController, readOnly: true),
              const SizedBox(height: 20),
              buildGradeDropdown(),
              const SizedBox(height: 20),
              buildField('Daily Fee', _dailyFeeController, isNumber: true),
              const SizedBox(height: 24),
              buildEnrolledStudents(),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : saveChanges,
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
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: (_isSaving || _isDeleting) ? null : confirmDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isDeleting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.error,
                          ),
                        )
                      : const Text(
                          'Delete Class',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
