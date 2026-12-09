import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';
import 'package:school_ma/data/models/major/major_subject_model.dart';

class MajorSubjectService {
  final http.Client _client;

  MajorSubjectService({http.Client? client})
    : _client = client ?? http.Client();

  String get _url => ApiConstants.majorSubjects;

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Không tìm thấy token. Vui lòng đăng nhập lại.');
    }

    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(http.Response response) {
    final body = utf8.decode(response.bodyBytes);

    if (body.isEmpty) return null;

    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode == 401) {
      throw Exception('401: Token không hợp lệ hoặc đã hết hạn.');
    }

    if (response.statusCode == 403) {
      throw Exception('403: Tài khoản không có quyền Admin.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = _decode(response);

      final message = decoded is Map ? decoded['message']?.toString() : null;

      throw Exception(message ?? 'Lỗi API: HTTP ${response.statusCode}');
    }
  }

  List<dynamic> _extractList(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }

    if (decoded is Map) {
      if (decoded['data'] is List) {
        return decoded['data'];
      }

      if (decoded['items'] is List) {
        return decoded['items'];
      }
    }

    throw Exception('API không trả về danh sách dữ liệu hợp lệ.');
  }

  // GET: /api/admin/major-subjects
  Future<List<MajorSubjectModel>> getAllMajorSubjects() async {
    final response = await _client.get(
      Uri.parse(_url),
      headers: await _headers(),
    );

    _checkResponse(response);

    final data = _extractList(_decode(response));

    return data
        .map(
          (json) => MajorSubjectModel.fromJson(
            Map<String, dynamic>.from(json as Map),
          ),
        )
        .toList();
  }

  // GET: /api/admin/major-subjects/major/{majorId}
  Future<List<MajorSubjectModel>> getByMajorId(int majorId) async {
    final response = await _client.get(
      Uri.parse('$_url/major/$majorId'),
      headers: await _headers(),
    );

    _checkResponse(response);

    final data = _extractList(_decode(response));

    return data
        .map(
          (json) => MajorSubjectModel.fromJson(
            Map<String, dynamic>.from(json as Map),
          ),
        )
        .toList();
  }

  // POST: /api/admin/major-subjects
  Future<void> assignSubject({
    required int majorId,
    required int subjectId,
    required int yearLevel,
  }) async {
    final response = await _client.post(
      Uri.parse(_url),
      headers: await _headers(),
      body: jsonEncode({
        'majorId': majorId,
        'subjectId': subjectId,
        'yearLevel': yearLevel,
      }),
    );

    _checkResponse(response);
  }

  // DELETE: /api/admin/major-subjects/{majorId}/{subjectId}
  Future<void> removeSubject({
    required int majorId,
    required int subjectId,
  }) async {
    final response = await _client.delete(
      Uri.parse('$_url/$majorId/$subjectId'),
      headers: await _headers(),
    );

    _checkResponse(response);
  }

  void dispose() {
    _client.close();
  }
}
