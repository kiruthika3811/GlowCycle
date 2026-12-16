import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:provider/provider.dart';
import '../../config/api_keys.dart';
import '../../constants/app_constants.dart';
import '../../providers/food_scan_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/step_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../services/ai_advisor_service.dart';

class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final bool isLoading;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.isLoading = false,
  });
}

/// Tab 3: Conversational AI Health Assistant (English & Tamil, profile & metrics aware).
class SmartAdvisorScreen extends StatefulWidget {
  final bool embeddedInTab;

  const SmartAdvisorScreen({super.key, this.embeddedInTab = false});

  @override
  State<SmartAdvisorScreen> createState() => _SmartAdvisorScreenState();
}

class _SmartAdvisorScreenState extends State<SmartAdvisorScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isTyping = false;
  ChatSession? _geminiChat;
  bool _geminiActive = false;

  static const List<String> _quickPromptsEn = [
    'What should I eat today?',
    'How many steps should I walk?',
    'Why am I feeling tired?',
    'What exercise is suitable for me?',
    'Is my food balanced?',
    'What should I do during my period?',
    "I couldn't follow my routine today. What should I do?",
  ];

  static const List<String> _quickPromptsTa = [
    'இன்று என்ன உணவு சாப்பிடலாம்?',
    'இன்று எத்தனை அடிகள் நடக்க வேண்டும்?',
    'எனக்கு ஏன் சோர்வாக இருக்கிறது?',
    'மாதவிடாய் நேரத்தில் என்ன செய்யலாம்?',
    'இன்று என்னால் உடற்பயிற்சி செய்ய முடியவில்லை.',
  ];

  @override
  void initState() {
    super.initState();
    _initAdvisor();
  }

  void _initAdvisor() {
    final profile = context.read<UserProvider>().profile;
    final key = ApiKeys.gemini;
    if (key.isNotEmpty && key != 'YOUR_GEMINI_API_KEY_HERE') {
      try {
        final concerns =
            profile?.healthProblems.join(', ') ?? 'general wellness';
        final diet = profile?.normalizedDiet ?? 'Vegetarian';
        final model = GenerativeModel(
          model: 'gemini-2.0-flash',
          apiKey: key,
          systemInstruction: Content.system(
            'You are Glow Cycle AI, a warm, non-judgmental women\'s wellness companion supporting English and Tamil. '
            'User concerns: $concerns. Diet preference: $diet. '
            'Provide simple, practical guidance on Indian food, steps/walking, yoga, hydration, sleep, and guilt-free recovery if routines are missed. '
            'NEVER diagnose diseases or prescribe medicines. Flag urgent symptoms for immediate medical care.',
          ),
        );
        _geminiChat = model.startChat();
        _geminiActive = true;
      } catch (e) {
        debugPrint('Gemini init fallback: $e');
        _geminiActive = false;
      }
    }

    final name = profile?.name ?? '';
    _messages.add(_ChatMessage(
      text: 'Hi${name.isNotEmpty ? " $name" : ""}! 🌸 I\'m your **Glow Cycle AI Assistant**.\n\n'
          'Ask me in English or தமிழ் about your meals, daily steps, tiredness, workouts, period care, or what to do if you missed your routine today!\n\n'
          '🩺 Wellness guidance only — not medical diagnosis or prescriptions.',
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

  AdvisorContext _buildContext() {
    final steps = context.read<StepProvider>();
    final water = context.read<WaterProvider>();
    final scans = context.read<FoodScanProvider>();
    final wellness = context.read<WellnessProvider>();
    final period = context.read<PeriodProvider>();
    return AdvisorContext(
      todaySteps: steps.todaySteps,
      stepGoal: steps.goalSteps,
      waterMl: water.totalMl,
      waterGoalMl: water.goalMl,
      todayCalories: scans.todayCalories,
      todayProtein: scans.todayProtein,
      todaySleepHours: wellness.todaySleepHours,
      onPeriod: period.isCurrentlyOnPeriod,
    );
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _isTyping) return;
    if (preset == null) _controller.clear();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
      _messages.add(_ChatMessage(
          text: '', isUser: false, time: DateTime.now(), isLoading: true));
      _isTyping = true;
    });
    _scrollToBottom();

    final profile = context.read<UserProvider>().profile;
    final isTamil = context.read<LocaleProvider>().isTamil ||
        RegExp(r'[\u0B80-\u0BFF]').hasMatch(text);
    final ctx = _buildContext();

    String reply;
    if (AiAdvisorService.hasUrgentRedFlag(text)) {
      reply = AiAdvisorService.generateLocalGuidance(text, profile,
          tamil: isTamil, ctx: ctx);
    } else {
      final backendReply = await AiAdvisorService.tryBackendChat(
        query: text,
        profile: profile,
        context: ctx,
        tamil: isTamil,
      );
      if (backendReply != null) {
        reply = backendReply;
      } else if (_geminiActive && _geminiChat != null) {
        try {
          final enriched =
              'User metrics today: ${ctx.todaySteps}/${ctx.stepGoal} steps, ${ctx.waterMl}/${ctx.waterGoalMl} ml water, ~${ctx.todayCalories} kcal scanned, onPeriod=${ctx.onPeriod}. Reply in ${isTamil ? "Tamil" : "English"}. Question: $text';
          final resp = await _geminiChat!.sendMessage(Content.text(enriched));
          reply = resp.text ??
              AiAdvisorService.generateLocalGuidance(text, profile,
                  tamil: isTamil, ctx: ctx);
        } catch (e) {
          debugPrint('Gemini call failed, using safe local engine: $e');
          reply = AiAdvisorService.generateLocalGuidance(text, profile,
              tamil: isTamil, ctx: ctx);
        }
      } else {
        await Future.delayed(const Duration(milliseconds: 300));
        reply = AiAdvisorService.generateLocalGuidance(text, profile,
            tamil: isTamil, ctx: ctx);
      }
    }

    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _messages
          .add(_ChatMessage(text: reply, isUser: false, time: DateTime.now()));
      _isTyping = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final cs = Theme.of(context).colorScheme;
    final prompts = l10n.isTamil ? _quickPromptsTa : _quickPromptsEn;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              '${l10n.t('ai_assistant')} ✨',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              _geminiActive
                  ? 'Gemini AI + Wellness Context'
                  : l10n.t('ai_subtitle'),
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
        automaticallyImplyLeading: !widget.embeddedInTab,
        leading: widget.embeddedInTab
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded),
                onPressed: () => Navigator.pop(context),
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_rounded),
            tooltip: l10n.t('recovery_coach'),
            onPressed: () => Navigator.pushNamed(context, '/recovery-coach'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'New chat',
            onPressed: () {
              setState(() {
                _messages.clear();
                _initAdvisor();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: AppColors.lavender.withValues(alpha: 0.12),
            child: Text(
              l10n.t('ai_disclaimer'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: prompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) => ActionChip(
                label: Text(prompts[idx],
                    style: const TextStyle(fontSize: 11.5)),
                onPressed: () => _sendMessage(prompts[idx]),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(14),
              itemCount: _messages.length,
              itemBuilder: (context, idx) {
                final m = _messages[idx];
                if (m.isLoading) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                return Align(
                  alignment:
                      m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.84,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: m.isUser ? AppColors.sunsetGradient : null,
                      color: m.isUser ? null : cs.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: m.isUser
                          ? null
                          : Border.all(
                              color:
                                  AppColors.lavender.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      m.text.replaceAll('**', ''),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: m.isUser ? Colors.white : cs.onSurface,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: l10n.t('ask_placeholder'),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.lavenderDark,
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 20),
                      onPressed: () => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
