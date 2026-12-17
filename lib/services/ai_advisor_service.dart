import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';
import '../models/user_profile.dart';
import 'ai_conversation_memory.dart';
import 'language_adaptation_service.dart';
import 'recovery_coach_service.dart';

/// Live wellness context passed to the AI Assistant ONLY when relevant to the topic.
class AdvisorContext {
  final int todaySteps;
  final int stepGoal;
  final int waterMl;
  final int waterGoalMl;
  final int todayCalories;
  final double todayProtein;
  final double? todaySleepHours;
  final bool onPeriod;

  const AdvisorContext({
    this.todaySteps = 0,
    this.stepGoal = 8000,
    this.waterMl = 0,
    this.waterGoalMl = 2000,
    this.todayCalories = 0,
    this.todayProtein = 0,
    this.todaySleepHours,
    this.onPeriod = false,
  });
}

/// Three-level medical safety classification for user health queries.
enum MedicalRiskLevel {
  /// Mild, everyday concern without warning signs.
  level1GeneralWellness,

  /// Persistent, recurring, worsening, or unexplained symptom needing doctor evaluation.
  level2MedicalEvaluation,

  /// Potentially life-threatening emergency requiring immediate help (112 in India).
  level3Emergency,
}

/// Structured output from the context-aware advisor engine.
class AdvisorReply {
  final String text;
  final String topic;
  final MedicalRiskLevel riskLevel;
  final String? nextFollowUpTopic;
  final String? followUpQuestion;
  final List<String> tags;

  const AdvisorReply({
    required this.text,
    required this.topic,
    this.riskLevel = MedicalRiskLevel.level1GeneralWellness,
    this.nextFollowUpTopic,
    this.followUpQuestion,
    this.tags = const [],
  });
}

/// Intelligent, context-aware, non-repetitive AI women's wellness assistant
/// with 3-level medical risk classification. Understands Tamil, Tanglish,
/// English, and Mixed Tamil+English naturally.
/// Never diagnoses, never prescribes medicines, and puts medical safety first.
class AiAdvisorService {
  static const List<String> _urgentKeywords = [
    // Cardiac / chest emergencies
    'chest pain',
    'chest pressure',
    'chest tightness',
    'pain in chest',
    'tightness in chest',
    'nenju vali',
    'நெஞ்சு வலி',
    // Breathing emergencies
    'can\'t breathe',
    'cannot breathe',
    'difficulty breathing',
    'hard to breathe',
    'trouble breathing',
    'shortness of breath',
    'breathless',
    'moochu thinaral',
    'moochu vida mudiyala',
    'மூச்சுத்திணறல்',
    'மூச்சு விட முடியல',
    // Stroke / neurological emergencies
    'facial drooping',
    'face droop',
    'weakness on one side',
    'one side weak',
    'numb on one side',
    'speech difficulty',
    'slurred speech',
    'cannot speak',
    'can\'t speak',
    'sudden confusion',
    'mugham konal',
    'oru pakkam marathu',
    'பக்கவாதம்',
    // Loss of consciousness
    'loss of consciousness',
    'unconscious',
    'fainting',
    'fainted',
    'passed out',
    'mayakkam',
    'மயக்கம்',
    // Severe allergic reaction
    'severe allergic',
    'anaphylaxis',
    'throat swelling',
    'tongue swelling',
    'swollen throat',
    'lips swelling',
    // Acute obstetric / bleeding / severe pain / crisis
    'suicidal',
    'self harm',
    'kill myself',
    'severe pain',
    'unbearable pain',
    'worst headache of my life',
    'soaking through',
    'pad every hour',
    'heavy bleeding for days',
    'high fever',
    'vomiting blood',
    'pregnant and bleeding',
    'romba vali',
    'athiga bleeding',
    'அதிக ரத்தப்போக்கு',
  ];

  static bool hasUrgentRedFlag(String query) {
    final q = query.toLowerCase();
    return _urgentKeywords.any((kw) => q.contains(kw));
  }

  /// Classifies a user concern into Level 1 (General Wellness),
  /// Level 2 (Medical Evaluation), or Level 3 (Emergency).
  static MedicalRiskLevel classifyRiskLevel(
    String query, {
    String? topic,
    AiConversationMemory? memory,
  }) {
    final q = query.toLowerCase().trim();
    if (hasUrgentRedFlag(q)) {
      return MedicalRiskLevel.level3Emergency;
    }

    if (topic == 'missed_periods') {
      return MedicalRiskLevel.level2MedicalEvaluation;
    }

    const level2Patterns = [
      'every day',
      'everyday',
      'daily pain',
      'persistent',
      'recurring',
      'worsening',
      'getting worse',
      'not getting better',
      'unexplained',
      'blurry vision',
      'blurred vision',
      'double vision',
      'lump',
      'blood in',
      'keep vomiting',
      'vomiting repeatedly',
      'dizzy often',
      'faintish',
      'romba naal',
      'athigamaguthu',
      'marupadiyum',
      'dinamum',
      'தினமும்',
      'தொடர்ந்து',
      'அதிகமாகுது',
    ];
    final hasDurationEscalation =
        RegExp(r'(\d+\s*(week|weeks|month|months|year|years|vaaram|masam|maasam)|several weeks|few weeks|months)')
            .hasMatch(q);

    final medicalTopic = topic == 'headache' ||
        topic == 'stomach_pain' ||
        topic == 'dizziness' ||
        topic == 'tiredness' ||
        topic == 'irregular_periods' ||
        topic == 'hair_fall' ||
        topic == 'period_pain' ||
        topic == 'acne';

    if (medicalTopic &&
        (hasDurationEscalation ||
            level2Patterns.any((p) => q.contains(p)) ||
            (memory != null && memory.sameTopicCount >= 2))) {
      return MedicalRiskLevel.level2MedicalEvaluation;
    }

    return MedicalRiskLevel.level1GeneralWellness;
  }

  /// Optional secure backend proxy call if ApiKeys.backendBaseUrl is set.
  static Future<String?> tryBackendChat({
    required String query,
    required UserProfile? profile,
    required AdvisorContext context,
    required String languageCode,
    AiConversationMemory? memory,
    bool simpleMode = false,
  }) async {
    final base = ApiKeys.backendBaseUrl.trim();
    if (base.isEmpty) return null;
    try {
      final resp = await http
          .post(
            Uri.parse('$base/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': query,
              'language': languageCode,
              'simpleMode': simpleMode,
              'history': memory?.userMessages ?? const [],
              'previousAiResponses': memory?.aiResponses ?? const [],
              'statedConcerns': memory?.statedConcerns.toList() ?? const [],
              'pendingFollowUpTopic': memory?.pendingFollowUpTopic,
              'profile': profile?.toJson(),
              'metrics': {
                'todaySteps': context.todaySteps,
                'stepGoal': context.stepGoal,
                'waterMl': context.waterMl,
                'waterGoalMl': context.waterGoalMl,
                'todayCalories': context.todayCalories,
                'todayProtein': context.todayProtein,
                'todaySleepHours': context.todaySleepHours,
                'onPeriod': context.onPeriod,
              },
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final text = data['reply']?.toString();
        if (text != null &&
            text.isNotEmpty &&
            (memory == null || !memory.isRepetitive(text))) {
          return text;
        }
      }
    } catch (e) {
      debugPrint('Backend chat fallback: $e');
    }
    return null;
  }

  static String buildClarificationPrompt(String currentLang) {
    if (currentLang == 'ta') {
      return 'சரி, இதை இன்னும் எளிமையாக விளக்குகிறேன் 💜\nஎந்த மொழியில் விளக்க வேண்டும்? கீழே உள்ள ஒன்றைத் தேர்ந்தெடுக்கவும்:\n• தமிழ் (Tamil)\n• Tanglish\n• English';
    }
    if (currentLang == 'tanglish') {
      return 'Kandippa, idha innum simple ah explain panren 💜\nUngaluku endha language la explain pannanum?\n• Tamil (தமிழ்)\n• Tanglish\n• English';
    }
    return 'Of course, let me explain that more simply 💜\nWhich language would you prefer for this explanation?\n• Tamil (தமிழ்)\n• Tanglish\n• English';
  }

  /// Backward-compatible wrapper returning the response string directly.
  static String generateLocalGuidance(
    String query,
    UserProfile? profile, {
    bool tamil = false,
    String? languageCode,
    bool simpleMode = false,
    AdvisorContext ctx = const AdvisorContext(),
    AiConversationMemory? memory,
  }) {
    final reply = generateContextAwareReply(
      query: query,
      profile: profile,
      languageCode: languageCode ?? (tamil ? 'ta' : null),
      simpleMode: simpleMode,
      ctx: ctx,
      memory: memory,
    );
    return reply.text;
  }

  /// Context-aware, non-repetitive response generator with quality check gate.
  static AdvisorReply generateContextAwareReply({
    required String query,
    UserProfile? profile,
    String? languageCode,
    bool simpleMode = false,
    AdvisorContext ctx = const AdvisorContext(),
    AiConversationMemory? memory,
  }) {
    final mem = memory ?? AiConversationMemory();
    final lang = languageCode ??
        LanguageAdaptationService.modeCode(
          LanguageAdaptationService.detectMessageLanguage(query),
        );
    final q = query.toLowerCase().trim();

    if (profile != null && mem.dietPreference == null) {
      mem.dietPreference = profile.normalizedDiet;
    }

    // 1. Level 3 Emergency check — immediate action (India 112), no delays or follow-up questions
    if (hasUrgentRedFlag(q)) {
      final text = _urgentResponse(lang);
      mem.recordUserMessage(query);
      mem.recordAiResponse(response: text, topic: 'urgent', tags: const ['level3_emergency']);
      return AdvisorReply(
        text: text,
        topic: 'urgent',
        riskLevel: MedicalRiskLevel.level3Emergency,
        tags: const ['urgent_care', 'level3_emergency'],
      );
    }

    // 2. Detect exact topic or continuation of pending follow-up
    final topic = _classifyTopic(q, mem);
    final riskLevel = classifyRiskLevel(q, topic: topic, memory: mem);
    mem.statedConcerns.add(topic);
    _captureLimitations(q, mem);

    final depth = (mem.lastTopic == topic) ? (mem.sameTopicCount + 1) : 1;

    AdvisorReply candidate = _buildTopicReply(
      topic: topic,
      riskLevel: riskLevel,
      query: query,
      q: q,
      lang: lang,
      simpleMode: simpleMode,
      depth: depth,
      profile: profile,
      ctx: ctx,
      mem: mem,
    );

    // 3. Final Quality Check Gate (Repetition + Relevance + Safety)
    if (mem.isRepetitive(candidate.text)) {
      candidate = _buildTopicReply(
        topic: topic,
        riskLevel: riskLevel,
        query: query,
        q: q,
        lang: lang,
        simpleMode: true,
        depth: depth + 1,
        profile: profile,
        ctx: ctx,
        mem: mem,
      );
    }

    mem.recordUserMessage(query);
    mem.recordAiResponse(
      response: candidate.text,
      topic: candidate.topic,
      nextFollowUpTopic: candidate.nextFollowUpTopic,
      followUpQuestion: candidate.followUpQuestion,
      tags: candidate.tags,
    );
    return candidate;
  }

  static void _captureLimitations(String q, AiConversationMemory mem) {
    if (q.contains('knee pain') ||
        q.contains('back pain') ||
        q.contains('cannot exercise') ||
        q.contains('can\'t exercise') ||
        q.contains('panna mudiyala')) {
      mem.exerciseLimitations.add('gentle_only');
    }
    if (q.contains('vegan')) mem.dietPreference = 'Vegan';
    if (q.contains('non veg') || q.contains('non-veg')) {
      mem.dietPreference = 'Non-Vegetarian';
    }
    if (q.contains('vegetarian') || q.contains('pure veg')) {
      mem.dietPreference = 'Vegetarian';
    }
  }

  static String _classifyTopic(String q, AiConversationMemory mem) {
    // Check if user is answering a pending follow-up question directly
    if (mem.pendingFollowUpTopic != null && _looksLikeFollowUpAnswer(q)) {
      return mem.pendingFollowUpTopic!;
    }

    // Prolonged missed periods (e.g., "3 months ah periods varala", "no period for 2 months")
    final mentionsMonthMiss =
        RegExp(r'(\d+\s*month|months|masam|maasam|மாதம்)').hasMatch(q) &&
            (q.contains('period') ||
                q.contains('varala') ||
                q.contains('miss') ||
                q.contains('வரல') ||
                q.contains('இல்லை'));
    if (mentionsMonthMiss ||
        q.contains('missed period') ||
        q.contains('periods varala') ||
        q.contains('period varala') ||
        q.contains('no period') ||
        q.contains('delayed period') ||
        q.contains('மாதவிடாய் வரல')) {
      return 'missed_periods';
    }

    if (q.contains('headache') ||
        q.contains('head ache') ||
        q.contains('migraine') ||
        q.contains('thalai vali') ||
        q.contains('thalaivali') ||
        q.contains('தலைவலி')) {
      return 'headache';
    }
    if (q.contains('dizzy') ||
        q.contains('dizziness') ||
        q.contains('lightheaded') ||
        q.contains('light headed') ||
        q.contains('giddy') ||
        q.contains('vertigo') ||
        q.contains('thalai sutruthu') ||
        q.contains('thalai suthuthu') ||
        q.contains('தலை சுற்றல்') ||
        q.contains('சுற்றுது')) {
      return 'dizziness';
    }
    if (q.contains('hair') || q.contains('mudi') || q.contains('முடி')) {
      return 'hair_fall';
    }
    if (q.contains('acne') ||
        q.contains('pimple') ||
        q.contains('breakout') ||
        q.contains('பரு') ||
        q.contains('முகப்பரு')) {
      return 'acne';
    }
    if (q.contains('period pain') ||
        q.contains('cramp') ||
        q.contains('painful period') ||
        (q.contains('period') && q.contains('vayiru vali')) ||
        q.contains('மாதவிடாய் வலி')) {
      return 'period_pain';
    }
    if (q.contains('stomach') ||
        q.contains('abdominal') ||
        q.contains('tummy') ||
        q.contains('belly pain') ||
        q.contains('acidity') ||
        q.contains('gastric') ||
        q.contains('indigestion') ||
        q.contains('bloating') ||
        q.contains('vayiru vali') ||
        q.contains('vayitru vali') ||
        q.contains('வயிற்று வலி') ||
        q.contains('வயிறு வலி')) {
      return 'stomach_pain';
    }
    if (q.contains('irregular') || q.contains('ஒழுங்கற்ற')) {
      return 'irregular_periods';
    }
    if (q.contains('pcos') || q.contains('pcod')) {
      return 'pcos';
    }
    if (q.contains("couldn't") ||
        q.contains('could not') ||
        q.contains('missed') ||
        q.contains('junk') ||
        q.contains('forgot') ||
        q.contains('mudiyala') ||
        q.contains('mudiyaala') ||
        q.contains('maranthuten') ||
        q.contains('தவறி') ||
        q.contains('முடியவில்லை') ||
        q.contains('முடியல')) {
      return 'recovery';
    }
    if (q.contains('step') ||
        q.contains('walk') ||
        q.contains('nadak') ||
        q.contains('நடை') ||
        q.contains('அடி')) {
      return 'walking';
    }
    if (q.contains('eat') ||
        q.contains('food') ||
        q.contains('meal') ||
        q.contains('diet') ||
        q.contains('balanced') ||
        q.contains('sapadu') ||
        q.contains('saapadu') ||
        q.contains('sapda') ||
        q.contains('உணவு') ||
        q.contains('சாப்பிட')) {
      return 'food';
    }
    if (q.contains('sleep') ||
        q.contains('insomnia') ||
        q.contains('thookam') ||
        q.contains('தூக்கம்')) {
      return 'sleep';
    }
    if (q.contains('stress') ||
        q.contains('anxious') ||
        q.contains('anxiety') ||
        q.contains('worried') ||
        q.contains('sad') ||
        q.contains('மன அழுத்தம்')) {
      return 'stress';
    }
    if (q.contains('tired') ||
        q.contains('fatigue') ||
        q.contains('weak') ||
        q.contains('sorvu') ||
        q.contains('சோர்வு')) {
      return 'tiredness';
    }
    if (q.contains('weight') ||
        q.contains('fat') ||
        q.contains('எடை')) {
      return 'weight';
    }
    if (q.contains('exercise') ||
        q.contains('yoga') ||
        q.contains('workout') ||
        q.contains('உடற்பயிற்சி')) {
      return 'exercise';
    }
    if (q.contains('prescribe') ||
        q.contains('prescription') ||
        q.contains('diagnose') ||
        q.contains('which tablet') ||
        q.contains('which medicine') ||
        q.contains('stop my medicine') ||
        q.contains('stop taking') ||
        q.contains('marundhu') ||
        q.contains('tablet podalama') ||
        q.contains('மாத்திரை') ||
        q.contains('மருந்து')) {
      return 'medication_safety';
    }
    if (q.contains('period') || q.contains('மாதவிடாய்')) {
      return 'irregular_periods';
    }
    return 'general';
  }

  static bool _looksLikeFollowUpAnswer(String q) {
    final words = q.split(RegExp(r'\s+'));
    const markers = [
      'yes',
      'no',
      'yeah',
      'ama',
      'aama',
      'illa',
      'illai',
      'recent',
      'long time',
      'month',
      'months',
      'week',
      'weeks',
      'year',
      'days',
      'ippo',
      'romba naal',
      'irregular',
      'regular',
      'stress',
      'pain',
      'mild',
      'heavy',
      'screen',
      'acidity',
      'gas',
      'standing',
      'sitting',
      'fever',
      'blur',
      'vomit',
      'spicy',
      'hungry',
      'ஆமா',
      'இல்ல',
      'சமீப',
      'மாதம்',
      'நாள்',
    ];
    return words.length <= 10 && markers.any((m) => q.contains(m));
  }

  static AdvisorReply _buildTopicReply({
    required String topic,
    required MedicalRiskLevel riskLevel,
    required String query,
    required String q,
    required String lang,
    required bool simpleMode,
    required int depth,
    required UserProfile? profile,
    required AdvisorContext ctx,
    required AiConversationMemory mem,
  }) {
    switch (topic) {
      case 'missed_periods':
        return _handleMissedPeriods(q, lang, depth, mem);
      case 'irregular_periods':
        return _handleIrregularPeriods(q, lang, depth, riskLevel, mem);
      case 'headache':
        return _handleHeadache(q, lang, depth, riskLevel, profile, ctx);
      case 'stomach_pain':
        return _handleStomachPain(q, lang, depth, riskLevel, profile, ctx);
      case 'dizziness':
        return _handleDizziness(q, lang, depth, riskLevel, profile, ctx);
      case 'hair_fall':
        return _handleHairFall(q, lang, depth, riskLevel, profile, mem);
      case 'acne':
        return _handleAcne(q, lang, depth, riskLevel, mem);
      case 'period_pain':
        return _handlePeriodPain(lang, depth, riskLevel);
      case 'pcos':
        return _handlePcos(lang, depth, profile, mem);
      case 'food':
        return _handleFood(lang, depth, profile, ctx, mem);
      case 'walking':
        return _handleWalking(lang, depth, ctx, mem);
      case 'sleep':
        return _handleSleep(lang, depth, profile, mem);
      case 'stress':
        return _handleStress(lang, depth);
      case 'tiredness':
        return _handleTiredness(lang, depth, riskLevel, profile, ctx, mem);
      case 'weight':
        return _handleWeight(lang, depth, profile);
      case 'exercise':
        return _handleExercise(lang, depth, profile, ctx, mem);
      case 'recovery':
        final rec = RecoveryCoachService.buildRecoveryPlan(
          userInput: query,
          languageCode: lang,
        );
        return AdvisorReply(
          text:
              '${rec.reassuringMessage}\n\n✨ ${rec.practicalAlternative}\n🎯 ${rec.smallerGoal}',
          topic: 'recovery',
          tags: const ['recovery'],
        );
      case 'medication_safety':
        return _handleMedicationSafety(lang);
      default:
        return _handleGeneral(q, lang, depth, profile);
    }
  }

  // ------- TOPIC 1: PROLONGED MISSED PERIODS (e.g. "3 months ah periods varala") -------
  static AdvisorReply _handleMissedPeriods(
      String q, String lang, int depth, AiConversationMemory mem) {
    final answeredYesIrregular = q.contains('yes') ||
        q.contains('ama') ||
        q.contains('irregular') ||
        q.contains('ஆமா');
    final answeredRegularBefore =
        q.contains('no') || q.contains('illa') || q.contains('regular') || q.contains('இல்ல');

    if (depth == 1 && !answeredYesIrregular && !answeredRegularBefore) {
      if (lang == 'tanglish') {
        const followQ = 'Unakku recent-ah cycle irregular-ah irundhucha?';
        return const AdvisorReply(
          text:
              '3 months periods varala na adha ignore panna koodadhu.\n\n'
              '• Pregnancy possibility irundha first oru home pregnancy test pannunga.\n'
              '• Pregnancy illa naalum, hormone imbalance, stress, thyroid, weight change, or PCOS pola factors kaaranama irukalam — oru gynecologist consultation arrange pannunga.\n\n'
              '$followQ',
          topic: 'missed_periods',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          nextFollowUpTopic: 'missed_periods',
          followUpQuestion: followQ,
          tags: ['missed_eval', 'level2'],
        );
      }
      if (lang == 'ta') {
        const followQ = 'இதற்கு முன்பு உங்கள் சுழற்சி ஒழுங்கற்றதாக இருந்ததா?';
        return const AdvisorReply(
          text:
              '3 மாதங்கள் மாதவிடாய் வராமல் இருப்பதை புறக்கணிக்கக் கூடாது.\n\n'
              '• கர்ப்பம் இருக்க வாய்ப்பு இருந்தால் முதலில் பரிசோதனை செய்யுங்கள்.\n'
              '• இல்லையெனில் ஹார்மோன் மாற்றம், மன அழுத்தம், தைராய்டு போன்ற காரணங்களை அறிய மகப்பேறு மருத்துவரை (gynecologist) அணுகுவது பாதுகாப்பானது.\n\n'
              '$followQ',
          topic: 'missed_periods',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          nextFollowUpTopic: 'missed_periods',
          followUpQuestion: followQ,
          tags: ['missed_eval', 'level2'],
        );
      }
      const followQ = 'Were your cycles irregular before this, or is this new for you?';
      return const AdvisorReply(
        text:
            'Missing periods for 3 months should not be ignored.\n\n'
            '• If there is any chance of pregnancy, take a pregnancy test first.\n'
            '• Otherwise, please schedule a gynecologist visit — common non-emergency reasons include stress, rapid weight change, thyroid shifts, or hormonal patterns like PCOS, which only a doctor can evaluate.\n\n'
            '$followQ',
        topic: 'missed_periods',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        nextFollowUpTopic: 'missed_periods',
        followUpQuestion: followQ,
        tags: ['missed_eval', 'level2'],
      );
    }

    // Follow-up / Deeper answer (never repeating!)
    if (lang == 'tanglish') {
      return AdvisorReply(
        text: answeredYesIrregular
            ? 'Cycle munname irregular-ah irundhuchuna, doctor kitta unga last 3–6 months period dates kaatunga. Doctor blood tests (thyroid, prolactin, hormones) or ultrasound suggest pannalam — self-medication tablets edukkathinga.'
            : 'Idhu puthusa ippothan nadakkudhuna, recent stress, sudden diet/weight change, or illness irundhucha nu note pannittu gynecologist kitta check pannunga. Severe belly pain or unusual symptoms iruntha udane doctor paakanum.',
        topic: 'missed_periods',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['missed_followup', 'level2'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text: answeredYesIrregular
            ? 'முன்பே சுழற்சி ஒழுங்கற்றதாக இருந்தால், கடந்த மாதவிடாய் தேதிகளை மருத்துவரிடம் காட்டுங்கள். மருத்துவர் தைராய்டு/ஹார்மோன் பரிசோதனைகள் செய்யச் சொல்லலாம்; சுயமாக மாத்திரை எடுக்க வேண்டாம்.'
            : 'இது புதிதாக நடந்தால் சமீபத்திய மன அழுத்தம், எடை மாற்றம் ஆகியவற்றை மருத்துவரிடம் பகிருங்கள். கடுமையான வலி இருந்தால் உடனே மருத்துவரை அணுகவும்.',
        topic: 'missed_periods',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['missed_followup', 'level2'],
      );
    }
    return AdvisorReply(
      text: answeredYesIrregular
          ? 'Since your cycles were already irregular, bring your logged dates from the Cycle tab to your doctor. They can check thyroid, hormone, or ultrasound markers — avoid taking cycle-inducing medicines without a prescription.'
          : 'Because this delay is new for you, note any recent high stress, travel, illness, or sudden weight change for your gynecologist visit. Seek prompt care if you develop severe abdominal pain or dizziness.',
      topic: 'missed_periods',
      riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
      tags: const ['missed_followup', 'level2'],
    );
  }

  // ------- TOPIC 1B: HEADACHE (LEVEL 1 mild vs LEVEL 2 persistent/worsening) -------
  static AdvisorReply _handleHeadache(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    UserProfile? profile,
    AdvisorContext ctx,
  ) {
    final lowWater = ctx.waterMl < (ctx.waterGoalMl ~/ 2);
    final shortSleep = (ctx.todaySleepHours ?? profile?.averageSleepHours ?? 7.5) < 6.5;
    if (riskLevel == MedicalRiskLevel.level2MedicalEvaluation || depth >= 2) {
      if (lang == 'tanglish') {
        return const AdvisorReply(
          text:
              'Headache athanadiya (daily/recurring) or worsen aagudhu na doctor evaluation romba mukkiyam — vision eye strain, sinus, blood pressure, migraine, or nutritional gap irukka nu doctor correct-ah check pannuvanga.\n\n'
              '• Indha time la bright screens & loud noise avoid pannunga, frequent pain tablets self-ah edukkathinga.\n'
              '• Sudden unbearable headache, blurry vision, fever, or neck stiffness vandha udane emergency medical care (112) edunga.',
          topic: 'headache',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['headache_eval', 'level2'],
        );
      }
      if (lang == 'ta') {
        return const AdvisorReply(
          text:
              'தலைவலி தொடர்ந்து அல்லது அடிக்கடி வந்தால் மருத்துவரை அணுகி சரியான காரணத்தை (கண் அழுத்தம், சைனஸ், இரத்த அழுத்தம், மைக்ரேன்) பரிசோதிப்பது அவசியம்.\n\n'
              '• அதிக வெளிச்சம் மற்றும் மொபைல் திரையைத் தவிர்க்கவும்; சுயமாக வலி மாத்திரைகளைத் தொடர்ந்து எடுக்க வேண்டாம்.\n'
              '• திடீர் கடுமையான வலி, மங்கலான பார்வை, காய்ச்சல் அல்லது கழுத்து இறுக்கம் ஏற்பட்டால் உடனே மருத்துவ உதவி (112) பெறவும்.',
          topic: 'headache',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['headache_eval', 'level2'],
        );
      }
      return const AdvisorReply(
        text:
            'Because this headache is recurring, persistent, or worsening, scheduling a medical evaluation is important so a doctor can safely check causes like blood pressure, vision strain, sinus issues, or migraines.\n\n'
            '• Avoid overusing self-purchased pain pills or pushing through bright screens.\n'
            '• Seek urgent medical care (112 in India) immediately if headache is sudden and severe, or comes with fever, stiff neck, blurry vision, or weakness.',
        topic: 'headache',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: ['headache_eval', 'level2'],
      );
    }

    if (lang == 'tanglish') {
      const fq = 'Indha headache eppadi irukku — stress/screen strain apram vandhucha illa fever/blurry vision kooda irukka?';
      return AdvisorReply(
        text:
            'Headache romba common aana problem — aana safe ah care edukkanum.\n\n'
            '• Common causes: ${lowWater ? "Low hydration (${ctx.waterMl} ml today), " : ""}${shortSleep ? "poor sleep, " : ""}long mobile/laptop screen time, skipped meals, tension, or sinus.\n'
            '• Safe home care: Dim lights, cool cloth on forehead or warm cloth on neck, 15 mins eyes close panni rest edunga.\n'
            '• Food & hydration: Plain water or electrolyte/jeera water sip pannunga; meal skip panna light warm meal (idli/dal rice) saapdunga.\n'
            '• Avoid: Bright screens, loud sound, extra coffee, and skipping meals.\n'
            '• When to see a doctor: 2–3 days mela iruntha, vision blur aana, fever/stiff neck or very sudden severe pain iruntha doctor paakanum.\n\n'
            '$fq',
        topic: 'headache',
        riskLevel: MedicalRiskLevel.level1GeneralWellness,
        nextFollowUpTopic: 'headache',
        followUpQuestion: fq,
        tags: const ['headache_care', 'level1'],
      );
    }
    if (lang == 'ta') {
      const fq = 'இந்த தலைவலி கண் சோர்வு/பசியால் வந்ததா, அல்லது காய்ச்சல்/பார்வை மங்கல் உள்ளதா?';
      return AdvisorReply(
        text:
            'லேசான தலைவலிக்கான பாதுகாப்பான வழிகாட்டுதல்:\n\n'
            '• பொதுவான காரணங்கள்: தண்ணீர் குறைவு, தூக்கமின்மை, அதிக மொபைல்/கணினி பயன்பாடு, நேரம் தவறிய உணவு அல்லது மன அழுத்தம்.\n'
            '• வீட்டுப் பராமரிப்பு: வெளிச்சம் குறைந்த அறையில் 15 நிமிடம் கண்களை மூடி ஓய்வெடுக்கவும்; நெற்றியில் குளிர்ந்த துணி வைக்கலாம்.\n'
            '• உணவு & நீர்: கொஞ்சம் கொஞ்சமாக தண்ணீர் அல்லது மோர் அருந்தவும்; லேசான உணவு சாப்பிடவும்.\n'
            '• தவிர்க்க: அதிக திரை நேரம், அதிக காபி, பட்டினி இருப்பது.\n'
            '• மருத்துவரை அணுக வேண்டிய நேரம்: 2–3 நாட்களுக்கு மேல் நீடித்தால், காய்ச்சல், பார்வை மங்கல் அல்லது திடீர் கடுமையான வலி இருந்தால் உடனே மருத்துவரை அணுகவும்.\n\n'
            '$fq',
        topic: 'headache',
        riskLevel: MedicalRiskLevel.level1GeneralWellness,
        nextFollowUpTopic: 'headache',
        followUpQuestion: fq,
        tags: const ['headache_care', 'level1'],
      );
    }
    const fq = 'Did this start after long screen time or skipped meals, or do you have fever or vision changes too?';
    return AdvisorReply(
      text:
          'Safe guidance for a mild headache:\n\n'
          '• Common causes: ${lowWater ? "Low fluids (${ctx.waterMl} ml so far today), " : ""}${shortSleep ? "short sleep, " : ""}eye/screen strain, missed meals, neck tension, or sinus pressure.\n'
          '• Safe home care: Rest 15–20 minutes in a quiet, dimly lit room with a cool cloth on your forehead or gentle neck relaxation.\n'
          '• Food & hydration: Sip water slowly; if you haven\'t eaten, take a light balanced snack or meal.\n'
          '• Avoid: Bright screens, loud noise, excess caffeine, and skipping meals.\n'
          '• When to seek medical help: See a doctor if it lasts beyond 2–3 days, keeps returning, or comes with fever, vomiting, stiff neck, or vision changes (we cannot confirm any headache is harmless without evaluation).\n\n'
          '$fq',
      topic: 'headache',
      riskLevel: MedicalRiskLevel.level1GeneralWellness,
      nextFollowUpTopic: 'headache',
      followUpQuestion: fq,
      tags: const ['headache_care', 'level1'],
    );
  }

  // ------- TOPIC 1C: STOMACH PAIN (LEVEL 1 mild digestion vs LEVEL 2 persistent) -------
  static AdvisorReply _handleStomachPain(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    UserProfile? profile,
    AdvisorContext ctx,
  ) {
    if (riskLevel == MedicalRiskLevel.level2MedicalEvaluation || depth >= 2) {
      if (lang == 'tanglish') {
        return const AdvisorReply(
          text:
              'Stomach pain continuously irukku, repeatedly varuthu, or worsen aagudhu na doctor evaluation thevai — acidity ulcer, infection, gallstones, appendix, or ovarian causes irukka nu check pannuvanga.\n\n'
              '• Spicy/oily food, fasting, and self-painkillers avoid pannunga.\n'
              '• Severe right-lower pain, high fever, persistent vomiting, or blood iruntha udane hospital / 112 ponga.',
          topic: 'stomach_pain',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['stomach_eval', 'level2'],
        );
      }
      if (lang == 'ta') {
        return const AdvisorReply(
          text:
              'வயிற்று வலி தொடர்ந்து இருந்தாலோ மீண்டும் மீண்டும் வந்தாலோ மருத்துவ பரிசோதனை அவசியம் — அல்சர், தொற்று அல்லது பிற காரணங்களை மருத்துவர் கண்டறிவார்.\n\n'
              '• காரம், எண்ணெய் உணவு மற்றும் சுய வலி மாத்திரைகளைத் தவிர்க்கவும்.\n'
              '• கடுமையான வலி, காய்ச்சல் அல்லது வாந்தி இருந்தால் உடனே மருத்துவமனை / 112-ஐ அணுகவும்.',
          topic: 'stomach_pain',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['stomach_eval', 'level2'],
        );
      }
      return const AdvisorReply(
        text:
            'Persistent, recurring, or worsening abdominal pain needs a doctor\'s evaluation to rule out conditions like gastritis, infection, appendicitis, or pelvic causes.\n\n'
            '• Avoid spicy/fried food and self-medicating with painkillers, which can irritate the stomach.\n'
            '• Seek emergency care (112 in India) if you develop severe or sharp one-sided pain, high fever, repeated vomiting, or inability to keep fluids down.',
        topic: 'stomach_pain',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: ['stomach_eval', 'level2'],
      );
    }

    if (lang == 'tanglish') {
      const fq = 'Indha stomach pain saapitta apram acidity/gas maari irukka illa fever/vomiting um irukka?';
      return const AdvisorReply(
        text:
            'Mild stomach pain ku safe basic guidance:\n\n'
            '• Common causes: Gas, acidity, irregular meal timing, spicy/oily food, or mild indigestion.\n'
            '• Safe home care: Warm water sip pannunga, tight belt/clothes loose pannitu upright ah sit pannunga or mild warm compress vainga.\n'
            '• Food & hydration: Small quantities la soft bland food (kanji, curd rice, idli, toast, banana) & jeera/warm water edukkalam.\n'
            '• Avoid: Spicy/fried food, carbonated drinks, lying flat right after eating, and unverified strong home mixtures.\n'
            '• When to see a doctor: 24–48 hrs mela iruntha, pain one side la sharp ah iruntha, fever, repeated vomiting, or dizziness vandha udane doctor paakanum.\n\n'
            '$fq',
        topic: 'stomach_pain',
        riskLevel: MedicalRiskLevel.level1GeneralWellness,
        nextFollowUpTopic: 'stomach_pain',
        followUpQuestion: fq,
        tags: ['stomach_care', 'level1'],
      );
    }
    if (lang == 'ta') {
      const fq = 'இந்த வயிற்று வலி வாயு/அசிடிட்டி போல உள்ளதா அல்லது காய்ச்சல்/வாந்தி உள்ளதா?';
      return const AdvisorReply(
        text:
            'லேசான வயிற்று வலிக்கான பாதுகாப்பான வழிகாட்டுதல்:\n\n'
            '• பொதுவான காரணங்கள்: வாயு, அசிடிட்டி, நேரம் தவறிய உணவு, காரம்/எண்ணெய் உணவு அல்லது லேசான அஜீரணம்.\n'
            '• வீட்டுப் பராமரிப்பு: வெதுவெதுப்பான நீர் சிறிது சிறிதாக அருந்தவும்; வசதியாக அமர்ந்து ஓய்வெடுக்கவும்.\n'
            '• உணவு: கஞ்சி, தயிர் சாதம், இட்லி, வாழைப்பழம் போன்ற எளிய உணவுகளைச் சிறிய அளவில் எடுக்கவும்.\n'
            '• தவிர்க்க: காரம், எண்ணெய் உணவு, குளிர்பானம், சாப்பிட்ட உடனே படுப்பது.\n'
            '• மருத்துவரை அணுக: 1–2 நாட்களுக்கு மேல் நீடித்தால், காய்ச்சல், தொடர் வாந்தி அல்லது கடுமையான வலி இருந்தால் மருத்துவரை அணுகவும்.\n\n'
            '$fq',
        topic: 'stomach_pain',
        riskLevel: MedicalRiskLevel.level1GeneralWellness,
        nextFollowUpTopic: 'stomach_pain',
        followUpQuestion: fq,
        tags: ['stomach_care', 'level1'],
      );
    }
    const fq = 'Does it feel like bloating/acidity after eating, or do you also have fever, vomiting, or sharp one-sided pain?';
    return const AdvisorReply(
      text:
          'Safe guidance for mild stomach discomfort:\n\n'
          '• Common causes: Mild indigestion, acidity, trapped gas, delayed meals, or heavy/spicy foods.\n'
          '• Safe home care: Rest comfortably seated upright, sip plain warm water, or place a mild warm compress over your belly.\n'
          '• Food & hydration: Stick to small portions of bland, soothing food (rice porridge, curd rice, toast, banana) and gentle fluids.\n'
          '• Avoid: Spicy, fried, or carbonated foods, lying down immediately after meals, and intense exercise.\n'
          '• When to seek medical help: Consult a doctor if pain lasts over 24–48 hours, sharpens on one side, or comes with fever, vomiting, dizziness, or blood.\n\n'
          '$fq',
      topic: 'stomach_pain',
      riskLevel: MedicalRiskLevel.level1GeneralWellness,
      nextFollowUpTopic: 'stomach_pain',
      followUpQuestion: fq,
      tags: ['stomach_care', 'level1'],
    );
  }

  // ------- TOPIC 1D: DIZZINESS (careful triage: mild vs medical evaluation) -------
  static AdvisorReply _handleDizziness(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    UserProfile? profile,
    AdvisorContext ctx,
  ) {
    final lowWater = ctx.waterMl < (ctx.waterGoalMl ~/ 2);
    // Recurring dizziness ("sometimes" / repeated episodes) needs cautious medical evaluation awareness
    final needsEval = riskLevel == MedicalRiskLevel.level2MedicalEvaluation ||
        depth >= 2 ||
        q.contains('sometimes') ||
        q.contains('often') ||
        q.contains('adikadi') ||
        q.contains('அடிக்கடி');
    final level = needsEval
        ? MedicalRiskLevel.level2MedicalEvaluation
        : MedicalRiskLevel.level1GeneralWellness;

    if (depth >= 2) {
      if (lang == 'tanglish') {
        return const AdvisorReply(
          text:
              'Thalai sutruthu repeat aachuna doctor kitta blood pressure, hemoglobin (iron), blood sugar, and inner ear balance check panrathu safe — adhan correct reason theriyum.\n\n'
              '• Mayakkam, chest pain, blurry vision, or oru pakkam weakness vandha udane 112 call pannunga or hospital ponga.',
          topic: 'dizziness',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['dizzy_followup', 'level2'],
        );
      }
      if (lang == 'ta') {
        return const AdvisorReply(
          text:
              'தலை சுற்றல் மீண்டும் மீண்டும் வந்தால் இரத்த அழுத்தம், ஹீமோகுளோபின் (இரும்புச்சத்து), சர்க்கரை அளவு மற்றும் காது சமநிலையை மருத்துவரிடம் பரிசோதிப்பது பாதுகாப்பானது.\n\n'
              '• மயக்கம், நெஞ்சு வலி, பார்வை மங்கல் அல்லது பேச்சு சிரமம் இருந்தால் உடனே 112-க்கு அழைக்கவும்.',
          topic: 'dizziness',
          riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
          tags: ['dizzy_followup', 'level2'],
        );
      }
      return const AdvisorReply(
        text:
            'Because dizziness can stem from low blood pressure, iron deficiency (anemia), blood sugar shifts, or inner-ear issues, a doctor checkup (BP, hemoglobin, and basic labs) is recommended if it recurs.\n\n'
            '• Seek emergency care (112 in India) immediately if dizziness comes with fainting, chest pain, shortness of breath, slurred speech, or one-sided weakness.',
        topic: 'dizziness',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: ['dizzy_followup', 'level2'],
      );
    }

    if (lang == 'tanglish') {
      const fq = 'Thalai sutruthu sudden ah elunthu nikumbothu varutha illa summaa irukumbothum varutha?';
      return AdvisorReply(
        text:
            'Thalai sutruthu (dizziness) irukumbothu first safety mukkiyam — udane sit or lie down pannunga.\n\n'
            '• Common causes: ${lowWater ? "Dehydration (${ctx.waterMl} ml water today), " : ""}meal skip panni low blood sugar, sudden ah elunthu nikkurathu, kammi sleep, anemia (low iron), or inner-ear issue.\n'
            '• Safe care: Sit/lie down 10 mins, slowly water or ORS/coconut water sip pannunga, small healthy snack edunga.\n'
            '• Avoid: Driving, climbing stairs, standing suddenly, or heavy workouts.\n'
            '• Doctor evaluation: Repeated ah "sometimes/often" varuthuna doctor kitta BP & hemoglobin check panrathu nalladhu. Chest pain, fainting, or blurry vision iruntha udane 112 ponga.\n\n'
            '$fq',
        topic: 'dizziness',
        riskLevel: level,
        nextFollowUpTopic: 'dizziness',
        followUpQuestion: fq,
        tags: const ['dizzy_care'],
      );
    }
    if (lang == 'ta') {
      const fq = 'தலை சுற்றல் திடீரென்று எழுந்து நிற்கும்போது வருகிறதா அல்லது ஓய்வாக இருக்கும்போதும் வருகிறதா?';
      return AdvisorReply(
        text:
            'தலை சுற்றல் இருக்கும்போது முதலில் பாதுகாப்பு முக்கியம் — உடனே அமர்ந்து அல்லது படுத்துக் கொள்ளவும்.\n\n'
            '• பொதுவான காரணங்கள்: நீர் குறைபாடு, பசி (குறைந்த சர்க்கரை), திடீரென எழுவது, தூக்கமின்மை அல்லது இரத்த சோகை (இரும்புச்சத்து குறைவு).\n'
            '• பாதுகாப்பான பராமரிப்பு: மெதுவாக தண்ணீர், இளநீர் அல்லது ORS குடிக்கவும்; சிறிய உணவு எடுக்கவும்.\n'
            '• தவிர்க்க: வாகனம் ஓட்டுவது, மாடிப்படி ஏறுவது, திடீரென்று எழுவது.\n'
            '• மருத்துவ ஆலோசனை: அடிக்கடி வந்தால் மருத்துவரிடம் BP மற்றும் இரத்த சோதனை செய்யவும். மயக்கம், நெஞ்சு வலி, மூச்சுத்திணறல் இருந்தால் உடனே 112-ஐ அணுகவும்.\n\n'
            '$fq',
        topic: 'dizziness',
        riskLevel: level,
        nextFollowUpTopic: 'dizziness',
        followUpQuestion: fq,
        tags: const ['dizzy_care'],
      );
    }
    const fq = 'Does this dizziness happen mostly when standing up quickly, or even while sitting or lying down?';
    return AdvisorReply(
      text:
          'Your safety comes first when you feel dizzy — sit or lie down right away so you don\'t fall.\n\n'
          '• Common causes: ${lowWater ? "Low hydration (${ctx.waterMl} ml today), " : ""}skipped meals/low blood sugar, standing up too fast, poor sleep, low iron (anemia), or inner-ear imbalance.\n'
          '• Safe immediate care: Rest seated or lying down, slowly sip water or oral rehydration/buttermilk, and eat a small snack if you haven\'t eaten.\n'
          '• Avoid: Driving, climbing stairs, sudden posture changes, or intense exercise.\n'
          '• Medical evaluation: Because recurring dizziness cannot be assumed harmless, arrange a doctor visit to check blood pressure and hemoglobin/iron if it keeps happening. Call 112 (India) immediately if paired with chest pain, fainting, blurry vision, or weakness.\n\n'
          '$fq',
      topic: 'dizziness',
      riskLevel: level,
      nextFollowUpTopic: 'dizziness',
      followUpQuestion: fq,
      tags: const ['dizzy_care'],
    );
  }

  // ------- TOPIC 2: HAIR FALL (No PCOS assumption, asks 1 focused question!) -------
  static AdvisorReply _handleHairFall(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    UserProfile? profile,
    AiConversationMemory mem,
  ) {
    final hasDuration = RegExp(
            r'(\d+\s*(week|month|year)|recent|long time|few weeks|months|years|samiba|romba naal|ippo than|சமீப|மாதம்|வருடம்)')
        .hasMatch(q);

    // If user didn't mention duration yet, ask ONE relevant question first!
    if (depth == 1 && !hasDuration) {
      if (lang == 'tanglish') {
        const fq = 'Hair fall eppo irundhu irukku? Recent-ah start aacha illa long time-ah irukka?';
        return const AdvisorReply(
          text: fq,
          topic: 'hair_fall',
          nextFollowUpTopic: 'hair_fall',
          followUpQuestion: fq,
          tags: ['hair_ask_duration'],
        );
      }
      if (lang == 'ta') {
        const fq = 'முடி உதிர்வு எவ்வளவு காலமாக இருக்கிறது? சமீபத்தில் தொடங்கியதா அல்லது நீண்ட நாட்களாக இருக்கிறதா?';
        return const AdvisorReply(
          text: fq,
          topic: 'hair_fall',
          nextFollowUpTopic: 'hair_fall',
          followUpQuestion: fq,
          tags: ['hair_ask_duration'],
        );
      }
      const fq = 'How long have you been noticing this hair fall — did it start recently, or has it been going on for months?';
      return const AdvisorReply(
        text: fq,
        topic: 'hair_fall',
        nextFollowUpTopic: 'hair_fall',
        followUpQuestion: fq,
        tags: ['hair_ask_duration'],
      );
    }

    final isChronic = q.contains('long') ||
        q.contains('month') ||
        q.contains('year') ||
        q.contains('romba naal') ||
        q.contains('நீண்ட') ||
        depth >= 2;

    if (lang == 'tanglish') {
      return AdvisorReply(
        text: isChronic
            ? 'Long-time hair fall ku iron/ferritin kammi, Vitamin D/B12 deficiency, thyroid, or protein kammi romba common reasons (hormonal reasons-um irukkalam, aana doctor checkup la thaan confirm aagum).\n\n'
                '• Daily meals la protein (dal, paneer, eggs/fish, sundal) & iron foods (keerai, curry leaves + lemon) serunga.\n'
                '• Tight hairstyles & high heat styling avoid pannunga.\n'
                '• Doctor kitta basic blood panel (CBC, Ferritin, TSH, Vitamin D/B12) check panna kelunga.'
            : 'Recent hair fall 2–3 months munna irundha fever/viral illness, heavy stress, sudden diet change, or sleep disturbance naala varalam.\n\n'
                '• Gentle shampoo use pannunga, wet hair ah tight ah comb panna vendam.\n'
                '• Protein + soaked nuts/seeds (almonds, pumpkin seeds) daily sethukonga.\n'
                '• 3 months mela continuous ah iruntha doctor consult pannunga.',
        topic: 'hair_fall',
        riskLevel: isChronic ? MedicalRiskLevel.level2MedicalEvaluation : riskLevel,
        tags: [isChronic ? 'hair_chronic' : 'hair_recent'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text: isChronic
            ? 'நீண்ட நாள் முடி உதிர்வுக்கு இரும்புச்சத்து (Ferritin), வைட்டமின் D/B12 குறைபாடு, தைராய்டு அல்லது புரதக் குறைவு பொதுவான காரணங்களாக இருக்கலாம்.\n\n'
                '• தினசரி உணவில் பருப்பு, கீரை, கறிவேப்பிலை, நெல்லிக்காய்/எலுமிச்சை மற்றும் விதைகள் சேர்க்கவும்.\n'
                '• இறுக்கமான சிகை அலங்காரம் மற்றும் அதிக வெப்பத்தைத் தவிர்க்கவும்.\n'
                '• மருத்துவரை அணுகி இரத்தப் பரிசோதனை (Ferritin, TSH, Vitamin D/B12) செய்து கொள்ளுங்கள்.'
            : 'சமீபத்தில் தொடங்கிய முடி உதிர்வு மன அழுத்தம், சமீபத்திய காய்ச்சல், தூக்கமின்மை அல்லது கடுமையான டயட் காரணமாக ஏற்படலாம்.\n\n'
                '• மென்மையான பராமரிப்பு, போதுமான புரதம் மற்றும் 7–8 மணி நேர தூக்கம் உதவும். தொடர்ந்தால் மருத்துவரை அணுகவும்.',
        topic: 'hair_fall',
        riskLevel: isChronic ? MedicalRiskLevel.level2MedicalEvaluation : riskLevel,
        tags: [isChronic ? 'hair_chronic' : 'hair_recent'],
      );
    }
    return AdvisorReply(
      text: isChronic
          ? 'Long-standing hair fall is commonly linked to low iron/ferritin, Vitamin D or B12 gaps, thyroid shifts, or low protein intake (hormonal factors are only one possibility).\n\n'
              '• Include protein and iron-rich foods (dal, spinach, curry leaves + citrus, pumpkin seeds) daily.\n'
              '• Avoid tight hairstyles and harsh heat.\n'
              '• Ask a doctor about checking CBC, ferritin, thyroid (TSH), and Vitamin D/B12.'
          : 'Recent hair shedding often follows high stress, a viral fever 1–3 months ago, poor sleep, or sudden dieting.\n\n'
              '• Focus on steady protein, gentle detangling, and mild scalp care. If shedding continues past 2–3 months, check in with a doctor.',
      topic: 'hair_fall',
      riskLevel: isChronic ? MedicalRiskLevel.level2MedicalEvaluation : riskLevel,
      tags: [isChronic ? 'hair_chronic' : 'hair_recent'],
    );
  }

  // ------- TOPIC 3: ACNE -------
  static AdvisorReply _handleAcne(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    AiConversationMemory mem,
  ) {
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Acne jaw line or chin area la painful cysts maari vandha, or normal facewash use panniyum 8–12 weeks la kuraiyala na dermatologist consult pannunga — prescription creams self-ah use panna vendam.'
            : (lang == 'ta'
                ? 'முகப்பரு தாடை பகுதியில் வலியுடன் வந்தால் அல்லது 8–12 வாரங்களில் குறையவில்லை என்றால் தோல் மருத்துவரை (dermatologist) அணுகுவது பாதுகாப்பானது.'
                : 'If breakouts are deep/painful along the jawline or don\'t improve after 8–12 weeks of gentle care, consult a dermatologist rather than trying harsh self-treatments.'),
        topic: 'acne',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['acne_followup'],
      );
    }

    if (lang == 'tanglish') {
      const fq = 'Breakouts chin/jawline la mostly varutha illa forehead/cheeks la irukka?';
      return const AdvisorReply(
        text:
            'Acne skin irritation, clogged pores, stress, or oil/hormone changes naala varalam.\n\n'
            '• Mild non-comedogenic cleanser twice daily + oil-free moisturizer/sunscreen podunga.\n'
            '• Pimple ah squeeze/pick panna vendam, pillowcase weekly wash pannunga.\n'
            '• Sugary drinks & fried snacks konjam kammi pannalam.\n\n'
            '$fq',
        topic: 'acne',
        nextFollowUpTopic: 'acne',
        followUpQuestion: fq,
        tags: ['acne_care'],
      );
    }
    if (lang == 'ta') {
      const fq = 'பருக்கள் அதிகமாக கன்னம்/நெற்றியில் வருகிறதா அல்லது தாடை பகுதியில் வருகிறதா?';
      return const AdvisorReply(
        text:
            'முகப்பரு எண்ணெய் சுரப்பு, துளைகள் அடைப்பு, மன அழுத்தம் அல்லது ஹார்மோன் மாற்றங்களால் ஏற்படலாம்.\n\n'
            '• மென்மையான cleanser, oil-free மாய்ஸ்சரைசர் பயன்படுத்தவும்; பருக்களைக் கிள்ள வேண்டாம்.\n'
            '• இனிப்பு மற்றும் எண்ணெய் பலகாரங்களைக் குறைக்கவும்.\n\n'
            '$fq',
        topic: 'acne',
        nextFollowUpTopic: 'acne',
        followUpQuestion: fq,
        tags: ['acne_care'],
      );
    }
    const fq = 'Do you notice these breakouts mostly around your jawline/chin or across your forehead/cheeks?';
    return const AdvisorReply(
      text:
          'Acne can stem from pore clogging, skincare irritation, stress, diet spikes, or hormonal fluctuations.\n\n'
          '• Stick to a gentle, non-comedogenic cleanser, light moisturizer, and sunscreen — avoid picking or scrubbing.\n'
          '• Cutting back on sugary drinks and keeping pillowcases clean often helps calm skin.\n\n'
          '$fq',
      topic: 'acne',
      nextFollowUpTopic: 'acne',
      followUpQuestion: fq,
      tags: ['acne_care'],
    );
  }

  // ------- TOPIC 4: IRREGULAR PERIODS -------
  static AdvisorReply _handleIrregularPeriods(
    String q,
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    AiConversationMemory mem,
  ) {
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Cycle dates ah Glow Cycle Calendar la regular-ah log pannunga. Last 3 cycles 21 days ku kammi or 35 days ku mela iruntha gynecologist kitta kaatunga — avanga exact cause (stress, thyroid, anemia, or PCOS) check pannuvanga.'
            : (lang == 'ta'
                ? 'சுழற்சி தேதிகளை Cycle பகுதியில் தொடர்ந்து பதிவு செய்யுங்கள். 21 நாட்களுக்குக் குறைவாகவோ 35 நாட்களுக்கு மேலாகவோ தொடர்ந்து இருந்தால் மருத்துவரை அணுகுங்கள்.'
                : 'Keep logging your start and end dates in the Cycle tab. If cycles repeatedly fall under 21 days or over 35 days, share your log with a gynecologist to identify the exact cause.'),
        topic: 'irregular_periods',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['irreg_followup'],
      );
    }

    if (lang == 'tanglish') {
      const fq = 'Unga cycle gap eppadi irukku — romba late ah varutha illa monthly dates romba maarutha?';
      return const AdvisorReply(
        text:
            'Irregular periods stress, sleep changes, weight shifts, thyroid, or hormonal imbalance naala varalam.\n\n'
            '• Period start & end dates ah continuously track pannunga — pattern therinja doctor ku help ah irukum.\n'
            '• 3+ cycles terusaa irregular ah iruntha gynecologist evaluation pannunga.\n\n'
            '$fq',
        topic: 'irregular_periods',
        nextFollowUpTopic: 'irregular_periods',
        followUpQuestion: fq,
        tags: ['irreg_eval'],
      );
    }
    if (lang == 'ta') {
      const fq = 'உங்கள் மாதவிடாய் தாமதமாக வருகிறதா அல்லது தேதிகள் அடிக்கடி மாறுகிறதா?';
      return const AdvisorReply(
        text:
            'ஒழுங்கற்ற மாதவிடாய் மன அழுத்தம், தூக்க மாற்றம், எடை மாற்றம், தைராய்டு அல்லது ஹார்மோன் மாற்றங்களால் ஏற்படலாம்.\n\n'
            '• மாதவிடாய் தேதிகளைத் தொடர்ந்து பதிவு செய்து, தொடர்ந்து 3 சுழற்சிகள் ஒழுங்கற்றதாக இருந்தால் மகப்பேறு மருத்துவரை அணுகவும்.\n\n'
            '$fq',
        topic: 'irregular_periods',
        nextFollowUpTopic: 'irregular_periods',
        followUpQuestion: fq,
        tags: ['irreg_eval'],
      );
    }
    const fq = 'Are your periods arriving late by many weeks, or varying unpredictably from month to month?';
    return const AdvisorReply(
      text:
          'Irregular cycles can result from stress, sleep disruption, sudden weight changes, thyroid issues, or hormonal patterns.\n\n'
          '• Track your start dates and symptoms consistently, and consult a gynecologist if irregularity persists across 3 or more cycles.\n\n'
          '$fq',
      topic: 'irregular_periods',
      nextFollowUpTopic: 'irregular_periods',
      followUpQuestion: fq,
      tags: ['irreg_eval'],
    );
  }

  // ------- TOPIC 5: PERIOD PAIN -------
  static AdvisorReply _handlePeriodPain(
      String lang, int depth, MedicalRiskLevel riskLevel) {
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Warning signs: Pain daily routine ah romba affect pannuthu, fever or heavy clots irukku na adha normal nu vidama gynecologist kitta check pannunga.'
            : (lang == 'ta'
                ? 'எச்சரிக்கை அறிகுறிகள்: வலி தாங்க முடியாமல் இருந்தாலோ, காய்ச்சல் அல்லது அதிக ரத்தப்போக்கு இருந்தாலோ மருத்துவரை அணுகுவது அவசியம்.'
                : 'Warning signs to see a doctor promptly: pain that stops normal daily activities, fever, faintness, or soaking through pads every hour.'),
        topic: 'period_pain',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['pain_warnings'],
      );
    }
    if (lang == 'tanglish') {
      return const AdvisorReply(
        text:
            'Period pain irukumbothu body ku rest kudukkurathu romba mukkiyam.\n\n'
            '• Lower belly la warm compress (hot water bag) 15 mins vainga.\n'
            '• Warm water or inji/chamomile tea kudinga, heavy workout force pannathinga.\n'
            '• Comfortable ah iruntha mattum 5 mins Butterfly Pose or Child\'s Pose pannalam. Vali romba severe ah iruntha doctor consult pannunga.',
        topic: 'period_pain',
        tags: ['pain_relief'],
      );
    }
    if (lang == 'ta') {
      return const AdvisorReply(
        text:
            'மாதவிடாய் வலியின்போது உடலுக்கு ஓய்வு கொடுப்பது முக்கியம்.\n\n'
            '• அடிவயிற்றில் வெதுவெதுப்பான ஒத்தடம் (15 நிமிடம்) மற்றும் வெதுவெதுப்பான நீர் / இஞ்சி டீ உதவும்.\n'
            '• கடுமையான உடற்பயிற்சி வேண்டாம்; வலி மிகக் கடுமையாக இருந்தால் மருத்துவரை அணுகவும்.',
        topic: 'period_pain',
        tags: ['pain_relief'],
      );
    }
    return const AdvisorReply(
      text:
          'Be gentle with your body during menstrual cramps.\n\n'
          '• Apply a warm heating pad on your lower abdomen for 15 minutes and sip warm water or ginger tea.\n'
          '• Rest as needed — only try light stretching like Child\'s Pose if it feels soothing, and see a doctor if pain is severe or sudden.',
      topic: 'period_pain',
      tags: ['pain_relief'],
    );
  }

  // ------- TOPIC 6: PCOS / PCOD -------
  static AdvisorReply _handlePcos(
      String lang, int depth, UserProfile? profile, AiConversationMemory mem) {
    final diet = mem.dietPreference ?? profile?.normalizedDiet ?? 'Vegetarian';
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'PCOS daily habits tips: Saapadu la first salad/veggies, apram dal/protein, last ah rice/roti saapda try pannunga — idhu insulin spike ah kammi pannum. Regular gynecologist follow-up um mukkiyam.'
            : (lang == 'ta'
                ? 'PCOS குறிப்பு: உணவில் முதலில் காய்கறி சாலட், பிறகு பருப்பு/புரதம், கடைசியாக சாதம்/சப்பாத்தி சாப்பிடுவது சர்க்கரை அளவை சீராக வைத்திருக்க உதவும்.'
                : 'A practical PCOS habit: eat fiber/veggies first, protein next, and carbs last at main meals to soften blood-sugar spikes, alongside regular checkups with your doctor.'),
        topic: 'pcos',
        tags: const ['pcos_deep'],
      );
    }
    if (lang == 'tanglish') {
      return AdvisorReply(
        text:
            'PCOS/PCOD ku extreme diet vendam — steady daily habits podhum.\n\n'
            '• Meals ($diet): Refined sugar kammi panni whole grains, dal/paneer/tofu/eggs, greens & flax/pumpkin seeds serunga.\n'
            '• Daily 20-min brisk walk (especially after meals) & 7–8 hrs sleep hormone balance ku romba help pannum.\n'
            '• Symptoms check & personalized treatment ku gynecologist guidance follow pannunga.',
        topic: 'pcos',
        tags: const ['pcos_core'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text:
            'PCOS/PCOD-க்கு கடுமையான டயட் தேவையில்லை — சீரான வாழ்க்கை முறை உதவும்.\n\n'
            '• $diet உணவு: சர்க்கரை & மைதா குறைத்து நார்ச்சத்து, புரதம் (பருப்பு, கீரை, விதைகள்) சேர்க்கவும்.\n'
            '• உணவுக்குப் பிறகு 15–20 நிமிடம் நடை மற்றும் 7–8 மணி நேர தூக்கம் உதவும். மருத்துவ ஆலோசனையைத் தொடரவும்.',
        topic: 'pcos',
        tags: const ['pcos_core'],
      );
    }
    return AdvisorReply(
      text:
          'Managing PCOS/PCOD works best through steady, sustainable lifestyle habits rather than crash diets.\n\n'
          '• Nutrition ($diet): Pair complex carbs with protein & fiber, include greens and flax/pumpkin seeds, and limit sugary drinks.\n'
          '• Movement & Rest: A 20-minute post-meal walk and 7–8 hours of sleep support insulin sensitivity. Follow your gynecologist\'s care plan.',
      topic: 'pcos',
      tags: const ['pcos_core'],
    );
  }

  // ------- TOPIC 7: FOOD ONLY -------
  static AdvisorReply _handleFood(String lang, int depth, UserProfile? profile,
      AdvisorContext ctx, AiConversationMemory mem) {
    final diet = mem.dietPreference ?? profile?.normalizedDiet ?? 'Vegetarian';
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Healthy snack ideas ($diet): Roasted makhana, boiled black chana sundal, soaked almonds/walnuts, or buttermilk. Sweet craving iruntha dates + nuts edukkalam.'
            : (lang == 'ta'
                ? 'சத்தான சிற்றுண்டி ($diet): வறுத்த மக்கானா, சுண்டல், ஊறவைத்த பாதாம்/வால்நட்ஸ் அல்லது மோர்.'
                : 'Balanced snack ideas ($diet): roasted makhana, chana sundal, soaked almonds/walnuts, or buttermilk instead of packaged fried snacks.'),
        topic: 'food',
        tags: const ['food_snacks'],
      );
    }
    if (lang == 'tanglish') {
      return AdvisorReply(
        text:
            'Unga $diet preference ku balanced Indian meal options:\n'
            '• Breakfast: ${diet == "Vegan" ? "Ragi dosa / Moong dal chilla" : (diet == "Non-Vegetarian" ? "Boiled eggs + idli/sambar" : "Idli + sambar or moong chilla")}.\n'
            '• Lunch: Phulka or millet/brown rice + dal + keerai/veg sabzi + salad${diet == "Non-Vegetarian" ? " / grilled fish or chicken" : ""}.\n'
            '• Dinner: Light vegetable khichdi or soup + sautéed veggies.${ctx.todayCalories > 0 ? "\n(Innaiku scan panna meals: ~${ctx.todayCalories} kcal, ${ctx.todayProtein.toStringAsFixed(0)}g protein.)" : ""}',
        topic: 'food',
        tags: const ['food_meals'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text:
            'உங்கள் $diet உணவிற்கான சமநிலையான திட்டம்:\n'
            '• காலை: ${diet == "Vegan" ? "ராகி தோசை / பாசிப்பயறு அடை" : (diet == "Non-Vegetarian" ? "வேகவைத்த முட்டை + இட்லி/சாம்பார்" : "இட்லி + சாம்பார் அல்லது பாசிப்பயறு தோசை")}.\n'
            '• மதியம்: சப்பாத்தி/சிறுதானிய சாதம் + பருப்பு + கீரை + காய்கறி சாலட்.\n'
            '• இரவு: லேசான காய்கறி கிச்சடி அல்லது சூப்.${ctx.todayCalories > 0 ? "\n(இன்று பதிவு: ~${ctx.todayCalories} kcal, ${ctx.todayProtein.toStringAsFixed(0)}g புரதம்)" : ""}',
        topic: 'food',
        tags: const ['food_meals'],
      );
    }
    return AdvisorReply(
      text:
          'Balanced $diet meal ideas for today:\n'
          '• Breakfast: ${diet == "Vegan" ? "Ragi dosa or moong dal chilla with mint chutney" : (diet == "Non-Vegetarian" ? "Boiled eggs with idli & sambar" : "Idli with vegetable sambar or moong dal chilla")}.\n'
          '• Lunch: 2 phulkas or brown rice with dal/rajma, leafy greens, and fresh salad.\n'
          '• Dinner: Light vegetable khichdi or warm soup with protein.${ctx.todayCalories > 0 ? "\n(Scanned today: ~${ctx.todayCalories} kcal, ${ctx.todayProtein.toStringAsFixed(0)}g protein.)" : ""}',
      topic: 'food',
      tags: const ['food_meals'],
    );
  }

  // ------- TOPIC 8: WALKING ONLY -------
  static AdvisorReply _handleWalking(
      String lang, int depth, AdvisorContext ctx, AiConversationMemory mem) {
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Steps increase panna easy trick: Breakfast, lunch, dinner apram 10 mins slow-to-brisk walk pannale easily 2,500–3,000 extra steps sernthurum.'
            : (lang == 'ta'
                ? 'அடிகளை எளிதாக அதிகரிக்க: காலை, மதியம், இரவு உணவுக்குப் பிறகு 10 நிமிடம் நடந்தாலே 2,500–3,000 அடிகள் எளிதில் சேரும்.'
                : 'An easy way to build steps gently: take a 10-minute walk after each main meal — that alone adds roughly 2,500–3,000 comfortable steps.'),
        topic: 'walking',
        tags: const ['walking_tips'],
      );
    }
    if (lang == 'tanglish') {
      return AdvisorReply(
        text:
            'Innaiku neenga ${ctx.todaySteps} / ${ctx.stepGoal} steps nadanthurukeenga.\n'
            '${ctx.onPeriod ? "Period days na romba push panna vendam — 10–15 min gentle walk podhum." : "Beginner level na 5,000–6,000 steps la start panni slowly ${ctx.stepGoal} steps reach pannalam."}',
        topic: 'walking',
        tags: const ['walking_goal'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text:
            'இன்று நீங்கள் ${ctx.todaySteps} / ${ctx.stepGoal} அடிகள் நடந்துள்ளீர்கள்.\n'
            '${ctx.onPeriod ? "மாதவிடாய் நாட்களில் 10–15 நிமிடம் மெதுவாக நடந்தால் போதும்." : "தினமும் 6,000–8,000 அடிகள் இலக்காக வைத்து படிப்படியாக நடக்கலாம்."}',
        topic: 'walking',
        tags: const ['walking_goal'],
      );
    }
    return AdvisorReply(
      text:
          'You have walked ${ctx.todaySteps} of your ${ctx.stepGoal} step goal today.\n'
          '${ctx.onPeriod ? "During your period, a relaxed 10–15 minute walk is plenty — listen to your comfort." : "Aiming steadily for 6,000–8,000 steps (or adding short post-meal walks) is a great sustainable pace."}',
      topic: 'walking',
      tags: const ['walking_goal'],
    );
  }

  // ------- TOPIC 9: SLEEP ONLY -------
  static AdvisorReply _handleSleep(
      String lang, int depth, UserProfile? profile, AiConversationMemory mem) {
    final target = profile?.averageSleepHours ?? 7.5;
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Thookam varala na bed la scroll pannaama elundhu 5 mins calm breathing (4 sec inhale, 6 sec exhale) or light book read pannitu try pannunga.'
            : (lang == 'ta'
                ? 'தூக்கம் வரவில்லை என்றால் மொபைல் பார்க்காமல் 5 நிமிடம் ஆழ்ந்த சுவாசப் பயிற்சி செய்து விட்டு படுக்கவும்.'
                : 'If you lie awake over 20 minutes, dim lights, avoid checking the clock/phone, and try slow 4-6 breathing until drowsy.'),
        topic: 'sleep',
        tags: const ['sleep_deep'],
      );
    }
    if (lang == 'tanglish') {
      return AdvisorReply(
        text:
            'Nalla thookam ku (target ${target.toStringAsFixed(1)}h):\n'
            '• Bedtime ku 30 mins munna phone brightness/scrolling stop pannunga.\n'
            '• Afternoon 2 PM apram coffee/tea avoid pannunga, night dinner 2 hrs munna mudinga.',
        topic: 'sleep',
        tags: const ['sleep_core'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text:
            'சீரான தூக்கத்திற்கு (${target.toStringAsFixed(1)} மணி நேரம்):\n'
            '• தூங்குவதற்கு 30 நிமிடம் முன் மொபைல் திரையைத் தவிர்க்கவும்.\n'
            '• மதியம் 2 மணிக்குப் பிறகு காபி/டீ தவிர்த்து, இரவு உணவை 2 மணி நேரம் முன்பே முடிக்கவும்.',
        topic: 'sleep',
        tags: const ['sleep_core'],
      );
    }
    return AdvisorReply(
      text:
          'To improve sleep (target ${target.toStringAsFixed(1)} hrs):\n'
          '• Keep a consistent bedtime, avoid caffeine after 2 PM, finish dinner 2 hours before bed, and put screens away 30 minutes prior.',
      topic: 'sleep',
      tags: const ['sleep_core'],
    );
  }

  // ------- TOPIC 10: STRESS / EMOTIONAL SUPPORT -------
  static AdvisorReply _handleStress(String lang, int depth) {
    if (depth >= 2) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Unakku romba overwhelming ah iruntha, trusted friend or family kitta pesunga; continuous anxiety/sadness weeks ah iruntha counselor or doctor help edukkathu romba nalladhu.'
            : (lang == 'ta'
                ? 'மன அழுத்தம் பல வாரங்கள் தொடர்ந்தால் நண்பர்கள், குடும்பத்தினர் அல்லது மனநல ஆலோசகரிடம் பேசுவது மிகவும் உதவும்.'
                : 'If stress or sadness feels heavy for more than two weeks, reaching out to a trusted loved one, counselor, or doctor is a strong and healthy step.'),
        topic: 'stress',
        tags: const ['stress_support'],
      );
    }
    if (lang == 'tanglish') {
      return const AdvisorReply(
        text:
            'Stress ah feel pandrathu normal — konjam pause edunga.\n'
            '• Ippo 5 times slow breathing pannunga: 4 sec breathe in, 4 sec hold, 6 sec breathe out.\n'
            '• 5-min quiet stretch or warm herbal tea mind ah calm pannum. Enna vishayam ungaluku stress tharuthu nu share pannalam.',
        topic: 'stress',
        tags: ['stress_core'],
      );
    }
    if (lang == 'ta') {
      return const AdvisorReply(
        text:
            'மன அழுத்தமாக உணர்ந்தால் ஒரு நிமிடம் நின்று ஆழ்ந்து சுவாசியுங்கள்.\n'
            '• 4 வினாடிகள் மூச்சை உள்ளிழுத்து, 6 வினாடிகள் மெதுவாக வெளியே விடவும் (5 முறை).\n'
            '• விருப்பமிருந்தால் எது மன அழுத்தத்தைத் தருகிறது எனப் பகிரலாம்.',
        topic: 'stress',
        tags: ['stress_core'],
      );
    }
    return const AdvisorReply(
      text:
          'It\'s completely okay to pause and take a breath.\n'
          '• Try 5 rounds of slow breathing (inhale 4s, hold 4s, exhale 6s) to calm your nervous system.\n'
          '• Feel free to share what has been weighing on you today.',
      topic: 'stress',
      tags: ['stress_core'],
    );
  }

  // ------- TOPIC 11: TIREDNESS (Level 1 daily habit vs Level 2 ongoing/unexplained) -------
  static AdvisorReply _handleTiredness(
    String lang,
    int depth,
    MedicalRiskLevel riskLevel,
    UserProfile? profile,
    AdvisorContext ctx,
    AiConversationMemory mem,
  ) {
    final diet = mem.dietPreference ?? profile?.normalizedDiet ?? 'Vegetarian';
    final sleepInfo = ctx.todaySleepHours ?? profile?.averageSleepHours;
    final ageNote = (profile != null && profile.age >= 40)
        ? ' (${profile.age} yrs: thyroid/iron/vitamin checks are especially helpful)'
        : '';

    if (depth == 1 && riskLevel == MedicalRiskLevel.level1GeneralWellness) {
      if (lang == 'tanglish') {
        const fq = 'Indha tiredness recent-ah konjam naala irukka illa weeks-ah daily varutha?';
        return AdvisorReply(
          text:
              'Daily tiredness ku poor sleep${sleepInfo != null ? " (${sleepInfo.toStringAsFixed(1)}h)" : ""}, kammi water (${ctx.waterMl} ml today), skipped meals, stress, or iron/Vitamin B12/Vitamin D/thyroid kammi kaaranam irukalam.\n\n'
              '• Home care & food ($diet): Meals skip pannaama protein (dal, paneer/eggs/sundal) + soaked nuts + enough water edunga; 15-min sunlight morning walk try pannunga.\n'
              '• Avoid: Heavy sugar snacks (energy crash aagum) and late-night screen scrolling.\n'
              '• Doctor checkup: 2+ weeks continues ah iruntha or dizzy/breathless feel iruntha medical test mukkiyam.\n\n$fq',
          topic: 'tiredness',
          riskLevel: riskLevel,
          nextFollowUpTopic: 'tiredness',
          followUpQuestion: fq,
          tags: const ['tired_eval'],
        );
      }
      if (lang == 'ta') {
        const fq = 'இந்த சோர்வு சமீப நாட்களாக உள்ளதா அல்லது பல வாரங்களாக தொடர்ந்து இருக்கிறதா?';
        return AdvisorReply(
          text:
              'தினசரி சோர்வுக்கு தூக்கமின்மை, குறைந்த தண்ணீர், உணவில் புரதம்/இரும்புச்சத்து குறைபாடு, வைட்டமின் B12/D அல்லது தைராய்டு காரணமாக இருக்கலாம்.\n\n'
              '• உணவு & பராமரிப்பு ($diet): பருப்பு, கீரை, ஊறவைத்த பாதாம்/விதைகள் சேர்த்து போதிய தண்ணீர் குடிக்கவும்; 15 நிமிடம் காலை சூரிய ஒளியில் நடக்கவும்.\n'
              '• தவிர்க்க: அதிக இனிப்பு/ஜங்க் உணவு, இரவு தாமதமாகத் தூங்குவது.\n'
              '• மருத்துவரை அணுக: 2 வாரங்களுக்கு மேல் தொடர்ந்தால் அல்லது தலை சுற்றல் இருந்தால் மருத்துவரை அணுகுங்கள்.\n\n$fq',
          topic: 'tiredness',
          riskLevel: riskLevel,
          nextFollowUpTopic: 'tiredness',
          followUpQuestion: fq,
          tags: const ['tired_eval'],
        );
      }
      const fq = 'Has this tiredness been happening for a few days or for several weeks?';
      return AdvisorReply(
        text:
            'Ongoing fatigue can come from short sleep${sleepInfo != null ? " (${sleepInfo.toStringAsFixed(1)}h)" : ""}, low hydration (${ctx.waterMl} ml today), skipped meals, high stress, or low iron, Vitamin B12, Vitamin D, or thyroid levels$ageNote.\n\n'
            '• Food & daily care ($diet): Eat steady protein-rich meals, stay hydrated, and try 10–15 minutes of morning sunlight.\n'
            '• Avoid: Relying on sugary snacks or late-night caffeine to push through exhaustion.\n'
            '• When to seek medical help: If tiredness continues past 2 weeks or comes with dizziness or breathlessness, get evaluated by a doctor.\n\n$fq',
        topic: 'tiredness',
        riskLevel: riskLevel,
        nextFollowUpTopic: 'tiredness',
        followUpQuestion: fq,
        tags: const ['tired_eval'],
      );
    }

    return AdvisorReply(
      text: lang == 'tanglish'
          ? 'Weeks ah continuous tiredness iruntha doctor kitta Hemoglobin, Ferritin, Vitamin B12, Vitamin D, and TSH check panna sollunga — adhu correct reason theriya help pannum (self-supplements or energy tonics namba vendam).'
          : (lang == 'ta'
              ? 'பல வாரங்கள் சோர்வு தொடர்ந்தால் மருத்துவரிடம் இரத்த சோதனை (Hemoglobin, Ferritin, B12, D, TSH) செய்து சரியான காரணத்தை அறிந்து கொள்ளுங்கள்.'
              : 'Persistent daily fatigue for weeks should be checked with a doctor (Hemoglobin/Ferritin, Vitamin B12, Vitamin D, and thyroid TSH) to find the true cause safely rather than guessing.'),
      topic: 'tiredness',
      riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
      tags: const ['tired_followup', 'level2'],
    );
  }

  // ------- TOPIC 12: WEIGHT -------
  static AdvisorReply _handleWeight(
      String lang, int depth, UserProfile? profile) {
    final diet = profile?.normalizedDiet ?? 'Vegetarian';
    if (lang == 'tanglish') {
      return AdvisorReply(
        text:
            'Healthy weight ku crash diet vendam:\n'
            '• $diet meals la half plate veggies/salad + protein (dal, paneer/tofu, eggs/fish) + measured rice/roti vainga.\n'
            '• Daily 20–30 min walking or home strength exercises consistency ah pannunga.',
        topic: 'weight',
        tags: const ['weight_core'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text:
            'ஆரோக்கியமான எடை பராமரிப்பிற்கு:\n'
            '• $diet உணவில் காய்கறி, புரதம் (பருப்பு/பன்னீர்/முட்டை) சேர்த்து சர்க்கரை மற்றும் எண்ணெய் உணவுகளைக் குறைக்கவும்.\n'
            '• தினமும் 20–30 நிமிடம் நடை அல்லது எளிய உடற்பயிற்சி உதவும்.',
        topic: 'weight',
        tags: const ['weight_core'],
      );
    }
    return AdvisorReply(
      text:
          'Sustainable weight management comes from steady habits, not extreme dieting:\n'
          '• Build balanced $diet plates (half vegetables, solid protein, whole grains) and limit sugary drinks.\n'
          '• Pair with 20–30 minutes of daily walking or beginner strength exercises.',
      topic: 'weight',
      tags: const ['weight_core'],
    );
  }

  // ------- TOPIC 13: EXERCISE ONLY -------
  static AdvisorReply _handleExercise(String lang, int depth,
      UserProfile? profile, AdvisorContext ctx, AiConversationMemory mem) {
    final gentle = ctx.onPeriod || mem.exerciseLimitations.isNotEmpty;
    if (lang == 'tanglish') {
      return AdvisorReply(
        text: gentle
            ? 'Ippo gentle exercises best: Butterfly Pose, Child\'s Pose, Cat-Cow stretch, or 10-min slow walk — pain iruntha rest edunga.'
            : 'Unga ${profile?.activityLevel ?? "Low"} level ku 15–20 min brisk walk + beginner yoga (Butterfly Pose, Cobra Pose, Surya Namaskar slow pace) start pannalam.',
        topic: 'exercise',
        tags: const ['exercise_core'],
      );
    }
    if (lang == 'ta') {
      return AdvisorReply(
        text: gentle
            ? 'இப்போது மென்மையான பயிற்சிகள் சிறந்தது: Butterfly Pose, Child\'s Pose, Cat-Cow அல்லது 10 நிமிட மெதுவான நடை.'
            : 'உங்கள் நிலைக்கு 15–20 நிமிட நடை மற்றும் எளிய யோகா (Butterfly Pose, Cobra Pose) செய்யலாம்.',
        topic: 'exercise',
        tags: const ['exercise_core'],
      );
    }
    return AdvisorReply(
      text: gentle
          ? 'Gentle options are best right now: Butterfly Pose, Child\'s Pose, Cat-Cow stretch, or a slow 10-minute walk. Rest whenever needed.'
          : 'For your ${profile?.activityLevel ?? "Low"} activity level, start with a 15–20 minute brisk walk and beginner yoga (Butterfly Pose, Cobra Pose, slow Surya Namaskar).',
      topic: 'exercise',
      tags: const ['exercise_core'],
    );
  }

  static AdvisorReply _handleMedicationSafety(String lang) {
    if (lang == 'tanglish') {
      return const AdvisorReply(
        text:
            'Glow Cycle AI disease diagnose pannaadhu, medicines prescribe pannaadhu, and doctor kudutha medicine ah stop panna sollathu.\n\n'
            '• Prescription tablets start, change, or stop panrathukku munna unga qualified doctor kitta check pannunga.',
        topic: 'medication_safety',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: ['safety_boundary', 'level2'],
      );
    }
    if (lang == 'ta') {
      return const AdvisorReply(
        text:
            'Glow Cycle நோயைக் கண்டறியவோ, மருந்துகளைப் பரிந்துரைக்கவோ அல்லது மருத்துவர் கொடுத்த மருந்தை நிறுத்தச் சொல்லவோ செய்யாது.\n\n'
            '• எந்த மருந்தையும் தொடங்குவதற்கு அல்லது நிறுத்துவதற்கு முன் தகுதியான மருத்துவரை அணுகவும்.',
        topic: 'medication_safety',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: ['safety_boundary', 'level2'],
      );
    }
    return const AdvisorReply(
      text:
          'Glow Cycle cannot diagnose medical conditions, prescribe medication, or advise stopping any prescribed medicine.\n\n'
          '• Please consult your qualified doctor before starting, changing, or stopping any prescription treatment — AI wellness guidance never replaces a doctor.',
      topic: 'medication_safety',
      riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
      tags: ['safety_boundary', 'level2'],
    );
  }

  static AdvisorReply _handleGeneral(
      String q, String lang, int depth, UserProfile? profile) {
    final uncertainSymptom = q.contains('rash') ||
        q.contains('swelling') ||
        q.contains('infection') ||
        q.contains('numb') ||
        q.contains('fever') ||
        q.contains('lump') ||
        q.contains('pain');
    if (uncertainSymptom) {
      return AdvisorReply(
        text: lang == 'tanglish'
            ? 'Neenga sonna symptom correct severity theriya doctor evaluation safe — AI adha harmless nu guarantee panna mudiyaadhu. Fever, swelling, or spreading symptoms iruntha doctor consult pannunga.'
            : (lang == 'ta'
                ? 'நீங்கள் கூறிய அறிகுறியின் தீவிரத்தை உறுதியாக அறிய மருத்துவப் பரிசோதனை பாதுகாப்பானது — அறிகுறி அதிகரித்தால் உடனே மருத்துவரை அணுகவும்.'
                : 'Since severity cannot be safely confirmed from limited details, having a healthcare professional evaluate this symptom is the safest step — do not assume an unexplained physical symptom is harmless.'),
        topic: 'general',
        riskLevel: MedicalRiskLevel.level2MedicalEvaluation,
        tags: const ['uncertain_eval', 'level2'],
      );
    }
    if (lang == 'tanglish') {
      return const AdvisorReply(
        text:
            'Unga health question ah konjam detail ah sollunga (e.g., headache, stomach pain, dizziness, period dates, hair fall, sleep, or food) — adhu ku correct ah help panren.',
        topic: 'general',
        tags: ['general'],
      );
    }
    if (lang == 'ta') {
      return const AdvisorReply(
        text:
            'உங்கள் நலக் கேள்வியை (தலைவலி, வயிற்று வலி, தலை சுற்றல், மாதவிடாய், முடி உதிர்வு, தூக்கம் அல்லது உணவு) சற்று தெளிவாகப் பகிருங்கள் — அதற்குத் தகுந்த ஆலோசனை தருகிறேன்.',
        topic: 'general',
        tags: ['general'],
      );
    }
    return const AdvisorReply(
      text:
          'Tell me a bit more about what you\'re experiencing (for example: headache, stomach pain, dizziness, periods, hair fall, food, or sleep) so I can give safe, focused guidance.',
      topic: 'general',
      tags: ['general'],
    );
  }

  static String _urgentResponse(String lang) {
    if (lang == 'ta') {
      return '🚨 அவசர மருத்துவ உதவி தேவை (LEVEL 3 – EMERGENCY)\n\n'
          'நீங்கள் குறிப்பிட்ட அறிகுறிகளுக்கு உடனடி அவசர மருத்துவ சிகிச்சை அவசியம்.\n'
          '• இந்தியாவில் உடனே **112** அவசர எண்ணிற்கு அழைக்கவும் அல்லது அருகிலுள்ள அவசர சிகிச்சை (Emergency Room / Hospital) பிரிவிற்குச் செல்லவும்.\n'
          '• உதவி வரும் வரை ஓய்வாக இருக்கவும், தனியாக வாகனம் ஓட்ட வேண்டாம்.\n'
          '• Glow Cycle மருத்துவருக்கோ அவசர சிகிச்சைக்கோ மாற்றாக இருக்காது.';
    }
    if (lang == 'tanglish') {
      return '🚨 URGENT EMERGENCY ALERT (LEVEL 3)\n\n'
          'Neenga sonna symptoms serious medical emergency ah irukkalam — delay pannaama udane medical help edunga.\n'
          '• India la udane **112** emergency number ku call pannunga, illa nearest hospital Emergency Room ku ponga.\n'
          '• Help varum varai calm ah sit/lie down pannunga, thaniya drive pannathinga.\n'
          '• Glow Cycle oru wellness assistant mattum — emergency medical care ku substitute illa.';
    }
    return '🚨 URGENT EMERGENCY ALERT (LEVEL 3)\n\n'
        'The symptoms you described could be a serious medical emergency and need immediate professional care — do not wait.\n'
        '• Call emergency services right away (**112** in India) or go to the nearest hospital Emergency Room immediately.\n'
        '• Do not drive yourself; stay calm and get someone nearby to help.\n'
        '• Glow Cycle is a wellness guide only and cannot diagnose or replace emergency medical care.';
  }
}
