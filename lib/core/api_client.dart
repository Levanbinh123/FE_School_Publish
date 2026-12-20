import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  String baseUrl = AppConfig.defaultBaseUrl;

  String? token;

  void Function()? onUnauthorized;

  // ============================================================
  // URI
  // ============================================================

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final base = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';

    final uri = Uri.parse('$base$normalizedPath');

    if (query == null || query.isEmpty) {
      return uri;
    }

    return uri.replace(
      queryParameters: query.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
    );
  }

  // ============================================================
  // HEADERS
  // ============================================================

  Map<String, String> _headers({bool json = false}) {
    final headers = <String, String>{'Accept': 'application/json'};

    if (json) {
      headers['Content-Type'] = 'application/json';
    }

    final currentToken = token?.trim();

    if (currentToken != null && currentToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $currentToken';
    }

    return headers;
  }

  // ============================================================
  // GET
  // ============================================================

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    return _send(() => http.get(_uri(path, query), headers: _headers()));
  }

  /// Authenticated binary download. Never decode an attachment as JSON/text.
  Future<Uint8List> downloadBytes(
    String path, {
    String contentType = 'application/octet-stream',
  }) async {
    final requestToken = token;
    try {
      final response = await http
          .get(_uri(path), headers: {..._headers(), 'Accept': contentType})
          .timeout(AppConfig.timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _handle(response, requestToken);
      }
      if (!(response.headers['content-type'] ?? '').startsWith(contentType) ||
          response.bodyBytes.isEmpty ||
          response.bodyBytes.length > 2 * 1024 * 1024) {
        throw ApiException('Máy chủ không trả về chứng từ hợp lệ.');
      }
      if (contentType == 'application/pdf' &&
          (response.bodyBytes.length < 5 ||
              String.fromCharCodes(response.bodyBytes.take(5)) != '%PDF-')) {
        throw ApiException('Máy chủ không trả về phiếu PDF hợp lệ.');
      }
      return response.bodyBytes;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Tải chứng từ quá lâu. Vui lòng thử lại.');
    } catch (e) {
      throw ApiException('Không thể tải chứng từ: $e');
    }
  }

  // ============================================================
  // POST
  // ============================================================

  Future<dynamic> post(String path, {Object? body}) {
    return _send(
      () => http.post(
        _uri(path),
        headers: _headers(json: true),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  // ============================================================
  // PUT
  // ============================================================

  Future<dynamic> put(String path, {Object? body}) {
    return _send(
      () => http.put(
        _uri(path),
        headers: _headers(json: true),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<dynamic> delete(String path, {Object? body}) {
    return _send(() async {
      final request = http.Request('DELETE', _uri(path));

      request.headers.addAll(_headers(json: body != null));

      if (body != null) {
        request.body = jsonEncode(body);
      }

      final response = await request.send();

      return http.Response.fromStream(response);
    });
  }

  // ============================================================
  // MULTIPART
  // ============================================================

  Future<dynamic> multipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) {
    return _send(() async {
      final request = http.MultipartRequest(method, _uri(path));

      request.headers.addAll(_headers());

      request.fields.addAll(fields);

      if (fileField != null) {
        if (fileBytes != null) {
          // Flutter Web: upload bằng bytes.
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              fileBytes,
              filename: fileName ?? 'attachment',
            ),
          );
        } else if (!kIsWeb && filePath != null && filePath.isNotEmpty) {
          // Windows / Android: upload bằng đường dẫn.
          request.files.add(
            await http.MultipartFile.fromPath(
              fileField,
              filePath,
              filename: fileName,
            ),
          );
        }
      }

      final response = await request.send();

      return http.Response.fromStream(response);
    });
  }

  // ============================================================
  // SEND REQUEST
  // ============================================================

  Future<dynamic> _send(Future<http.Response> Function() call) async {
    final requestToken = token;
    try {
      final response = await call().timeout(AppConfig.timeout);

      return _handle(response, requestToken);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Máy chủ phản hồi quá lâu. Vui lòng thử lại.');
    } on http.ClientException catch (e) {
      throw ApiException('Lỗi mạng hoặc CORS: ${e.message}');
    } catch (e) {
      throw ApiException('Không thể gửi yêu cầu đến máy chủ: $e');
    }
  }

  // ============================================================
  // HANDLE RESPONSE
  // ============================================================

  dynamic _handle(http.Response response, String? requestToken) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);

    dynamic data;

    if (body.trim().isNotEmpty) {
      try {
        data = jsonDecode(body);
      } catch (_) {
        data = null;
      }
    }

    // Thành công
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (data == null && body.trim().isNotEmpty) {
        if (body.trimLeft().startsWith('<')) {
          throw ApiException('Máy chủ trả về HTML thay vì dữ liệu API.');
        }
        return body;
      }
      return data;
    }

    // Unauthorized
    if (response.statusCode == 401) {
      if (requestToken != null && requestToken == token) {
        onUnauthorized?.call();
      }

      throw ApiException(
        _extractMessage(data) ??
            'Phiên đăng nhập đã hết hạn hoặc không hợp lệ.',
        statusCode: 401,
      );
    }

    // Forbidden
    if (response.statusCode == 403) {
      throw ApiException(
        _extractMessage(data) ??
            'Tài khoản không có quyền thực hiện thao tác này.',
        statusCode: 403,
      );
    }

    // Not Found
    if (response.statusCode == 404) {
      throw ApiException(
        _extractMessage(data) ?? 'Không tìm thấy đường dẫn hoặc dữ liệu (404).',
        statusCode: 404,
      );
    }

    // Other errors
    throw ApiException(
      _extractMessage(data) ??
          (data == null &&
                  body.trim().isNotEmpty &&
                  !body.trimLeft().startsWith('<') &&
                  body.length < 1000
              ? body
              : null) ??
          'Lỗi máy chủ (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  // ============================================================
  // EXTRACT ERROR MESSAGE
  // ============================================================

  String? _extractMessage(dynamic data) {
    if (data is String && data.trim().isNotEmpty) return data;
    if (data is Map) {
      if (data['message'] is String) {
        return data['message'] as String;
      }

      if (data['errors'] is Map) {
        final messages = <String>[];

        (data['errors'] as Map).forEach((_, value) {
          if (value is List) {
            messages.addAll(value.map((e) => e.toString()));
          }
        });

        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }

      if (data['title'] is String) {
        return data['title'] as String;
      }
    }

    return null;
  }

  // ============================================================
  // TOKEN HELPERS
  // ============================================================

  void setToken(String? value) {
    token = value?.trim();
  }

  void clearToken() {
    token = null;
  }
}

// ============================================================
// HELPERS
// ============================================================

dynamic unwrapData(dynamic res) =>
    (res is Map && res.containsKey('data')) ? res['data'] : res;

List<Map<String, dynamic>> asList(dynamic value) => (value is List)
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];
