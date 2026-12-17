import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';
import 'package:fe/features/chat/data/services/chat_service.dart';
import 'package:fe/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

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

  // Suggested prompts for users
  final List<String> _suggestedPrompts = <String>[
    '🧊 Gợi ý món từ tủ lạnh của tôi',
    '🍳 Tôi có trứng và cà chua, nấu gì?',
    '🍲 Canh chua, canh ngọt giải nhiệt',
    '🥩 Món kho đậm đà đưa cơm',
    '🥘 Thực đơn nhanh 20 phút cho bữa tối',
  ];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _messageScrollController.dispose();
    super.dispose();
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

      _scrollToBottom();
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
        color: Colors.white.withValues(alpha: 0.94),
        border: const Border(bottom: BorderSide(color: Color(0xFFE2ECE6))),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _isLoadingSessions
                ? const LinearProgressIndicator(minHeight: 2)
                : _sessionError != null
                ? Text(
                    _sessionError!,
                    style: GoogleFonts.inter(
                      color: Colors.red.shade600,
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
                            selectedColor: const Color(0xFFDCFCE7),
                            backgroundColor: const Color(0xFFF3F4F6),
                            side: BorderSide(
                              color: selected
                                  ? const Color(0xFF16A34A)
                                  : Colors.transparent,
                            ),
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              session.title,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF4B5563),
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
              color: Color(0xFF15803D),
            ),
            tooltip: 'Tạo cuộc trò chuyện mới',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: _currentSessionId == null ? null : _deleteCurrentSession,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFF6B7280),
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
              style: GoogleFonts.inter(
                color: Colors.red.shade700,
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

        final ChatMessage message = _messages[index];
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
            AppFeastBannerCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Trợ lý Bếp Quê',
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hỏi mình về công thức truyền thống, cách kết hợp nguyên liệu có sẵn hoặc lên thực đơn cho bữa cơm gia đình nhé!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.45,
                      color: Colors.white.withValues(alpha: 0.93),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Gợi ý câu hỏi nhanh:',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedPrompts.map((String prompt) {
                return Material(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: () => _sendMessage(prompt),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFD1FAE5)),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x0E000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        prompt,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1F2937),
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
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD1FAE5)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF16A34A)),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Bếp Quê đang tư vấn...',
              style: GoogleFonts.inter(
                color: const Color(0xFF15803D),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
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
        color: Colors.white.withValues(alpha: 0.96),
        border: const Border(top: BorderSide(color: Color(0xFFE2ECE6))),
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
                hintText: 'Hỏi về công thức, nguyên liệu...',
                hintStyle: GoogleFonts.inter(color: const Color(0xFF9CA3AF)),
                filled: true,
                fillColor: const Color(0xFFF3F6F4),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: Color(0xFFE2ECE6)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: Color(0xFFE2ECE6)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(
                    color: Color(0xFF16A34A),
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
                backgroundColor: const Color(0xFF16A34A),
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
