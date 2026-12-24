import 'package:http/http.dart' as http;

import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/pantry/data/models/shopping_list_item.dart';
import 'package:fe/features/pantry/data/services/shopping_list_storage_service.dart';
import '../models/chat_models.dart';

/// Dịch vụ gọi API quản lý phiên chat và gửi tin nhắn tới trợ lý Opop (kèm `X-User-Id` để Backend nạp Tủ bếp).
class ChatService {
  ChatService({http.Client? client}) : _client = client;

  final http.Client? _client;

  Future<List<ChatSession>> fetchSessions() async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      ApiConfig.chatSessionsPath,
      client: _client,
    );
    final List<dynamic> data = (body['data'] as List<dynamic>?) ?? <dynamic>[];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ChatSession.fromJson)
        .where((ChatSession session) => session.id.isNotEmpty)
        .toList();
  }

  Future<ChatSession> createSession({String? title}) async {
    final Map<String, dynamic> payload = <String, dynamic>{};
    if (title != null && title.trim().isNotEmpty) {
      payload['title'] = title.trim();
    }

    final Map<String, dynamic> body = await ApiClient.postJson(
      ApiConfig.chatSessionsPath,
      body: payload,
      expectedStatus: 201,
      client: _client,
    );
    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final ChatSession session = ChatSession.fromJson(data);
    if (session.id.isEmpty) {
      throw Exception('Session was created but missing id.');
    }
    return session;
  }

  Future<void> deleteSession(String sessionId) async {
    await ApiClient.delete(
      '${ApiConfig.chatSessionsPath}/${Uri.encodeComponent(sessionId)}',
      client: _client,
    );
  }

  Future<List<ChatMessage>> fetchMessages(String sessionId) async {
    final Map<String, dynamic> body = await ApiClient.getJson(
      '${ApiConfig.chatSessionsPath}/${Uri.encodeComponent(sessionId)}${ApiConfig.chatMessagesSuffix}',
      client: _client,
    );
    final List<dynamic> data = (body['data'] as List<dynamic>?) ?? <dynamic>[];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .where((ChatMessage message) => message.content.isNotEmpty)
        .toList();
  }

  Future<List<ChatMessage>> sendMessage({
    required String sessionId,
    required String content,
    String? userId,
  }) async {
    final String effectiveUserId =
        (userId != null && userId.trim().isNotEmpty)
            ? userId.trim()
            : ApiConfig.defaultUserId;

    List<Map<String, dynamic>> shoppingPayload = <Map<String, dynamic>>[];
    try {
      final List<ShoppingListItem> shoppingItems =
          await ShoppingListStorageService.loadItems();
      shoppingPayload = shoppingItems
          .map(
            (ShoppingListItem item) => <String, dynamic>{
              'name': item.name,
              'quantity': item.quantity,
              'recipe_name': item.recipeName,
            },
          )
          .toList();
    } catch (_) {
      shoppingPayload = <Map<String, dynamic>>[];
    }

    final Map<String, dynamic> body = await ApiClient.postJson(
      '${ApiConfig.chatSessionsPath}/${Uri.encodeComponent(sessionId)}${ApiConfig.chatMessagesSuffix}',
      headers: <String, String>{'X-User-Id': effectiveUserId},
      body: <String, dynamic>{
        'content': content,
        'shopping_list': shoppingPayload,
      },
      expectedStatus: 200,
      client: _client,
    );

    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final List<ChatMessage> messages = <ChatMessage>[];

    for (final String key in const <String>[
      'user_message',
      'assistant_message',
    ]) {
      final dynamic value = data[key];
      if (value is Map<String, dynamic>) {
        final ChatMessage message = ChatMessage.fromJson(value);
        if (message.content.isNotEmpty) {
          messages.add(message);
        }
      }
    }
    return messages;
  }
}
