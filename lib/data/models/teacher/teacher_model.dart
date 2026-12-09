class TeacherModel {
  final int id;
  final String firstName;
  final String lastName;
  final DateTime? dob;
  final DateTime? dateOfJoin;
  final bool selected;
  final String qualification;
  final int yearOfEx;

  TeacherModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.dob,
    this.dateOfJoin,
    required this.selected,
    required this.qualification,
    required this.yearOfEx,
  });

  factory TeacherModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    int parseInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    bool parseBool(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value != 0;
      return value?.toString().toLowerCase() == 'true';
    }

    return TeacherModel(
      id: parseInt(json['id'] ?? json['Id']),
      firstName: (json['firstName'] ?? json['FirstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? json['LastName'] ?? '').toString(),
      dob: parseDate(json['dob'] ?? json['DOB']),
      dateOfJoin: parseDate(json['dateOfJoin'] ?? json['DateOfJoin']),
      selected: parseBool(json['selected'] ?? json['Selected']),
      qualification: (json['qualification'] ?? json['Qualification'] ?? '')
          .toString(),
      yearOfEx: parseInt(
        json['yearOfEx'] ??
            json['YearOfEx'] ??
            json['experience'] ??
            json['Experience'],
      ),
    );
  }

  String get fullName => '$firstName $lastName'.trim();
}
