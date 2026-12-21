import 'package:fe/core/network/api_client.dart';
import '../models/auth_user.dart';

/// Dịch vụ gọi API xác thực (`/api/auth/*`) của Backend Spring Boot.
class AuthApiService {
  AuthApiService._();

  static Future<AuthSessionResponse> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    final Map<String, dynamic> body = await ApiClient.postJson(
      '/api/auth/login',
      body: <String, dynamic>{
        'identifier': identifier.trim(),
        'password': password,
        'remember_me': rememberMe,
      },
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return AuthSessionResponse.fromJson(data);
  }

  static Future<AuthSessionResponse> register({
    required String username,
    String? email,
    required String fullName,
    required String password,
    required bool rememberMe,
  }) async {
    final Map<String, dynamic> payload = <String, dynamic>{
      'username': username.trim(),
      'full_name': fullName.trim(),
      'password': password,
      'remember_me': rememberMe,
    };
    if (email != null && email.trim().isNotEmpty) {
      payload['email'] = email.trim();
    }

    final Map<String, dynamic> body = await ApiClient.postJson(
      '/api/auth/register',
      body: payload,
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return AuthSessionResponse.fromJson(data);
  }

  static Future<void> logout() async {
    try {
      await ApiClient.postJson('/api/auth/logout');
    } catch (_) {
      // Nếu mất mạng khi đăng xuất vẫn xóa phiên cục bộ để người dùng thoát ngay.
    }
  }
}
