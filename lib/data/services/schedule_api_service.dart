import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:school_ma/core/constants/api_constants.dart';
import 'package:school_ma/core/storage/token_storage.dart';

import 'package:school_ma/data/models/study_period/schedule.dart';
import 'package:school_ma/data/models/study_period/study_period.dart';

class ScheduleApiService {
  final http.Client client;

  ScheduleApiService({http.Client? client}) : client = client ?? http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await TokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Bạn chưa đăng nhập hoặc token đã hết hạn.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decode(http.Response response) {
    final body = utf8.decode(response.bodyBytes);

    dynamic data;

    if (body.trim().isNotEmpty) {
      try {
        data = jsonDecode(body);
      } catch (_) {
        data = body;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'HTTP ${response.statusCode}';

      if (data is Map) {
        message =
            (data['message'] ??
                    data['Message'] ??
                    data['error'] ??
                    data['title'] ??
                    message)
                .toString();
      } else if (data is String && data.isNotEmpty) {
        message = data;
      }

      throw Exception(message);
    }

    return data;
  }

  List<dynamic> _asList(dynamic data) {
    if (data is List) return data;

    if (data is Map) {
      for (final key in [
        'data',
        'Data',
        'items',
        'Items',
        'result',
        'Result',
      ]) {
        final value = data[key];

        if (value is List) return value;

        if (value is Map) {
          final nested = _asList(value);

          if (nested.isNotEmpty) return nested;
        }
      }
    }

    throw Exception('API không trả về danh sách hợp lệ: $data');
  }

  // ==========================================
  // GET ACTIVE STUDY PERIODS
  // ==========================================

  Future<List<StudyPeriod>> getActiveStudyPeriods() async {
    final uri = Uri.parse(ApiConstants.activeStudyPeriods);

    final response = await client.get(uri, headers: await _headers());

    final data = _decode(response);

    debugPrint('========== ACTIVE STUDY PERIODS ==========');
    debugPrint('URL: $uri');
    debugPrint('BODY: ${response.body}');

    return _asList(data)
        .whereType<Map>()
        .map((item) => StudyPeriod.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  // ==========================================
  // GET SCHEDULES
  // ==========================================

  Future<List<Schedule>> getSchedules() async {
    final uri = Uri.parse(ApiConstants.schedules);

    final response = await client.get(uri, headers: await _headers());

    final data = _decode(response);

    debugPrint('========== GET SCHEDULES ==========');
    debugPrint('URL: $uri');
    debugPrint('STATUS: ${response.statusCode}');
    debugPrint('BODY: ${response.body}');

    final items = _asList(data);

    return items.map((item) {
      if (item is! Map) {
        throw Exception('Schedule không đúng định dạng: $item');
      }

      return Schedule.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  // ==========================================
  // CREATE SCHEDULE
  // ==========================================

  Future<void> createSchedule({
    required int classSessionId,
    required int day,
    required int startPeriodId,
    required int endPeriodId,
  }) async {
    final uri = Uri.parse(ApiConstants.schedules);

    final payload = {
      'classSessionId': classSessionId,
      'day': day,
      'startPeriodId': startPeriodId,
      'endPeriodId': endPeriodId,
    };

    debugPrint('CREATE SCHEDULE: $payload');

    final response = await client.post(
      uri,
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    _decode(response);
  }

  // ==========================================
  // DELETE SCHEDULE
  // ==========================================

  Future<void> deleteSchedule(int id) async {
    final uri = Uri.parse('${ApiConstants.schedules}/$id');

    final response = await client.delete(uri, headers: await _headers());

    _decode(response);
  }

  void dispose() {
    client.close();
  }
}
