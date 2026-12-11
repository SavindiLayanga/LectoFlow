import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AddClassScreen extends StatefulWidget {
  const AddClassScreen({super.key});

  @override
  State<AddClassScreen> createState() => _AddClassScreenState();
}

class _AddClassScreenState extends State<AddClassScreen> {
  final _formKey = GlobalKey<FormState>();

  final _classNameController = TextEditingController();
  final _classIdController = TextEditingController();
  final _studentsController = TextEditingController();
  final _batchController = TextEditingController();
  final _hallController = TextEditingController();

  // Dummy student list
  List<String> students = [
    'Kamal Perera',
    'Nimal Silva',
    'Amal Fernando',
    'Sahan Jayasuriya',
    'Kasun Bandara',
  ];

  // Individual attendance for each student
  Map<String, String?> attendanceMap = {};

  @override
  void dispose() {
    _classNameController.dispose();
    _classIdController.dispose();
    _studentsController.dispose();
    _batchController.dispose();
    _hallController.dispose();
    super.dispose();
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
            return null;
          },
        ),
      ],
    );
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

  // success message
  void showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: Color(0xFF059669),
                size: 55,
              ),

              const SizedBox(height: 15),

              const Text(
                'Class Added Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'Your class has been added successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('OK'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text('Add New Class'),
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
              // Class Name
              buildField(
                'Class Name',
                _classNameController,
              ),

              const SizedBox(height: 20),

              // Class ID and No of Students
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

              // Batch Number and Hall Number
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

              // Student List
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

              // Student Cards
              ...students.map(
                (student) => buildStudentCard(student),
              ),

              const SizedBox(height: 20),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      showSuccessDialog();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.classes,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Save Class',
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
