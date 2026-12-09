class StudyPeriod {
  final int id;
  final String name;
  final int periodNumber;
  final String startTime;
  final String endTime;
  final bool isActive;

  const StudyPeriod({
    required this.id,
    required this.name,
    required this.periodNumber,
    required this.startTime,
    required this.endTime,
    required this.isActive,
  });

  factory StudyPeriod.fromJson(Map<String, dynamic> json) {
    return StudyPeriod(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      periodNumber: json['periodNumber'] as int,
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'periodNumber': periodNumber,
      'startTime': startTime,
      'endTime': endTime,
      'isActive': isActive,
    };
  }

  String get displayName => '$name ($startTime - $endTime)';
}
