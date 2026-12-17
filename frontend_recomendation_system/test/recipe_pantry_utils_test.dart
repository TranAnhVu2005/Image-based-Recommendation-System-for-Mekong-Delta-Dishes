import 'package:flutter_test/flutter_test.dart';

import 'package:fe/core/utils/ingredient_icon_utils.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';

void main() {
  group('RecipeFormatUtils', () {
    test('formats English and Vietnamese difficulty keys consistently', () {
      expect(RecipeFormatUtils.formatDifficulty('easy'), 'Dễ');
      expect(RecipeFormatUtils.formatDifficulty('Easy'), 'Dễ');
      expect(RecipeFormatUtils.formatDifficulty('medium'), 'Trung bình');
      expect(RecipeFormatUtils.formatDifficulty('HARD'), 'Khó');
      expect(RecipeFormatUtils.formatDifficulty(''), 'Trung bình');
    });
  });

  group('Recipe.fromJson', () {
    test('parses servings and diet_tags cleanly with defaults', () {
      final Recipe recipe = Recipe.fromJson(<String, dynamic>{
        'id': 'rec-1',
        'name': 'Canh chua cá lóc',
        'difficulty': 'medium',
        'cook_time_minutes': 35,
        'servings': 4,
        'diet_tags': <String>['Món canh', 'Miền Tây'],
        'is_featured': true,
      });

      expect(recipe.id, 'rec-1');
      expect(recipe.servings, 4);
      expect(recipe.dietTags, <String>['Món canh', 'Miền Tây']);
      expect(recipe.isFeatured, isTrue);

      final Recipe minimal = Recipe.fromJson(<String, dynamic>{
        'id': 'rec-2',
        'name': 'Cá kho tộ',
      });
      expect(minimal.servings, 2);
      expect(minimal.dietTags, isEmpty);
    });
  });

  group('PantryItem.fromJson', () {
    test('parses nested ingredient metadata and provides safe defaults', () {
      final PantryItem withIngredient = PantryItem.fromJson(<String, dynamic>{
        'id': 'p-1',
        'user_id': 'mobile-demo-user',
        'ingredient_id': 'ing-1',
        'quantity': '3 quả',
        'ingredient': <String, dynamic>{
          'id': 'ing-1',
          'name': 'Cà chua',
          'icon': '🍅',
          'category': <String, dynamic>{'id': 'cat-1', 'name': 'Rau củ'},
        },
      });
      expect(withIngredient.id, 'p-1');
      expect(withIngredient.userId, 'mobile-demo-user');
      expect(withIngredient.ingredientId, 'ing-1');
      expect(withIngredient.displayName, 'Cà chua');
      expect(withIngredient.displayIcon, '🍅');
      expect(withIngredient.categoryName, 'Rau củ');
      expect(withIngredient.quantity, '3 quả');

      final PantryItem fallback = PantryItem.fromJson(<String, dynamic>{
        'id': 'p-2',
        'user_id': 'u-2',
        'ingredient_id': 'ing-2',
        'quantity': '1 bó',
      });
      expect(fallback.displayName, 'Nguyên liệu');
      expect(fallback.displayIcon, '🥬');
    });
  });

  group('IngredientIconUtils', () {
    test('upgrades generic category icons to accurate ingredient emojis', () {
      expect(
        IngredientIconUtils.resolveIcon(name: 'Thịt bò', rawIcon: '🍗'),
        '🥩',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Tỏi', rawIcon: '🥬'),
        '🧄',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Bông cải xanh', rawIcon: '🥬'),
        '🥦',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Cà tím', rawIcon: '🥬'),
        '🍆',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Gừng', rawIcon: '🥬'),
        '🫚',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Su su', rawIcon: '🥬'),
        '🍐',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Bột mì', rawIcon: '🍚'),
        '🌾',
      );
      expect(
        IngredientIconUtils.resolveIcon(name: 'Nước mắm', rawIcon: '🧂'),
        '🫙',
      );
    });

    test('distinguishes 32 AI dataset ingredients from condiments', () {
      expect(IngredientIconUtils.isDatasetIngredient('Thịt bò'), isTrue);
      expect(IngredientIconUtils.isDatasetIngredient('Bông cải xanh'), isTrue);
      expect(IngredientIconUtils.isDatasetIngredient('Su su'), isTrue);
      expect(IngredientIconUtils.isDatasetIngredient('Nước mắm'), isFalse);
      expect(IngredientIconUtils.isDatasetIngredient('Hạt nêm'), isFalse);
      expect(IngredientIconUtils.isDatasetIngredient('Bột mì'), isFalse);
    });
  });
}
