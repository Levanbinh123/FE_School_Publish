import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';
import 'package:school_ma/data/models/class/class_model.dart';

class ClassService {
  final http.Client _client;

  ClassService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, String>> _getHeaders() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.trim().isEmpty) {
      throw Exception('Không tìm thấy token. Vui lòng đăng nhập lại.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    if (response.body.isEmpty) return null;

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

    String message = 'Lỗi API (${response.statusCode})';

    if (data is Map) {
      message =
          data['message']?.toString() ?? data['title']?.toString() ?? message;
    } else if (data != null) {
      message = data.toString();
    }

    throw Exception(message);
  }

  // GET: api/admin/Class
  Future<List<ClassModel>> getClasses() async {
    final response = await _client.get(
      Uri.parse(ApiConstants.classes),
      headers: await _getHeaders(),
    );

    final data = _checkResponse(response);

    if (data is! List) {
      throw Exception('Dữ liệu danh sách lớp không hợp lệ.');
    }

    return data.map((item) {
      return ClassModel.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  // GET: api/admin/Class/{id}
  Future<ClassModel> getClassById(int id) async {
    final response = await _client.get(
      Uri.parse('${ApiConstants.classes}/$id'),
      headers: await _getHeaders(),
    );

    final data = _checkResponse(response);

    if (data is! Map) {
      throw Exception('Dữ liệu lớp không hợp lệ.');
    }

    return ClassModel.fromJson(Map<String, dynamic>.from(data));
  }

  // POST: api/admin/Class
  Future<void> addClass(String name) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.classes),
      headers: await _getHeaders(),
      body: jsonEncode({'name': name}),
    );

    _checkResponse(response);
  }

  // PUT: api/admin/Class/{id}
  Future<void> updateClass(int id, String name) async {
    final response = await _client.put(
      Uri.parse('${ApiConstants.classes}/$id'),
      headers: await _getHeaders(),
      body: jsonEncode({'name': name}),
    );

    _checkResponse(response);
  }

  // DELETE: api/admin/Class/{id}
  Future<void> deleteClass(int id) async {
    final response = await _client.delete(
      Uri.parse('${ApiConstants.classes}/$id'),
      headers: await _getHeaders(),
    );

    _checkResponse(response);
  }

  void dispose() {
    _client.close();
  }
}
