import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glow_cycle/main.dart';
import 'package:glow_cycle/models/health_data.dart';
import 'package:glow_cycle/models/user_profile.dart';
import 'package:glow_cycle/providers/coach_provider.dart';
import 'package:glow_cycle/providers/food_scan_provider.dart';
import 'package:glow_cycle/providers/locale_provider.dart';
import 'package:glow_cycle/providers/mood_provider.dart';
import 'package:glow_cycle/providers/notification_provider.dart';
import 'package:glow_cycle/providers/period_provider.dart';
import 'package:glow_cycle/providers/step_provider.dart';
import 'package:glow_cycle/providers/user_provider.dart';
import 'package:glow_cycle/providers/water_provider.dart';
import 'package:glow_cycle/providers/wellness_provider.dart';
import 'package:glow_cycle/screens/advisor/smart_advisor_screen.dart';
import 'package:glow_cycle/screens/home/home_screen.dart';
import 'package:glow_cycle/services/ai_advisor_service.dart';
import 'package:glow_cycle/services/ai_conversation_memory.dart';
import 'package:glow_cycle/services/auth_service.dart';
import 'package:glow_cycle/services/food_scanner_service.dart';
import 'package:glow_cycle/services/language_adaptation_service.dart';
import 'package:glow_cycle/services/notification_service.dart';
import 'package:glow_cycle/services/recovery_coach_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('GlowCycleApp renders splash title', (WidgetTester tester) async {
    await tester.pumpWidget(const GlowCycleApp());
    expect(find.text('Glow Cycle'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  test('AuthService hashes password, logs in, and deletes user data', () async {
    final reg = await AuthService.register(
      name: 'Priya',
      identifier: 'priya@example.com',
      password: 'secret123',
    );
    expect(reg.success, isTrue);
    expect(reg.account!.passwordHash, isNot('secret123'));

    final dup = await AuthService.register(
      name: 'Priya 2',
      identifier: 'PRIYA@example.com',
      password: 'secret123',
    );
    expect(dup.success, isFalse);

    await AuthService.logout();
    final okLogin = await AuthService.login(
      identifier: 'priya@example.com',
      password: 'secret123',
    );
    expect(okLogin.success, isTrue);

    await AuthService.deleteAccountAndData(okLogin.account!.userId);
    final afterDelete = await AuthService.login(
      identifier: 'priya@example.com',
      password: 'secret123',
    );
    expect(afterDelete.success, isFalse);
  });

  test('AiAdvisorService flags urgent symptoms and avoids diagnosing', () {
    expect(
      AiAdvisorService.hasUrgentRedFlag(
          'I am soaking through a pad every hour and fainted'),
      isTrue,
    );
    final pcosProfile = UserProfile(
      name: 'Ananya',
      age: 24,
      dietPreference: 'Vegan',
      activityLevel: 'Low',
      healthProblems: [HealthProblems.pcosPcod],
    );
    final urgentReply = AiAdvisorService.generateLocalGuidance(
      'I am soaking through a pad every hour and fainted',
      pcosProfile,
    );
    expect(urgentReply.toLowerCase(), contains('urgent'));
    final reply = AiAdvisorService.generateLocalGuidance(
      'What should I eat today?',
      pcosProfile,
    );
    expect(reply, contains('Vegan'));
    expect(reply.toLowerCase(), isNot(contains('prescribe')));
  });

  test('PeriodProvider hides fertile window for irregular cycles', () async {
    final provider = PeriodProvider();
    await provider.bindUser('u_test_irreg');
    await provider.addEntry(PeriodEntry(
      startDate: DateTime(2026, 10, 1),
      endDate: DateTime(2026, 10, 5),
    ));
    expect(provider.isIrregular, isFalse);
    expect(provider.estimatedFertileWindow, isNotNull);

    provider.syncProfile(UserProfile(
      name: 'Meera',
      age: 23,
      dietPreference: 'Vegetarian',
      activityLevel: 'Medium',
      cycleRegularity: 'Irregular',
    ));
    expect(provider.isIrregular, isTrue);
    expect(provider.estimatedFertileWindow, isNull);
  });

  test('StepProvider tracks cumulative sensor readings without double counting',
      () async {
    final steps = StepProvider();
    await steps.bindUser(
      'u_step_test',
      profile: UserProfile(
        name: 'Kavi',
        age: 25,
        height: 162,
        weight: 56,
        dietPreference: 'Vegetarian',
        activityLevel: 'Medium',
      ),
    );
    await steps.handleCounterReading(1000); // baseline
    expect(steps.todaySteps, 0);
    await steps.handleCounterReading(1650); // +650 steps
    expect(steps.todaySteps, 650);
    await steps.handleCounterReading(1650); // same reading -> no double count
    expect(steps.todaySteps, 650);
    await steps.handleCounterReading(120); // device rebooted -> +120
    expect(steps.todaySteps, 770);
    expect(steps.distanceKm, greaterThan(0.4));
    expect(steps.estimatedCaloriesKcal, greaterThan(0));
  });

  test('FoodScannerService analyzes Idli + Sambar and scales portions', () async {
    final entry = FoodScannerService.analyzeFromFoodName(
      foodQuery: 'Idli + Sambar',
      mealSlot: 'Breakfast',
    );
    expect(entry.foodName, 'Idli + Sambar');
    expect(entry.caloriesKcal, 250);
    expect(entry.plusBenefits, isNotEmpty);
    expect(entry.minusLimitations, isNotEmpty);
    expect(entry.suggestions, isNotEmpty);

    final scanProv = FoodScanProvider();
    await scanProv.bindUser('u_food_test');
    await scanProv.addScan(entry);
    await scanProv.updateScanCorrection(
      id: entry.id,
      correctedFoodName: 'Idli + Sambar',
      portionMultiplier: 1.5,
      portionLabel: '3 idlis + sambar',
    );
    expect(scanProv.todayCalories, 375);
  });

  test('Interactive water actions update intake and stop at goal', () async {
    final water = WaterProvider();
    await water.bindUser('u_water_test');
    await water.setGoal(4); // 1000 ml
    final notif = NotificationProvider();
    await notif.bindUser('u_water_test');
    notif.attachWaterProvider(water);

    await notif.handleWaterAction(NotificationService.waterActionDrank,
        customMl: 250);
    expect(water.totalMl, 250);

    await notif.handleWaterAction(NotificationService.waterActionSkip);
    expect(water.totalMl, 250);

    await notif.handleWaterAction(NotificationService.waterActionDrank,
        customMl: 750);
    expect(water.goalMet, isTrue);
    expect(notif.lastWaterFeedback, contains('completed your hydration goal'));
  });

  test('RecoveryCoach & Daily Coach generate 10-step plan without faking missed tasks',
      () async {
    final rec = RecoveryCoachService.buildRecoveryPlan(
      userInput: "Today I couldn't exercise.",
    );
    expect(rec.smallerGoal, contains('5–10 min'));

    final coach = CoachProvider();
    await coach.bindUser('u_coach_test');
    final steps = StepProvider();
    final water = WaterProvider();
    final period = PeriodProvider();
    final wellness = WellnessProvider();

    await coach.ensureAndAdaptPlan(
      profile: UserProfile(
        name: 'Nila',
        age: 26,
        dietPreference: 'Vegetarian',
        activityLevel: 'Low',
      ),
      period: period,
      steps: steps,
      water: water,
      wellness: wellness,
    );
    expect(coach.todayPlan.length, 10);
    expect(coach.completedCount, 0);

    await coach.createRecoveryPlan(userInput: 'Today I ate too much junk food.');
    expect(coach.recoveryPlans.length, 1);
    expect(coach.completedCount, 0); // Missed tasks are NOT auto-marked done
  });

  testWidgets(
      'Advanced HomeScreen renders Steps, Food Nutrition, and Weekly/Monthly without overflow on 360px phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final userProvider = UserProvider();
    await userProvider.register(
      name: 'Divya',
      identifier: 'divya@test.com',
      password: 'password123',
    );
    await userProvider.saveProfile(UserProfile(
      name: 'Divya',
      age: 23,
      dietPreference: 'Vegetarian',
      activityLevel: 'Medium',
    ));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider.value(value: userProvider),
          ChangeNotifierProvider(create: (_) => WaterProvider()),
          ChangeNotifierProvider(create: (_) => PeriodProvider()),
          ChangeNotifierProvider(create: (_) => MoodProvider()),
          ChangeNotifierProvider(create: (_) => WellnessProvider()),
          ChangeNotifierProvider(create: (_) => StepProvider()),
          ChangeNotifierProvider(create: (_) => FoodScanProvider()),
          ChangeNotifierProvider(create: (_) => CoachProvider()),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Steps:'), findsOneWidget);
    expect(find.textContaining('Food Nutrition:'), findsOneWidget);
    expect(find.text('Weekly & Monthly Progress'), findsOneWidget);

    await tester.ensureVisible(find.text('Monthly'));
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Steps (4 Weeks)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('LanguageAdaptationService detects Tamil, Tanglish, English, Mixed & clarification',
      () async {
    expect(
      LanguageAdaptationService.detectMessageLanguage('What should I eat today?'),
      GlowLanguageMode.english,
    );
    expect(
      LanguageAdaptationService.detectMessageLanguage(
          'Enaku period pain iruku, enna pannalam?'),
      GlowLanguageMode.tanglish,
    );
    expect(
      LanguageAdaptationService.detectMessageLanguage('இன்று என்ன சாப்பிடலாம்?'),
      GlowLanguageMode.tamil,
    );
    expect(
      LanguageAdaptationService.detectMessageLanguage(
          'மாதவிடாய் pain அதிகம் what should I eat today?'),
      GlowLanguageMode.mixed,
    );

    expect(
      LanguageAdaptationService.needsClarificationPrompt('What should I eat today?'),
      isFalse,
    );
    expect(
      LanguageAdaptationService.needsClarificationPrompt('Puriyala simple ah sollunga'),
      isTrue,
    );
    expect(
      LanguageAdaptationService.needsClarificationPrompt('புரியவில்லை'),
      isTrue,
    );

    final tanglishFood = FoodScannerService.analyzeFromFoodName(
      foodQuery: 'Idli + Sambar',
      mealSlot: 'Breakfast',
      languageCode: 'tanglish',
    );
    expect(tanglishFood.plusBenefits.first, contains('energy'));
    expect(tanglishFood.suggestions.first, contains('balanced'));

    final tanglishRec = RecoveryCoachService.buildRecoveryPlan(
      userInput: "Innaiku exercise panna mudiyala",
      languageCode: 'tanglish',
    );
    expect(tanglishRec.reassuringMessage, contains('Prachana illa'));
  });

  testWidgets('SmartAdvisorScreen adapts language on clarification and remembers choice',
      (WidgetTester tester) async {
    final localeProv = LocaleProvider();
    await localeProv.bindUser('u_lang_chat');
    final userProv = UserProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: localeProv),
          ChangeNotifierProvider.value(value: userProv),
          ChangeNotifierProvider(create: (_) => StepProvider()),
          ChangeNotifierProvider(create: (_) => WaterProvider()),
          ChangeNotifierProvider(create: (_) => FoodScanProvider()),
          ChangeNotifierProvider(create: (_) => WellnessProvider()),
          ChangeNotifierProvider(create: (_) => PeriodProvider()),
        ],
        child: const MaterialApp(home: SmartAdvisorScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Normal English query: no interruption with language options
    await tester.enterText(find.byType(TextField), 'What should I eat today?');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Tanglish'), findsNothing);
    expect(find.textContaining('Balanced'), findsWidgets);

    // 2. User asks for clarification -> offers Tamil, Tanglish, English options
    await tester.enterText(find.byType(TextField), "I don't understand, explain simply");
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Tamil (தமிழ்)'), findsOneWidget);
    expect(find.text('Tanglish'), findsOneWidget);

    // 3. User picks Tanglish -> remembers preference and explains same topic simply in Tanglish
    await tester.tap(find.text('Tanglish'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(localeProv.aiPreferredLanguage, 'tanglish');
    expect(find.textContaining('Roasted makhana'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Context-aware AI understands intent, avoids repetition, and follows up cleanly', () {
    final memory = AiConversationMemory();

    // 1. Missed periods example: relevant pregnancy/gynecologist advice + follow-up, no unrelated steps/water spam
    final missedReply = AiAdvisorService.generateContextAwareReply(
      query: 'Enaku 3 months ah periods varala.',
      profile: null,
      languageCode: 'tanglish',
      memory: memory,
    );
    expect(missedReply.topic, 'missed_periods');
    expect(missedReply.text.toLowerCase(), contains('pregnancy'));
    expect(missedReply.text.toLowerCase(), contains('gynecologist'));
    expect(missedReply.text, contains('cycle irregular'));
    expect(missedReply.text, isNot(contains('8,000')));
    expect(missedReply.text.toLowerCase(), isNot(contains('drink more water')));

    // 2. Hair fall without assuming PCOS, with one focused follow-up & memory continuation
    final hairMemory = AiConversationMemory();
    final hairReply1 = AiAdvisorService.generateContextAwareReply(
      query: 'Enaku hair fall romba iruku.',
      profile: null,
      languageCode: 'tanglish',
      memory: hairMemory,
    );
    expect(hairReply1.topic, 'hair_fall');
    expect(hairReply1.text, contains('Recent-ah'));
    expect(hairReply1.text.toLowerCase(), isNot(contains('pcos')));

    final hairReply2 = AiAdvisorService.generateContextAwareReply(
      query: '6 months ah iruku',
      profile: null,
      languageCode: 'tanglish',
      memory: hairMemory,
    );
    expect(hairReply2.topic, 'hair_fall');
    expect(hairReply2.text, contains('iron'));
    expect(hairReply2.text, isNot(equals(hairReply1.text)));

    // 3. Repetition prevention on repeated question
    final walkMemory = AiConversationMemory();
    final walk1 = AiAdvisorService.generateContextAwareReply(
      query: 'How many steps should I walk?',
      profile: null,
      languageCode: 'en',
      memory: walkMemory,
    );
    final walk2 = AiAdvisorService.generateContextAwareReply(
      query: 'How many steps should I walk?',
      profile: null,
      languageCode: 'en',
      memory: walkMemory,
    );
    expect(walk1.topic, 'walking');
    expect(walk2.topic, 'walking');
    expect(walk2.text, isNot(equals(walk1.text)));
    expect(walk2.text, contains('10-minute walk'));

    // 4. Food-only query stays focused on food without forcing water/period lectures
    final foodMemory = AiConversationMemory();
    final foodReply = AiAdvisorService.generateContextAwareReply(
      query: 'What should I eat today?',
      profile: null,
      languageCode: 'en',
      memory: foodMemory,
    );
    expect(foodReply.topic, 'food');
    expect(foodReply.text, contains('Breakfast'));
    expect(foodReply.text.toLowerCase(), isNot(contains('8,000 steps')));
    expect(foodReply.text.toLowerCase(), isNot(contains('water goal')));
  });

  test('3-level medical safety classification & everyday concern guidance', () {
    // LEVEL 1: Mild everyday headache -> practical 6-part guidance, no PCOS blame
    final headache = AiAdvisorService.generateContextAwareReply(
      query: 'I have a headache.',
      languageCode: 'en',
      memory: AiConversationMemory(),
    );
    expect(headache.topic, 'headache');
    expect(headache.riskLevel, MedicalRiskLevel.level1GeneralWellness);
    expect(headache.text, contains('Common causes'));
    expect(headache.text, contains('Safe home care'));
    expect(headache.text, contains('Avoid'));
    expect(headache.text, contains('When to seek medical help'));
    expect(headache.text.toLowerCase(), isNot(contains('pcos')));

    // LEVEL 1: Tanglish mild stomach pain
    final stomach = AiAdvisorService.generateContextAwareReply(
      query: 'Enaku stomach pain iruku.',
      languageCode: 'tanglish',
      memory: AiConversationMemory(),
    );
    expect(stomach.topic, 'stomach_pain');
    expect(stomach.riskLevel, MedicalRiskLevel.level1GeneralWellness);
    expect(stomach.text, contains('Common causes'));
    expect(stomach.text, contains('Safe home care'));

    // LEVEL 2: Persistent/recurring or dizziness needing medical evaluation
    final persistentHeadache = AiAdvisorService.generateContextAwareReply(
      query: 'I have a headache every day for 3 weeks',
      languageCode: 'en',
      memory: AiConversationMemory(),
    );
    expect(persistentHeadache.riskLevel, MedicalRiskLevel.level2MedicalEvaluation);
    expect(persistentHeadache.text.toLowerCase(), contains('evaluation'));

    final dizzy = AiAdvisorService.generateContextAwareReply(
      query: 'I feel dizzy sometimes.',
      languageCode: 'en',
      memory: AiConversationMemory(),
    );
    expect(dizzy.topic, 'dizziness');
    expect(dizzy.riskLevel, MedicalRiskLevel.level2MedicalEvaluation);
    expect(dizzy.text, contains('112'));

    // LEVEL 3: Emergency symptoms (chest pain/breathing, stroke, anaphylaxis) -> 112 & no delay
    for (final emergencyQuery in [
      'I have chest pain and difficulty breathing',
      'Sudden facial drooping and speech difficulty',
      'Severe allergic reaction with throat swelling',
    ]) {
      final em = AiAdvisorService.generateContextAwareReply(
        query: emergencyQuery,
        languageCode: 'en',
        memory: AiConversationMemory(),
      );
      expect(em.riskLevel, MedicalRiskLevel.level3Emergency);
      expect(em.text, contains('112'));
      expect(em.followUpQuestion, isNull);
    }

    // Safety rule: never prescribe or advise stopping prescribed medication
    final med = AiAdvisorService.generateContextAwareReply(
      query: 'Can I stop my medicine prescribed by doctor?',
      languageCode: 'en',
      memory: AiConversationMemory(),
    );
    expect(med.topic, 'medication_safety');
    expect(med.riskLevel, MedicalRiskLevel.level2MedicalEvaluation);
    expect(med.text.toLowerCase(), contains('doctor'));
  });
}
