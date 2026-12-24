import 'package:flutter/foundation.dart';

import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/pantry_item.dart';

/// Dịch vụ gọi API CRUD cho "Tủ bếp của tôi" (`/api/pantry`), định danh người dùng qua header `X-User-Id`.
class PantryApiService {
  /// Tăng bộ đếm mỗi khi Tủ bếp thay đổi để `PantryScreen` (giữ sống trong IndexedStack) tự tải lại ngay.
  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  static void notifyChanged() {
    changeNotifier.value++;
  }

  static Map<String, String> _headers(String? userId) => <String, String>{
    'X-User-Id': (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : ApiConfig.defaultUserId,
  };

  static Future<List<PantryItem>> fetchPantry({String? userId}) async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      ApiConfig.pantryPath,
      headers: _headers(userId),
    );
    final List<dynamic> data = (body['data'] as List<dynamic>?) ?? <dynamic>[];
    return data
        .whereType<Map<String, dynamic>>()
        .map(PantryItem.fromJson)
        .where((PantryItem item) => item.id.isNotEmpty)
        .toList();
  }

  static Future<PantryItem> upsertItem({
    required String ingredientId,
    required String quantity,
    String? userId,
    bool notify = true,
  }) async {
    final Map<String, dynamic> body = await ApiClient.postJson(
      ApiConfig.pantryPath,
      headers: _headers(userId),
      body: <String, dynamic>{
        'ingredient_id': ingredientId,
        'quantity': quantity.trim(),
      },
      expectedStatus: 201,
      timeout: ApiConfig.defaultTimeout,
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    if (notify) {
      notifyChanged();
    }
    return PantryItem.fromJson(data);
  }

  static Future<void> deleteItem({
    required String pantryItemId,
    String? userId,
    bool notify = true,
  }) async {
    await ApiClient.delete(
      '${ApiConfig.pantryPath}/${Uri.encodeComponent(pantryItemId)}',
      headers: _headers(userId),
    );
    if (notify) {
      notifyChanged();
    }
  }
}
