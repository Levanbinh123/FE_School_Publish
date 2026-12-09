import 'package:school_ma/data/models/class/class_model.dart';

import '../services/class_service.dart';

class ClassRepository {
  final ClassService _classService;

  ClassRepository({required ClassService classService})
    : _classService = classService;

  Future<List<ClassModel>> getClasses() {
    return _classService.getClasses();
  }

  Future<ClassModel> getClassById(int id) {
    return _classService.getClassById(id);
  }

  Future<void> addClass(String name) {
    return _classService.addClass(name);
  }

  Future<void> updateClass(int id, String name) {
    return _classService.updateClass(id, name);
  }

  Future<void> deleteClass(int id) {
    return _classService.deleteClass(id);
  }
}
