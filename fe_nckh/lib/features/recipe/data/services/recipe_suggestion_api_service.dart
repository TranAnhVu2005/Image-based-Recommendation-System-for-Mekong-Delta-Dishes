import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/recipe_suggestion.dart';

class RecipeSuggestionApiService {
  static Future<RecipeSuggestion> suggestRecipes({
    required List<String> ingredients,
    Map<String, dynamic>? preferences,
    int? limitRecipes,
  }) async {
    final Map<String, dynamic> payload = <String, dynamic>{
      'ingredients': ingredients,
      'preferences': ?preferences,
      'limit_recipes': ?limitRecipes,
    };

    final Map<String, dynamic> body = await ApiClient.postJson(
      ApiConfig.recipeSuggestPath,
      body: payload,
      timeout: const Duration(seconds: 45),
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return RecipeSuggestion.fromJson(data);
  }
}
