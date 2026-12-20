/// Một nguyên liệu cần mua trong Danh sách đi chợ (lưu cục bộ trên thiết bị).
class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.name,
    this.ingredientId,
    this.quantity = 'Vừa đủ',
    this.recipeName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? ingredientId;
  final String quantity;
  final String? recipeName;
  final DateTime createdAt;

  ShoppingListItem copyWith({
    String? id,
    String? name,
    String? ingredientId,
    String? quantity,
    String? recipeName,
    DateTime? createdAt,
  }) {
    return ShoppingListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      ingredientId: ingredientId ?? this.ingredientId,
      quantity: quantity ?? this.quantity,
      recipeName: recipeName ?? this.recipeName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'ingredient_id': ingredientId,
      'quantity': quantity,
      'recipe_name': recipeName,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ShoppingListItem.fromJson(Map<String, dynamic> json) {
    final String rawId = (json['id'] ?? '').toString().trim();
    final String rawName = (json['name'] ?? '').toString().trim();
    final String rawIngId = (json['ingredient_id'] ?? '').toString().trim();
    final String rawQty = (json['quantity'] ?? '').toString().trim();
    final String rawRecipe = (json['recipe_name'] ?? '').toString().trim();
    final DateTime? parsedDate = DateTime.tryParse(
      (json['created_at'] ?? '').toString(),
    );

    return ShoppingListItem(
      id: rawId.isNotEmpty
          ? rawId
          : '${rawName.toLowerCase()}_${DateTime.now().microsecondsSinceEpoch}',
      name: rawName,
      ingredientId: rawIngId.isNotEmpty ? rawIngId : null,
      quantity: rawQty.isNotEmpty ? rawQty : 'Vừa đủ',
      recipeName: rawRecipe.isNotEmpty ? rawRecipe : null,
      createdAt: parsedDate ?? DateTime.now(),
    );
  }
}
