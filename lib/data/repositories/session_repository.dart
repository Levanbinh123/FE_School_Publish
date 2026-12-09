import '../models/session/session_model.dart';
import '../models/session/create_session_request.dart';
import '../services/session_service.dart';

class SessionRepository {
  final SessionService service;

  SessionRepository({required this.service});

  // Lấy danh sách Session
  Future<List<SessionModel>> getAllSessions() {
    return service.getAllSessions();
  }

  // Lấy Session theo ID
  Future<SessionModel> getSessionById(int id) {
    return service.getSessionById(id);
  }

  // Thêm Session
  Future<void> addSession(CreateSessionRequest request) {
    return service.addSession(request);
  }

  // Kích hoạt Session
  Future<void> activateSession(int sessionId) {
    return service.activateSession(sessionId);
  }

  // Hoàn thành Session
  Future<void> completeSession(int sessionId) {
    return service.completeSession(sessionId);
  }

  // Đóng năm học
  Future<void> closeAcademicYear(int sessionId) {
    return service.closeAcademicYear(sessionId);
  }
}
