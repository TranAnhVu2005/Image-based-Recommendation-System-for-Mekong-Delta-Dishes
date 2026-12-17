import 'package:fe/features/recipe/recipe.dart';
import 'scan_result.dart';

class ScanHistoryItem {
  const ScanHistoryItem({
    required this.scanId,
    required this.createdAt,
    required this.items,
    this.recipeSuggestion,
  });

  final String scanId;
  final DateTime createdAt;
  final List<ScanDetection> items;
  final RecipeSuggestion? recipeSuggestion;

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawItems =
        (json['items'] as List<dynamic>?) ?? <dynamic>[];

    // Parse recipe suggestion nếu có
    RecipeSuggestion? suggestion;
    if (json['recipe_suggestion'] != null &&
        json['recipe_suggestion'] is Map<String, dynamic>) {
      suggestion = RecipeSuggestion.fromJson(
        json['recipe_suggestion'] as Map<String, dynamic>,
      );
    }

    return ScanHistoryItem(
      scanId: (json['scan_id'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ScanDetection.fromJson)
          .toList(),
      recipeSuggestion: suggestion,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'scan_id': scanId,
      'created_at': createdAt.toIso8601String(),
      'items': items.map((ScanDetection item) => item.toJson()).toList(),
      'recipe_suggestion': recipeSuggestion?.toJson(),
    };
  }
}
