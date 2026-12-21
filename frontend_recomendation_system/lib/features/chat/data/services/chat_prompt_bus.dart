import 'package:flutter/foundation.dart';

/// Kênh truyền câu hỏi gợi ý từ màn hình khác (ví dụ Chi tiết công thức) sang Chatbox Opop.
/// Hoạt động mượt cả khi `ChatScreen` đang sống sẵn trong `StatefulShellRoute.indexedStack`.
class ChatPromptBus {
  ChatPromptBus._();

  static final ValueNotifier<String?> pendingPrompt = ValueNotifier<String?>(
    null,
  );

  static void requestPrompt(String prompt) {
    final String clean = prompt.trim();
    if (clean.isEmpty) return;
    pendingPrompt.value = clean;
  }

  static String? consume() {
    final String? value = pendingPrompt.value;
    if (value != null) {
      pendingPrompt.value = null;
    }
    return value;
  }
}
