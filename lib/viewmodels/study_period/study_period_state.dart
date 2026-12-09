import 'package:school_ma/data/models/study_period/study_period.dart';

enum StudyPeriodStatus { initial, loading, success, submitting, failure }

class StudyPeriodState {
  final StudyPeriodStatus status;
  final List<StudyPeriod> periods;
  final String? message;

  const StudyPeriodState({
    this.status = StudyPeriodStatus.initial,
    this.periods = const [],
    this.message,
  });

  StudyPeriodState copyWith({
    StudyPeriodStatus? status,
    List<StudyPeriod>? periods,
    String? message,
    bool clearMessage = false,
  }) {
    return StudyPeriodState(
      status: status ?? this.status,
      periods: periods ?? this.periods,
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}
