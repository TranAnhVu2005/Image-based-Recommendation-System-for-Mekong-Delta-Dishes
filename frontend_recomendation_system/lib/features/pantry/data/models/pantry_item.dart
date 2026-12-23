// Model biểu diễn một nguyên liệu đang lưu trong Tủ bếp cá nhân của người dùng.
import 'package:fe/features/ingredient/ingredient.dart';

class PantryItem {
  const PantryItem({
    required this.id,
    required this.userId,
    required this.ingredientId,
    required this.quantity,
    this.ingredient,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String ingredientId;
  final String quantity;
  final IngredientItem? ingredient;
  final DateTime? createdAt;

  String get displayName => ingredient?.name.isNotEmpty == true
      ? ingredient!.name
      : 'Nguyên liệu';

  String get displayIcon =>
      ingredient?.icon.isNotEmpty == true ? ingredient!.icon : '🥬';

  String? get categoryName => ingredient?.categoryName;

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    final dynamic rawIngredient = json['ingredient'];
    return PantryItem(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? '').toString(),
      ingredientId: (json['ingredient_id'] ?? '').toString(),
      quantity: (json['quantity'] ?? '').toString(),
      ingredient: rawIngredient is Map<String, dynamic>
          ? IngredientItem.fromJson(rawIngredient)
          : null,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
    );
  }
}
