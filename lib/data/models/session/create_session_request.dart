class CreateSessionRequest {
  final String name;
  final DateTime start;
  final DateTime end;
  final int maxCredits;
  final String academicYear;
  final int semesterNumber;
  final bool isFinalSemester;

  CreateSessionRequest({
    required this.name,
    required this.start,
    required this.end,
    required this.maxCredits,
    required this.academicYear,
    required this.semesterNumber,
    required this.isFinalSemester,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'maxCredits': maxCredits,
      'academicYear': academicYear,
      'semesterNumber': semesterNumber,
      'isFinalSemester': isFinalSemester,
    };
  }
}
