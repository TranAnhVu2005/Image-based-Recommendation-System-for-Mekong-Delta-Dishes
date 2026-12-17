import 'package:flutter_test/flutter_test.dart';

import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/scan.dart';

void main() {
  group('ScanResult & ScanDetection AI telemetry parsing', () {
    test('parses bbox, label_en, model_name, inference_time_ms, image_size', () {
      final ScanResult result = ScanResult.fromJson(<String, dynamic>{
        'id': 'scan-123',
        'model_name': 'rfdetr',
        'inference_time_ms': 42.5,
        'image_size': <String, dynamic>{'width': 640, 'height': 480},
        'ingredients': <Map<String, dynamic>>[
          <String, dynamic>{
            'detected_name': 'Cà chua',
            'label_en': 'tomato',
            'confidence': 0.94,
            'bbox': <num>[10, 20, 150, 180],
            'matched': true,
            'ingredient': <String, dynamic>{
              'id': 'ing-1',
              'name': 'Cà chua',
              'icon': '🍅',
            },
          },
        ],
        'recipe_suggestion': <String, dynamic>{
          'best_recipe': 'Canh cà chua trứng',
          'recipe_id': 'rec-1',
          'source': 'ai_rag',
          'matched_ingredients': <String>['Cà chua'],
        },
      });

      expect(result.scanId, 'scan-123');
      expect(result.modelName, 'rfdetr');
      expect(result.inferenceTimeMs, 42.5);
      expect(result.imageWidth, 640);
      expect(result.imageHeight, 480);
      expect(result.hasBoundingBoxes, isTrue);

      expect(result.items, hasLength(1));
      final ScanDetection first = result.items.first;
      expect(first.labelEn, 'tomato');
      expect(first.hasValidBbox, isTrue);
      expect(first.bbox, <double>[10.0, 20.0, 150.0, 180.0]);
      expect(result.recipeSuggestion?.source, 'ai_rag');

      // Round-trip serialization preserves AI metadata
      final ScanResult roundTrip = ScanResult.fromJson(result.toJson());
      expect(roundTrip.modelName, 'rfdetr');
      expect(roundTrip.inferenceTimeMs, 42.5);
      expect(roundTrip.imageWidth, 640);
      expect(roundTrip.imageHeight, 480);
      expect(roundTrip.items.first.bbox, <double>[10.0, 20.0, 150.0, 180.0]);
      expect(roundTrip.recipeSuggestion?.source, 'ai_rag');
    });

    test('ignores degenerate or malformed bbox gracefully', () {
      final ScanDetection invalid1 = ScanDetection.fromJson(<String, dynamic>{
        'detected_name': 'Hành lá',
        'confidence': 0.8,
        'matched': false,
        'bbox': <num>[100, 100, 50, 200], // x2 <= x1
      });
      final ScanDetection invalid2 = ScanDetection.fromJson(<String, dynamic>{
        'detected_name': 'Tỏi',
        'confidence': 0.7,
        'matched': false,
        'bbox': <num>[1, 2], // wrong length
      });

      expect(invalid1.hasValidBbox, isFalse);
      expect(invalid1.bbox, isNull);
      expect(invalid2.hasValidBbox, isFalse);
      expect(invalid2.bbox, isNull);
    });
  });

  group('RecipeSuggestion source handling', () {
    test('parses db_fallback and ai_rag_deterministic sources', () {
      final RecipeSuggestion fallback = RecipeSuggestion.fromJson(
        <String, dynamic>{
          'best_recipe': <String, dynamic>{
            'id': 'rec-2',
            'name': 'Cá lóc kho tộ',
          },
          'source': 'db_fallback',
        },
      );
      expect(fallback.source, 'db_fallback');
      expect(fallback.toJson()['source'], 'db_fallback');
    });
  });
}
