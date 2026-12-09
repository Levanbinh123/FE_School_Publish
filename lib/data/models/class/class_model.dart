class ClassModel {
  final int id;
  final String name;
  final List<dynamic> classSessions;

  const ClassModel({
    required this.id,
    required this.name,
    this.classSessions = const [],
  });

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      id: _parseInt(json['id'] ?? json['Id']) ?? 0,

      name: json['name']?.toString() ?? json['Name']?.toString() ?? '',

      classSessions: json['classSessions'] as List<dynamic>? ?? [],
    );
  }

  static int? _parseInt(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is int) {
      return value;
    }

    if (value is double) {
      return value.toInt();
    }

    return int.tryParse(value.toString());
  }
}
