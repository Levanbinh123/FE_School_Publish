import 'package:school_ma/data/models/teacher/teacher_model.dart';
import 'package:school_ma/data/services/teacher_service.dart';

class TeacherRepository {
  final TeacherService _teacherService;

  TeacherRepository({required TeacherService teacherService})
    : _teacherService = teacherService;

  Future<List<TeacherModel>> getTeachers({
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    return await _teacherService.getTeachers(
      pageNumber: pageNumber,
      pageSize: pageSize,
    );
  }

  Future<int> getTeacherCount() async {
    return await _teacherService.getTeacherCount();
  }

  Future<dynamic> addTeacher({
    required String firstName,
    required String lastName,
    required String dob,
    required String dateOfJoin,
    required bool selected,
    required String userName,
    required String passWord,
    required int experience,
    required String email,
    required String qualification,
  }) async {
    return await _teacherService.addTeacher(
      firstName: firstName,
      lastName: lastName,
      dob: dob,
      dateOfJoin: dateOfJoin,
      selected: selected,
      userName: userName,
      passWord: passWord,
      experience: experience,
      email: email,
      qualification: qualification,
    );
  }

  Future<dynamic> addTeachersToSession({
    required int sessionId,
    required List<int> teacherIds,
  }) async {
    return await _teacherService.addTeachersToSession(
      sessionId: sessionId,
      teacherIds: teacherIds,
    );
  }
}
