import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:provider/provider.dart';
import '../../config/api_keys.dart';
import '../../constants/app_constants.dart';
import '../../providers/user_provider.dart';

/// Chat message model
class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final bool isLoading;
  final bool showRetry;
  final String? retryText;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.isLoading = false,
    this.showRetry = false,
    this.retryText,
  });
}

/// Smart Health Advisor screen powered by Google Gemini AI.
/// Provides personalized PCOD/PCOS health guidance in a friendly chat UI.
class SmartAdvisorScreen extends StatefulWidget {
  const SmartAdvisorScreen({super.key});

  @override
  State<SmartAdvisorScreen> createState() => _SmartAdvisorScreenState();
}

class _SmartAdvisorScreenState extends State<SmartAdvisorScreen>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  late ChatSession _chat;
  bool _isInitialized = false;
  String? _initError;
  String _lastSentMessage = '';

  // ─── Gemini API Key ────────────────────────────────────────────────────────
  // Key is stored in lib/config/api_keys.dart which is listed in .gitignore
  // so it is NEVER pushed to GitHub. See api_keys.example.dart for setup.
  static String get _apiKey => ApiKeys.gemini;
  // ──────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initGemini();
  }

  void _initGemini() {
    try {
      if (_apiKey == 'YOUR_GEMINI_API_KEY_HERE' || _apiKey.isEmpty) {
        setState(() {
          _initError = 'api_key_missing';
        });
        return;
      }

      // Short system prompt to save tokens (free tier has quota limits)
      final userProvider = context.read<UserProvider>();
      final profile = userProvider.profile;
      final conditions = profile?.healthProblems.join(', ') ?? 'general wellness';
      final systemPrompt =
          'You are a warm women\'s health advisor for the GlowCycle app. '
          'Specialise in PCOD/PCOS, menstrual health, diet, yoga, and lifestyle. '
          'User concerns: $conditions. '
          'Be concise, friendly, use emojis. '
          'Always remind users to see a doctor for diagnosis. '
          'Respond in 3-5 sentences max unless a detailed list is needed.';

      final model = GenerativeModel(
        model: 'gemini-1.5-flash-latest',
        apiKey: _apiKey,
        systemInstruction: Content.system(systemPrompt),
        generationConfig: GenerationConfig(
          temperature: 0.7,
          maxOutputTokens: 512,
        ),
      );

      _chat = model.startChat();
      setState(() => _isInitialized = true);

      // Send a welcome message
      _addWelcomeMessage();
    } catch (e) {
      setState(() => _initError = e.toString());
    }
  }

  void _addWelcomeMessage() {
    final userProvider = context.read<UserProvider>();
    final name = userProvider.profile?.name ?? '';
    _messages.add(_ChatMessage(
      text: 'Hi${name.isNotEmpty ? " $name" : ""}! 🌸 I\'m your Smart Health Advisor.\n\nI\'m here to help you with questions about PCOD/PCOS, menstrual health, diet, exercise, and overall wellness.\n\nHow are you feeling today? Tell me what\'s on your mind! 💜',
      isUser: false,
      time: DateTime.now(),
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage({String? retryText}) async {
    final text = retryText ?? _controller.text.trim();
    if (text.isEmpty || _isTyping) return;

    if (retryText == null) _controller.clear();
    _lastSentMessage = text; // save for retry

    setState(() {
      _messages.add(_ChatMessage(
        text: text,
        isUser: true,
        time: DateTime.now(),
      ));
      _isTyping = true;
      // Add loading placeholder
      _messages.add(_ChatMessage(
        text: '',
        isUser: false,
        time: DateTime.now(),
        isLoading: true,
      ));
    });

    _scrollToBottom();

    try {
      // Small delay to avoid hitting RPM limit on free tier
      await Future.delayed(const Duration(milliseconds: 500));

      final response = await _chat.sendMessage(Content.text(text));
      final responseText = response.text ??
          'Sorry, I couldn\'t generate a response. Please try again.';

      setState(() {
        _messages.removeLast();
        _messages.add(_ChatMessage(
          text: responseText,
          isUser: false,
          time: DateTime.now(),
        ));
        _isTyping = false;
      });
    } catch (e) {
      debugPrint('Gemini error: $e');
      final err = e.toString();
      String userMessage;
      bool showRetry = false;

      if (err.contains('quota') || err.contains('429') || err.contains('RESOURCE_EXHAUSTED')) {
        userMessage = '⏳ Rate limit reached. The free tier allows ~15 requests/min. Please wait 30 seconds and tap Retry below.';
        showRetry = true;
      } else if (err.contains('API_KEY') || err.contains('api key') || err.contains('401')) {
        userMessage = '� Invalid API key. Please check your key at aistudio.google.com/app/apikey';
      } else if (err.contains('PERMISSION_DENIED') || err.contains('403')) {
        userMessage = '🚫 Permission denied. Ensure your API key has Gemini access.';
      } else if (err.contains('SocketException') || err.contains('network')) {
        userMessage = '📡 No internet. Please check your connection and try again.';
        showRetry = true;
      } else {
        userMessage = '⚠️ $err';
      }

      setState(() {
        _messages.removeLast();
        _messages.add(_ChatMessage(
          text: userMessage,
          isUser: false,
          time: DateTime.now(),
          showRetry: showRetry,
          retryText: _lastSentMessage,
        ));
        _isTyping = false;
      });
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: AppColors.lavenderGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text('🤖', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Advisor',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                Text(
                  _isInitialized ? 'Powered by Gemini AI' : 'Setting up...',
                  style: TextStyle(
                    fontSize: 11,
                    color: _isInitialized ? AppColors.mint : cs.onSurface.withValues(alpha: 0.5),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Clear chat',
            onPressed: () {
              setState(() {
                _messages.clear();
                _addWelcomeMessage();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Show error banner if API key missing
          if (_initError == 'api_key_missing') _buildApiKeyBanner(context),

          // Chat messages
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState(context)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return _buildMessageBubble(context, _messages[index]);
                    },
                  ),
          ),

          // Quick suggestion chips
          if (_messages.length <= 2 && !_isTyping)
            _buildQuickSuggestions(context),

          // Input area
          _buildInputArea(context, isDark, cs),
        ],
      ),
    );
  }

  Widget _buildApiKeyBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.coral.withValues(alpha: 0.12),
      child: Row(
        children: [
          const Icon(Icons.key_rounded, color: AppColors.coral, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Add your Gemini API key in smart_advisor_screen.dart to enable AI. Get a free key at aistudio.google.com',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, _ChatMessage msg) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUser = msg.isUser;

    if (msg.isLoading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildAvatar(false),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1B2E) : Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: _TypingDots(),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        bottom: 16,
        left: isUser ? 48 : 0,
        right: isUser ? 0 : 48,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            _buildAvatar(false),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: isUser ? AppColors.lavenderGradient : null,
                    color: isUser
                        ? null
                        : (isDark ? const Color(0xFF1E1B2E) : Colors.white),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isUser
                            ? AppColors.lavender.withValues(alpha: 0.2)
                            : Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: isUser
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(msg.time),
                  style: TextStyle(
                    fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
                // Retry button for rate limit / network errors
                if (!isUser && msg.showRetry && msg.retryText != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () async {
                      final retryText = msg.retryText!;
                      setState(() => _messages.removeLast()); // remove error bubble
                      await Future.delayed(const Duration(seconds: 2));
                      _sendMessage(retryText: retryText);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.lavender.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.lavender.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, color: AppColors.lavender, size: 14),
                          SizedBox(width: 6),
                          Text(
                            'Retry',
                            style: TextStyle(
                              color: AppColors.lavender,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            _buildAvatar(true),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isUser) {
    if (isUser) {
      return Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.pink.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(child: Text('👩', style: TextStyle(fontSize: 16))),
      );
    }
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        gradient: AppColors.lavenderGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(child: Text('🤖', style: TextStyle(fontSize: 14))),
    );
  }

  Widget _buildQuickSuggestions(BuildContext context) {
    final suggestions = [
      '🌸 Help with PCOD',
      '😣 Period cramps relief',
      '🥗 Diet for hormones',
      '🧘 Yoga for stress',
      '💊 Irregular periods',
      '😴 Better sleep tips',
    ];
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              _controller.text = suggestions[index].substring(2).trim();
              _sendMessage();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.lavender.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.lavender.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                suggestions[index],
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.lavender,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInputArea(BuildContext context, bool isDark, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF13111F) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1B2E) : AppColors.background,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.lavender.withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _controller,
                maxLines: 4,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Ask me anything about your health...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: cs.onSurface.withValues(alpha: 0.4),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _sendMessage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: _isTyping
                    ? LinearGradient(
                        colors: [
                          AppColors.lavender.withValues(alpha: 0.4),
                          AppColors.lavender.withValues(alpha: 0.4)
                        ],
                      )
                    : AppColors.lavenderGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: _isTyping
                    ? []
                    : [
                        BoxShadow(
                          color: AppColors.lavender.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              child: Icon(
                _isTyping ? Icons.hourglass_top_rounded : Icons.send_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              gradient: AppColors.lavenderGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Center(
              child: Text('🤖', style: TextStyle(fontSize: 46)),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Your AI Health Companion',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.lavender,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask me anything about your\nhealth, PCOD, diet, or wellness 🌸',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

/// Animated typing indicator dots
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final value = ((_controller.value - delay) % 1.0).clamp(0.0, 1.0);
            final opacity = (value < 0.5 ? value * 2 : (1 - value) * 2).clamp(0.3, 1.0);
            return Padding(
              padding: EdgeInsets.only(right: i < 2 ? 4 : 0),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.lavender,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
