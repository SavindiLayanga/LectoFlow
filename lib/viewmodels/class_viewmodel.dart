import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../models/class_model.dart';
import '../services/class_service.dart';

class ClassViewModel extends ChangeNotifier {
  final ClassService _classService = ClassService();

  List<ClassModel> _classes = [];

  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isOffline = false;

  String? _errorMessage;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _started = false;

  List<ClassModel> get classes => _classes;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  bool get hasPendingSync => _classes.any((c) => c.syncStatus != 'synced');

  /// Start listening for connectivity changes (call once from screen init).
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
        // When internet comes back, try syncing pending changes.
        await syncPending(pullAfter: true);
      }
    });
    // Initial check.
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

  Future<String> getNextClassId() async {
    return await _classService.getNextClassId();
  }

  /// Load local classes first (instant/offline), then sync+refresh when possible.
  Future<void> loadClasses() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1) Local first for immediate UI (offline-friendly).
      _classes = await _classService.getLocalClasses();
      _isLoading = false;
      notifyListeners();

      // 2) Then try sync + pull from server (no error shown if offline).
      await syncPending(pullAfter: true);
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Load classes error: $e');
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
        // Sync pending local changes, then pull/merge remote classes.
        await _classService.getAllClasses();
      } else {
        await _classService.syncPendingClasses();
      }
      _classes = await _classService.getLocalClasses();
      _errorMessage = null;
    } catch (e) {
      // Keep local data visible; API/connectivity failures are handled by sync status.
      debugPrint('Sync pending error: $e');
      _classes = await _classService.getLocalClasses();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> addClass(ClassModel classModel) async {
    try {
      await _classService.addClass(classModel);
      _classes = await _classService.getLocalClasses();
      notifyListeners();
      // addClass already tried online save; connectivity listener handles future retries.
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
      _classes = await _classService.getLocalClasses();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteClass(ClassModel classModel) async {
    try {
      await _classService.deleteClass(classModel);
      _classes = await _classService.getLocalClasses();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Backward-compatible for old callers passing int id.
  Future<bool> deleteClassById(int id) async {
    final match = _classes.where((c) => c.id == id).toList();
    if (match.isEmpty) {
      // try local DB fallback
      try {
        await _classService.deleteClassById(id);
        _classes = await _classService.getLocalClasses();
        notifyListeners();
        return true;
      } catch (e) {
        _errorMessage = e.toString();
        notifyListeners();
        return false;
      }
    }
    return deleteClass(match.first);
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
