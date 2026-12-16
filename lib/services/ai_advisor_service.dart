import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';
import '../models/user_profile.dart';
import 'recovery_coach_service.dart';

/// Live wellness context passed to the AI Assistant for personalized replies.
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

/// Safe, structured AI wellness advisor engine.
/// Supports optional secure Backend Proxy, Gemini AI, and rich offline English & Tamil responses.
/// Strictly avoids medical diagnosis or prescribing medication, and flags urgent symptoms.
class AiAdvisorService {
  static const List<String> _urgentKeywords = [
    'fainting',
    'fainted',
    'passed out',
    'chest pain',
    'can\'t breathe',
    'cannot breathe',
    'difficulty breathing',
    'shortness of breath',
    'suicidal',
    'self harm',
    'kill myself',
    'severe pain',
    'unbearable pain',
    'soaking through',
    'pad every hour',
    'heavy bleeding for days',
    'high fever',
    'vomiting blood',
    'pregnant and bleeding',
  ];

  static bool hasUrgentRedFlag(String query) {
    final q = query.toLowerCase();
    return _urgentKeywords.any((kw) => q.contains(kw));
  }

  /// Optional secure backend proxy call if ApiKeys.backendBaseUrl is set.
  static Future<String?> tryBackendChat({
    required String query,
    required UserProfile? profile,
    required AdvisorContext context,
    required bool tamil,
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
              'language': tamil ? 'ta' : 'en',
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
        if (text != null && text.isNotEmpty) return text;
      }
    } catch (e) {
      debugPrint('Backend chat fallback: $e');
    }
    return null;
  }

  /// Generate safe, personalized local guidance in English or Tamil.
  static String generateLocalGuidance(
    String query,
    UserProfile? profile, {
    bool tamil = false,
    AdvisorContext ctx = const AdvisorContext(),
  }) {
    final q = query.toLowerCase();

    if (hasUrgentRedFlag(q)) {
      return tamil
          ? '🚨 அவசர மருத்துவ எச்சரிக்கை:\n'
              'நீங்கள் குறிப்பிட்ட அறிகுறிகளுக்கு (கடுமையான வலி, அதிக ரத்தப்போக்கு, மயக்கம் அல்லது மூச்சுத்திணறல் போன்றவை) உடனடி மருத்துவ கவனிப்பு தேவை.\n\n'
              'தயவுசெய்து தாமதிக்காமல் அருகிலுள்ள மருத்துவமனை அல்லது தகுதிவாய்ந்த மருத்துவரை அணுகவும்.\n\n'
              'ℹ️ Glow Cycle நோய் கண்டறிதல் அல்லது மருந்து பரிந்துரை செய்யாது.'
          : '🚨 Urgent Medical Attention Recommended\n\n'
              'The symptoms you described (such as severe/unbearable pain, soaking pads hourly, fainting, chest pain, high fever, or breathing difficulty) need prompt evaluation by a qualified healthcare professional.\n\n'
              '• Please contact a doctor, gynecologist, or visit urgent care right away.\n\n'
              'ℹ️ Glow Cycle cannot diagnose medical conditions or prescribe treatment.';
    }

    // Struggle / couldn't follow routine -> Recovery Coach response
    if (q.contains("couldn't") ||
        q.contains('could not') ||
        q.contains('missed') ||
        q.contains('failed') ||
        q.contains('junk') ||
        q.contains('forgot') ||
        q.contains('தவறி') ||
        q.contains('முடியவில்லை')) {
      final rec = RecoveryCoachService.buildRecoveryPlan(
        userInput: query,
        tamil: tamil,
      );
      return '${rec.reassuringMessage}\n\n'
          '✨ ${rec.practicalAlternative}\n'
          '🎯 ${rec.smallerGoal}\n\n'
          '🩺 ${tamil ? "இது பொது நல்வாழ்வு ஆலோசனை மட்டுமே — மருத்துவ சிகிச்சை அல்ல." : "General wellness guidance only — not medical diagnosis or prescription."}';
    }

    final dietPref = profile?.normalizedDiet ?? 'Vegetarian';
    final activity = profile?.activityLevel ?? 'Low';
    final sleepGoal = profile?.averageSleepHours ?? 7.5;
    final waterL = (ctx.waterGoalMl / 1000).toStringAsFixed(1);

    // Tamil conversational response
    if (tamil) {
      final buf = StringBuffer();
      buf.writeln('🌸 உங்களுக்கான தனிப்பயன் நல்வாழ்வு வழிகாட்டுதல்');
      if (q.contains('step') || q.contains('walk') || q.contains('நடை')) {
        buf.writeln(
            '• நடை இலக்கு: இன்று ${ctx.todaySteps} / ${ctx.stepGoal} அடிகள் நடந்துள்ளீர்கள். ${ctx.onPeriod ? "மாதவிடாய் நாட்களில் 10–15 நிமிட மென்மையான நடை போதும்." : "தினமும் 6,000–8,000 அடிகள் உங்கள் ஆற்றலுக்கும் ஹார்மோன் சமநிலைக்கும் உதவும்."} (கலோரி மதிப்பீடு தோராயமானது)');
      } else if (q.contains('eat') ||
          q.contains('food') ||
          q.contains('balanced') ||
          q.contains('உணவு')) {
        buf.writeln(
            '• உங்கள் உணவு ($dietPref): இட்லி/சாம்பார், பாசிப்பயறு தோசை, சிறுதானிய சாதம், கீரை, பருப்பு, காய்கறி சாலட், சுண்டல் சேர்க்கலாம். இன்று ~${ctx.todayCalories} kcal (${ctx.todayProtein.toStringAsFixed(0)}g புரதம்) பதிவு செய்யப்பட்டுள்ளது.');
      } else if (q.contains('tired') || q.contains('சோர்வு')) {
        buf.writeln(
            '• சோர்வுக்கான காரணங்கள்: குறைவான தூக்கம் (${ctx.todaySleepHours?.toStringAsFixed(1) ?? sleepGoal.toStringAsFixed(1)} மணி), குறைந்த தண்ணீர் (${ctx.waterMl} மி.லி), மன அழுத்தம் அல்லது இரும்பு/வைட்டமின் B12/D குறைபாடு காரணமாக இருக்கலாம். தொடர்ந்தால் மருத்துவரை அணுகி பரிசோதனை செய்யவும்.');
      } else if (q.contains('period') || q.contains('மாதவிடாய்')) {
        buf.writeln(
            '• மாதவிடாய் நாட்களில்: போதுமான ஓய்வு, வெதுவெதுப்பான நீர், இஞ்சி டீ, மற்றும் வலி இல்லையெனில் Butterfly / Child\'s pose போன்ற மென்மையான யோகா செய்யலாம்.');
      } else {
        buf.writeln(
            '• சமநிலையான வீட்டு உணவு ($dietPref), தினசரி நடை (${ctx.stepGoal} அடிகள்), $waterL லிட்டர் தண்ணீர் மற்றும் 7–8 மணி நேர தூக்கம் உங்கள் நல்வாழ்வை மேம்படுத்தும்.');
      }
      buf.writeln(
          '\n🩺 குறிப்பு: இது பொது நல்வாழ்வு வழிகாட்டுதல் மட்டுமே; நோய் கண்டறிதல் அல்லது மருந்து பரிந்துரை அல்ல.');
      return buf.toString();
    }

    // English conversational response
    final buf = StringBuffer();
    if (q.contains('step') || q.contains('walk')) {
      buf.writeln('🚶‍♀️ Walking & Step Guidance');
      buf.writeln(
          '• You have walked ${ctx.todaySteps} of your ${ctx.stepGoal} step goal today.');
      buf.writeln(ctx.onPeriod
          ? '• Since you\'re in your period phase, a gentle 10–15 minute relaxed walk (around 3,500–5,000 steps) is plenty — listen to your body.'
          : '• For your $activity activity level, aiming for ${ctx.stepGoal} steps (or adding 10-minute post-meal walks) supports steady energy and hormone balance.');
    } else if (q.contains('balanced') ||
        q.contains('my food') ||
        q.contains('what should i eat')) {
      buf.writeln('🥗 Food & Balance Guidance ($dietPref)');
      if (ctx.todayCalories > 0) {
        buf.writeln(
            '• Logged today: ~${ctx.todayCalories} kcal (estimated), ${ctx.todayProtein.toStringAsFixed(0)}g protein.');
        if (ctx.todayProtein < 35) {
          buf.writeln(
              '• To make your meals more balanced, add a protein boost like dal, sprouts, paneer/tofu, curd, or eggs/fish (if non-veg).');
        } else {
          buf.writeln(
              '• Nice protein intake so far! Keep pairing meals with colorful veggies and whole grains.');
        }
      }
      if (dietPref == 'Vegan') {
        buf.writeln(
            '• Great choices today: ragi dosa, moong dal chilla, millet + palak dal + tofu, roasted chana, and soaked nuts/seeds.');
      } else if (dietPref == 'Non-Vegetarian') {
        buf.writeln(
            '• Great choices today: boiled eggs with idli/sambar, multigrain roti with grilled fish/chicken + leafy greens, and buttermilk.');
      } else {
        buf.writeln(
            '• Great choices today: idli/sambar or moong chilla, phulka with rajma/dal + sabzi + curd, roasted makhana, and light millet khichdi.');
      }
    } else if (q.contains('during my period') ||
        q.contains('period') ||
        q.contains('cramp') ||
        q.contains('pain')) {
      buf.writeln('🌸 Period Care & Comfort');
      buf.writeln(
          '• Prioritize rest, use a warm compress for mild cramps, and stay hydrated with warm water or ginger tea.');
      buf.writeln(
          '• Gentle movement like Butterfly Pose, Child\'s Pose, Cat-Cow, or a slow 10-min walk can ease tension — never force intense workouts.');
      buf.writeln(
          '• Seek medical advice if pain is severe, sudden, or accompanied by very heavy bleeding.');
    } else if (q.contains('tired') || q.contains('fatigue')) {
      buf.writeln('⚡ Understanding Daily Tiredness');
      buf.writeln(
          '• Today\'s snapshot: Water ${ctx.waterMl}/${ctx.waterGoalMl} ml • Steps ${ctx.todaySteps} • Sleep ${ctx.todaySleepHours != null ? "${ctx.todaySleepHours!.toStringAsFixed(1)}h" : "not logged yet"}.');
      buf.writeln(
          '• Common non-emergency reasons include short/irregular sleep, dehydration, skipping protein, or high stress.');
      buf.writeln(
          '• If fatigue persists for weeks, consult a doctor to check iron/ferritin, Vitamin B12, Vitamin D, and thyroid levels.');
    } else if (q.contains('exercise') || q.contains('yoga')) {
      buf.writeln('🧘‍♀️ Suitable Exercise ($activity Activity Level)');
      buf.writeln(ctx.onPeriod
          ? '• Period-safe picks today: Butterfly Pose, Child\'s Pose, Cat-Cow, and light stretching.'
          : '• Try 15–20 min brisk walking + beginner yoga (Surya Namaskar slow pace, Butterfly Pose, Cobra Pose, Anulom Vilom).');
    } else {
      buf.writeln('🌸 Personalized Wellness Guidance');
      buf.writeln(
          '• Today\'s progress: ${ctx.todaySteps}/${ctx.stepGoal} steps • ${ctx.waterMl}/${ctx.waterGoalMl} ml water • ~${ctx.todayCalories} kcal logged.');
      buf.writeln(
          '• Focus on balanced $dietPref Indian home meals, steady hydration (~$waterL L), $activity-friendly movement, and ${sleepGoal.toStringAsFixed(1)}h sleep.');
    }

    buf.writeln(
        '\n🩺 Note: This is general wellness guidance only — not a medical diagnosis or prescription. Consult a qualified doctor for medical concerns.');
    return buf.toString();
  }
}
