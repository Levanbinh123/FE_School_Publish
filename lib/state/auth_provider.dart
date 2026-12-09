import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../core/models.dart';
import '../core/school_api.dart';

class AuthProvider extends ChangeNotifier {
  static const _kBaseUrl = 'base_url';
  static const _kToken = 'token';
  static const _kUserId = 'user_id';
  static const _kEmail = 'email';
  static const _kName = 'full_name';
  static const _kRoles = 'roles';

  UserSession? session;
  bool initializing = true;
  bool loading = false;
  String? error;

  String get baseUrl => ApiClient.instance.baseUrl;

  /// Khôi phục phiên đăng nhập đã lưu (nếu có).
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    ApiClient.instance.baseUrl =
        prefs.getString(_kBaseUrl) ?? AppConfig.defaultBaseUrl;
    ApiClient.instance.onUnauthorized = _handleExpired;

    final token = prefs.getString(_kToken);
    if (token != null && !_isExpired(token)) {
      session = UserSession(
        token: token,
        userId: prefs.getString(_kUserId) ?? '',
        email: prefs.getString(_kEmail) ?? '',
        fullName: prefs.getString(_kName),
        roles: prefs.getStringList(_kRoles) ?? [],
      );
      ApiClient.instance.token = token;
    }
    initializing = false;
    notifyListeners();
  }

  Future<void> setBaseUrl(String url) async {
    var u = url.trim();
    if (u.isEmpty) return;
    if (!u.startsWith('http')) u = 'http://$u';
    if (u.endsWith('/')) u = u.substring(0, u.length - 1);
    ApiClient.instance.baseUrl = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, u);
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final s = await SchoolApi.instance.login(email.trim(), password);
      if (!s.isStudent && !s.isTeacher && !s.isStaff) {
        error = 'Tài khoản "${s.roles.join(', ')}" không có quyền dùng ứng dụng này. '
            'App dành cho Sinh viên, Giáo viên, Quản trị và Kế toán.';
        return false;
      }
      session = s;
      ApiClient.instance.token = s.token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kToken, s.token);
      await prefs.setString(_kUserId, s.userId);
      await prefs.setString(_kEmail, s.email);
      await prefs.setString(_kName, s.fullName ?? '');
      await prefs.setStringList(_kRoles, s.roles);
      return true;
    } on ApiException catch (e) {
      error = e.statusCode == 401 ? 'Email hoặc mật khẩu không đúng.' : e.message;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await SchoolApi.instance.logout();
    await _clear();
  }

  void _handleExpired() {
    if (session == null) return; // đang ở màn đăng nhập
    _clear();
  }

  Future<void> _clear() async {
    session = null;
    ApiClient.instance.token = null;
    final prefs = await SharedPreferences.getInstance();
    for (final k in [_kToken, _kUserId, _kEmail, _kName, _kRoles]) {
      await prefs.remove(k);
    }
    notifyListeners();
  }

  /// Kiểm tra hạn của JWT (claim "exp") để khỏi dùng token đã hết hạn.
  bool _isExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final json = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = RegExp(r'"exp"\s*:\s*(\d+)').firstMatch(json)?.group(1);
      if (exp == null) return false;
      return DateTime.fromMillisecondsSinceEpoch(int.parse(exp) * 1000)
          .isBefore(DateTime.now());
    } catch (_) {
      return true;
    }
  }
}
