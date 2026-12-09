import 'package:school_ma/data/models/class/class_model.dart';

enum ClassStatus { initial, loading, success, failure }

class ClassState {
  final ClassStatus status;
  final List<ClassModel> classes;
  final String errorMessage;

  const ClassState({
    this.status = ClassStatus.initial,
    this.classes = const [],
    this.errorMessage = '',
  });

  ClassState copyWith({
    ClassStatus? status,
    List<ClassModel>? classes,
    String? errorMessage,
  }) {
    return ClassState(
      status: status ?? this.status,
      classes: classes ?? this.classes,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
