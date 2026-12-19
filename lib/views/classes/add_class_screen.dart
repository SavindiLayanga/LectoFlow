import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../models/class_model.dart';
import '../../viewmodels/class_viewmodel.dart';
import '../../widgets/app_message.dart';

class AddClassScreen extends StatefulWidget {
  const AddClassScreen({super.key});

  @override
  State<AddClassScreen> createState() => _AddClassScreenState();
}

class _AddClassScreenState extends State<AddClassScreen> {
  final _formKey = GlobalKey<FormState>();

  final _classNameController = TextEditingController();
  final _classIdController = TextEditingController();
  final _dailyFeeController = TextEditingController();

  String? _selectedGrade;

  final List<String> grades = List.generate(
    13,
    (index) => 'Grade ${index + 1}',
  );

  bool _isSaving = false;
  bool _isLoadingClassId = true;

  @override
  void initState() {
    super.initState();
    _loadNextClassId();
  }

  Future<void> _loadNextClassId() async {
    try {
      final classId = await context.read<ClassViewModel>().getNextClassId();

      if (!mounted) return;

      setState(() {
        _classIdController.text = classId;
        _isLoadingClassId = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingClassId = false;
      });

      AppMessage.showError(context, 'Failed to load class ID.');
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
            hintText: _isLoadingClassId && readOnly
                ? 'Generating Class ID...'
                : label,
            prefixText: isNumber ? 'Rs. ' : null,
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

  Future<void> saveClass() async {
    if (_isLoadingClassId || _classIdController.text.isEmpty) {
      AppMessage.showError(
        context,
        'Please wait until the Class ID is generated.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final classModel = ClassModel(
      className: _classNameController.text.trim(),
      classId: _classIdController.text.trim(),
      studentsCount: 0,
      grade: _selectedGrade!,
      dailyFee: double.parse(_dailyFeeController.text.trim()),
      hallNumber: '',
      classDate: '',
      startTime: '',
      endTime: '',
    );

    try {
      final success = await context.read<ClassViewModel>().addClass(classModel);

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      if (success) {
        final isOffline = context.read<ClassViewModel>().isOffline;
        final saved = context
            .read<ClassViewModel>()
            .classes
            .where((c) => c.classId == classModel.classId)
            .toList();
        final pending = saved.isNotEmpty && saved.first.syncStatus != 'synced';
        final message = (isOffline || pending)
            ? 'Class saved locally. It will sync when internet is available.'
            : 'Class saved and synced successfully.';
        if (!mounted) return;
        AppMessage.showSuccess(context, message);
        Navigator.pop(context);
      } else {
        AppMessage.showError(
          context,
          context.read<ClassViewModel>().errorMessage ??
              'Failed to save class.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      AppMessage.showError(context, 'Failed to save class.');
    }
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

              buildField('Class ID', _classIdController, readOnly: true),

              const SizedBox(height: 20),

              buildGradeDropdown(),

              const SizedBox(height: 20),

              buildField('Daily Fee', _dailyFeeController, isNumber: true),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : saveClass,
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
