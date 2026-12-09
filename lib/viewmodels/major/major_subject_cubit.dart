import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/data/models/major/major_subject_model.dart';
import 'package:school_ma/data/repositories/major_subject_repository.dart';
import 'package:school_ma/viewmodels/major/major_subject_state.dart';

class MajorSubjectCubit extends Cubit<MajorSubjectState> {
  final MajorSubjectRepository _repository;

  List<MajorSubjectModel> _subjects = [];

  MajorSubjectCubit({required MajorSubjectRepository repository})
    : _repository = repository,
      super(MajorSubjectInitial());

  Future<void> loadAll() async {
    emit(MajorSubjectLoading());

    try {
      _subjects = await _repository.getAllMajorSubjects();
      emit(MajorSubjectLoaded(List.unmodifiable(_subjects)));
    } catch (e) {
      emit(MajorSubjectError(_cleanError(e)));
    }
  }

  Future<void> loadByMajorId(int majorId) async {
    emit(MajorSubjectLoading());

    try {
      _subjects = await _repository.getByMajorId(majorId);
      emit(MajorSubjectLoaded(List.unmodifiable(_subjects)));
    } catch (e) {
      emit(MajorSubjectError(_cleanError(e)));
    }
  }

  Future<void> assignSubject({
    required int majorId,
    required int subjectId,
    required int yearLevel,
  }) async {
    emit(MajorSubjectActionLoading(List.unmodifiable(_subjects)));

    try {
      await _repository.assignSubject(
        majorId: majorId,
        subjectId: subjectId,
        yearLevel: yearLevel,
      );

      _subjects = await _repository.getAllMajorSubjects();

      emit(
        MajorSubjectActionSuccess(
          subjects: List.unmodifiable(_subjects),
          message: 'Gán môn học thành công.',
        ),
      );
    } catch (e) {
      emit(MajorSubjectError(_cleanError(e)));
    }
  }

  Future<void> removeSubject({
    required int majorId,
    required int subjectId,
  }) async {
    emit(MajorSubjectActionLoading(List.unmodifiable(_subjects)));

    try {
      await _repository.removeSubject(majorId: majorId, subjectId: subjectId);

      _subjects = await _repository.getAllMajorSubjects();

      emit(
        MajorSubjectActionSuccess(
          subjects: List.unmodifiable(_subjects),
          message: 'Đã gỡ môn học khỏi ngành.',
        ),
      );
    } catch (e) {
      emit(MajorSubjectError(_cleanError(e)));
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
