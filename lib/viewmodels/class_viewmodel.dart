import 'package:flutter/material.dart';
import '../models/class_model.dart';
import '../services/class_service.dart';

class ClassViewModel extends ChangeNotifier {
  final ClassService _classService = ClassService();

  List<ClassModel> _classes = [];

  bool _isLoading = false;

  String? _errorMessage;

  List<ClassModel> get classes => _classes;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  Future<String> getNextClassId() async {
    try {
      return await _classService.getNextClassId();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> loadClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _classes = await _classService.getAllClasses();

      debugPrint('Loaded classes: ${_classes.length}');
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Load classes error: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addClass(ClassModel classModel) async {
    try {
      await _classService.addClass(classModel);

      await loadClasses();

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();

      return false;
    }
  }

  Future<bool> updateClass(ClassModel classModel) async {
    try {
      await _classService.updateClass(classModel);

      // Update local in-memory item immediately so details screen reflects changes
      // even if the screen is using a passed-in ClassModel instance.
      final index = _classes.indexWhere((c) => c.id == classModel.id);
      if (index != -1) {
        _classes[index] = classModel;
        notifyListeners();
      } else {
        await loadClasses();
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();

      return false;
    }
  }

  Future<bool> deleteClass(int id) async {
    try {
      await _classService.deleteClass(id);

      await loadClasses();

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();

      return false;
    }
  }
}
