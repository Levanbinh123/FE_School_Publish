import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/student_repository.dart';
import '../../data/models/student/create_student_request.dart';
import 'student_state.dart';

class StudentCubit extends Cubit<StudentState> {
  final StudentRepository repository;

  StudentCubit({required this.repository}) : super(const StudentState());

  String? _currentSearch;

  Future<void> loadStudents({
    int pageNumber = 1,
    int pageSize = 10,
    String? search,
  }) async {
    // Chỉ cập nhật từ khóa khi có truyền search.
    // Truyền chuỗi rỗng để xóa tìm kiếm.
    if (search != null) {
      _currentSearch = search.trim().isEmpty ? null : search.trim();
    }

    emit(state.copyWith(status: StudentStatus.loading, clearError: true));

    try {
      final result = await repository.getStudents(
        pageNumber: pageNumber,
        pageSize: pageSize,
        search: _currentSearch,
      );

      final count = await repository.getStudentCount();

      emit(
        state.copyWith(
          status: StudentStatus.success,
          students: result.data,
          totalItems: result.totalItems,
          totalStudents: count,
          pageNumber: result.pageNumber,
          pageSize: result.pageSize,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: StudentStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<bool> addStudent(CreateStudentRequest request) async {
    try {
      await repository.addStudent(request);

      await loadStudents(pageNumber: 1, pageSize: state.pageSize);

      return state.status == StudentStatus.success;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudentStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> updateStudent(int id, CreateStudentRequest request) async {
    try {
      await repository.updateStudent(id, request);

      await loadStudents(
        pageNumber: state.pageNumber,
        pageSize: state.pageSize,
      );

      return state.status == StudentStatus.success;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudentStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> deleteStudent(int id) async {
    try {
      await repository.deleteStudent(id);

      final currentPage = state.pageNumber;

      await loadStudents(pageNumber: currentPage, pageSize: state.pageSize);

      // Nếu xóa phần tử cuối cùng của trang,
      // chuyển về trang trước để tránh trang trống.
      if (state.students.isEmpty &&
          state.pageNumber > 1 &&
          state.status == StudentStatus.success) {
        await loadStudents(
          pageNumber: state.pageNumber - 1,
          pageSize: state.pageSize,
        );
      }

      return state.status == StudentStatus.success;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudentStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }
}
