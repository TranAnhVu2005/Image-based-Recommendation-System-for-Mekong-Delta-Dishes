class ScanDetection {
  const ScanDetection({
    required this.detectedName,
    required this.confidence,
    required this.matched,
    this.ingredientId,
    this.ingredientName,
    this.ingredientIcon,
    this.ingredientImageUrl,
    this.ingredientCategoryName,
    this.isManual = false,
  });

  final String detectedName;
  final double confidence;
  final bool matched;
  final String? ingredientId;
  final String? ingredientName;
  final String? ingredientIcon;
  final String? ingredientImageUrl;
  final String? ingredientCategoryName;
  final bool isManual;

  factory ScanDetection.fromJson(Map<String, dynamic> json) {
    final dynamic confidenceRaw = json['confidence'];
    final double normalizedConfidence = confidenceRaw is num
        ? confidenceRaw.toDouble()
        : double.tryParse((confidenceRaw ?? '').toString()) ?? 0.0;

    final Map<String, dynamic>? ingredient =
        json['ingredient'] is Map<String, dynamic>
        ? json['ingredient'] as Map<String, dynamic>
        : null;
    final Map<String, dynamic>? category =
        ingredient != null && ingredient['category'] is Map<String, dynamic>
        ? ingredient['category'] as Map<String, dynamic>
        : null;

    final String rawName = (json['detected_name'] ??
            json['name'] ??
            json['label'] ??
            json['label_en'] ??
            '')
        .toString();

    final bool manualParsed =
        json['is_manual'] == true || json['isManual'] == true;

    return ScanDetection(
      detectedName: rawName,
      confidence: normalizedConfidence,
      matched: json['matched'] == true,
      ingredientId: ingredient == null
          ? null
          : (ingredient['id'] ?? '').toString(),
      ingredientName: ingredient == null
          ? (rawName.isNotEmpty ? rawName : null)
          : (ingredient['name'] ?? rawName).toString(),
      ingredientIcon: ingredient == null
          ? null
          : (ingredient['icon'] ?? '🥬').toString(),
      ingredientImageUrl: ingredient == null
          ? null
          : (ingredient['image_url'] ?? '').toString(),
      ingredientCategoryName: category == null
          ? null
          : (category['name'] ?? '').toString(),
      isManual: manualParsed,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'detected_name': detectedName,
      'confidence': confidence,
      'matched': matched,
      'is_manual': isManual,
      'ingredient': <String, dynamic>{
        'id': ingredientId,
        'name': ingredientName,
        'icon': ingredientIcon,
        'image_url': ingredientImageUrl,
        'category': <String, dynamic>{'name': ingredientCategoryName},
      },
    };
  }
}

/// Model chứa thông tin gợi ý công thức thay thế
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

  /// Tính phần trăm nguyên liệu khớp
  double get matchPercent {
    final int total = matchedCount + missingCount;
    if (total == 0) return 0;
    return matchedCount / total;
  }
}

/// Model chứa gợi ý công thức từ AI service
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

    // Parse best_recipe - có thể là string hoặc object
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

    // Parse direct fields nếu có
    recipeId ??= json['recipe_id']?.toString();
    imageUrl ??= json['image_url']?.toString();
    cookTimeMinutes ??= parseInt(json['cook_time_minutes']);
    difficulty ??= json['difficulty']?.toString();
    servings ??= parseInt(json['servings']);

    // Parse lists (hỗ trợ cả List và String nhiều dòng)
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

    // Parse alternative recipes
    List<AlternativeRecipe> parseAlternatives(dynamic raw) {
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(AlternativeRecipe.fromJson)
            .toList();
      }
      return <AlternativeRecipe>[];
    }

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
      'error': error,
      'error_message': errorMessage,
    };
  }

  bool get hasRecipe => 
      (bestRecipe != null && bestRecipe!.isNotEmpty) || 
      alternativeRecipes.isNotEmpty;
}

class ScanResult {
  const ScanResult({
    required this.scanId,
    required this.items,
    this.recipeSuggestion,
  });

  final String scanId;
  final List<ScanDetection> items;
  final RecipeSuggestion? recipeSuggestion;

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawItems =
        (json['matched_ingredients'] as List<dynamic>?) ??
        (json['ingredients'] as List<dynamic>?) ??
        (json['raw_detections'] as List<dynamic>?) ??
        <dynamic>[];

    // Parse recipe_suggestion nếu có (fallback sang ai_suggestion nếu cần)
    RecipeSuggestion? suggestion;
    final dynamic suggestionRaw =
        json['recipe_suggestion'] ?? json['ai_suggestion'];
    if (suggestionRaw != null && suggestionRaw is Map<String, dynamic>) {
      suggestion = RecipeSuggestion.fromJson(
        suggestionRaw,
      );
    }

    return ScanResult(
      scanId: (json['id'] ?? '').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ScanDetection.fromJson)
          .toList(),
      recipeSuggestion: suggestion,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': scanId,
      'ingredients': items.map((ScanDetection item) => item.toJson()).toList(),
      'recipe_suggestion': recipeSuggestion?.toJson(),
    };
  }

  /// Kiểm tra có gợi ý công thức hay không
  bool get hasRecipeSuggestion =>
      recipeSuggestion != null && recipeSuggestion!.hasRecipe;

  /// Lấy danh sách tên nguyên liệu đã match
  List<String> get matchedIngredientNames {
    return items
        .where((item) => item.matched && item.ingredientName != null)
        .map((item) => item.ingredientName!)
        .toList();
  }
}
