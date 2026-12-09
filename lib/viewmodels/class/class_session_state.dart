import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/class/class_session_model.dart';

abstract class ClassSessionState {
  const ClassSessionState();
}

class ClassSessionInitial extends ClassSessionState {
  const ClassSessionInitial();
}

class ClassSessionLoading extends ClassSessionState {
  const ClassSessionLoading();
}

class ClassSessionLoaded extends ClassSessionState {
  final List<ClassModel> classes;
  final List<ClassSessionModel> sessions;
  final int? selectedClassId;

  const ClassSessionLoaded({
    required this.classes,
    required this.sessions,
    required this.selectedClassId,
  });
}

class ClassSessionActionLoading extends ClassSessionState {
  const ClassSessionActionLoading();
}

class ClassSessionActionSuccess extends ClassSessionState {
  final String message;
  final List<ClassModel> classes;
  final List<ClassSessionModel> sessions;
  final int? selectedClassId;

  const ClassSessionActionSuccess({
    required this.message,
    required this.classes,
    required this.sessions,
    required this.selectedClassId,
  });
}

class ClassSessionError extends ClassSessionState {
  final String message;

  const ClassSessionError(this.message);
}
