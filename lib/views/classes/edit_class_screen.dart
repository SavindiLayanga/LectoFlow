
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../viewmodels/class_viewmodel.dart';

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

  late TextEditingController _classNameController;
  late TextEditingController _classIdController;
  late TextEditingController _studentsController;
  late TextEditingController _hallController;

  String? _selectedGrade;

  final List<String> grades = List.generate(
    13,
    (index) => 'Grade ${index + 1}',
  );

  bool _isSaving = false;
  bool _isDeleting = false;

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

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

    _hallController = TextEditingController(
      text: widget.classData.hallNumber,
    );

    if (grades.contains(widget.classData.grade)) {
      _selectedGrade = widget.classData.grade;
    }

    if (widget.classData.classDate != null) {
      _selectedDate = DateTime.tryParse(
        widget.classData.classDate!,
      );
    }

    if (widget.classData.startTime != null) {
      _startTime = parseTime(widget.classData.startTime!);
    }

    if (widget.classData.endTime != null) {
      _endTime = parseTime(widget.classData.endTime!);
    }
  }

  @override
  void dispose() {
    _classNameController.dispose();
    _classIdController.dispose();
    _studentsController.dispose();
    _hallController.dispose();
    super.dispose();
  }

  TimeOfDay? parseTime(String time) {
    final parts = time.split(':');

    if (parts.length != 2) {
      return null;
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return TimeOfDay(
      hour: hour,
      minute: minute,
    );
  }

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

  Widget buildPickerField(
    String label,
    String value,
    IconData icon,
    VoidCallback onTap,
  ) {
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
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: const Color(0xFFE2E8F0),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  Future<void> selectStartTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        _startTime = pickedTime;
      });
    }
  }

  Future<void> selectEndTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _endTime ?? TimeOfDay.now(),
    );

    if (pickedTime != null) {
      setState(() {
        _endTime = pickedTime;
      });
    }
  }

  String formatTimeForDatabase(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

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

  // Update Class
  Future<void> updateClass() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDate == null ||
        _startTime == null ||
        _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select class date and time.'),
        ),
      );
      return;
    }

    final startMinutes =
        _startTime!.hour * 60 + _startTime!.minute;

    final endMinutes =
        _endTime!.hour * 60 + _endTime!.minute;

    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final updatedClass = ClassModel(
      id: widget.classData.id,
      mongoId: widget.classData.mongoId,
      className: _classNameController.text.trim(),
      classId: _classIdController.text.trim(),
      studentsCount: int.parse(
        _studentsController.text.trim(),
      ),
      grade: _selectedGrade!,
      hallNumber: _hallController.text.trim(),
      classDate: DateFormat('yyyy-MM-dd').format(_selectedDate!),
      startTime: formatTimeForDatabase(_startTime!),
      endTime: formatTimeForDatabase(_endTime!),
      dailyFee: widget.classData.dailyFee,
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

        Navigator.pop(context);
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

              Row(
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
                    child: buildGradeDropdown(),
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
                'Class Schedule',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              buildPickerField(
                'Class Date',
                _selectedDate == null
                    ? 'Select Class Date'
                    : DateFormat('dd MMM yyyy')
                        .format(_selectedDate!),
                Icons.calendar_today,
                selectDate,
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: buildPickerField(
                      'Start Time',
                      _startTime == null
                          ? 'Select Start Time'
                          : _startTime!.format(context),
                      Icons.access_time,
                      selectStartTime,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: buildPickerField(
                      'End Time',
                      _endTime == null
                          ? 'Select End Time'
                          : _endTime!.format(context),
                      Icons.access_time,
                      selectEndTime,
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

              // Save Button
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

              // Delete Button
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
