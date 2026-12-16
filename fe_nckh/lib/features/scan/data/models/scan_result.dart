import 'package:fe/features/recipe/recipe.dart';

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

    RecipeSuggestion? suggestion;
    final dynamic suggestionRaw =
        json['recipe_suggestion'] ?? json['ai_suggestion'];
    if (suggestionRaw != null && suggestionRaw is Map<String, dynamic>) {
      suggestion = RecipeSuggestion.fromJson(suggestionRaw);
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

  bool get hasRecipeSuggestion =>
      recipeSuggestion != null && recipeSuggestion!.hasRecipe;

  List<String> get matchedIngredientNames {
    return items
        .where((item) => item.matched && item.ingredientName != null)
        .map((item) => item.ingredientName!)
        .toList();
  }
}
