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

}