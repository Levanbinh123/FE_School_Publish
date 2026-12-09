class StudentModel {
  final int id;
  final String firstName;
  final String lastName;
  final DateTime dob;
  final DateTime dateOfJoin;
  final String? keyId;
  final int majorId;
  final String? majorName;
  final int yearLevel;

  String get fullName => '$firstName $lastName';

  StudentModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.dob,
    required this.dateOfJoin,
    this.keyId,
    required this.majorId,
    this.majorName,
    required this.yearLevel,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'] ?? 0,
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      dob: DateTime.parse(json['dob'].toString()),
      dateOfJoin: DateTime.parse(json['dateOfJoin'].toString()),
      keyId: json['keyId'],
      majorId: json['majorId'] ?? 0,
      majorName: json['majorName'],
      yearLevel: json['yearLevel'] ?? 1,
    );
  }
}
