import 'package:school_ma/data/models/study_period/schedule.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/data/services/schedule_api_service.dart';

class ScheduleRepository {
  final ScheduleApiService apiService;

  ScheduleRepository({required this.apiService});

  Future<List<StudyPeriod>> getActiveStudyPeriods() {
    return apiService.getActiveStudyPeriods();
  }

  Future<List<Schedule>> getSchedules() {
    return apiService.getSchedules();
  }

  Future<void> createSchedule({
    required int classSessionId,
    required int day,
    required int startPeriodId,
    required int endPeriodId,
  }) {
    return apiService.createSchedule(
      classSessionId: classSessionId,
      day: day,
      startPeriodId: startPeriodId,
      endPeriodId: endPeriodId,
    );
  }

  Future<void> deleteSchedule(int id) {
    return apiService.deleteSchedule(id);
  }
}
