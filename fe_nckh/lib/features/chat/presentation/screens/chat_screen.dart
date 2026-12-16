import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';
import 'package:fe/features/chat/data/services/chat_service.dart';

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
    '🍳 Tôi có trứng và cà chua, nấu gì?',
    '🥗 Gợi ý món ăn healthy',
    '🍲 Công thức nấu phở',
    '🥘 Món nhanh cho bữa tối',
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
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.restaurant_menu,
                color: Color(0xFF22C55E),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Trợ lý nấu ăn AI',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2937),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _createSession,
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Tạo phiên mới',
                iconSize: 20,
              ),
              IconButton(
                onPressed: _currentSessionId == null
                    ? null
                    : _deleteCurrentSession,
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Xóa phiên hiện tại',
                iconSize: 20,
              ),
            ],
          ),
          if (_isLoadingSessions)
            const LinearProgressIndicator(minHeight: 2)
          else if (_sessionError != null)
            Text(
              _sessionError!,
              style: GoogleFonts.inter(
                color: Colors.red.shade600,
                fontSize: 12,
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _sessions.map((ChatSession session) {
                  final bool selected = _currentSessionId == session.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: selected,
                      label: Text(
                        session.title,
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      onSelected: (_) => _loadMessages(session.id),
                    ),
                  );
                }).toList(),
              ),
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
        return _buildMessageBubble(message);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.restaurant_menu,
                size: 48,
                color: Color(0xFF22C55E),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Xin chào! 👋',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tôi là trợ lý nấu ăn AI. Hãy hỏi tôi về công thức, nguyên liệu, hoặc gợi ý món ăn nhé!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Gợi ý câu hỏi:',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedPrompts.map((String prompt) {
                return InkWell(
                  onTap: () => _sendMessage(prompt),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Text(
                      prompt,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF374151),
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
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF22C55E)),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'AI đang suy nghĩ...',
              style: GoogleFonts.inter(color: const Color(0xFF166534)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final bool isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF22C55E) : const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isUser ? 14 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 14),
          ),
        ),
        child: isUser
            ? Text(
                message.content,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.45,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MarkdownBody(
                    data: message.content,
                    styleSheet: MarkdownStyleSheet(
                      p: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 15,
                        height: 1.45,
                      ),
                      strong: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      em: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                      ),
                      listBullet: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 15,
                      ),
                      h1: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      h2: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      h3: GoogleFonts.inter(
                        color: const Color(0xFF166534),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      code: GoogleFonts.firaCode(
                        color: const Color(0xFF166534),
                        fontSize: 13,
                        backgroundColor: const Color(0xFFBBF7D0),
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: const Color(0xFFBBF7D0),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    selectable: true,
                  ),
                  if (message.suggestedRecipes.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    const Divider(
                      color: Color(0xFF86EFAC),
                      height: 1,
                      thickness: 1,
                    ),
                    const SizedBox(height: 10),
                    if (message.suggestedRecipes.length == 1)
                      _buildSingleRecipeHeroCard(message.suggestedRecipes.first)
                    else
                      _buildMultipleRecipesSection(message.suggestedRecipes),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildSingleRecipeHeroCard(SuggestedRecipeItem recipe) {
    final String imageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl,
      recipeName: recipe.name,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _navigateToRecipeDetail(recipe),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFDCFCE7),
                      child: const Icon(
                        Icons.restaurant,
                        color: Color(0xFF16A34A),
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF166534),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: Color(0xFF15803D),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF374151),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (recipe.matchedIngredients.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Khớp ${recipe.matchedIngredients.length} NL',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF166534),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Xem chi tiết công thức',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Color(0xFF16A34A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultipleRecipesSection(List<SuggestedRecipeItem> recipes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.restaurant_menu_rounded,
              size: 16,
              color: Color(0xFF15803D),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Món ăn gợi ý từ CSDL (${recipes.length} món):',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF166534),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: recipes.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (BuildContext context, int index) {
              final SuggestedRecipeItem item = recipes[index];
              final bool isTop = index == 0;
              return _buildRecipeCardItem(item, isTop: isTop);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecipeCardItem(SuggestedRecipeItem recipe, {required bool isTop}) {
    final String imageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl,
      recipeName: recipe.name,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _navigateToRecipeDetail(recipe),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 175,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isTop
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFE5E7EB),
              width: isTop ? 1.5 : 1,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      topRight: Radius.circular(11),
                    ),
                    child: SizedBox(
                      width: 175,
                      height: 80,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: const Color(0xFFDCFCE7),
                          child: const Icon(
                            Icons.restaurant,
                            color: Color(0xFF16A34A),
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isTop)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                        child: Text(
                          '⭐ Khớp nhất',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 12,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const Spacer(),
                        if (recipe.matchedIngredients.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Có ${recipe.matchedIngredients.length}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF166534),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          'Xem món',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: Color(0xFF16A34A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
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
                  fillColor: const Color(0xFFF3F4F6),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 48,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSending ? null : () => _sendMessage(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF22C55E),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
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
      ),
    );
  }
}
