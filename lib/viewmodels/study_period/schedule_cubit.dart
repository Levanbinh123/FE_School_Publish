import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:school_ma/data/repositories/schedule_repository.dart';
import 'package:school_ma/viewmodels/study_period/schedule_state.dart';

class ScheduleCubit extends Cubit<ScheduleState> {
  final ScheduleRepository repository;

  ScheduleCubit({required this.repository}) : super(const ScheduleState());

  // ==========================================
  // LOAD SCHEDULE + STUDY PERIOD
  // ==========================================

  Future<void> loadData() async {
    emit(state.copyWith(status: ScheduleStatus.loading, clearMessage: true));

    try {
      final schedulesFuture = repository.getSchedules();

      final periodsFuture = repository.getActiveStudyPeriods();

      final schedules = await schedulesFuture;
      final periods = await periodsFuture;

      debugPrint('========== LOAD SCHEDULE SUCCESS ==========');
      debugPrint('SCHEDULE COUNT: ${schedules.length}');
      debugPrint('STUDY PERIOD COUNT: ${periods.length}');

      emit(
        state.copyWith(
          status: ScheduleStatus.success,
          schedules: schedules,
          studyPeriods: periods,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('========== LOAD SCHEDULE ERROR ==========');
      debugPrint('$e');
      debugPrint('$stackTrace');

      emit(
        state.copyWith(status: ScheduleStatus.failure, message: e.toString()),
      );
    }
  }

  // ==========================================
  // CREATE SCHEDULE
  // ==========================================

  Future<bool> createSchedule({
    required int classSessionId,
    required int day,
    required int startPeriodId,
    required int endPeriodId,
  }) async {
    emit(state.copyWith(status: ScheduleStatus.submitting, clearMessage: true));

    try {
      await repository.createSchedule(
        classSessionId: classSessionId,
        day: day,
        startPeriodId: startPeriodId,
        endPeriodId: endPeriodId,
      );

      final schedules = await repository.getSchedules();

      emit(
        state.copyWith(
          status: ScheduleStatus.success,
          schedules: schedules,
          message: 'Thêm lịch học thành công.',
        ),
      );

      return true;
    } catch (e, stackTrace) {
      debugPrint('CREATE SCHEDULE ERROR: $e');
      debugPrint('$stackTrace');

      emit(
        state.copyWith(status: ScheduleStatus.failure, message: e.toString()),
      );

      return false;
    }
  }

  // ==========================================
  // DELETE SCHEDULE
  // ==========================================

  Future<bool> deleteSchedule(int id) async {
    emit(state.copyWith(status: ScheduleStatus.submitting, clearMessage: true));

    try {
      await repository.deleteSchedule(id);

      final schedules = await repository.getSchedules();

      emit(
        state.copyWith(
          status: ScheduleStatus.success,
          schedules: schedules,
          message: 'Xóa lịch học thành công.',
        ),
      );

      return true;
    } catch (e, stackTrace) {
      debugPrint('DELETE SCHEDULE ERROR: $e');
      debugPrint('$stackTrace');

      emit(
        state.copyWith(status: ScheduleStatus.failure, message: e.toString()),
      );

      return false;
    }
  }
}
