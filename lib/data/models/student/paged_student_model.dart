import 'student_model.dart';

class PagedStudentModel {
  final List<StudentModel> data;
  final int totalItems;
  final int pageNumber;
  final int pageSize;

  PagedStudentModel({
    required this.data,
    required this.totalItems,
    required this.pageNumber,
    required this.pageSize,
  });

  factory PagedStudentModel.fromJson(Map<String, dynamic> json) {
    return PagedStudentModel(
      data: (json['data'] as List? ?? [])
          .map((e) => StudentModel.fromJson(e))
          .toList(),
      totalItems: json['totalItems'] ?? 0,
      pageNumber: json['pageNumber'] ?? 1,
      pageSize: json['pageSize'] ?? 10,
    );
  }
}
