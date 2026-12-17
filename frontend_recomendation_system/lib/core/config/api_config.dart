import 'env_config.dart';

class ApiConfig {
  /// Base URL được nạp từ `frontend_recomendation_system/.env` (`API_BASE_URL`),
  /// có thể ghi đè lúc chạy bằng `--dart-define=API_BASE_URL=...`.
  static String get baseUrl => EnvConfig.apiBaseUrl;

  static Duration get defaultTimeout => EnvConfig.apiTimeout;
  static Duration get aiTimeout => EnvConfig.apiAiTimeout;
  static Duration get scanTimeout => EnvConfig.apiScanTimeout;

  static Uri buildUri(String path, {Map<String, String>? query}) {
    final Uri uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  static String get defaultUserId =>
      EnvConfig.getString('DEFAULT_USER_ID', fallback: 'mobile-demo-user');

  static const String healthPath = '/health';
  static const String ingredientsPath = '/api/ingredients';
  static const String pantryPath = '/api/pantry';
  static const String recipesPath = '/api/recipes';
  static const String recipeSuggestPath = '/api/recipe/suggest';
  static const String scanPath = '/api/scan';
  static const String chatSessionsPath = '/api/chat/sessions';
  static const String chatMessagesSuffix = '/messages';
}
