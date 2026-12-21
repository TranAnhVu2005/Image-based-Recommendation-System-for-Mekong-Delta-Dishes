/// Thông tin tài khoản người dùng Bếp Quê trả về từ `/api/auth/*`.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    this.email,
    required this.fullName,
  });

  final String id;
  final String username;
  final String? email;
  final String fullName;

  String get displayName =>
      fullName.trim().isNotEmpty ? fullName.trim() : username;

  String get initialLetter {
    final String name = displayName;
    return name.isEmpty ? 'B' : name.substring(0, 1).toUpperCase();
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'username': username,
      'email': email,
      'full_name': fullName,
    };
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final String rawEmail = (json['email'] ?? '').toString().trim();
    return AuthUser(
      id: (json['id'] ?? '').toString().trim(),
      username: (json['username'] ?? '').toString().trim(),
      email: rawEmail.isNotEmpty ? rawEmail : null,
      fullName: (json['full_name'] ?? '').toString().trim(),
    );
  }
}

class AuthSessionResponse {
  const AuthSessionResponse({
    required this.token,
    required this.expiresInSeconds,
    required this.rememberMe,
    required this.user,
  });

  final String token;
  final int expiresInSeconds;
  final bool rememberMe;
  final AuthUser user;

  factory AuthSessionResponse.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> userMap =
        json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    return AuthSessionResponse(
      token: (json['token'] ?? '').toString().trim(),
      expiresInSeconds: (json['expires_in_seconds'] is num)
          ? (json['expires_in_seconds'] as num).toInt()
          : 86400,
      rememberMe: json['remember_me'] == true,
      user: AuthUser.fromJson(userMap),
    );
  }
}
