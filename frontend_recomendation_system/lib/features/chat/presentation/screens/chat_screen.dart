import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';
import 'package:fe/features/chat/data/services/chat_prompt_bus.dart';
import 'package:fe/features/chat/data/services/chat_service.dart';
import 'package:fe/features/chat/presentation/widgets/chat_message_bubble.dart';

/// Màn hình Chatbox với linh vật chú ếch Opop: gửi câu hỏi gắn ngữ cảnh Tủ bếp
/// và hiển thị phản hồi theo hiệu ứng gõ chữ dần (typewriter streaming).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _messageScrollController = ScrollController();

  List<ChatSession> _sessions = <ChatSession>[];
  List<ChatMessage> _messages = <ChatMessage>[];

  String? _currentSessionId;
  bool _isLoadingSessions = true;
  bool _isLoadingMessages = false;
  bool _isSending = false;
  String? _sessionError;
  String? _messageError;

  Timer? _streamingTimer;
  String? _streamingMessageId;
  String _streamingFullContent = '';
  int _streamingVisibleLength = 0;

  // Gợi ý câu hỏi nhanh tự nhiên, gần gũi với Opop
  final List<String> _suggestedPrompts = <String>[
    'Trong tủ bếp nhà mình nấu được món gì ngon?',
    'Nhà còn trứng với cà chua, nấu gì bây giờ?',
    'Chỉ mình món canh mát cho bữa trưa với!',
    'Hôm nay thèm món kho, Opop gợi ý giúp nhé',
    'Có món nào dễ nấu, làm nhanh cho bữa tối không?',
  ];

  @override
  void initState() {
    super.initState();
    ChatPromptBus.pendingPrompt.addListener(_consumePendingPrompt);
    _loadSessions();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingPrompt());
  }

  void _consumePendingPrompt() {
    final String? prompt = ChatPromptBus.consume();
    if (prompt == null || !mounted) return;
    _inputController.text = prompt;
    _inputController.selection = TextSelection.fromPosition(
      TextPosition(offset: prompt.length),
    );
  }

  @override
  void dispose() {
    ChatPromptBus.pendingPrompt.removeListener(_consumePendingPrompt);
    _finishStreaming(updateState: false);
    _inputController.dispose();
    _messageScrollController.dispose();
    super.dispose();
  }

  void _finishStreaming({bool updateState = true}) {
    _streamingTimer?.cancel();
    _streamingTimer = null;
    if (_streamingMessageId == null) return;
    if (!updateState || !mounted) {
      _streamingMessageId = null;
      _streamingFullContent = '';
      _streamingVisibleLength = 0;
      return;
    }
    setState(() {
      _streamingMessageId = null;
      _streamingFullContent = '';
      _streamingVisibleLength = 0;
    });
  }

  void _startStreamingMessage(ChatMessage message) {
    _streamingTimer?.cancel();
    final String full = message.content;
    if (full.isEmpty) {
      _finishStreaming(updateState: false);
      return;
    }

    // Tự điều chỉnh bước nhảy theo độ dài để hoàn tất mượt trong khoảng ~3–5 giây
    final int baseStep = full.length > 900
        ? 12
        : full.length > 450
        ? 8
        : 4;

    setState(() {
      _streamingMessageId = message.id;
      _streamingFullContent = full;
      _streamingVisibleLength = 0;
    });

    int tickCount = 0;
    _streamingTimer = Timer.periodic(const Duration(milliseconds: 22), (
      Timer timer,
    ) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      int nextLength = _streamingVisibleLength + baseStep;
      if (nextLength < _streamingFullContent.length) {
        // Ưu tiên dừng ở khoảng trắng gần nhất để chữ hiện từng từ tự nhiên
        final int spaceIdx = _streamingFullContent.indexOf(' ', nextLength);
        if (spaceIdx != -1 && spaceIdx - nextLength <= 8) {
          nextLength = spaceIdx + 1;
        }
      }

      if (nextLength >= _streamingFullContent.length) {
        _finishStreaming();
        _scrollToBottom();
        return;
      }

      setState(() {
        _streamingVisibleLength = nextLength;
      });

      tickCount++;
      if (tickCount % 4 == 0) {
        _scrollToBottom();
      }
    });
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoadingSessions = true;
      _sessionError = null;
    });

    try {
      final List<ChatSession> sessions = await _chatService.fetchSessions();

      if (!mounted) return;

      if (sessions.isEmpty) {
        final ChatSession newSession = await _chatService.createSession(
          title: 'Chat mới',
        );
        if (!mounted) return;
        _sessions = <ChatSession>[newSession];
        _currentSessionId = newSession.id;
      } else {
        _sessions = sessions;
        _currentSessionId ??= sessions.first.id;
      }

      setState(() {
        _isLoadingSessions = false;
      });

      if (_currentSessionId != null) {
        await _loadMessages(_currentSessionId!);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoadingSessions = false;
        _sessionError = 'Không thể tải danh sách chat';
      });
    }
  }

  Future<void> _loadMessages(String sessionId) async {
    _finishStreaming(updateState: false);
    setState(() {
      _isLoadingMessages = true;
      _messageError = null;
      _currentSessionId = sessionId;
    });

    try {
      final List<ChatMessage> messages = await _chatService.fetchMessages(
        sessionId,
      );

      if (!mounted) return;

      setState(() {
        _messages = messages;
        _isLoadingMessages = false;
      });

      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingMessages = false;
        _messageError = 'Không thể tải tin nhắn';
      });
    }
  }

  Future<void> _createSession() async {
    _finishStreaming(updateState: false);
    try {
      final ChatSession session = await _chatService.createSession(
        title: 'Chat mới',
      );

      if (!mounted) return;

      setState(() {
        _sessions = <ChatSession>[session, ..._sessions];
        _currentSessionId = session.id;
        _messages = <ChatMessage>[];
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tạo được phiên chat mới')),
      );
    }
  }

  Future<void> _deleteCurrentSession() async {
    _finishStreaming(updateState: false);
    final String? sessionId = _currentSessionId;
    if (sessionId == null) return;

    try {
      await _chatService.deleteSession(sessionId);

      if (!mounted) return;

      final List<ChatSession> remaining = _sessions
          .where((ChatSession item) => item.id != sessionId)
          .toList();

      if (remaining.isEmpty) {
        final ChatSession fallback = await _chatService.createSession(
          title: 'Chat mới',
        );
        if (!mounted) return;
        setState(() {
          _sessions = <ChatSession>[fallback];
          _currentSessionId = fallback.id;
          _messages = <ChatMessage>[];
        });
      } else {
        setState(() {
          _sessions = remaining;
          _currentSessionId = remaining.first.id;
          _messages = <ChatMessage>[];
        });
        await _loadMessages(_currentSessionId!);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xóa được phiên chat')),
      );
    }
  }

  Future<void> _sendMessage([String? text]) async {
    final String content = text ?? _inputController.text.trim();
    if (content.isEmpty || _isSending) return;
    _finishStreaming(updateState: false);

    String? sessionId = _currentSessionId;
    if (sessionId == null) {
      await _createSession();
      sessionId = _currentSessionId;
    }

    if (sessionId == null) return;

    final ChatMessage userMessage = ChatMessage(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      sessionId: sessionId,
      role: ChatRole.user,
      content: content,
      createdAt: DateTime.now(),
    );

    _inputController.clear();

    setState(() {
      _messages = <ChatMessage>[..._messages, userMessage];
      _isSending = true;
      _messageError = null;
    });

    _scrollToBottom();

    try {
      final List<ChatMessage> responseMessages = await _chatService.sendMessage(
        sessionId: sessionId,
        content: content,
      );

      if (!mounted) return;

      final List<ChatMessage> assistantMessages = responseMessages
          .where((ChatMessage message) => message.role != ChatRole.user)
          .toList();

      setState(() {
        _messages = <ChatMessage>[..._messages, ...assistantMessages];
        _isSending = false;
      });

      if (assistantMessages.isNotEmpty &&
          assistantMessages.last.content.trim().isNotEmpty) {
        _startStreamingMessage(assistantMessages.last);
      } else {
        _scrollToBottom();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _messageError = 'Gửi tin nhắn thất bại';
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_messageScrollController.hasClients) return;
      _messageScrollController.animateTo(
        _messageScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        _buildSessionBar(),
        Expanded(child: _buildMessageArea()),
        _buildComposer(),
      ],
    );
  }

  Widget _buildSessionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        border: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _isLoadingSessions
                ? const LinearProgressIndicator(minHeight: 2)
                : _sessionError != null
                ? Text(
                    _sessionError!,
                    style: AppTextStyles.caption(
                      color: AppColors.danger,
                      fontSize: 12,
                    ),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _sessions.map((ChatSession session) {
                        final bool selected = _currentSessionId == session.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: AppColors.primarySoft,
                            backgroundColor: AppColors.surfaceMuted,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primaryBorder
                                  : Colors.transparent,
                            ),
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              session.title,
                              style: AppTextStyles.caption(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? AppColors.primaryDark
                                    : AppColors.inkSecondary,
                              ),
                            ),
                            onSelected: (_) => _loadMessages(session.id),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
          IconButton(
            onPressed: _createSession,
            icon: const Icon(
              Icons.add_comment_outlined,
              color: AppColors.primary,
            ),
            tooltip: 'Tạo cuộc trò chuyện mới',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: _currentSessionId == null ? null : _deleteCurrentSession,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.inkMuted,
            ),
            tooltip: 'Xóa phiên hiện tại',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageArea() {
    if (_isLoadingMessages) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messageError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              _messageError!,
              style: AppTextStyles.label(
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _currentSessionId == null
                  ? null
                  : () => _loadMessages(_currentSessionId!),
              child: const Text('Thử lại'),
            ),
          ],
        ),
      );
    }

    if (_messages.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      controller: _messageScrollController,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      itemCount: _messages.length + (_isSending ? 1 : 0),
      itemBuilder: (BuildContext context, int index) {
        if (_isSending && index == _messages.length) {
          return _buildTypingIndicator();
        }

        final ChatMessage rawMessage = _messages[index];
        final ChatMessage message = rawMessage.id == _streamingMessageId
            ? ChatMessage(
                id: rawMessage.id,
                sessionId: rawMessage.sessionId,
                role: rawMessage.role,
                content:
                    '${_streamingFullContent.substring(0, _streamingVisibleLength)} ▍',
                suggestedRecipes: const <SuggestedRecipeItem>[],
                createdAt: rawMessage.createdAt,
              )
            : rawMessage;
        return ChatMessageBubble(
          message: message,
          onRecipeTap: _navigateToRecipeDetail,
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              decoration: AppDecorations.card(
                radius: 24,
                borderColor: AppColors.primaryBorder,
              ),
              child: Column(
                children: <Widget>[
                  SizedBox(
                    width: 184,
                    height: 184,
                    child: Image.asset(
                      AppAssets.opopWelcome,
                      fit: BoxFit.contain,
                      cacheWidth: 420,
                      filterQuality: FilterQuality.medium,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.restaurant_menu_rounded,
                        size: 64,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Chào bạn, mình là Opop!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hỏi Opop cách nấu món ngon, gợi ý từ tủ bếp hay lên thực đơn bữa cơm hôm nay nhé!',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body(
                      fontSize: 13.5,
                      height: 1.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Thử hỏi Opop nhé:',
              style: AppTextStyles.caption(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedPrompts.map((String prompt) {
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => _sendMessage(prompt),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: AppDecorations.card(radius: 20),
                      child: Text(
                        prompt,
                        style: AppTextStyles.label(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBorder, width: 1.2),
              boxShadow: AppDecorations.softShadow,
            ),
            child: ClipOval(
              child: Image.asset(
                AppAssets.opopThinking,
                fit: BoxFit.cover,
                cacheWidth: 120,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: AppDecorations.card(
              radius: 16,
              borderColor: AppColors.primaryBorder,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Opop đang suy nghĩ món ngon...',
                  style: AppTextStyles.label(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToRecipeDetail(SuggestedRecipeItem recipe) {
    context.push(
      AppRoutes.detailRecipeLocation(
        recipeId: recipe.id,
        matched: recipe.matchedIngredients,
        missing: recipe.missingIngredients,
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.98),
        border: const Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _inputController,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Hỏi Opop hôm nay nấu gì...',
                hintStyle: AppTextStyles.body(color: AppColors.inkMuted),
                filled: true,
                fillColor: AppColors.canvas,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 46,
            height: 46,
            child: ElevatedButton(
              onPressed: _isSending ? null : () => _sendMessage(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              child: _isSending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
