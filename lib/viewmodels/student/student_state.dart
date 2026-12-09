import '../../data/models/student/student_model.dart';

enum StudentStatus { initial, loading, success, failure }

class StudentState {
  final StudentStatus status;
  final List<StudentModel> students;
  final int totalItems;
  final int totalStudents;
  final int pageNumber;
  final int pageSize;
  final String? errorMessage;

  const StudentState({
    this.status = StudentStatus.initial,
    this.students = const [],
    this.totalItems = 0,
    this.totalStudents = 0,
    this.pageNumber = 1,
    this.pageSize = 10,
    this.errorMessage,
  });

  StudentState copyWith({
    StudentStatus? status,
    List<StudentModel>? students,
    int? totalItems,
    int? totalStudents,
    int? pageNumber,
    int? pageSize,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StudentState(
      status: status ?? this.status,
      students: students ?? this.students,
      totalItems: totalItems ?? this.totalItems,
      totalStudents: totalStudents ?? this.totalStudents,
      pageNumber: pageNumber ?? this.pageNumber,
      pageSize: pageSize ?? this.pageSize,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
