import 'package:flutter/foundation.dart';

class ApiConfig {
  // Override with: flutter run --dart-define=API_BASE_URL=https://your-api-host
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }

    if (kIsWeb) {
      return 'http://localhost:5000';
    }

    return 'http://127.0.0.1:5000';
  }

  static Uri buildUri(String path, {Map<String, String>? query}) {
    final Uri uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  static const String ingredientsPath = '/api/ingredients';
  static const String recipesPath = '/api/recipes';
  static const String recipeSuggestPath = '/api/recipe/suggest';
  static const String scanPath = '/api/scan';
  static const String chatSessionsPath = '/api/chat/sessions';
  static const String chatMessagesSuffix = '/messages';
}
