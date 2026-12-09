import 'package:school_ma/data/models/study_period/study_period.dart';

import '../services/study_period_api_service.dart';

class StudyPeriodRepository {
  final StudyPeriodApiService apiService;

  StudyPeriodRepository({required this.apiService});

  Future<List<StudyPeriod>> getAll() {
    return apiService.getAll();
  }

  Future<List<StudyPeriod>> getActive() {
    return apiService.getActive();
  }

  Future<StudyPeriod> getById(int id) {
    return apiService.getById(id);
  }

  Future<void> create(StudyPeriod period) {
    return apiService.create(period);
  }

  Future<void> update(StudyPeriod period) {
    return apiService.update(period);
  }

  Future<void> delete(int id) {
    return apiService.delete(id);
  }
}
