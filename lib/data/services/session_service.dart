import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/session/session_model.dart';
import '../models/session/create_session_request.dart';
import '../../core/constants/api_constants.dart';
import '../../core/storage/token_storage.dart';

class SessionService {
  final http.Client client;

  SessionService({http.Client? client}) : client = client ?? http.Client();

  // Lấy token
  Future<Map<String, String>> _getHeaders() async {
    final token = await TokenStorage.getToken();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // Xử lý lỗi API
  void _handleError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    String message = 'Lỗi máy chủ (${response.statusCode})';

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        message =
            decoded['message']?.toString() ??
            decoded['title']?.toString() ??
            message;
      } else if (decoded is String) {
        message = decoded;
      }
    } catch (_) {
      if (response.body.isNotEmpty) {
        message = response.body;
      }
    }

    throw Exception(message);
  }

  // ============================================================
  // GET ALL SESSIONS
  // GET: api/admin/SessionApi/all
  // ============================================================

  Future<List<SessionModel>> getAllSessions() async {
    final url = Uri.parse(ApiConstants.sessions);

    final response = await client.get(url, headers: await _getHeaders());

    _handleError(response)

    final decoded = jsonDecode(response.body);

    // API trả về danh sách trực tiếp
    if (decoded is List) {
      return decoded.map((json) => SessionModel.fromJson(json)).toList();
    }

    // Hỗ trợ trường hợp API trả về object chứa data
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] ?? decoded['Data'];

      if (data is List) {
        return data.map((json) => SessionModel.fromJson(json)).toList();
      }
    }

    throw Exception('Dữ liệu Session không hợp lệ');
  }

  // ============================================================
  // GET SESSION BY ID
  // GET: api/admin/SessionApi/{id}
  // ============================================================

  Future<SessionModel> getSessionById(int id) async {
    final url = Uri.parse('${ApiConstants.sessions}/$id');

    final response = await client.get(url, headers: await _getHeaders());

    _handleError(response);

    final decoded = jsonDecode(response.body);

    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] ?? decoded['Data'] ?? decoded;

      return SessionModel.fromJson(data);
    }

    throw Exception('Không tìm thấy Session');
  }

  // ============================================================
  // CREATE SESSION
  // POST: api/admin/SessionApi
  // ============================================================

  Future<void> addSession(CreateSessionRequest request) async {
    final url = Uri.parse(ApiConstants.sessions);

    final response = await client.post(
      url,
      headers: await _getHeaders(),
      body: jsonEncode(request.toJson()),
    );

    _handleError(response);
  }

  // ============================================================
  // ACTIVATE SESSION
  // POST: api/admin/SessionApi/{id}/activate
  // ============================================================

  Future<void> activateSession(int sessionId) async {
    final url = Uri.parse('${ApiConstants.sessions}/$sessionId/activate');

    final response = await client.post(url, headers: await _getHeaders());

    _handleError(response);
  }

  // ============================================================
  // COMPLETE SESSION
  // POST: api/admin/SessionApi/{id}/complete
  // ============================================================

  Future<void> completeSession(int sessionId) async {
    final url = Uri.parse('${ApiConstants.sessions}/$sessionId/complete');

    final response = await client.post(url, headers: await _getHeaders());

    _handleError(response);
  }

  // ============================================================
  // CLOSE ACADEMIC YEAR
  // POST: api/admin/SessionApi/{id}/close-academic-year
  // ============================================================

  Future<void> closeAcademicYear(int sessionId) async {
    final url = Uri.parse(
      '${ApiConstants.sessions}/$sessionId/close-academic-year',
    );

    final response = await client.post(url, headers: await _getHeaders());

    _handleError(response);
  }

  void dispose() {
    client.close();
  }
}
