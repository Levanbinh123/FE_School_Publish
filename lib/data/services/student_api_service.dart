import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';

import '../models/student/student_model.dart';
import '../models/student/create_student_request.dart';
import '../models/student/paged_student_model.dart';

class StudentService {
  final http.Client client;

  StudentService({http.Client? client}) : client = client ?? http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  String _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(response.body);

      if (body is Map<String, dynamic>) {
        return body['message']?.toString() ??
            body['title']?.toString() ??
            response.body;
      }

      return response.body;
    } catch (_) {
      return response.body;
    }
  }

  // GET ALL STUDENTS
  Future<PagedStudentModel> getStudents({
    int pageNumber = 1,
    int pageSize = 10,
    String? search,
  }) async {
    final uri = Uri.parse(ApiConstants.students).replace(
      queryParameters: {
        'pageNumber': '$pageNumber',
        'pageSize': '$pageSize',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    final response = await client.get(uri, headers: await _headers());

    if (response.statusCode == 200) {
      return PagedStudentModel.fromJson(jsonDecode(response.body));
    }

    throw Exception(_errorMessage(response));
  }

  // GET STUDENT BY ID
  Future<StudentModel> getStudentById(int id) async {
    final response = await client.get(
      Uri.parse('${ApiConstants.students}/$id'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return StudentModel.fromJson(jsonDecode(response.body));
    }

    throw Exception(_errorMessage(response));
  }

  // GET STUDENT COUNT
  Future<int> getStudentCount() async {
    final response = await client.get(
      Uri.parse(ApiConstants.studentCount),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['totalStudents'] ?? 0;
    }

    throw Exception(_errorMessage(response));
  }

  // ADD STUDENT
  Future<void> addStudent(CreateStudentRequest request) async {
    final response = await client.post(
      Uri.parse(ApiConstants.students),
      headers: await _headers(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_errorMessage(response));
    }
  }

  // UPDATE STUDENT
  Future<void> updateStudent(int id, CreateStudentRequest request) async {
    final response = await client.put(
      Uri.parse('${ApiConstants.students}/$id'),
      headers: await _headers(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
  }

  // DELETE STUDENT
  Future<void> deleteStudent(int id) async {
    final response = await client.delete(
      Uri.parse('${ApiConstants.students}/$id'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
  }

  void dispose() {
    client.close();
  }
}
