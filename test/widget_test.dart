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
import 'package:glow_cycle/screens/home/home_screen.dart';
import 'package:glow_cycle/services/ai_advisor_service.dart';
import 'package:glow_cycle/services/auth_service.dart';
import 'package:glow_cycle/services/food_scanner_service.dart';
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
    final reply = AiAdvisorService.generateLocalGuidance(
      'What should I eat today?',
      pcosProfile,
    );
    expect(reply, contains('Vegan'));
    expect(reply, contains('not a medical diagnosis'));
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
}
