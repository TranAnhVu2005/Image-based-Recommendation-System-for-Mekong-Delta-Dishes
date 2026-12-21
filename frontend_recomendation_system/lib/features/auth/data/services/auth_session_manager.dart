import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';

/// Quản lý phiên đăng nhập JWT toàn ứng dụng, hỗ trợ tùy chọn **"Ghi nhớ đăng nhập"**.
class AuthSessionManager {
  AuthSessionManager._();

  static const String _tokenKey = 'bep_que_auth_token_v1';
  static const String _userKey = 'bep_que_auth_user_v1';
  static const String _rememberKey = 'bep_que_auth_remember_v1';

  /// `GoRouter` lắng nghe notifier này để tự chuyển hướng giữa `/auth` và `/home`.
  static final ValueNotifier<AuthUser?> currentUserNotifier =
      ValueNotifier<AuthUser?>(null);

  static String? _accessToken;

  static String? get accessToken => _accessToken;
  static AuthUser? get currentUser => currentUserNotifier.value;
  static bool get isLoggedIn =>
      _accessToken != null &&
      _accessToken!.isNotEmpty &&
      currentUserNotifier.value != null;

  /// Headers xác thực tự động đính kèm vào mọi request qua `ApiClient`.
  static Map<String, String> buildAuthHeaders() {
    final Map<String, String> headers = <String, String>{};
    final String? token = _accessToken;
    final AuthUser? user = currentUserNotifier.value;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (user != null && user.id.isNotEmpty) {
      headers['X-User-Id'] = user.id;
    }
    return headers;
  }

  /// Khôi phục phiên đăng nhập đã lưu (nếu trước đó người dùng chọn Ghi nhớ đăng nhập).
  static Future<void> init() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool remember = prefs.getBool(_rememberKey) ?? false;
    if (!remember) {
      _accessToken = null;
      currentUserNotifier.value = null;
      return;
    }

    final String? savedToken = prefs.getString(_tokenKey);
    final String? savedUserRaw = prefs.getString(_userKey);
    if (savedToken == null ||
        savedToken.trim().isEmpty ||
        savedUserRaw == null ||
        savedUserRaw.trim().isEmpty) {
      _accessToken = null;
      currentUserNotifier.value = null;
      return;
    }

    try {
      final Map<String, dynamic> userJson =
          jsonDecode(savedUserRaw) as Map<String, dynamic>;
      final AuthUser user = AuthUser.fromJson(userJson);
      if (user.id.isEmpty) {
        await clearSession();
        return;
      }
      _accessToken = savedToken.trim();
      currentUserNotifier.value = user;
    } catch (_) {
      await clearSession();
    }
  }

  /// Lưu phiên đăng nhập mới. Nếu `rememberMe == true`, ghi xuống `SharedPreferences`
  /// để lần mở app sau không cần đăng nhập lại.
  static Future<void> saveSession({
    required String token,
    required AuthUser user,
    required bool rememberMe,
  }) async {
    _accessToken = token.trim();
    currentUserNotifier.value = user;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setBool(_rememberKey, true);
      await prefs.setString(_tokenKey, _accessToken!);
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
    } else {
      await prefs.remove(_rememberKey);
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
    }
  }

  static Future<void> clearSession() async {
    _accessToken = null;
    currentUserNotifier.value = null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_rememberKey);
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}
