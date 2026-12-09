enum SessionStatus { planned, active, completed }

class SessionModel {
  final int id;
  final String name;
  final DateTime start;
  final DateTime end;
  final int maxCredits;
  final String academicYear;
  final int semesterNumber;
  final bool isFinalSemester;
  final SessionStatus status;
  final bool isPromoted;
  final bool isAcademicYearClosed;
  final DateTime? promotedAt;

  SessionModel({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    required this.maxCredits,
    required this.academicYear,
    required this.semesterNumber,
    required this.isFinalSemester,
    required this.status,
    required this.isPromoted,
    required this.isAcademicYearClosed,
    this.promotedAt,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'] ?? json['Id'] ?? 0,
      name: json['name'] ?? json['Name'] ?? '',
      start: DateTime.parse((json['start'] ?? json['Start']).toString()),
      end: DateTime.parse((json['end'] ?? json['End']).toString()),
      maxCredits: json['maxCredits'] ?? json['MaxCredits'] ?? 30,
      academicYear: json['academicYear'] ?? json['AcademicYear'] ?? '',
      semesterNumber: json['semesterNumber'] ?? json['SemesterNumber'] ?? 1,
      isFinalSemester:
          json['isFinalSemester'] ?? json['IsFinalSemester'] ?? false,
      status: _parseStatus(json['status'] ?? json['Status']),
      isPromoted: json['isPromoted'] ?? json['IsPromoted'] ?? false,
      isAcademicYearClosed:
          json['isAcademicYearClosed'] ?? json['IsAcademicYearClosed'] ?? false,
      promotedAt: json['promotedAt'] == null && json['PromotedAt'] == null
          ? null
          : DateTime.tryParse(
              (json['promotedAt'] ?? json['PromotedAt']).toString(),
            ),
    );
  }

  static SessionStatus _parseStatus(dynamic value) {
    if (value == null) return SessionStatus.planned;

    if (value is int) {
      switch (value) {
        case 1:
          return SessionStatus.active;
        case 2:
          return SessionStatus.completed;
        default:
          return SessionStatus.planned;
      }
    }

    switch (value.toString().toLowerCase()) {
      case 'active':
        return SessionStatus.active;
      case 'completed':
        return SessionStatus.completed;
      default:
        return SessionStatus.planned;
    }
  }

  String get statusText {
    switch (status) {
      case SessionStatus.planned:
        return 'Chưa bắt đầu';
      case SessionStatus.active:
        return 'Đang diễn ra';
      case SessionStatus.completed:
        return 'Đã hoàn thành';
    }
  }
}
