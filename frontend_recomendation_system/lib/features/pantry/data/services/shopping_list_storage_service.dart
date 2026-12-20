import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe/features/ingredient/ingredient.dart';
import '../models/shopping_list_item.dart';
import 'pantry_api_service.dart';

/// Kết quả chuyển một món từ Danh sách đi chợ sang Tủ bếp của tôi.
class ShoppingMoveResult {
  const ShoppingMoveResult({
    required this.movedToPantry,
    required this.removedFromList,
    this.message,
  });

  final bool movedToPantry;
  final bool removedFromList;
  final String? message;
}

/// Dịch vụ lưu trữ Danh sách đi chợ cục bộ (`SharedPreferences`) và liên thông với `/api/pantry`.
class ShoppingListStorageService {
  ShoppingListStorageService._();

  static const String _storageKey = 'bep_que_shopping_list_v1';

  /// Thông báo số lượng món đang cần mua để các màn hình cập nhật badge tức thì.
  static final ValueNotifier<int> itemCountNotifier = ValueNotifier<int>(0);

  static String _normalizeName(String name) => name.trim().toLowerCase();

  static Future<List<ShoppingListItem>> loadItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      itemCountNotifier.value = 0;
      return <ShoppingListItem>[];
    }

    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final List<ShoppingListItem> items = decoded
          .whereType<Map<String, dynamic>>()
          .map(ShoppingListItem.fromJson)
          .where((ShoppingListItem item) => item.name.isNotEmpty)
          .toList();
      itemCountNotifier.value = items.length;
      return items;
    } catch (_) {
      itemCountNotifier.value = 0;
      return <ShoppingListItem>[];
    }
  }

  static Future<void> _saveItems(List<ShoppingListItem> items) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(
      items.map((ShoppingListItem item) => item.toJson()).toList(),
    );
    await prefs.setString(_storageKey, encoded);
    itemCountNotifier.value = items.length;
  }

  /// Thêm nhiều nguyên liệu vào Danh sách đi chợ (tự khử trùng theo tên chuẩn hóa).
  /// Trả về số món thực sự mới được thêm.
  static Future<int> addItems(List<ShoppingListItem> incoming) async {
    if (incoming.isEmpty) return 0;
    final List<ShoppingListItem> current = await loadItems();
    final Set<String> existingNames = current
        .map((ShoppingListItem item) => _normalizeName(item.name))
        .toSet();

    int addedCount = 0;
    final List<ShoppingListItem> updated = List<ShoppingListItem>.from(current);
    for (final ShoppingListItem item in incoming) {
      final String cleanName = item.name.trim();
      if (cleanName.isEmpty) continue;
      final String key = _normalizeName(cleanName);
      if (existingNames.contains(key)) continue;

      existingNames.add(key);
      updated.insert(
        0,
        item.copyWith(name: cleanName),
      );
      addedCount += 1;
    }

    if (addedCount > 0) {
      await _saveItems(updated);
    }
    return addedCount;
  }

  static Future<void> removeItem(String id) async {
    final List<ShoppingListItem> current = await loadItems();
    final List<ShoppingListItem> updated = current
        .where((ShoppingListItem item) => item.id != id)
        .toList();
    await _saveItems(updated);
  }

  static Future<void> clearAll() async {
    await _saveItems(<ShoppingListItem>[]);
  }

  /// Đánh dấu đã mua: tự tìm `ingredient_id` (nếu thiếu), đẩy vào Tủ bếp (`/api/pantry`),
  /// rồi xóa khỏi Danh sách đi chợ.
  static Future<ShoppingMoveResult> markBoughtAndMoveToPantry(
    ShoppingListItem item,
  ) async {
    String? resolvedId = item.ingredientId;

    if (resolvedId == null || resolvedId.trim().isEmpty) {
      try {
        final List<IngredientItem> candidates =
            await IngredientApiService.searchIngredients(
              keyword: item.name,
              limit: 5,
            );
        if (candidates.isNotEmpty) {
          final String target = _normalizeName(item.name);
          final IngredientItem best = candidates.firstWhere(
            (IngredientItem c) => _normalizeName(c.name) == target,
            orElse: () => candidates.first,
          );
          if (best.id.isNotEmpty) {
            resolvedId = best.id;
          }
        }
      } catch (_) {
        // Nếu tạm không gọi được API tìm nguyên liệu, sẽ trả thông báo bên dưới.
      }
    }

    if (resolvedId == null || resolvedId.isEmpty) {
      await removeItem(item.id);
      return ShoppingMoveResult(
        movedToPantry: false,
        removedFromList: true,
        message: 'Đã đánh dấu mua "${item.name}" (chưa có trong danh mục Tủ bếp).',
      );
    }

    await PantryApiService.upsertItem(
      ingredientId: resolvedId,
      quantity: item.quantity.trim().isNotEmpty ? item.quantity.trim() : 'Vừa đủ',
    );
    await removeItem(item.id);
    return ShoppingMoveResult(
      movedToPantry: true,
      removedFromList: true,
      message: 'Đã chuyển "${item.name}" vào Tủ bếp của tôi.',
    );
  }
}
