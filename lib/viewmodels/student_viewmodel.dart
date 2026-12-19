import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../models/student_model.dart';
import '../services/student_service.dart';

class StudentViewModel extends ChangeNotifier {
  final StudentService _studentService = StudentService();

  List<StudentModel> _students = [];

  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isOffline = false;

  String? _errorMessage;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _started = false;

  List<StudentModel> get students => _students;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  bool get hasPendingSync => _students.any((s) => s.syncStatus != 'synced');

  void startConnectivitySync() {
    if (_started) return;
    _started = true;
    _connectivitySub = Connectivity().onConnectivityChanged.listen((
      results,
    ) async {
      final hasNetwork = results.any((r) => r != ConnectivityResult.none);
      final wasOffline = _isOffline;
      _isOffline = !hasNetwork;
      notifyListeners();
      if (hasNetwork && wasOffline) {
        await syncPending(pullAfter: true);
      }
    });
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      _isOffline = !results.any((r) => r != ConnectivityResult.none);
      notifyListeners();
      if (!_isOffline) {
        await syncPending(pullAfter: true);
      }
    } catch (_) {
      // ignore
    }
  }

  Future<void> loadStudents() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Local first for instant/offline display.
      _students = await _studentService.getLocalStudents();
      _isLoading = false;
      notifyListeners();

      await syncPending(pullAfter: true);
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Load students error: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncPending({bool pullAfter = false}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
    try {
      if (pullAfter) {
        await _studentService.getAllStudents();
      } else {
        await _studentService.syncPendingStudents();
      }
      _students = await _studentService.getLocalStudents();
      _errorMessage = null;
    } catch (e) {
      debugPrint('Sync students error: $e');
      _students = await _studentService.getLocalStudents();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<StudentModel?> addStudent(
    StudentModel student, {
    List<String> classMongoIds = const [],
  }) async {
    try {
      final saved = await _studentService.addStudent(
        student,
        classMongoIds: classMongoIds,
      );
      _students = await _studentService.getLocalStudents();
      notifyListeners();
      return saved;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateStudent(StudentModel student) async {
    try {
      await _studentService.updateStudent(student);
      _students = await _studentService.getLocalStudents();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteStudent(StudentModel student) async {
    try {
      await _studentService.deleteStudent(student);
      _students = await _studentService.getLocalStudents();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
