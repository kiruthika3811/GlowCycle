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
import '../../services/ai_conversation_memory.dart';
import '../../services/language_adaptation_service.dart';

class _ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final bool isLoading;
  final bool showLanguageOptions;
  final MedicalRiskLevel? riskLevel;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.isLoading = false,
    this.showLanguageOptions = false,
    this.riskLevel,
  });
}

/// Tab 3: Intelligent Adaptive-Language AI Health Assistant.
/// Understands Tamil, Tanglish, English, and Mixed Tamil+English naturally.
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

  String _lastTopicQuery = 'What should I eat today?';
  String _lastDetectedLang = 'en';
  bool _awaitingLanguageChoice = false;
  final AiConversationMemory _memory = AiConversationMemory();

  static const List<String> _quickPromptsEn = [
    'What should I eat today?',
    'Enaku period pain iruku, enna pannalam?',
    'How many steps should I walk?',
    'Why am I feeling tired?',
    'I didn\'t understand, explain simply',
    "I couldn't follow my routine today.",
  ];

  static const List<String> _quickPromptsTa = [
    'இன்று என்ன உணவு சாப்பிடலாம்?',
    'மாதவிடாய் வலிக்கு என்ன செய்யலாம்?',
    'இன்று எத்தனை அடிகள் நடக்க வேண்டும்?',
    'புரியவில்லை, எளிமையாக சொல்லுங்கள்',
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
        final ageLabel = profile?.age != null ? 'Age: ${profile!.age}. ' : '';
        final model = GenerativeModel(
          model: 'gemini-2.0-flash',
          apiKey: key,
          systemInstruction: Content.system(
            'You are Glow Cycle AI, a medically responsible women\'s wellness assistant supporting Tamil, Tanglish (Tamil in English letters), English, and Mixed Tamil+English. '
            'ALWAYS classify severity silently and follow 3 levels:\n'
            '• LEVEL 3 (Emergency: chest pain/pressure, severe breathing trouble, sudden facial droop / one-sided weakness / speech difficulty, loss of consciousness, severe allergic reaction, heavy uncontrollable bleeding): IMMEDIATELY advise emergency medical help and calling 112 (India). Do NOT ask unnecessary questions.\n'
            '• LEVEL 2 (Medical Evaluation: persistent, recurring, worsening, unexplained symptoms, or missed periods 2+ months): recommend a qualified doctor and explain why evaluation matters.\n'
            '• LEVEL 1 (General Wellness: mild everyday issues like mild headache, stomach discomfort, mild tiredness): give common possible causes, safe home-care, food/hydration, rest/lifestyle, what to avoid, and when to seek medical help — never guarantee harmlessness.\n'
            'Rules: NEVER diagnose diseases, prescribe prescription medicines, tell users to stop prescribed medication, suggest AI replaces a doctor, or promote unverified cures. '
            'Answer ONLY the user\'s actual question without unrelated water/walking/diet lectures or repeating earlier replies. Do NOT blame every symptom on PCOS/periods. Ask at most one relevant follow-up question when key context is missing (never during Level 3 emergencies). '
            '${ageLabel}User concerns: $concerns. Diet preference: $diet.',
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
          'Write to me naturally in **English, தமிழ், Tanglish, or Mixed** — I\'ll match your style and share safe, personalized guidance.\n\n'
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

  Future<void> _selectExplanationLanguage(String code,
      {bool addUserBubble = true}) async {
    final localeProv = context.read<LocaleProvider>();
    await localeProv.setAiPreferredLanguage(code);
    if (!mounted) return;

    final label = code == 'ta'
        ? 'Tamil (தமிழ்)'
        : (code == 'tanglish' ? 'Tanglish' : 'English');

    setState(() {
      _awaitingLanguageChoice = false;
      if (addUserBubble) {
        _messages.add(_ChatMessage(
          text: label,
          isUser: true,
          time: DateTime.now(),
        ));
      }
      _messages.add(_ChatMessage(
        text: '',
        isUser: false,
        time: DateTime.now(),
        isLoading: true,
      ));
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await _generateReply(
      query: _lastTopicQuery,
      targetLang: code,
      simpleMode: true,
    );

    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _messages.add(_ChatMessage(
        text: reply.text,
        isUser: false,
        time: DateTime.now(),
        riskLevel: reply.riskLevel,
      ));
      _isTyping = false;
    });
    _scrollToBottom();
  }

  Future<AdvisorReply> _generateReply({
    required String query,
    required String targetLang,
    required bool simpleMode,
  }) async {
    final profile = context.read<UserProvider>().profile;
    final ctx = _buildContext();

    if (AiAdvisorService.hasUrgentRedFlag(query)) {
      return AiAdvisorService.generateContextAwareReply(
        query: query,
        profile: profile,
        languageCode: targetLang,
        simpleMode: simpleMode,
        ctx: ctx,
        memory: _memory,
      );
    }

    final backendReply = await AiAdvisorService.tryBackendChat(
      query: query,
      profile: profile,
      context: ctx,
      languageCode: targetLang,
      memory: _memory,
      simpleMode: simpleMode,
    );
    if (backendReply != null) {
      return AdvisorReply(
        text: backendReply,
        topic: _memory.lastTopic ?? 'general',
        riskLevel: AiAdvisorService.classifyRiskLevel(query, memory: _memory),
      );
    }

    if (_geminiActive && _geminiChat != null) {
      try {
        final langInstruction = targetLang == 'ta'
            ? 'Tamil (தமிழ் script)'
            : (targetLang == 'tanglish'
                ? 'Tanglish (Tamil words in English letters)'
                : (targetLang == 'mixed'
                    ? 'Mixed Tamil and English'
                    : 'English'));
        final memoryNote = [
          if (_memory.statedConcerns.isNotEmpty)
            'concerns=${_memory.statedConcerns.join(", ")}',
          if (_memory.mentionedSymptoms.isNotEmpty)
            'symptoms=${_memory.mentionedSymptoms.join(", ")}',
          if (_memory.lastTopic != null) 'lastTopic=${_memory.lastTopic}',
          if (_memory.adviceTagsGiven.isNotEmpty)
            'alreadyGiven=${_memory.adviceTagsGiven.join(", ")}',
        ].join('; ');
        final enriched =
            'Reply in $langInstruction${simpleMode ? " using very simple everyday words" : ""}. '
            'Answer ONLY the user\'s actual question without adding unrelated water/steps/diet/period lectures and without repeating earlier advice. '
            '${memoryNote.isNotEmpty ? "Conversation memory: $memoryNote. " : ""}'
            'User profile age=${profile?.age}, sleep=${ctx.todaySleepHours ?? profile?.averageSleepHours}, water=${ctx.waterMl}/${ctx.waterGoalMl}ml, steps=${ctx.todaySteps}/${ctx.stepGoal}, onPeriod=${ctx.onPeriod}. '
            'Question: $query';
        final resp = await _geminiChat!.sendMessage(Content.text(enriched));
        final text = resp.text?.trim() ?? '';
        if (text.isNotEmpty && !_memory.isRepetitive(text)) {
          _memory.dietPreference ??= profile?.normalizedDiet;
          _memory.recordUserMessage(query);
          _memory.recordAiResponse(
            response: text,
            topic: _memory.lastTopic ?? 'general',
          );
          return AdvisorReply(
            text: text,
            topic: _memory.lastTopic ?? 'general',
            riskLevel: AiAdvisorService.classifyRiskLevel(query, memory: _memory),
          );
        }
      } catch (e) {
        debugPrint('Gemini call failed, using safe local engine: $e');
      }
    }

    await Future.delayed(const Duration(milliseconds: 220));
    return AiAdvisorService.generateContextAwareReply(
      query: query,
      profile: profile,
      languageCode: targetLang,
      simpleMode: simpleMode,
      ctx: ctx,
      memory: _memory,
    );
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _isTyping) return;
    if (preset == null) _controller.clear();

    final localeProv = context.read<LocaleProvider>();

    // Level 3 Emergency check comes FIRST — never delay urgent care with language menus or small talk
    if (AiAdvisorService.hasUrgentRedFlag(text)) {
      final targetLang = localeProv.resolveAiLanguage(userMessage: text);
      _awaitingLanguageChoice = false;
      setState(() {
        _messages
            .add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
      });
      final urgentReply = await _generateReply(
        query: text,
        targetLang: targetLang,
        simpleMode: false,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(
          text: urgentReply.text,
          isUser: false,
          time: DateTime.now(),
          riskLevel: urgentReply.riskLevel,
        ));
      });
      _scrollToBottom();
      return;
    }

    // Check if the user is answering a clarification language prompt or explicitly requesting a language
    final explicitChoice =
        LanguageAdaptationService.detectExplicitLanguageSelection(text);
    if (explicitChoice != null &&
        (_awaitingLanguageChoice ||
            LanguageAdaptationService.needsClarificationPrompt(text) ||
            text.split(RegExp(r'\s+')).length <= 4)) {
      setState(() {
        _messages
            .add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
      });
      await _selectExplanationLanguage(explicitChoice, addUserBubble: false);
      return;
    }

    // Check if the user says they don't understand / asks for clarification / simpler explanation
    if (LanguageAdaptationService.needsClarificationPrompt(text)) {
      // Remember the detected style of this request if user has no explicit preference yet
      final detected = LanguageAdaptationService.modeCode(
        LanguageAdaptationService.detectMessageLanguage(text),
      );
      final currentLang = localeProv.hasExplicitAiPreference
          ? localeProv.aiPreferredLanguage
          : detected;

      setState(() {
        _messages
            .add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
        _awaitingLanguageChoice = true;
        _messages.add(_ChatMessage(
          text: AiAdvisorService.buildClarificationPrompt(currentLang),
          isUser: false,
          time: DateTime.now(),
          showLanguageOptions: true,
        ));
      });
      _scrollToBottom();
      return;
    }

    // Normal conversation: match user's language (or remembered preference) without interrupting
    final detectedCode = LanguageAdaptationService.modeCode(
      LanguageAdaptationService.detectMessageLanguage(text),
    );
    _lastDetectedLang = detectedCode;
    _lastTopicQuery = text;
    _awaitingLanguageChoice = false;

    final targetLang = localeProv.resolveAiLanguage(userMessage: text);

    setState(() {
      _messages
          .add(_ChatMessage(text: text, isUser: true, time: DateTime.now()));
      _messages.add(_ChatMessage(
          text: '', isUser: false, time: DateTime.now(), isLoading: true));
      _isTyping = true;
    });
    _scrollToBottom();

    final reply = await _generateReply(
      query: text,
      targetLang: targetLang,
      simpleMode: false,
    );

    if (!mounted) return;
    setState(() {
      _messages.removeLast();
      _messages.add(_ChatMessage(
        text: reply.text,
        isUser: false,
        time: DateTime.now(),
        riskLevel: reply.riskLevel,
      ));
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

  String _langChipLabel(String code) {
    switch (code) {
      case 'ta':
        return 'தமிழ்';
      case 'tanglish':
        return 'Tanglish';
      case 'en':
        return 'EN';
      default:
        return 'Auto';
    }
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
                  ? 'Gemini AI • Adaptive Language'
                  : 'Tamil • Tanglish • English',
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
          PopupMenuButton<String>(
            tooltip: 'Explanation Language',
            onSelected: (v) => l10n.setAiPreferredLanguage(v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'auto', child: Text('Auto (Match my style)')),
              PopupMenuItem(value: 'ta', child: Text('Tamil (தமிழ்)')),
              PopupMenuItem(value: 'tanglish', child: Text('Tanglish')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Chip(
                label: Text(_langChipLabel(l10n.aiPreferredLanguage),
                    style: const TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.support_agent_rounded),
            tooltip: l10n.t('recovery_coach'),
            onPressed: () => Navigator.pushNamed(context, '/recovery-coach'),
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
                  child: Column(
                    crossAxisAlignment: m.isUser
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.84,
                        ),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: m.isUser ? AppColors.sunsetGradient : null,
                          color: m.isUser
                              ? null
                              : (m.riskLevel == MedicalRiskLevel.level3Emergency
                                  ? Colors.red.withValues(alpha: 0.10)
                                  : cs.surface),
                          borderRadius: BorderRadius.circular(18),
                          border: m.isUser
                              ? null
                              : Border.all(
                                  width: m.riskLevel ==
                                          MedicalRiskLevel.level3Emergency
                                      ? 1.5
                                      : 1,
                                  color: m.riskLevel ==
                                          MedicalRiskLevel.level3Emergency
                                      ? Colors.red.shade400
                                      : (m.riskLevel ==
                                              MedicalRiskLevel
                                                  .level2MedicalEvaluation
                                          ? Colors.orange.shade300
                                          : AppColors.lavender
                                              .withValues(alpha: 0.25)),
                                ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!m.isUser &&
                                (m.riskLevel ==
                                        MedicalRiskLevel.level3Emergency ||
                                    m.riskLevel ==
                                        MedicalRiskLevel
                                            .level2MedicalEvaluation))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: m.riskLevel ==
                                            MedicalRiskLevel.level3Emergency
                                        ? Colors.red.shade600
                                        : Colors.orange.shade700,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    m.riskLevel ==
                                            MedicalRiskLevel.level3Emergency
                                        ? 'LEVEL 3 • EMERGENCY (112)'
                                        : 'LEVEL 2 • MEDICAL EVALUATION',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            Text(
                              m.text.replaceAll('**', ''),
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: m.isUser ? Colors.white : cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (m.showLanguageOptions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ActionChip(
                                avatar: const Text('🌸'),
                                label: const Text('Tamil (தமிழ்)'),
                                onPressed: () =>
                                    _selectExplanationLanguage('ta'),
                              ),
                              ActionChip(
                                avatar: const Text('💬'),
                                label: const Text('Tanglish'),
                                onPressed: () =>
                                    _selectExplanationLanguage('tanglish'),
                              ),
                              ActionChip(
                                avatar: const Text('✨'),
                                label: const Text('English'),
                                onPressed: () =>
                                    _selectExplanationLanguage('en'),
                              ),
                            ],
                          ),
                        ),
                    ],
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
                        hintText: _lastDetectedLang == 'tanglish'
                            ? 'Tanglish, Tamil, or English la kelunga...'
                            : l10n.t('ask_placeholder'),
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
