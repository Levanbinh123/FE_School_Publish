import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_ma/data/repositories/class_repository.dart';

import 'class_state.dart';

class ClassCubit extends Cubit<ClassState> {
  final ClassRepository _classRepository;

  ClassCubit({required ClassRepository classRepository})
    : _classRepository = classRepository,
      super(const ClassState());

  Future<void> getClasses() async {
    emit(state.copyWith(status: ClassStatus.loading, errorMessage: ''));

    try {
      final classes = await _classRepository.getClasses();

      emit(
        state.copyWith(
          status: ClassStatus.success,
          classes: classes,
          errorMessage: '',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: ClassStatus.failure, errorMessage: e.toString()),
      );
    }
  }

  Future<bool> addClass(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      emit(state.copyWith(errorMessage: 'Tên lớp không được để trống.'));
      return false;
    }

    try {
      await _classRepository.addClass(trimmedName);
      await getClasses();

      return state.status == ClassStatus.success;
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> updateClass(int id, String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      emit(state.copyWith(errorMessage: 'Tên lớp không được để trống.'));
      return false;
    }

    try {
      await _classRepository.updateClass(id, trimmedName);
      await getClasses();

      return state.status == ClassStatus.success;
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> deleteClass(int id) async {
    try {
      await _classRepository.deleteClass(id);
      await getClasses();

      return state.status == ClassStatus.success;
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }
}
