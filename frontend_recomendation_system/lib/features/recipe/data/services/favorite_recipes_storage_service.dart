import 'package:flutter/foundation.dart';

import 'package:fe/core/network/api_client.dart';

/// Dịch vụ quản lý **Món yêu thích** đồng bộ trực tiếp với **MySQL + Backend** (`/api/favorites`).
class FavoriteRecipesStorageService {
  FavoriteRecipesStorageService._();

  /// Cho phép các màn hình (Kho công thức, Chi tiết món) cập nhật trạng thái tim tức thì.
  static final ValueNotifier<Set<String>> favoriteIdsNotifier =
      ValueNotifier<Set<String>>(const <String>{});

  static void clearCache() {
    if (favoriteIdsNotifier.value.isNotEmpty) {
      favoriteIdsNotifier.value = const <String>{};
    }
  }

  /// Tải danh sách ID món yêu thích từ Backend MySQL.
  static Future<Set<String>> loadFavoriteIds() async {
    try {
      final Map<String, dynamic> body = await ApiClient.getJson(
        '/api/favorites',
      );
      final Map<String, dynamic> data =
          (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final List<dynamic> rawIds =
          (data['recipe_ids'] as List<dynamic>?) ?? <dynamic>[];
      final Set<String> ids = rawIds
          .map((dynamic e) => e.toString().trim())
          .where((String e) => e.isNotEmpty)
          .toSet();

      // Chỉ phát sự kiện khi tập ID thực sự thay đổi (tránh vòng lặp notifyListeners).
      if (!setEquals(favoriteIdsNotifier.value, ids)) {
        favoriteIdsNotifier.value = Set<String>.unmodifiable(ids);
      }
      return ids;
    } catch (_) {
      return favoriteIdsNotifier.value;
    }
  }

  static Future<bool> isFavorite(String recipeId) async {
    final String clean = recipeId.trim();
    if (clean.isEmpty) return false;
    final Set<String> ids = await loadFavoriteIds();
    return ids.contains(clean);
  }

  /// Gọi `POST /api/favorites/{recipeId}/toggle` để thêm hoặc xóa khỏi MySQL.
  static Future<bool> toggleFavorite(String recipeId) async {
    final String clean = recipeId.trim();
    if (clean.isEmpty) return false;

    final String encoded = Uri.encodeComponent(clean);
    final Map<String, dynamic> body = await ApiClient.postJson(
      '/api/favorites/$encoded/toggle',
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final bool nowFavorite = data['is_favorite'] == true;

    final Set<String> updated = Set<String>.from(favoriteIdsNotifier.value);
    if (nowFavorite) {
      updated.add(clean);
    } else {
      updated.remove(clean);
    }
    favoriteIdsNotifier.value = Set<String>.unmodifiable(updated);
    return nowFavorite;
  }
}
