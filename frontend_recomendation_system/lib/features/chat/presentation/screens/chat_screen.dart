import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';
import 'package:fe/features/chat/data/services/chat_service.dart';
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
        return _buildMessageBubble(message);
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
                    'Trợ lý Bếp Quê AI',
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
              'Bếp Quê AI đang tư vấn...',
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

  Widget _buildMessageBubble(ChatMessage message) {
    final bool isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isUser
              ? const Color(0xFF16A34A)
              : Colors.white.withValues(alpha: 0.97),
          border: isUser
              ? null
              : Border.all(color: const Color(0xFFDCEEE2), width: 1),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: isUser
            ? Text(
                message.content,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14.5,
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
                        color: const Color(0xFF1F2937),
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                      strong: GoogleFonts.inter(
                        color: const Color(0xFF14532D),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      em: GoogleFonts.inter(
                        color: const Color(0xFF374151),
                        fontSize: 14.5,
                        fontStyle: FontStyle.italic,
                      ),
                      listBullet: GoogleFonts.inter(
                        color: const Color(0xFF16A34A),
                        fontSize: 14.5,
                      ),
                      h1: GoogleFonts.inter(
                        color: const Color(0xFF14532D),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      h2: GoogleFonts.inter(
                        color: const Color(0xFF15803D),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      h3: GoogleFonts.inter(
                        color: const Color(0xFF15803D),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      code: GoogleFonts.firaCode(
                        color: const Color(0xFF166534),
                        fontSize: 13,
                        backgroundColor: const Color(0xFFECFDF5),
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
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
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      AppAssets.feastBanner,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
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
                        errorBuilder: (context, error, stackTrace) =>
                            Image.asset(
                              AppAssets.feastBanner,
                              fit: BoxFit.cover,
                              cacheWidth: 320,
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
