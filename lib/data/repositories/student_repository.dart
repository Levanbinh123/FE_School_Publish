import 'package:school_ma/data/services/student_api_service.dart';

import '../models/student/student_model.dart';
import '../models/student/create_student_request.dart';
import '../models/student/paged_student_model.dart';

class StudentRepository {
  final StudentService service;

  StudentRepository({StudentService? service})
    : service = service ?? StudentService();

  Future<PagedStudentModel> getStudents({
    int pageNumber = 1,
    int pageSize = 10,
    String? search,
  }) {
    return service.getStudents(
      pageNumber: pageNumber,
      pageSize: pageSize,
      search: search,
    );
  }

  Future<StudentModel> getStudentById(int id) {
    return service.getStudentById(id);
  }

  Future<int> getStudentCount() {
    return service.getStudentCount();
  }

  Future<void> addStudent(CreateStudentRequest request) {
    return service.addStudent(request);
  }

  Future<void> updateStudent(int id, CreateStudentRequest request) {
    return service.updateStudent(id, request);
  }

  Future<void> deleteStudent(int id) {
    return service.deleteStudent(id);
  }
}
