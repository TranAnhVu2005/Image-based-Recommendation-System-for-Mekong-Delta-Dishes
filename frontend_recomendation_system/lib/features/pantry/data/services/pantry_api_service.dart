import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/pantry_item.dart';

/// Dịch vụ gọi API CRUD cho "Tủ bếp của tôi" (`/api/pantry`), định danh người dùng qua header `X-User-Id`.
class PantryApiService {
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
    return PantryItem.fromJson(data);
  }

  static Future<void> deleteItem({
    required String pantryItemId,
    String? userId,
  }) async {
    await ApiClient.delete(
      '${ApiConfig.pantryPath}/${Uri.encodeComponent(pantryItemId)}',
      headers: _headers(userId),
    );
  }
}
