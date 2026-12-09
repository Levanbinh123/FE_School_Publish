import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:school_ma/core/storage/token_storage.dart';
import 'package:school_ma/data/models/class/class_model.dart';
import 'package:school_ma/data/models/class/class_session_model.dart';

class ClassSessionService {
  final String baseUrl;
  final http.Client _client;

  ClassSessionService({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(http.Response response) {
    if (response.body.trim().isEmpty) return null;

    try {
      return jsonDecode(response.body);
    } catch (_) {
      return response.body;
    }
  }

  void _check(http.Response response, dynamic body) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    var message = 'Lỗi API: HTTP ${response.statusCode}';

    if (body is Map) {
      message =
          (body['message'] ??
                  body['Message'] ??
                  body['error'] ??
                  body['title'] ??
                  message)
              .toString();
    } else if (body is String && body.isNotEmpty) {
      message = body;
    }

    throw Exception(message);
  }

  List<dynamic> _asList(dynamic body) {
    if (body is List) return body;

    if (body is Map) {
      for (final key in [
        'data',
        'Data',
        'items',
        'Items',
        'result',
        'Result',
      ]) {
        final value = body[key];

        if (value is List) return value;

        if (value is Map) {
          final nested = _asList(value);
          if (nested.isNotEmpty) return nested;
        }
      }
    }

    return [];
  }

  Future<List<ClassModel>> getClasses() async {
    final uri = Uri.parse('$baseUrl/api/admin/class');

    final response = await _client.get(uri, headers: await _headers());

    final body = _decode(response);
    _check(response, body);
    print("Sheduale: ${response.body}");

    return _asList(body)
        .whereType<Map>()
        .map((json) => ClassModel.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<List<ClassSessionModel>> getClassSessions(int classId) async {
    final uri = Uri.parse('$baseUrl/api/admin/class/$classId/session');

    final response = await _client.get(uri, headers: await _headers());

    final body = _decode(response);
    print("Sheduale: ${response.body}");
    return _asList(body)
        .whereType<Map>()
        .map(
          (json) => ClassSessionModel.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  Future<List<ClassSessionModel>> getAllClassSessions() async {
    final uri = Uri.parse('$baseUrl/api/admin/class/sessions');

    final response = await _client.get(uri, headers: await _headers());

    final body = _decode(response);
    return _asList(body)
        .whereType<Map>()
        .map(
          (json) => ClassSessionModel.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  Future<void> createClassSession({
    required int classId,
    required int subjectId,
    required int sessionId,
    int? homeroomTeacherId,
    required bool hasAttendance,
    required int totalSessions,
    required int minStudents,
    required int maxStudents,
    required DateTime start,
    required DateTime end,
  }) async {
    final uri = Uri.parse('$baseUrl/api/admin/class/session');

    final payload = <String, dynamic>{
      'classId': classId,
      'subjectId': subjectId,
      'sessionId': sessionId,
      'startDate': start.toIso8601String(),
      'endDate': end.toIso8601String(),
      'homeroomTeacherId': homeroomTeacherId,
      'hasAttendance': hasAttendance,
      'totalSessions': totalSessions,
      'minStudents': minStudents,
      'maxStudents': maxStudents,
    };

    final response = await _client.post(
      uri,
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    final body = _decode(response);
    _check(response, body);
  }

  void dispose() {
    _client.close();
  }
}
