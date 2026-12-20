import 'package:fe/features/recipe/recipe.dart';

class ScanDetection {
  const ScanDetection({
    required this.detectedName,
    required this.confidence,
    required this.matched,
    this.labelEn,
    this.bbox,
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
  final String? labelEn;
  final List<double>? bbox;
  final String? ingredientId;
  final String? ingredientName;
  final String? ingredientIcon;
  final String? ingredientImageUrl;
  final String? ingredientCategoryName;
  final bool isManual;

  bool get hasValidBbox => bbox != null && bbox!.length == 4;

  static List<double>? _parseBbox(dynamic raw) {
    if (raw is! List || raw.length != 4) {
      return null;
    }
    final List<double> coords = <double>[];
    for (final dynamic value in raw) {
      if (value is num) {
        coords.add(value.toDouble());
      } else {
        final double? parsed = double.tryParse(value.toString());
        if (parsed == null) return null;
        coords.add(parsed);
      }
    }
    if (coords[2] <= coords[0] || coords[3] <= coords[1]) {
      return null;
    }
    return coords;
  }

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

    final String? rawLabelEn = json['label_en']?.toString().trim();
    final bool manualParsed =
        json['is_manual'] == true || json['isManual'] == true;

    return ScanDetection(
      detectedName: rawName,
      confidence: normalizedConfidence,
      matched: json['matched'] == true,
      labelEn: (rawLabelEn != null && rawLabelEn.isNotEmpty)
          ? rawLabelEn
          : null,
      bbox: _parseBbox(json['bbox']),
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
      if (labelEn != null) 'label_en': labelEn,
      if (bbox != null) 'bbox': bbox,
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
    this.modelName,
    this.inferenceTimeMs,
    this.imageWidth,
    this.imageHeight,
  });

  final String scanId;
  final List<ScanDetection> items;
  final RecipeSuggestion? recipeSuggestion;
  final String? modelName;
  final double? inferenceTimeMs;
  final int? imageWidth;
  final int? imageHeight;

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

    int? parsePositiveInt(dynamic raw) {
      final int? parsed = raw is num
          ? raw.toInt()
          : int.tryParse((raw ?? '').toString().trim());
      return (parsed != null && parsed > 0) ? parsed : null;
    }

    double? parseDouble(dynamic raw) {
      if (raw is num) return raw.toDouble();
      if (raw == null) return null;
      return double.tryParse(raw.toString().trim());
    }

    final String rawModel =
        (json['model_name'] ?? json['model'] ?? json['vision_provider'] ?? '')
            .toString()
            .trim();

    int? width;
    int? height;
    final dynamic imageSizeRaw = json['image_size'];
    if (imageSizeRaw is Map<String, dynamic>) {
      width = parsePositiveInt(imageSizeRaw['width']);
      height = parsePositiveInt(imageSizeRaw['height']);
    }

    return ScanResult(
      scanId: (json['id'] ?? '').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ScanDetection.fromJson)
          .toList(),
      recipeSuggestion: suggestion,
      modelName: rawModel.isNotEmpty ? rawModel : null,
      inferenceTimeMs: parseDouble(json['inference_time_ms']),
      imageWidth: width,
      imageHeight: height,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': scanId,
      'ingredients': items.map((ScanDetection item) => item.toJson()).toList(),
      'recipe_suggestion': recipeSuggestion?.toJson(),
      if (modelName != null) 'model_name': modelName,
      if (inferenceTimeMs != null) 'inference_time_ms': inferenceTimeMs,
      if (imageWidth != null && imageHeight != null)
        'image_size': <String, int>{
          'width': imageWidth!,
          'height': imageHeight!,
        },
    };
  }

  bool get hasRecipeSuggestion =>
      recipeSuggestion != null && recipeSuggestion!.hasRecipe;

  bool get hasBoundingBoxes =>
      imageWidth != null &&
      imageHeight != null &&
      items.any((ScanDetection item) => item.hasValidBbox);

  List<String> get matchedIngredientNames {
    return items
        .where((item) => item.matched && item.ingredientName != null)
        .map((item) => item.ingredientName!)
        .toList();
  }
}

/// Gộp danh sách nguyên liệu từ nhiều ảnh quét liên tiếp.
/// Khử trùng theo `ingredientId` hoặc tên chuẩn hóa, giữ bản ghi có `confidence` cao hơn
/// (ưu tiên giữ `isManual = true` nếu người dùng đã chỉnh tay).
List<ScanDetection> mergeScanDetections(
  List<ScanDetection> existing,
  List<ScanDetection> incoming,
) {
  String keyFor(ScanDetection d) {
    final String? id = d.ingredientId?.trim();
    if (id != null && id.isNotEmpty) return 'id:$id';
    final String name = (d.ingredientName ?? d.detectedName)
        .trim()
        .toLowerCase();
    return 'name:$name';
  }

  final Map<String, ScanDetection> merged = <String, ScanDetection>{};
  for (final ScanDetection item in existing) {
    final String k = keyFor(item);
    if (k.endsWith(':')) continue;
    merged[k] = item;
  }

  for (final ScanDetection item in incoming) {
    final String k = keyFor(item);
    if (k.endsWith(':')) continue;
    final ScanDetection? prev = merged[k];
    if (prev == null) {
      merged[k] = item;
    } else if (prev.isManual && !item.isManual) {
      continue;
    } else if (item.confidence > prev.confidence) {
      merged[k] = item;
    }
  }

  return merged.values.toList();
}
