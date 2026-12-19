/// Thông tin một phiên trò chuyện với trợ lý Opop.
class ChatSession {
  const ChatSession({
    required this.id,
    required this.title,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: _asString(
        json['id'] ?? json['session_id'] ?? json['uuid'] ?? json['_id'],
      ),
      title: _asString(
        json['title'] ?? json['name'] ?? json['label'],
        fallback: 'Cuộc trò chuyện',
      ),
      createdAt: _asDateTime(json['created_at'] ?? json['createdAt']),
      updatedAt: _asDateTime(json['updated_at'] ?? json['updatedAt']),
    );
  }
}

enum ChatRole { user, assistant, system }

class SuggestedRecipeItem {
  const SuggestedRecipeItem({
    required this.id,
    required this.name,
    this.imageUrl = '',
    this.cookTimeMinutes = 30,
    this.difficulty = 'medium',
    this.servings = 2,
    this.matchedIngredients = const <String>[],
    this.missingIngredients = const <String>[],
    this.combinedScore = 0.0,
  });

  final String id;
  final String name;
  final String imageUrl;
  final int cookTimeMinutes;
  final String difficulty;
  final int servings;
  final List<String> matchedIngredients;
  final List<String> missingIngredients;
  final double combinedScore;

  factory SuggestedRecipeItem.fromJson(Map<String, dynamic> json) {
    return SuggestedRecipeItem(
      id: _asString(json['id'] ?? json['recipe_id']),
      name: _asString(json['name'] ?? json['title'], fallback: 'Món gợi ý'),
      imageUrl: _asString(json['image_url'] ?? json['imageUrl'] ?? json['image']),
      cookTimeMinutes: _asInt(
        json['cook_time_minutes'] ?? json['cookTimeMinutes'],
        fallback: 30,
      ),
      difficulty: _asString(json['difficulty'], fallback: 'medium'),
      servings: _asInt(json['servings'], fallback: 2),
      matchedIngredients: _asStringList(
        json['matched_ingredients'] ?? json['matchedIngredients'],
      ),
      missingIngredients: _asStringList(
        json['missing_ingredients'] ?? json['missingIngredients'],
      ),
      combinedScore: _asDouble(
        json['combined_score'] ?? json['score'],
        fallback: 0.0,
      ),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.content,
    this.suggestedRecipes = const <SuggestedRecipeItem>[],
    this.createdAt,
  });

  final String id;
  final String sessionId;
  final ChatRole role;
  final String content;
  final List<SuggestedRecipeItem> suggestedRecipes;
  final DateTime? createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final String roleRaw = _asString(
      json['role'] ?? json['sender'] ?? json['type'],
      fallback: 'assistant',
    ).toLowerCase();

    final dynamic rawRecipes =
        json['suggested_recipes'] ?? json['suggestedRecipes'];
    final List<SuggestedRecipeItem> suggestedRecipes = <SuggestedRecipeItem>[];
    if (rawRecipes is List) {
      for (final dynamic item in rawRecipes) {
        if (item is Map<String, dynamic>) {
          suggestedRecipes.add(SuggestedRecipeItem.fromJson(item));
        }
      }
    }

    return ChatMessage(
      id: _asString(json['id'] ?? json['message_id'] ?? json['uuid'] ?? ''),
      sessionId: _asString(
        json['session_id'] ??
            json['sessionId'] ??
            json['chat_session_id'] ??
            '',
      ),
      role: _roleFromString(roleRaw),
      content: _asString(json['content'] ?? json['message'] ?? json['text']),
      suggestedRecipes: suggestedRecipes,
      createdAt: _asDateTime(json['created_at'] ?? json['createdAt']),
    );
  }

  bool get isUser => role == ChatRole.user;
}

ChatRole _roleFromString(String value) {
  if (value == 'user' || value == 'human') return ChatRole.user;
  if (value == 'system') return ChatRole.system;
  return ChatRole.assistant;
}

String _asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final String text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value == null) return fallback;
  if (value is int) return value;
  return int.tryParse(value.toString()) ?? fallback;
}

double _asDouble(dynamic value, {double fallback = 0.0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

List<String> _asStringList(dynamic value) {
  if (value == null) return const <String>[];
  if (value is List) {
    return value
        .map((dynamic item) => item?.toString().trim() ?? '')
        .where((String text) => text.isNotEmpty)
        .toList();
  }
  return const <String>[];
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}
