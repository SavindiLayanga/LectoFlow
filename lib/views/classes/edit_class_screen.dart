import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/class_model.drt';
import '../../viewmodels/class_viewmodel.dart';

class EditClassScreen extends StatefulWidget {
    final ClassModel classDate;

    const EditClassScreen({
        super.key,
        required this.classDate,
    });

    @override
    State<EditClassScreen> createState() => _EditClassScreenState();
}

class _EditClassScreenState extends State<EditClassScreen> {
    final _formKey = GlobalKey<FormState>();

  late TextEditingController _classNameController;
  late TextEditingController _classIdController;
  late TextEditingController _studentsController;
  late TextEditingController _batchController;
  late TextEditingController _hallController;

  bool _isSaving = false;
  bool _isDeleting = false;

  // Student list
  List<String> students = [
    'Kamal Perera',
    'Nimal Silva',
    'Amal Fernando',
    'Sahan Jayasuriya',
    'Kasun Bandara',
  ];

   Map<String, String?> attendanceMap = {};

   @override
  void initState() {
    super.initState();

    _classNameController = TextEditingController(
      text: widget.classData.className,
    );

    _classIdController = TextEditingController(
      text: widget.classData.classId,
    );

    _studentsController = TextEditingController(
      text: widget.classData.studentsCount.toString(),
    );

    _batchController = TextEditingController(
      text: widget.classData.batchNumber,
    );

    _hallController = TextEditingController(
      text: widget.classData.hallNumber,
    );
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _classIdController.dispose();
    _studentsController.dispose();
    _batchController.dispose();
    _hallController.dispose();
    super.dispose();
  }

  // Input field
  Widget buildField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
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
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: label,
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
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Required';
            }

            if (keyboardType == TextInputType.number) {
              if (int.tryParse(value.trim()) == null ||
                  int.parse(value.trim()) <= 0) {
                return 'Enter valid number';
              }
            }

            return null;
          },
        ),
      ],
    );
  }

  // Student card
  Widget buildStudentCard(String student) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                student,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Radio<String>(
              value: 'Present',
              groupValue: attendanceMap[student],
              activeColor: AppColors.success,
              visualDensity: VisualDensity.compact,
              onChanged: (value) {
                setState(() {
                  attendanceMap[student] = value;
                });
              },
            ),
            const Text('P'),
            Radio<String>(
              value: 'Absent',
              groupValue: attendanceMap[student],
              activeColor: AppColors.error,
              visualDensity: VisualDensity.compact,
              onChanged: (value) {
                setState(() {
                  attendanceMap[student] = value;
                });
              },
            ),
            const Text('A'),
          ],
        ),
      ),
    );
  }

  // Update class
  Future<void> updateClass() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final updatedClass = ClassModel(
      id: widget.classData.id,
      className: _classNameController.text.trim(),
      classId: _classIdController.text.trim(),
      studentsCount: int.parse(
        _studentsController.text.trim(),
      ),
      batchNumber: _batchController.text.trim(),
      hallNumber: _hallController.text.trim(),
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
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class updated successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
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

  // Delete confirmation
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

  // Delete class from database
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
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class deleted successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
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

                children: [
                  Expanded(
                    child: buildField(
                      'Class ID',
                      _classIdController,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildField(
                      'No of Students',
                      _studentsController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: buildField(
                      'Batch Number',
                      _batchController,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildField(
                      'Hall Number',
                      _hallController,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              const Text(
                'Student List',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              const Text(
                'Mark attendance for each student',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 12),

              ...students.map(
                (student) => buildStudentCard(student),
              ),

              const SizedBox(height: 24),

              // Save Changes Button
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

                        const SizedBox(height: 12),

              // Delete Class Button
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
                ),
              ),


            ]
          )
        )
    )
  }

}