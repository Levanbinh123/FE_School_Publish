import 'package:school_ma/data/models/teacher/teacher_model.dart';

enum TeacherStatus { initial, loading, success, failure }

class TeacherState {
  final TeacherStatus status;
  final List<TeacherModel> teachers;
  final int totalTeachers;
  final String errorMessage;

  const TeacherState({
    this.status = TeacherStatus.initial,
    this.teachers = const [],
    this.totalTeachers = 0,
    this.errorMessage = '',
  });

  TeacherState copyWith({
    TeacherStatus? status,
    List<TeacherModel>? teachers,
    int? totalTeachers,
    String? errorMessage,
  }) {
    return TeacherState(
      status: status ?? this.status,
      teachers: teachers ?? this.teachers,
      totalTeachers: totalTeachers ?? this.totalTeachers,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
