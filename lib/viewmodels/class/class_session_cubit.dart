import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/class/class_session_model.dart';

import 'package:school_ma/data/repositories/class_session_repository.dart';

import 'class_session_state.dart';

class ClassSessionCubit extends Cubit<ClassSessionState> {
  final ClassSessionRepository repository;

  List<ClassModel> _classes = [];
  List<ClassSessionModel> _sessions = [];
  int? _selectedClassId;

  ClassSessionCubit(this.repository) : super(const ClassSessionInitial());

  Future<void> loadInitial({int? classId}) async {
    emit(const ClassSessionLoading());

    try {
      _classes = await repository.getClasses();

      if (_classes.isEmpty) {
        _sessions = [];
        _selectedClassId = null;

        emit(
          const ClassSessionLoaded(
            classes: [],
            sessions: [],
            selectedClassId: null,
          ),
        );
        return;
      }

      final requestedClassExists =
          classId != null && _classes.any((item) => item.id == classId);

      final previousClassExists =
          _selectedClassId != null &&
          _classes.any((item) => item.id == _selectedClassId);

      if (requestedClassExists) {
        _selectedClassId = classId;
      } else if (previousClassExists) {
        // Giữ lớp đang chọn khi tải lại.
      } else {
        _selectedClassId = _classes.first.id;
      }

      await _loadSessionsForSelectedClass();

      emit(
        ClassSessionLoaded(
          classes: List.unmodifiable(_classes),
          sessions: List.unmodifiable(_sessions),
          selectedClassId: _selectedClassId,
        ),
      );
    } catch (e) {
      emit(ClassSessionError(_message(e)));
    }
  }

  Future<void> selectClass(int classId) async {
    if (!_classes.any((item) => item.id == classId)) return;

    _selectedClassId = classId;
    emit(const ClassSessionLoading());

    try {
      await _loadSessionsForSelectedClass();

      emit(
        ClassSessionLoaded(
          classes: List.unmodifiable(_classes),
          sessions: List.unmodifiable(_sessions),
          selectedClassId: _selectedClassId,
        ),
      );
    } catch (e) {
      emit(ClassSessionError(_message(e)));
    }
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
  }) async {
    emit(const ClassSessionActionLoading());

    try {
      await repository.createClassSession(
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

      // Sau khi tạo thành công, chọn lớp vừa tạo lớp học phần.
      _selectedClassId = classId;

      _classes = await repository.getClasses();

      if (_classes.isNotEmpty &&
          !_classes.any((item) => item.id == _selectedClassId)) {
        _selectedClassId = _classes.first.id;
      }

      await _loadSessionsForSelectedClass();

      emit(
        ClassSessionActionSuccess(
          message: 'Tạo lớp học phần thành công.',
          classes: List.unmodifiable(_classes),
          sessions: List.unmodifiable(_sessions),
          selectedClassId: _selectedClassId,
        ),
      );
    } catch (e) {
      emit(ClassSessionError(_message(e)));
    }
  }

  Future<void> _loadSessionsForSelectedClass() async {
    _sessions = await repository.getAllClassSessions();
  }

  String _message(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
