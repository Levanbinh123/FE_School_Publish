import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';
import 'package:school_ma/data/repositories/study_period_repository.dart';
import 'package:school_ma/viewmodels/study_period/study_period_state.dart';

class StudyPeriodCubit extends Cubit<StudyPeriodState> {
  final StudyPeriodRepository repository;

  StudyPeriodCubit({required this.repository})
    : super(const StudyPeriodState());

  // Tải danh sách tiết học.
  Future<void> loadPeriods() async {
    emit(state.copyWith(status: StudyPeriodStatus.loading, clearMessage: true));

    try {
      final periods = await repository.getAll();

      emit(state.copyWith(status: StudyPeriodStatus.success, periods: periods));
    } catch (e) {
      emit(
        state.copyWith(
          status: StudyPeriodStatus.failure,
          message: e.toString(),
        ),
      );
    }
  }

  // Thêm tiết học.
  Future<bool> createPeriod(StudyPeriod period) async {
    emit(
      state.copyWith(status: StudyPeriodStatus.submitting, clearMessage: true),
    );

    try {
      await repository.create(period);
      final periods = await repository.getAll();

      emit(
        state.copyWith(
          status: StudyPeriodStatus.success,
          periods: periods,
          message: 'Thêm tiết học thành công.',
        ),
      );

      return true;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudyPeriodStatus.failure,
          message: e.toString(),
        ),
      );

      return false;
    }
  }

  // Cập nhật tiết học.
  Future<bool> updatePeriod(StudyPeriod period) async {
    emit(
      state.copyWith(status: StudyPeriodStatus.submitting, clearMessage: true),
    );

    try {
      await repository.update(period);
      final periods = await repository.getAll();

      emit(
        state.copyWith(
          status: StudyPeriodStatus.success,
          periods: periods,
          message: 'Cập nhật tiết học thành công.',
        ),
      );

      return true;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudyPeriodStatus.failure,
          message: e.toString(),
        ),
      );

      return false;
    }
  }

  // Xóa tiết học.
  Future<bool> deletePeriod(int id) async {
    emit(
      state.copyWith(status: StudyPeriodStatus.submitting, clearMessage: true),
    );

    try {
      await repository.delete(id);
      final periods = await repository.getAll();

      emit(
        state.copyWith(
          status: StudyPeriodStatus.success,
          periods: periods,
          message: 'Xóa tiết học thành công.',
        ),
      );

      return true;
    } catch (e) {
      emit(
        state.copyWith(
          status: StudyPeriodStatus.failure,
          message: e.toString(),
        ),
      );

      return false;
    }
  }
}
