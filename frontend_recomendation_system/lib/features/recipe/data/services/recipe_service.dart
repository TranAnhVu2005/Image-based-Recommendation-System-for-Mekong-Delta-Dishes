// Service gọi API `/api/recipes` (phân trang, tìm kiếm theo từ khóa, lọc danh mục/độ khó, lấy chi tiết món).
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/recipe.dart';
import '../models/recipe_detail.dart';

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

  static Future<List<Recipe>> getRandomRecipes({int limit = 4}) async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      '${ApiConfig.recipesPath}/random',
      query: <String, String>{'limit': '$limit'},
      timeout: const Duration(seconds: 5),
    );
    final List<dynamic> data = (body['data'] as List<dynamic>?) ?? <dynamic>[];
    return data
        .whereType<Map<String, dynamic>>()
        .map(Recipe.fromJson)
        .toList();
  }

  Future<RecipePage> fetchRecipes({
    int page = 1,
    int perPage = 10,
    String? search,
    String? difficulty,
    bool? isFeatured,
    String? ingredient,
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
    if (ingredient != null && ingredient.trim().isNotEmpty) {
      query['ingredient'] = ingredient.trim();
    }

    final Map<String, dynamic> root = await ApiClient.getJson(
      ApiConfig.recipesPath,
      query: query,
    );

    final List<dynamic> rawItems =
        (root['data'] as List<dynamic>?) ?? <dynamic>[];
    final List<Recipe> items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(Recipe.fromJson)
        .toList();

    final Map<String, dynamic> pagination =
        (root['pagination'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final int serverPage = _asInt(pagination['page'], fallback: page);
    final int serverPerPage = _asInt(
      pagination['per_page'],
      fallback: perPage,
    );
    final int total = _asInt(
      pagination['total'],
      fallback: ((serverPage - 1) * serverPerPage) + items.length,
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

  Future<RecipeDetail> fetchRecipeDetail(String recipeId) async {
    final String encodedId = Uri.encodeComponent(recipeId);
    final Map<String, dynamic> root = await ApiClient.getJson(
      '${ApiConfig.recipesPath}/$encodedId',
      query: const <String, String>{
        'include_ingredients': 'true',
        'include_steps': 'true',
      },
    );

    final Map<String, dynamic> detailMap =
        (root['data'] as Map<String, dynamic>?) ?? root;

    final List<RecipeIngredient> ingredients =
        ((detailMap['ingredients'] as List<dynamic>?) ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(RecipeIngredient.fromJson)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final List<RecipeStep> steps =
        ((detailMap['steps'] as List<dynamic>?) ?? <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(RecipeStep.fromJson)
            .toList()
          ..sort((a, b) {
            if (a.stepNumber == b.stepNumber) return 0;
            if (a.stepNumber == 0) return 1;
            if (b.stepNumber == 0) return -1;
            return a.stepNumber.compareTo(b.stepNumber);
          });

    return RecipeDetail.fromJson(
      detailMap,
      ingredientsOverride: ingredients,
      stepsOverride: steps,
    );
  }

  int _asInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
