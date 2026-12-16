import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/scan_result.dart';
import 'api_config.dart';

class RecipeSuggestionApiService {
  static Future<RecipeSuggestion> suggestRecipes({
    required List<String> ingredients,
    Map<String, dynamic>? preferences,
    int? limitRecipes,
  }) async {
    Object? lastError;
    int? lastStatusCode;
    String? lastMessage;

    final Map<String, dynamic> payload = <String, dynamic>{
      'ingredients': ingredients,
      'preferences': ?preferences,
      'limit_recipes': ?limitRecipes,
    };

    for (final String base in ApiConfig.candidateBaseUrls) {
      final Uri uri = ApiConfig.buildUri(base, '/api/recipe/suggest');
      debugPrint('[RecipeSuggest] POST $uri ingredients=${ingredients.length}');

      try {
        final http.Response response = await http
            .post(
              uri,
              headers: const <String, String>{
                'Content-Type': 'application/json',
              },
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 45));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          final Map<String, dynamic> body =
              jsonDecode(response.body) as Map<String, dynamic>;
          final Map<String, dynamic> data =
              (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
          return RecipeSuggestion.fromJson(data);
        }

        lastStatusCode = response.statusCode;
        try {
          final Map<String, dynamic> body =
              jsonDecode(response.body) as Map<String, dynamic>;
          lastMessage = (body['error'] ?? body['message'] ?? '').toString();
        } catch (_) {
          lastMessage = response.body;
        }
      } catch (e) {
        lastError = e;
        debugPrint('[RecipeSuggest] ERROR $uri -> $e');
      }
    }

    if (lastStatusCode != null) {
      final String detail =
          (lastMessage != null && lastMessage.isNotEmpty) ? ': $lastMessage' : '';
      throw Exception('Gợi ý món thất bại (HTTP $lastStatusCode)$detail');
    }

    throw Exception('Không kết nối được API gợi ý món: $lastError');
  }
}
