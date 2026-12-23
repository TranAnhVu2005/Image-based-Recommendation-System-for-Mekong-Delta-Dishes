// Service gọi API `/api/ingredients` & `/api/categories`, có cache danh mục đầy đủ để autocomplete tức thì.
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/ingredient_category_item.dart';
import '../models/ingredient_item.dart';

class IngredientApiService {
  static List<IngredientItem>? _cachedCatalog;

  static Future<List<IngredientItem>> getAllIngredients({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedCatalog != null &&
        _cachedCatalog!.isNotEmpty) {
      return _cachedCatalog!;
    }

    final Map<String, dynamic> body = await ApiClient.getJson(
      ApiConfig.ingredientsPath,
      query: const <String, String>{'page': '1', 'per_page': '100'},
      timeout: const Duration(seconds: 6),
    );
    final List<IngredientItem> items = _mapList(
      body['data'],
      IngredientItem.fromJson,
    );
    if (items.isNotEmpty) {
      _cachedCatalog = items;
    }
    return items;
  }

  static Future<List<IngredientItem>> getRandomIngredients({
    int limit = 12,
    String? categoryId,
    bool datasetOnly = false,
  }) async {
    final Map<String, String> query = <String, String>{'limit': '$limit'};
    if (categoryId != null && categoryId.isNotEmpty) {
      query['category_id'] = categoryId;
    }
    if (datasetOnly) {
      query['dataset_only'] = 'true';
    }

    final Map<String, dynamic> body = await ApiClient.getJson(
      '${ApiConfig.ingredientsPath}/random',
      query: query,
      timeout: const Duration(seconds: 5),
    );
    return _mapList(body['data'], IngredientItem.fromJson);
  }

  static Future<List<IngredientItem>> getPopularIngredients({
    int limit = 8,
  }) async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      '${ApiConfig.ingredientsPath}/popular',
      query: <String, String>{'limit': '$limit'},
      timeout: const Duration(seconds: 5),
    );
    return _mapList(body['data'], IngredientItem.fromJson);
  }

  static Future<List<IngredientCategoryItem>> getCategories() async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      '/api/categories',
      timeout: const Duration(seconds: 5),
    );
    return _mapList(body['data'], IngredientCategoryItem.fromJson);
  }

  static Future<List<IngredientItem>> getIngredientsByCategory({
    required String categoryId,
    int limit = 50,
  }) async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      '${ApiConfig.ingredientsPath}/category/${Uri.encodeComponent(categoryId)}',
      query: <String, String>{'limit': '$limit'},
      timeout: const Duration(seconds: 5),
    );
    return _mapList(body['data'], IngredientItem.fromJson);
  }

  static Future<List<IngredientItem>> searchIngredients({
    required String keyword,
    int limit = 10,
  }) async {
    final String trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return <IngredientItem>[];
    }

    final Map<String, dynamic> body = await ApiClient.getJson(
      ApiConfig.ingredientsPath,
      query: <String, String>{
        'search': trimmed,
        'page': '1',
        'per_page': '$limit',
      },
      timeout: const Duration(seconds: 5),
    );
    return _mapList(body['data'], IngredientItem.fromJson);
  }

  static List<T> _mapList<T>(
    dynamic rawData,
    T Function(Map<String, dynamic>) mapper,
  ) {
    final List<dynamic> data = (rawData as List<dynamic>?) ?? <dynamic>[];
    return data.whereType<Map<String, dynamic>>().map(mapper).toList();
  }
}
