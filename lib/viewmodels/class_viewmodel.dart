import 'package:flutter/material.dart';
import '../models/class_model.dart';
import '../services/class_service.dart';

class ClassViewModel extends ChangeNotifier {
    final ClassService _classService = ClassService();

    List<ClassModel> _classes = [];

    bool _isLoading = false;

    String? _errorMessage;

    //-----

    List<ClassModel> get classes => _classes;

    bool get isLoading => _isLoading;

    String? get errorMessage => _errorMessage;

    //load all classes
    
    Future<void> loadClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
        _classes = await _classService.getAllClasses();

        debugPrint('Loaded classes: ${_classes.length}');
        debugPrint('Class data: ${_classes.map((e) => e.className).toList()}');
    } catch (e) {
        _errorMessage = e.toString();
        debugPrint('Load classes error: $e');
    }

    _isLoading = false;
    notifyListeners();
    }

    //add class
    Future<bool> addClass(ClassModel classModel) async {
        try{
            await _classService.addClass(classModel);

            await loadClasses();

            return true;
        } catch (e) {
            _errorMessage = e.toString();
            notifyListeners();

            return false;
        }
    }

    //update class 
    Future<bool> updateClass(ClassModel classModel) async {
        try{
            await _classService.updateClass(classModel);

            await loadClasses();

            return true;
        } catch (e) {
            _errorMessage = e.toString();
            notifyListeners();

            return false;
        }
    }

    //delete class 
    Future<bool> deleteClass(int id) async {
        try{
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
