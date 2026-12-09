import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/session/create_session_request.dart';
import '../../data/repositories/session_repository.dart';
import 'session_state.dart';

class SessionCubit extends Cubit<SessionState> {
  final SessionRepository repository;

  SessionCubit({required this.repository}) : super(SessionInitial());

  // Lấy danh sách Session
  Future<void> getAllSessions() async {
    emit(SessionLoading());

    try {
      final sessions = await repository.getAllSessions();
      emit(SessionLoaded(sessions));
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }

  // Lấy Session theo ID
  Future<void> getSessionById(int id) async {
    emit(SessionLoading());

    try {
      final session = await repository.getSessionById(id);
      emit(SessionLoaded([session]));
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }

  // Thêm Session
  Future<void> addSession(CreateSessionRequest request) async {
    try {
      emit(SessionLoading());

      await repository.addSession(request);

      emit(SessionSuccess('Thêm Session thành công'));

      await getAllSessions();
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }

  // Kích hoạt Session
  Future<void> activateSession(int sessionId) async {
    try {
      emit(SessionLoading());

      await repository.activateSession(sessionId);

      emit(SessionSuccess('Kích hoạt Session thành công'));

      await getAllSessions();
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }

  // Hoàn thành Session
  Future<void> completeSession(int sessionId) async {
    try {
      emit(SessionLoading());

      await repository.completeSession(sessionId);

      emit(SessionSuccess('Hoàn thành Session thành công'));

      await getAllSessions();
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }

  // Đóng năm học
  Future<void> closeAcademicYear(int sessionId) async {
    try {
      emit(SessionLoading());

      await repository.closeAcademicYear(sessionId);

      emit(SessionSuccess('Đóng năm học thành công'));

      await getAllSessions();
    } catch (e) {
      emit(SessionError(e.toString()));
    }
  }
}
