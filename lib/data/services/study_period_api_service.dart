import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';

class StudyPeriodApiService {
  final http.Client client;

  StudyPeriodApiService({http.Client? client})
    : client = client ?? http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Vui lòng đăng nhập lại.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _handleResponse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);

    dynamic data;

    if (body.isNotEmpty) {
      try {
        data = jsonDecode(body);
      } catch (_) {
        data = body;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map ? data['message']?.toString() : null;

      throw Exception(message ?? 'Lỗi HTTP ${response.statusCode}: $body');
    }

    return data;
  }

  Future<List<StudyPeriod>> getAll() async {
    final response = await client.get(
      Uri.parse(ApiConstants.studyPeriods),
      headers: await _headers(),
    );

    final data = _handleResponse(response) as List<dynamic>;

    return data
        .map((item) => StudyPeriod.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudyPeriod>> getActive() async {
    final response = await client.get(
      Uri.parse(ApiConstants.activeStudyPeriods),
      headers: await _headers(),
    );

    final data = _handleResponse(response) as List<dynamic>;

    return data
        .map((item) => StudyPeriod.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<StudyPeriod> getById(int id) async {
    final response = await client.get(
      Uri.parse('${ApiConstants.studyPeriods}/$id'),
      headers: await _headers(),
    );

    return StudyPeriod.fromJson(
      _handleResponse(response) as Map<String, dynamic>,
    );
  }

  Future<void> create(StudyPeriod period) async {
    final response = await client.post(
      Uri.parse(ApiConstants.studyPeriods),
      headers: await _headers(),
      body: jsonEncode(period.toJson()),
    );

    _handleResponse(response);
  }

  Future<void> update(StudyPeriod period) async {
    final response = await client.put(
      Uri.parse('${ApiConstants.studyPeriods}/${period.id}'),
      headers: await _headers(),
      body: jsonEncode(period.toJson()),
    );

    _handleResponse(response);
  }

  Future<void> delete(int id) async {
    final response = await client.delete(
      Uri.parse('${ApiConstants.studyPeriods}/$id'),
      headers: await _headers(),
    );

    _handleResponse(response);
  }

  void dispose() {
    client.close();
  }
}
