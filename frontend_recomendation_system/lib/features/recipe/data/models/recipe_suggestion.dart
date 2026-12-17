/// Model chứa thông tin gợi ý công thức thay thế.
class AlternativeRecipe {
  const AlternativeRecipe({
    required this.id,
    required this.name,
    required this.matchedCount,
    required this.missingCount,
    this.matchedIngredients = const <String>[],
    this.missingIngredients = const <String>[],
    this.imageUrl,
    this.cookTimeMinutes,
    this.difficulty,
    this.description,
  });

  final String id;
  final String name;
  final int matchedCount;
  final int missingCount;
  final List<String> matchedIngredients;
  final List<String> missingIngredients;
  final String? imageUrl;
  final int? cookTimeMinutes;
  final String? difficulty;
  final String? description;

  factory AlternativeRecipe.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((dynamic e) => e.toString().trim())
            .where((String s) => s.isNotEmpty)
            .toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        return raw
            .split(RegExp(r'\r?\n'))
            .map((String e) => e.trim())
            .where((String s) => s.isNotEmpty)
            .toList();
      }
      return <String>[];
    }

    int? parseInt(dynamic raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim());
      return null;
    }

    return AlternativeRecipe(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      matchedCount: parseInt(json['matched_count']) ?? 0,
      missingCount: parseInt(json['missing_count']) ?? 0,
      matchedIngredients: parseStringList(json['matched_ingredients']),
      missingIngredients: parseStringList(json['missing_ingredients']),
      imageUrl: json['image_url']?.toString(),
      cookTimeMinutes: parseInt(json['cook_time_minutes']),
      difficulty: json['difficulty']?.toString(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'matched_count': matchedCount,
      'missing_count': missingCount,
      'matched_ingredients': matchedIngredients,
      'missing_ingredients': missingIngredients,
      'image_url': imageUrl,
      'cook_time_minutes': cookTimeMinutes,
      'difficulty': difficulty,
      'description': description,
    };
  }

  /// Tính phần trăm nguyên liệu khớp.
  double get matchPercent {
    final int total = matchedCount + missingCount;
    if (total == 0) return 0;
    return matchedCount / total;
  }
}

/// Model chứa gợi ý công thức từ AI service hoặc DB fallback.
class RecipeSuggestion {
  const RecipeSuggestion({
    this.bestRecipe,
    this.recipeId,
    this.reason,
    this.imageUrl,
    this.cookTimeMinutes,
    this.difficulty,
    this.servings,
    this.matchedIngredients = const <String>[],
    this.missingIngredients = const <String>[],
    this.substitutions = const <String>[],
    this.instructions = const <String>[],
    this.alternativeRecipes = const <AlternativeRecipe>[],
    this.source,
    this.error = false,
    this.errorMessage,
  });

  final String? bestRecipe;
  final String? recipeId;
  final String? reason;
  final String? imageUrl;
  final int? cookTimeMinutes;
  final String? difficulty;
  final int? servings;
  final List<String> matchedIngredients;
  final List<String> missingIngredients;
  final List<String> substitutions;
  final List<String> instructions;
  final List<AlternativeRecipe> alternativeRecipes;
  final String? source;
  final bool error;
  final String? errorMessage;

  factory RecipeSuggestion.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const RecipeSuggestion();
    }

    int? parseInt(dynamic raw) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim());
      return null;
    }

    String? bestRecipeName;
    String? recipeId;
    String? imageUrl;
    int? cookTimeMinutes;
    String? difficulty;
    int? servings;

    final dynamic bestRecipeRaw = json['best_recipe'];
    if (bestRecipeRaw is String) {
      bestRecipeName = bestRecipeRaw.trim();
    } else if (bestRecipeRaw is Map<String, dynamic>) {
      bestRecipeName = (bestRecipeRaw['name'] ?? '').toString().trim();
      recipeId = (bestRecipeRaw['id'] ?? '').toString();
      imageUrl = bestRecipeRaw['image_url']?.toString();
      cookTimeMinutes = parseInt(bestRecipeRaw['cook_time_minutes']);
      difficulty = bestRecipeRaw['difficulty']?.toString();
      servings = parseInt(bestRecipeRaw['servings']);
    }

    recipeId ??= json['recipe_id']?.toString();
    imageUrl ??= json['image_url']?.toString();
    cookTimeMinutes ??= parseInt(json['cook_time_minutes']);
    difficulty ??= json['difficulty']?.toString();
    servings ??= parseInt(json['servings']);

    List<String> parseStringList(dynamic raw) {
      if (raw is List) {
        return raw
            .map((dynamic e) => e.toString().trim())
            .where((String s) => s.isNotEmpty)
            .toList();
      }
      if (raw is String && raw.trim().isNotEmpty) {
        return raw
            .split(RegExp(r'\r?\n'))
            .map((String e) => e.trim())
            .where((String s) => s.isNotEmpty)
            .toList();
      }
      return <String>[];
    }

    List<AlternativeRecipe> parseAlternatives(dynamic raw) {
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(AlternativeRecipe.fromJson)
            .toList();
      }
      return <AlternativeRecipe>[];
    }

    final String rawSource = (json['source'] ?? '').toString().trim();

    return RecipeSuggestion(
      bestRecipe: bestRecipeName,
      recipeId: recipeId,
      reason: json['reason']?.toString(),
      imageUrl: imageUrl,
      cookTimeMinutes: cookTimeMinutes,
      difficulty: difficulty,
      servings: servings,
      matchedIngredients: parseStringList(json['matched_ingredients']),
      missingIngredients: parseStringList(json['missing_ingredients']),
      substitutions: parseStringList(json['substitutions']),
      instructions: parseStringList(json['instructions']),
      alternativeRecipes: parseAlternatives(json['alternative_recipes']),
      source: rawSource.isNotEmpty ? rawSource : null,
      error: json['error'] == true,
      errorMessage:
          json['message']?.toString() ?? json['error_message']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'best_recipe': bestRecipe,
      'recipe_id': recipeId,
      'reason': reason,
      'image_url': imageUrl,
      'cook_time_minutes': cookTimeMinutes,
      'difficulty': difficulty,
      'servings': servings,
      'matched_ingredients': matchedIngredients,
      'missing_ingredients': missingIngredients,
      'substitutions': substitutions,
      'instructions': instructions,
      'alternative_recipes': alternativeRecipes.map((e) => e.toJson()).toList(),
      if (source != null) 'source': source,
      'error': error,
      'error_message': errorMessage,
    };
  }

  bool get hasRecipe =>
      (bestRecipe != null && bestRecipe!.isNotEmpty) ||
      alternativeRecipes.isNotEmpty;
}
