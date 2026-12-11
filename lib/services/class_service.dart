import '..core/database/database_helper.dart';
import '../models/class_model.dart';

class ClassService {
    final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

    Future<int> addClass(ClassModel classModel) async {
        return await _databaseHelper.insertClass(
            classModel.toMap(),
        );
    }

    
}