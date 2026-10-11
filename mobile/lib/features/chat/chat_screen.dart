import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/data/dummy_data.dart';
import '../../core/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/l10n/app_translations.dart';
import '../../core/widgets/chat_bubble.dart';
import '../../core/widgets/language_selector.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../services/chat_api_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final List<ChatMessage> _messages;

  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  final ChatApiService _apiService = ChatApiService();

  bool _isTyping = false;

  int _idCounter = 100;

  int? _sessionId;

  @override
  void initState() {
    super.initState();

    final authUser = context.read<AuthProvider>().user;

    final displayName =
        (authUser?.displayName?.trim().isNotEmpty ?? false)
            ? authUser!.displayName!
            : DummyData.currentUser.name;

    final firstName = displayName.split(' ').first;

    _messages = [
      ChatMessage(
        id: 'c1',
        text:
            "Hi $firstName, I'm the MedVision AI Assistant. "
            "I can help explain your symptoms, results, "
            "and answer general health questions. "
            "How can I help today?",
        isUser: false,
        time: DateTime.now(),
      ),
    ];
  }

  Future<void> _send() async {
    final text = _controller.text.trim();

    if (text.isEmpty || _isTyping) {
      return;
    }

    setState(() {
      _messages.add(
        ChatMessage(
          id: '${_idCounter++}',
          text: text,
          isUser: true,
          time: DateTime.now(),
        ),
      );

      _isTyping = true;
    });

    _controller.clear();

    _scrollToBottom();

    try {
      final langCode = context.read<LanguageProvider>().currentCode;
      final result = await _apiService.sendMessage(
        message: text,
        sessionId: _sessionId,
        language: langCode,
      );

      if (!mounted) return;

      final sessionId = result['session_id'];

      final reply = result['reply'];

      final replyText = reply is Map
          ? reply['text']?.toString() ??
              'I could not generate a response.'
          : 'I could not generate a response.';

      setState(() {
        _isTyping = false;

        if (sessionId is int) {
          _sessionId = sessionId;
        }

        _messages.add(
          ChatMessage(
            id: '${_idCounter++}',
            text: replyText,
            isUser: false,
            time: DateTime.now(),
          ),
        );
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isTyping = false;

        _messages.add(
          ChatMessage(
            id: '${_idCounter++}',
            text:
                'Sorry, I could not connect to the AI Assistant. '
                'Please make sure the backend server is running '
                'and try again.',
            isUser: false,
            time: DateTime.now(),
          ),
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
          backgroundColor: AppColors.error,
        ),
      );

      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(
      const Duration(milliseconds: 100),
      () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(
              width: AppSpacing.sm,
            ),
            Text(
              context.tr('chat_title'),
            ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12.0),
            child: LanguageSelectorWidget(compact: true),
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(
                  AppSpacing.lg,
                ),
                itemCount:
                    _messages.length +
                    (_isTyping ? 1 : 0),

                itemBuilder: (context, i) {
                  // Typing indicator
                  if (i == _messages.length) {
                    return const ChatTypingIndicator();
                  }

                  final message = _messages[i];

                  // Chat message
                  return ChatBubble(
                    message: message.text,
                    isUser: message.isUser,
                  );
                },
              ),
            ),

            // Message input area
            Container(
              padding: const EdgeInsets.all(
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurface
                    : AppColors.lightSurface,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.mic_none_rounded,
                        color: AppColors.primary,
                      ),
                      onPressed: () {
                        // Speech-to-text
                        // will be added later.
                      },
                    ),

                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: (_) => _send(),
                        enabled: !_isTyping,
                        decoration: InputDecoration(
                          hintText: context.tr('chat_placeholder'),
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(
                              AppRadius.pill,
                            ),
                            borderSide: BorderSide(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: AppSpacing.sm,
                    ),

                    Container(
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                        ),
                        onPressed:
                            _isTyping ? null : _send,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// ============================================================
// TYPING INDICATOR
// ============================================================

class ChatTypingIndicator extends StatefulWidget {
  const ChatTypingIndicator({super.key});

  @override
  State<ChatTypingIndicator> createState() =>
      _ChatTypingIndicatorState();
}

class _ChatTypingIndicatorState
    extends State<ChatTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(double delay) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final value =
            (_controller.value + delay) % 1.0;

        final opacity =
            0.35 +
            (value < 0.5
                ? value * 1.3
                : (1.0 - value) * 1.3);

        return Opacity(
          opacity: opacity.clamp(0.35, 1.0),
          child: child,
        );
      },
      child: Container(
        width: 7,
        height: 7,
        margin: const EdgeInsets.symmetric(
          horizontal: 3,
        ),
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(
          left: 12,
          right: 48,
          top: 6,
          bottom: 6,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(0.0),
            _dot(0.2),
            _dot(0.4),
          ],
        ),
      ),
    );
  }
}