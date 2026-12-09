class MajorSubjectModel {
  final int majorId;
  final String majorName;
  final int subjectId;
  final String subjectName;
  final int yearLevel;

  const MajorSubjectModel({
    required this.majorId,
    required this.majorName,
    required this.subjectId,
    required this.subjectName,
    required this.yearLevel,
  });

  factory MajorSubjectModel.fromJson(Map<String, dynamic> json) {
    return MajorSubjectModel(
      majorId: (json['majorId'] as num).toInt(),
      majorName: json['majorName']?.toString() ?? '',
      subjectId: (json['subjectId'] as num).toInt(),
      subjectName: json['subjectName']?.toString() ?? '',
      yearLevel: (json['yearLevel'] as num).toInt(),
    );
  }
}
