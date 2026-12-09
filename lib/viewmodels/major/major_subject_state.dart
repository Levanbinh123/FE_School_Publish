import 'package:school_ma/data/models/major/major_subject_model.dart';

abstract class MajorSubjectState {}

class MajorSubjectInitial extends MajorSubjectState {}

class MajorSubjectLoading extends MajorSubjectState {}

class MajorSubjectLoaded extends MajorSubjectState {
  final List<MajorSubjectModel> subjects;

  MajorSubjectLoaded(this.subjects);
}

class MajorSubjectActionLoading extends MajorSubjectState {
  final List<MajorSubjectModel> subjects;

  MajorSubjectActionLoading(this.subjects);
}

class MajorSubjectError extends MajorSubjectState {
  final String message;

  MajorSubjectError(this.message);
}

class MajorSubjectActionSuccess extends MajorSubjectState {
  final List<MajorSubjectModel> subjects;
  final String message;

  MajorSubjectActionSuccess({required this.subjects, required this.message});
}
