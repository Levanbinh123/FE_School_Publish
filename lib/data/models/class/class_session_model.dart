class ClassSessionModel {
  final int id;
  final int classId;
  final String? className;
  final int subjectId;
  final String? subjectName;
  final int sessionId;
  final DateTime? start;
  final DateTime? end;
  final int? homeroomTeacherId;
  final String? homeroomTeacherName;
  final bool hasAttendance;
  final int totalSessions;
  final int minStudents;
  final int maxStudents;

  const ClassSessionModel({
    required this.id,
    required this.classId,
    this.className,
    required this.subjectId,
    this.subjectName,
    required this.sessionId,
    this.start,
    this.end,
    this.homeroomTeacherId,
    this.homeroomTeacherName,
    required this.hasAttendance,
    required this.totalSessions,
    this.minStudents = 10,
    this.maxStudents = 40,
  });

  factory ClassSessionModel.fromJson(Map<String, dynamic> json) {
    dynamic getValue(String key) {
      final lower = json[key];
      if (lower != null) return lower;

      final upperKey = key.isEmpty
          ? key
          : '${key[0].toUpperCase()}${key.substring(1)}';

      return json[upperKey];
    }

    int parseInt(dynamic value, {int defaultValue = 0}) {
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? defaultValue;
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    bool parseBool(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value != 0;

      final text = value?.toString().toLowerCase();
      return text == 'true' || text == '1';
    }

    final teacherId = getValue('homeroomTeacherId');

    return ClassSessionModel(
      id: parseInt(getValue('id')),
      classId: parseInt(getValue('classId')),
      className: getValue('className')?.toString(),
      subjectId: parseInt(getValue('subjectId')),
      subjectName: getValue('subjectName')?.toString(),
      sessionId: parseInt(getValue('sessionId')),
      start: parseDate(getValue('startDate')),
      end: parseDate(getValue('endDate')),
      homeroomTeacherId: teacherId == null ? null : parseInt(teacherId),
      homeroomTeacherName: getValue('homeroomTeacherName')?.toString(),
      hasAttendance: parseBool(getValue('hasAttendance')),
      totalSessions: parseInt(getValue('totalSessions')),
      minStudents: parseInt(getValue('minStudents'), defaultValue: 10),
      maxStudents: parseInt(getValue('maxStudents'), defaultValue: 40),
    );
  }
}
