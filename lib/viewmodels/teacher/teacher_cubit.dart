import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/repositories/teacher_repository.dart';
import 'package:school_ma/viewmodels/teacher/teacher_state.dart';

class TeacherCubit extends Cubit<TeacherState> {
  final TeacherRepository _teacherRepository;

  TeacherCubit({required TeacherRepository teacherRepository})
    : _teacherRepository = teacherRepository,
      super(const TeacherState());

  // Tải danh sách giáo viên
  Future<void> getTeacher({int pageNumber = 1, int pageSize = 10}) async {
    await loadTeachers(pageNumber: pageNumber, pageSize: pageSize);
  }

  // Tải tổng số giáo viên độc lập với danh sách
  Future<void> getTeacherCount() async {
    try {
      final count = await _teacherRepository.getTeacherCount();

      if (isClosed) return;

      emit(state.copyWith(totalTeachers: count, errorMessage: ''));
    } catch (e) {
      debugPrint('Lỗi lấy tổng số giáo viên: $e');
    }
  }

  // Tải danh sách trước, không phụ thuộc API đếm tổng
  Future<void> loadTeachers({int pageNumber = 1, int pageSize = 10}) async {
    emit(state.copyWith(status: TeacherStatus.loading, errorMessage: ''));

    try {
      debugPrint('Đang tải danh sách giáo viên...');
      debugPrint('pageNumber: $pageNumber, pageSize: $pageSize');

      final teachers = await _teacherRepository.getTeachers(
        pageNumber: pageNumber,
        pageSize: pageSize,
      );

      if (isClosed) return;

      debugPrint('Tải được ${teachers.length} giáo viên');

      // Hiển thị danh sách ngay khi API danh sách thành công
      emit(
        state.copyWith(
          status: TeacherStatus.success,
          teachers: teachers,
          errorMessage: '',
        ),
      );

      // Gọi API đếm riêng; lỗi đếm không làm mất danh sách
      try {
        final count = await _teacherRepository.getTeacherCount();

        if (isClosed) return;

        emit(state.copyWith(totalTeachers: count, errorMessage: ''));
      } catch (e) {
        debugPrint('Không lấy được tổng số giáo viên: $e');
      }
    } catch (e, stackTrace) {
      debugPrint('Lỗi tải danh sách giáo viên: $e');
      debugPrint('$stackTrace');

      if (isClosed) return;

      emit(
        state.copyWith(
          status: TeacherStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  // Thêm giáo viên
  Future<bool> addTeacher({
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
    try {
      await _teacherRepository.addTeacher(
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

      if (isClosed) return false;

      // Tải lại danh sách sau khi thêm
      await loadTeachers();

      return !isClosed && state.status == TeacherStatus.success;
    } catch (e) {
      debugPrint('Lỗi thêm giáo viên: $e');

      if (isClosed) return false;

      emit(
        state.copyWith(
          status: TeacherStatus.failure,
          errorMessage: e.toString(),
        ),
      );

      return false;
    }
  }

  // Thêm giáo viên vào buổi học
  Future<bool> addTeachersToSession({
    required int sessionId,
    required List<int> teacherIds,
  }) async {
    try {
      await _teacherRepository.addTeachersToSession(
        sessionId: sessionId,
        teacherIds: teacherIds,
      );

      return true;
    } catch (e) {
      debugPrint('Lỗi thêm giáo viên vào buổi học: $e');

      if (isClosed) return false;

      emit(state.copyWith(errorMessage: e.toString()));

      return false;
    }
  }
}
