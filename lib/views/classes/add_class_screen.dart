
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

// student dummy data 
  List<String> student = [
    'Kamal Perera',
    'Nimal Silva',
    'Amal Samaranayake',
    'Sunimal Arachchige',
    'Kasun Mihiranga',
  ];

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
    TextEditingController controller,
    {TextInputType keyboardType = TextInputType.text}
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

  Widget buildRow(
    Widget first,
    Widget second,
  ) {
    return Row(
        children: [
            Expanded(child: first),
            const SizedBox(width: 16),
            Expanded(child: second),
        ],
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
              buildField('Class Name', _classNameController),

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

              const SizedBox( height: 20),

              //attendance
              const Text( 
                'Attendance',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                    Expanded(
                        child: RadioListTile<String>(
                            title: const Text('Present'),
                            value: 'Present',
                            groupValue: _attendance,
                            activeColor: AppColors.primary,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (value) {
                                setState(() {
                                    _attendance = value;
                                });
                            },
                        ),
                    ),

                    Expanded(
                        child: RadioListTile<String>(
                            title: const Text('Absent'),
                            value: 'Absent',
                            groupValue: _attendance,
                            activeColor: AppColors.primary,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (value) {
                                setState(() {
                                    _attendance = value;
                                });
                            },
                        ),
                    ),
                ]
              )
            ],
          ),
        ),
      ),
    );
  }
}
