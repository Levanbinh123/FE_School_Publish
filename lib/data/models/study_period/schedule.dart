class Schedule {
  final int id;
  final int classSessionId;
  final int? subjectId;
  final String? subjectName;
  final int? classId;
  final String? className;
  final int? teacherId;
  final String? teacherName;
  final int day;
  final String startTime;
  final String endTime;
  final DateTime? start;
  final DateTime? end;

  const Schedule({
    required this.id,
    required this.classSessionId,
    this.subjectId,
    this.subjectName,
    this.classId,
    this.className,
    this.teacherId,
    this.teacherName,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.start,
    this.end,
  });

  static DateTime? _parseDate(dynamic value) {
    if (value == null || value.toString().trim().isEmpty) {
      return null;
    }

    final date = DateTime.tryParse(value.toString());

    if (date == null) return null;

    // DateTime.MinValue của .NET không phải ngày học thực tế.
    if (date.year <= 1) return null;

    return date;
  }

  factory Schedule.fromJson(Map<String, dynamic> json) {
    return Schedule(
      id: (json['id'] as num).toInt(),
      classSessionId: (json['classSessionId'] as num).toInt(),
      subjectId: (json['subjectId'] as num?)?.toInt(),
      subjectName: json['subjectName']?.toString(),
      classId: (json['classId'] as num?)?.toInt(),
      className: json['className']?.toString(),
      teacherId: (json['teacherId'] as num?)?.toInt(),
      teacherName: json['teacherName']?.toString(),
      day: (json['day'] as num).toInt(),
      startTime: json['startTime'].toString(),
      endTime: json['endTime'].toString(),

      // API thực tế sử dụng startDate và endDate.
      start: _parseDate(json['startDate']),
      end: _parseDate(json['endDate']),
    );
  }
}
