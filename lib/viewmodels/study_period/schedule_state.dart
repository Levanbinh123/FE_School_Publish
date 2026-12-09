import 'package:school_ma/data/models/study_period/schedule.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';

enum ScheduleStatus { initial, loading, success, failure, submitting }

class ScheduleState {
  final ScheduleStatus status;
  final List<Schedule> schedules;
  final List<StudyPeriod> studyPeriods;
  final String? message;

  const ScheduleState({
    this.status = ScheduleStatus.initial,
    this.schedules = const [],
    this.studyPeriods = const [],
    this.message,
  });

  ScheduleState copyWith({
    ScheduleStatus? status,
    List<Schedule>? schedules,
    List<StudyPeriod>? studyPeriods,
    String? message,
    bool clearMessage = false,
  }) {
    return ScheduleState(
      status: status ?? this.status,
      schedules: schedules ?? this.schedules,
      studyPeriods: studyPeriods ?? this.studyPeriods,
      message: clearMessage ? null : (message ?? this.message),
    );
  }
}
