import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/class/class_session_model.dart';
import 'package:school_ma/data/services/class_session_service.dart';

class ClassSessionRepository {
  final ClassSessionService service;

  ClassSessionRepository(this.service);

  Future<List<ClassModel>> getClasses() {
    return service.getClasses();
  }

  Future<List<ClassSessionModel>> getClassSessions(int classId) {
    return service.getClassSessions(classId);
  }

  Future<List<ClassSessionModel>> getAllClassSessions() {
    return service.getAllClassSessions();
  }

  Future<void> createClassSession({
    required int classId,
    required int subjectId,
    required int sessionId,
    int? homeroomTeacherId,
    required bool hasAttendance,
    required int totalSessions,
    required int minStudents,
    required int maxStudents,
    required DateTime start,
    required DateTime end,
  }) {
    return service.createClassSession(
      classId: classId,
      subjectId: subjectId,
      sessionId: sessionId,
      start: start,
      end: end,
      homeroomTeacherId: homeroomTeacherId,
      hasAttendance: hasAttendance,
      totalSessions: totalSessions,
      minStudents: minStudents,
      maxStudents: maxStudents,
    );
  }
}
