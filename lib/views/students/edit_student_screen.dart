
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/student_model.dart';
import '../../models/class_model.dart';
import '../../services/student_service.dart';
import '../../services/enrollment_service.dart';
import '../../viewmodels/class_viewmodel.dart';

class EditStudentScreen extends StatefulWidget {
  final StudentModel studentData;

  const EditStudentScreen({
    super.key,
    required this.studentData,
  });

  @override
  State<EditStudentScreen> createState() =>
      _EditStudentScreenState();
}

class _EditStudentScreenState extends State<EditStudentScreen> {
  final _formKey = GlobalKey<FormState>();

  final StudentService _studentService = StudentService();
  final EnrollmentService _enrollmentService = EnrollmentService();

  late TextEditingController nameController;
  late TextEditingController idController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController addressController;

  late Future<List<dynamic>> enrolledClassesFuture;

  final Set<String> selectedClassIds = {};

  bool isSaving = false;
  bool isDeleting = false;

  @override
  void initState() {
    super.initState();

    nameController =
        TextEditingController(text: widget.studentData.studentName);

    idController =
        TextEditingController(text: widget.studentData.studentId);

    emailController =
        TextEditingController(text: widget.studentData.email);

    phoneController =
        TextEditingController(text: widget.studentData.phoneNumber);

    addressController =
        TextEditingController(text: widget.studentData.address);

    loadEnrolledClasses();

    Future.microtask(() {
      if (mounted) {
        context.read<ClassViewModel>().loadClasses();
      }
    });
  }

  void loadEnrolledClasses() {
    final mongoId = widget.studentData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      enrolledClassesFuture = Future.error(
        Exception('Student MongoDB ID not found.'),
      );
      return;
    }

    enrolledClassesFuture =
        _enrollmentService.getEnrollmentsByStudent(mongoId);
  }

  String? getClassMongoId(dynamic enrollment) {
    if (enrollment is! Map) {
      return null;
    }

    final classValue = enrollment['classId'];

    if (classValue is Map) {
      final id = classValue['_id'] ?? classValue['id'];
      return id?.toString();
    }

    return classValue?.toString();
  }

  Set<String> getEnrolledClassIds(List<dynamic> enrollments) {
    final ids = <String>{};

    for (final enrollment in enrollments) {
      final id = getClassMongoId(enrollment);

      if (id != null && id.isNotEmpty) {
        ids.add(id);
      }
    }

    return ids;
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

  Future<void> updateStudent() async {
    if (!_formKey.currentState!.validate()) {
      final emailError = validateEmail(emailController.text);
      final phoneError = validatePhone(phoneController.text);
      final message = [
        if (emailError != null) emailError,
        if (phoneError != null) phoneError,
      ].join(' ');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isEmpty
                ? 'Please complete the required fields.'
                : message,
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final studentMongoId = widget.studentData.mongoId;

    if (studentMongoId == null || studentMongoId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Student MongoDB ID not found.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final enrollments = await enrolledClassesFuture;
      final enrolledIds = getEnrolledClassIds(enrollments);

      final updatedStudent = StudentModel(
        mongoId: studentMongoId,
        studentName: nameController.text.trim(),
        studentId: idController.text.trim(),
        email: emailController.text.trim(),
        phoneNumber: phoneController.text.trim(),
        address: addressController.text.trim(),
      );

      await _studentService.updateStudent(updatedStudent);

      final newClassIds = selectedClassIds
          .where((id) => !enrolledIds.contains(id))
          .toList();

      for (final classMongoId in newClassIds) {
        await _enrollmentService.addEnrollment(
          studentMongoId,
          classMongoId,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newClassIds.isEmpty
                ? 'Student updated successfully!'
                : 'Student updated and new classes assigned!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating student: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Future<void> confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Student'),
          content: const Text(
            'Are you sure you want to delete this student?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await deleteStudent();
    }
  }

  Future<void> deleteStudent() async {
    final mongoId = widget.studentData.mongoId;

    if (mongoId == null || mongoId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Student MongoDB ID not found.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isDeleting = true;
    });

    try {
      await _studentService.deleteStudent(mongoId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Student deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting student: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isDeleting = false;
        });
      }
    }
  }

  String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter Email';
    }

    final emailRegex = RegExp(
      r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null;
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter Phone Number';
    }

    final phoneRegex = RegExp(r'^07[0-9]{8}$');

    if (!phoneRegex.hasMatch(value.trim())) {
      return 'Enter a valid 10-digit mobile number';
    }

    return null;
  }

  Widget buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    String? Function(String?)? validator,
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
          validator: validator ??
              (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter $label';
                }
                return null;
              },
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildEnrolledClasses() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enrolled Classes',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Classes enrolled by this student.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<dynamic>>(
          future: enrolledClassesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasError) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 35,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Failed to load enrolled classes.',
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            loadEnrolledClasses();
                          });
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final enrollments = snapshot.data ?? [];

            if (enrollments.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.class_outlined,
                          size: 45,
                          color: AppColors.textSecondary.withOpacity(0.6),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No Enrolled Classes',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'This student is not enrolled in any classes.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Column(
              children: enrollments.map((enrollment) {
                if (enrollment is! Map) {
                  return const SizedBox.shrink();
                }

                final classValue = enrollment['classId'];

                if (classValue is! Map) {
                  return const Card(
                    child: ListTile(
                      leading: Icon(Icons.warning_amber),
                      title: Text('Class information unavailable'),
                    ),
                  );
                }

                final classData =
                    Map<String, dynamic>.from(classValue);

                final className =
                    classData['className']?.toString() ?? 'Unnamed Class';
                final classId =
                    classData['classId']?.toString() ?? 'N/A';
                final grade =
                    classData['grade']?.toString() ?? 'N/A';
                final status =
                    enrollment['status']?.toString() ?? 'Unknown';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  AppColors.students.withOpacity(0.15),
                              child: const Icon(
                                Icons.class_,
                                color: AppColors.students,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                className,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: status == 'Active'
                                    ? Colors.green.withOpacity(0.12)
                                    : Colors.orange.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: status == 'Active'
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        buildClassDetail('Class ID', classId),
                        const SizedBox(height: 8),
                        buildClassDetail('Grade', grade),
                      ],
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

  Widget buildAvailableClasses(ClassViewModel classViewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Available Classes',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Select additional classes for this student.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        if (classViewModel.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (classViewModel.errorMessage != null)
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.error_outline,
                color: Colors.red,
              ),
              title: const Text('Failed to load classes'),
              trailing: TextButton(
                onPressed: () {
                  classViewModel.loadClasses();
                },
                child: const Text('Retry'),
              ),
            ),
          )
        else
          FutureBuilder<List<dynamic>>(
            future: enrolledClassesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const Text(
                  'Unable to check existing enrollments.',
                  style: TextStyle(color: Colors.red),
                );
              }

              final enrolledIds =
                  getEnrolledClassIds(snapshot.data ?? []);

              final availableClasses = classViewModel.classes
                  .where((classModel) {
                    final mongoId = classModel.mongoId;

                    return !classModel.isCancelled &&
                        mongoId != null &&
                        mongoId.isNotEmpty &&
                        !enrolledIds.contains(mongoId);
                  })
                  .toList();

              if (availableClasses.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: const Center(
                      child: Text(
                        'No additional classes available.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: availableClasses.map((classModel) {
                    final mongoId = classModel.mongoId!;

                    return CheckboxListTile(
                      value: selectedClassIds.contains(mongoId),
                      activeColor: AppColors.students,
                      controlAffinity:
                          ListTileControlAffinity.leading,
                      title: Text(classModel.className),
                      subtitle: Text(
                        'Class ID: ${classModel.classId}',
                      ),
                      onChanged: isSaving || isDeleting
                          ? null
                          : (value) {
                              setState(() {
                                if (value == true) {
                                  selectedClassIds.add(mongoId);
                                } else {
                                  selectedClassIds.remove(mongoId);
                                }
                              });
                            },
                    );
                  }).toList(),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget buildClassDetail(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final classViewModel = context.watch<ClassViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Edit Student'),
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
                'Update student details.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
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
                hint: 'Student ID',
                controller: idController,
                readOnly: true,
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Email',
                hint: 'Enter email address',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                validator: validateEmail,
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Phone Number',
                hint: 'Enter phone number',
                controller: phoneController,
                keyboardType: TextInputType.phone,
                validator: validatePhone,
              ),
              const SizedBox(height: 18),
              buildTextField(
                label: 'Address',
                hint: 'Enter student address',
                controller: addressController,
                maxLines: 3,
              ),
              const SizedBox(height: 28),
              buildEnrolledClasses(),
              const SizedBox(height: 28),
              buildAvailableClasses(classViewModel),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      isSaving || isDeleting ? null : updateStudent,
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
                  label: Text(
                    isSaving ? 'Updating...' : 'Save Changes',
                  ),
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
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                      isSaving || isDeleting ? null : confirmDelete,
                  icon: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.delete_outline),
                  label: Text(
                    isDeleting ? 'Deleting...' : 'Delete Student',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.red),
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
