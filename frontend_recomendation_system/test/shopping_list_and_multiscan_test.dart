import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/scan/data/models/scan_result.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShoppingListStorageService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('adds items, deduplicates case-insensitively, and removes item', () async {
      final int firstAdded = await ShoppingListStorageService.addItems(
        <ShoppingListItem>[
          ShoppingListItem(
            id: '1',
            name: 'Cà chua',
            quantity: '2 quả',
            recipeName: 'Canh chua cá lóc',
            createdAt: DateTime(2026, 12, 20),
          ),
          ShoppingListItem(
            id: '2',
            name: 'cà chua ',
            quantity: '3 quả',
            createdAt: DateTime(2026, 12, 20),
          ),
          ShoppingListItem(
            id: '3',
            name: 'Hành lá',
            quantity: '1 bó',
            createdAt: DateTime(2026, 12, 20),
          ),
        ],
      );

      expect(firstAdded, 2);
      final List<ShoppingListItem> items =
          await ShoppingListStorageService.loadItems();
      expect(items.length, 2);
      expect(ShoppingListStorageService.itemCountNotifier.value, 2);

      await ShoppingListStorageService.removeItem('1');
      final List<ShoppingListItem> afterRemove =
          await ShoppingListStorageService.loadItems();
      expect(afterRemove.length, 1);
      expect(afterRemove.first.name, 'Hành lá');
    });
  });

  group('mergeScanDetections', () {
    test('merges detections across images and keeps higher confidence', () {
      final List<ScanDetection> img1 = <ScanDetection>[
        const ScanDetection(
          detectedName: 'Thịt bò',
          confidence: 0.72,
          matched: true,
          ingredientId: 'ing-beef',
          ingredientName: 'Thịt bò',
        ),
        const ScanDetection(
          detectedName: 'Cà rốt',
          confidence: 0.88,
          matched: true,
          ingredientId: 'ing-carrot',
          ingredientName: 'Cà rốt',
        ),
      ];

      final List<ScanDetection> img2 = <ScanDetection>[
        const ScanDetection(
          detectedName: 'Thịt bò',
          confidence: 0.95,
          matched: true,
          ingredientId: 'ing-beef',
          ingredientName: 'Thịt bò',
        ),
        const ScanDetection(
          detectedName: 'Khoai tây',
          confidence: 0.91,
          matched: true,
          ingredientId: 'ing-potato',
          ingredientName: 'Khoai tây',
        ),
      ];

      final List<ScanDetection> merged = mergeScanDetections(img1, img2);
      expect(merged.length, 3);
      final ScanDetection beef = merged.firstWhere(
        (ScanDetection d) => d.ingredientId == 'ing-beef',
      );
      expect(beef.confidence, 0.95);
    });
  });
}
