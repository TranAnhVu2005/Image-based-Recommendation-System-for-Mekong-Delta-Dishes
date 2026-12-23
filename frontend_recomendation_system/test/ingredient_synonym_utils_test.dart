import 'package:flutter_test/flutter_test.dart';

import 'package:fe/core/utils/ingredient_synonym_utils.dart';
import 'package:fe/features/ingredient/data/models/ingredient_item.dart';

void main() {
  const List<IngredientItem> catalog = <IngredientItem>[
    IngredientItem(id: 'ing-1', name: 'Mướp đắng', icon: '🥒'),
    IngredientItem(id: 'ing-2', name: 'Thịt lợn', icon: '🥩'),
    IngredientItem(id: 'ing-3', name: 'Đậu phụ', icon: '🧊'),
    IngredientItem(id: 'ing-4', name: 'Cà rốt', icon: '🥕'),
    IngredientItem(
      id: 'ing-5',
      name: 'Hành lá',
      icon: '🧅',
      aliases: <String>['spring onion'],
    ),
  ];

  group('IngredientSynonymUtils', () {
    test('removeDiacritics strips Vietnamese accents and đ/Đ cleanly', () {
      expect(
        IngredientSynonymUtils.removeDiacritics('Đậu  Hũ  Bắc'),
        'dau hu bac',
      );
      expect(
        IngredientSynonymUtils.removeDiacritics('Mướp đắng'),
        'muop dang',
      );
    });

    test('matches regional synonyms with and without accents', () {
      expect(
        IngredientSynonymUtils.filterIngredients(catalog, 'khổ')
            .map((IngredientItem e) => e.name),
        <String>['Mướp đắng'],
      );
      expect(
        IngredientSynonymUtils.filterIngredients(catalog, 'heo')
            .map((IngredientItem e) => e.name),
        <String>['Thịt lợn'],
      );
      expect(
        IngredientSynonymUtils.filterIngredients(catalog, 'dau hu')
            .map((IngredientItem e) => e.name),
        <String>['Đậu phụ'],
      );
      expect(
        IngredientSynonymUtils.filterIngredients(catalog, 'tàu hũ')
            .map((IngredientItem e) => e.name),
        <String>['Đậu phụ'],
      );
    });

    test('returns expected regional display aliases', () {
      expect(
        IngredientSynonymUtils.regionalDisplayAliases('Mướp đắng'),
        <String>['Khổ qua'],
      );
      expect(
        IngredientSynonymUtils.regionalDisplayAliases('Đậu phụ'),
        <String>['Đậu hũ', 'Tàu hũ'],
      );
      expect(
        IngredientSynonymUtils.regionalDisplayAliases('Thịt lợn'),
        <String>['Thịt heo', 'Thịt ba chỉ'],
      );
    });

    test('returns empty list for unknown ingredient query', () {
      expect(
        IngredientSynonymUtils.filterIngredients(catalog, 'trai cay sao hoa'),
        isEmpty,
      );
    });
  });
}
