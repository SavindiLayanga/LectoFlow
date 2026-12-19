import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../models/student_model.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../viewmodels/student_viewmodel.dart';
import '../../widgets/app_message.dart';

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key});

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController idController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  final List<ClassModel> selectedClasses = [];

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      if (mounted) {
        context.read<ClassViewModel>().loadClasses();
      }
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    idController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();

    super.dispose();
  }

  Future<void> saveStudent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Collect class Mongo IDs for enrollment (best-effort after student is synced/created online).
    final classMongoIds = <String>[];
    for (var classModel in selectedClasses) {
      final mongoId = classModel.mongoId;
      if (mongoId != null && mongoId.isNotEmpty) {
        classMongoIds.add(mongoId);
      }
    }

    final hasUnsyncedSelectedClass = selectedClasses.any(
      (c) => c.mongoId == null || c.mongoId!.isEmpty,
    );

    setState(() {
      isSaving = true;
    });

    try {
      final student = StudentModel(
        studentName: nameController.text.trim(),
        studentId:
            '', // generated on server when synced; local record can be pending
        email: emailController.text.trim(),
        phoneNumber: phoneController.text.trim(),
        address: addressController.text.trim(),
      );

      final saved = await context.read<StudentViewModel>().addStudent(
        student,
        classMongoIds: classMongoIds,
      );

      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      if (saved == null) {
        AppMessage.showError(
          context,
          context.read<StudentViewModel>().errorMessage ??
              'Failed to save student.',
        );
        return;
      }

      final isOffline = context.read<StudentViewModel>().isOffline;
      final pending = saved.syncStatus != 'synced' || saved.mongoId == null;

      String message;
      if (pending || isOffline) {
        if (selectedClasses.isNotEmpty) {
          message = 'Student saved locally. It will sync when internet is available. Class assignment can be completed after sync.';
        } else {
          message =
              'Student saved locally. It will sync when internet is available.';
        }
      } else {
        if (hasUnsyncedSelectedClass) {
          message = 'Student saved and synced. Some selected classes were not synced yet, so assign them after class sync.';
        } else {
          message = 'Student saved successfully.';
        }
      }

      if (!mounted) return;
      AppMessage.showSuccess(context, message);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      AppMessage.showError(context, 'Failed to save student.');
    }
  }

  Widget buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          readOnly: readOnly,
          validator:
              validator ??
              (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter $label';
                }

                return null;
              },
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final classViewModel = context.watch<ClassViewModel>();

    final availableClasses = classViewModel.classes
        .where((classModel) => !classModel.isCancelled)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add New Student'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Student Information',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter student details and select classes.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              buildTextField(
                label: 'Student Name',
                hint: 'Enter student name',
                controller: nameController,
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Student ID',
                hint: 'Generated automatically when saved',
                controller: idController,
                readOnly: true,
                validator: (_) => null,
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Email',
                hint: 'Enter email address',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter Email';
                  }

                  final emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$');

                  if (!emailRegex.hasMatch(value.trim())) {
                    return 'Please enter a valid email address';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Phone Number',
                hint: 'Enter phone number',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter Phone Number';
                  }

                  final phoneRegex = RegExp(r'^07[0-9]{8}$');

                  if (!phoneRegex.hasMatch(value.trim())) {
                    return 'Enter a valid 10-digit mobile number';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Address',
                hint: 'Enter student address',
                controller: addressController,
                maxLines: 3,
              ),
              const SizedBox(height: 24),
              const Text(
                'Select Classes',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'You can select more than one class.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              if (classViewModel.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (availableClasses.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No available classes found.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: availableClasses.map((classModel) {
                      final isSelected = selectedClasses.any(
                        (item) => item.id == classModel.id,
                      );

                      return CheckboxListTile(
                        value: isSelected,
                        activeColor: AppColors.students,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(classModel.className),
                        subtitle: Text('Class ID: ${classModel.classId}'),
                        onChanged: isSaving
                            ? null
                            : (value) {
                                setState(() {
                                  if (value == true) {
                                    selectedClasses.add(classModel);
                                  } else {
                                    selectedClasses.removeWhere(
                                      (item) => item.id == classModel.id,
                                    );
                                  }
                                });
                              },
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : saveStudent,
                  icon: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(isSaving ? 'Saving...' : 'Save Student'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.students,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
