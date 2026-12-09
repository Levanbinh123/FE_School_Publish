import 'package:school_ma/data/models/major/major_subject_model.dart';
import 'package:school_ma/data/services/major_subject_service.dart';

class MajorSubjectRepository {
  final MajorSubjectService _service;

  MajorSubjectRepository({required MajorSubjectService service})
    : _service = service;

  Future<List<MajorSubjectModel>> getAllMajorSubjects() {
    return _service.getAllMajorSubjects();
  }

  Future<List<MajorSubjectModel>> getByMajorId(int majorId) {
    return _service.getByMajorId(majorId);
  }

  Future<void> assignSubject({
    required int majorId,
    required int subjectId,
    required int yearLevel,
  }) {
    return _service.assignSubject(
      majorId: majorId,
      subjectId: subjectId,
      yearLevel: yearLevel,
    );
  }

  Future<void> removeSubject({required int majorId, required int subjectId}) {
    return _service.removeSubject(majorId: majorId, subjectId: subjectId);
  }
}
