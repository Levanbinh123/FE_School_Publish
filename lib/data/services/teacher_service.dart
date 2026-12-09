import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';
import 'package:school_ma/data/models/teacher/teacher_model.dart';

class TeacherService {
  final http.Client _client;

  TeacherService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, String>> _getHeaders() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.trim().isEmpty) {
      throw Exception('Không tìm thấy token đăng nhập');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer ${token.trim()}',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    if (response.body.trim().isEmpty) return null;

    try {
      return jsonDecode(response.body);
    } catch (_) {
      return response.body;
    }
  }

  dynamic _checkResponse(http.Response response) {
    final data = _decodeResponse(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    debugPrint('API URL: ${response.request?.url}');
    debugPrint('HTTP STATUS: ${response.statusCode}');
    debugPrint('RESPONSE BODY: ${response.body}');

    String message;

    if (data is Map) {
      message =
          (data['message'] ??
                  data['Message'] ??
                  data['title'] ??
                  data['detail'] ??
                  data['errors'] ??
                  data)
              .toString();
    } else {
      message = data?.toString() ?? 'Không có thông tin lỗi';
    }

    throw Exception('Lỗi API (${response.statusCode}): $message');
  }

  // GET: Danh sách giáo viên có phân trang
  Future<List<TeacherModel>> getTeachers({
    int pageNumber = 1,
    int pageSize = 10,
  }) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(ApiConstants.teachers).replace(
      queryParameters: {
        'pageNumber': pageNumber.toString(),
        'pageSize': pageSize.toString(),
      },
    );

    final response = await _client.get(uri, headers: headers);

    final data = _checkResponse(response);

    dynamic items = data;

    if (data is Map) {
      items =
          data['data'] ??
          data['Data'] ??
          data['items'] ??
          data['Items'] ??
          data['teachers'] ??
          data['Teachers'] ??
          [];
    }

    if (items is! List) {
      throw Exception('Dữ liệu danh sách giáo viên không hợp lệ');
    }

    return items.map<TeacherModel>((item) {
      if (item is! Map) {
        throw Exception('Dữ liệu giáo viên không hợp lệ');
      }

      return TeacherModel.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  // GET: Tổng số giáo viên
  Future<int> getTeacherCount() async {
    final headers = await _getHeaders();

    final response = await _client.get(
      Uri.parse(ApiConstants.teachersCountUrl),
      headers: headers,
    );

    final data = _checkResponse(response);

    if (data is int) return data;
    if (data is num) return data.toInt();

    if (data is Map) {
      final value =
          data['totalTeachers'] ??
          data['TotalTeachers'] ??
          data['totalItems'] ??
          data['TotalItems'] ??
          data['count'] ??
          data['Count'];

      if (value is int) return value;
      if (value is num) return value.toInt();

      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }

    throw Exception('Không đọc được tổng số giáo viên');
  }

  // POST: Thêm giáo viên
  Future<dynamic> addTeacher({
    required String firstName,
    required String lastName,
    required String dob,
    required String dateOfJoin,
    required bool selected,
    required String userName,
    required String passWord,
    required int experience,
    required String email,
    required String qualification,
  }) async {
    final headers = await _getHeaders();

    final body = <String, dynamic>{
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'dob': dob,
      'dateOfJoin': dateOfJoin,
      'selected': selected,
      'userName': userName.trim(),
      'password': passWord,
      'experience': experience,
      'email': email.trim(),
      'qualification': qualification.trim(),
    };

    debugPrint('ADD TEACHER REQUEST: ${jsonEncode(body)}');

    final response = await _client.post(
      Uri.parse(ApiConstants.teachers),
      headers: headers,
      body: jsonEncode(body),
    );

    debugPrint('ADD TEACHER STATUS: ${response.statusCode}');
    debugPrint('ADD TEACHER RESPONSE: ${response.body}');

    return _checkResponse(response);
  }

  // POST: Thêm giáo viên vào Session
  // Backend nhận sessionId qua query và danh sách ID trong body.
  Future<dynamic> addTeachersToSession({
    required int sessionId,
    required List<int> teacherIds,
  }) async {
    final headers = await _getHeaders();

    final uri = Uri.parse(ApiConstants.addTeachersToSessionUrl(sessionId));

    final response = await _client.post(
      uri,
      headers: headers,
      body: jsonEncode(teacherIds),
    );

    return _checkResponse(response);
  }

  void dispose() {
    _client.close();
  }
}
