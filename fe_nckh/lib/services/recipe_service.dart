import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/constants.dart';
import '../models/models.dart';

class RecipePage {
  const RecipePage({
    required this.items,
    required this.page,
    required this.perPage,
    required this.total,
    required this.hasNextPage,
  });

  final List<Recipe> items;
  final int page;
  final int perPage;
  final int total;
  final bool hasNextPage;
}

class RecipeService {
  const RecipeService();

  Future<RecipePage> fetchRecipes({
    int page = 1,
    int perPage = 10,
    String? search,
    String? difficulty,
    bool? isFeatured,
  }) async {
    final Map<String, String> query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
    };

    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    if (difficulty != null && difficulty.trim().isNotEmpty) {
      query['difficulty'] = difficulty.trim();
    }

    if (isFeatured != null) {
      query['is_featured'] = isFeatured.toString();
    }

    final http.Response response = await _getWithFallback(
      ApiConfig.recipesPath,
      query: query,
    );

    final dynamic decoded = jsonDecode(response.body);
    final Map<String, dynamic> root = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{};

    final List<dynamic> rawItems = _extractItems(root, decoded);
    final List<Recipe> items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(Recipe.fromJson)
        .toList();

    final int serverPage = _asInt(root['page'], fallback: page);
    final int serverPerPage = _asInt(root['per_page'], fallback: perPage);
    final int total = _extractTotal(
      root,
      items.length,
      serverPage,
      serverPerPage,
    );
    final bool hasNextPage = (serverPage * serverPerPage) < total;

    return RecipePage(
      items: items,
      page: serverPage,
      perPage: serverPerPage,
      total: total,
      hasNextPage: hasNextPage,
    );
  }

  Future<http.Response> _getWithFallback(
    String path, {
    Map<String, String>? query,
  }) async {
    Object? lastError;
    int? lastStatusCode;

    for (final String base in ApiConfig.candidateBaseUrls) {
      final Uri uri = ApiConfig.buildUri(base, path, query: query);
      try {
        final http.Response response = await http
            .get(uri)
            .timeout(const Duration(seconds: 15));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }
        lastStatusCode = response.statusCode;
      } catch (e) {
        lastError = e;
      }
    }

    if (lastStatusCode != null) {
      throw Exception('Không thể tải dữ liệu công thức (HTTP $lastStatusCode)');
    }
    throw Exception('Không kết nối được API công thức: $lastError');
  }

  Future<RecipeDetail> fetchRecipeDetail(String recipeId) async {
    final String encodedId = Uri.encodeComponent(recipeId);
    final String path = '${ApiConfig.recipesPath}/$encodedId';

    final Map<String, dynamic> detailMap = await _getAsMap(
      path,
      query: const <String, String>{
        'include_ingredients': 'true',
        'include_steps': 'true',
      },
    );

    List<RecipeIngredient> ingredients = _extractIngredients(detailMap);
    List<RecipeStep> steps = _extractSteps(detailMap);

    if (ingredients.isEmpty) {
      ingredients = await _fetchIngredientsFallback(encodedId);
    }

    if (steps.isEmpty) {
      steps = await _fetchStepsFallback(encodedId);
    }

    return RecipeDetail.fromJson(
      detailMap,
      ingredientsOverride: ingredients,
      stepsOverride: steps,
    );
  }

  Future<List<RecipeIngredient>> _fetchIngredientsFallback(
    String encodedId,
  ) async {
    final String path = '${ApiConfig.recipesPath}/$encodedId/ingredients';
    final Map<String, dynamic> map = await _getAsMap(path);
    return _extractIngredients(map);
  }

  Future<List<RecipeStep>> _fetchStepsFallback(String encodedId) async {
    final String path = '${ApiConfig.recipesPath}/$encodedId/steps';
    final Map<String, dynamic> map = await _getAsMap(path);
    return _extractSteps(map);
  }

  Future<Map<String, dynamic>> _getAsMap(
    String path, {
    Map<String, String>? query,
  }) async {
    final http.Response response = await _getWithFallback(path, query: query);

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      final dynamic data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      return decoded;
    }

    throw Exception('Invalid response format from $path');
  }

  List<RecipeIngredient> _extractIngredients(Map<String, dynamic> map) {
    final List<dynamic> raw = _extractItemsByKeys(map, const <String>[
      'ingredients',
      'recipe_ingredients',
    ]);

    return raw
        .whereType<Map<String, dynamic>>()
        .map(RecipeIngredient.fromJson)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  List<RecipeStep> _extractSteps(Map<String, dynamic> map) {
    final List<dynamic> raw = _extractItemsByKeys(map, const <String>[
      'steps',
      'recipe_steps',
    ]);

    return raw
        .whereType<Map<String, dynamic>>()
        .map(RecipeStep.fromJson)
        .toList()
      ..sort((a, b) {
        if (a.stepNumber == b.stepNumber) return 0;
        if (a.stepNumber == 0) return 1;
        if (b.stepNumber == 0) return -1;
        return a.stepNumber.compareTo(b.stepNumber);
      });
  }

  List<dynamic> _extractItemsByKeys(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final dynamic value = map[key];
      if (value is List<dynamic>) return value;
      if (value is Map<String, dynamic>) {
        final dynamic nested =
            value['items'] ?? value['results'] ?? value['data'];
        if (nested is List<dynamic>) return nested;
      }
    }

    final dynamic data = map['data'];
    if (data is List<dynamic>) return data;
    if (data is Map<String, dynamic>) {
      final dynamic nested =
          data['items'] ??
          data['results'] ??
          data['ingredients'] ??
          data['steps'];
      if (nested is List<dynamic>) return nested;
    }

    final dynamic nestedItems = map['items'];
    if (nestedItems is List<dynamic>) return nestedItems;

    final dynamic nestedResults = map['results'];
    if (nestedResults is List<dynamic>) return nestedResults;

    return <dynamic>[];
  }

  List<dynamic> _extractItems(Map<String, dynamic> root, dynamic decoded) {
    if (decoded is List<dynamic>) return decoded;

    final dynamic data = root['data'];
    if (data is List<dynamic>) return data;

    if (data is Map<String, dynamic>) {
      final dynamic nested =
          data['items'] ?? data['results'] ?? data['recipes'];
      if (nested is List<dynamic>) return nested;
    }

    final dynamic direct = root['items'] ?? root['results'] ?? root['recipes'];
    if (direct is List<dynamic>) return direct;

    return <dynamic>[];
  }

  int _extractTotal(
    Map<String, dynamic> root,
    int currentLength,
    int page,
    int perPage,
  ) {
    final int direct = _asInt(root['total'], fallback: -1);
    if (direct >= 0) return direct;

    final dynamic data = root['data'];
    if (data is Map<String, dynamic>) {
      final int nested = _asInt(data['total'], fallback: -1);
      if (nested >= 0) return nested;
    }

    // Fallback when backend does not return total.
    return ((page - 1) * perPage) + currentLength;
  }

  int _asInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
