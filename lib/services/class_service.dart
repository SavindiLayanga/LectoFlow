import '../core/database/database_helper.dart';
import '../models/class_model.dart';

class ClassService {
    final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

    Future<int> addClass(ClassModel classModel) async {
        return await _databaseHelper.insertClass(
            classModel.toMap(),
        );
    }

    Future<List<ClassModel>> getAllClasses() async {
        final classList = await _databaseHelper.getClasses();

        return classList.map((data){
            return ClassModel.fromMap(data);
        }).toList();
    }

    Future<int> updateClass(ClassModel classModel) async {
        return await _databaseHelper.updateClass(
            classModel.id!,
            classModel.toMap(),
        );
    }

    Future<int> deleteClass(int id) async {
        return await _databaseHelper.deleteClass(id);
    }
}