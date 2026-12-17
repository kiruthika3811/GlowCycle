import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/recovery_coach_service.dart';
import 'period_provider.dart';
import 'step_provider.dart';
import 'water_provider.dart';
import 'wellness_provider.dart';

/// One activity inside Today's 10-step AI Wellness Plan.
class DailyPlanItem {
  final String id;
  final int order;
  final String title;
  final String suggestion;
  final String emoji;
  final String status; // 'pending', 'done', 'skipped'

  const DailyPlanItem({
    required this.id,
    required this.order,
    required this.title,
    required this.suggestion,
    required this.emoji,
    this.status = 'pending',
  });

  DailyPlanItem copyWith({String? status, String? suggestion}) =>
      DailyPlanItem(
        id: id,
        order: order,
        title: title,
        suggestion: suggestion ?? this.suggestion,
        emoji: emoji,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'order': order,
        'title': title,
        'suggestion': suggestion,
        'emoji': emoji,
        'status': status,
      };

  factory DailyPlanItem.fromJson(Map<String, dynamic> json) => DailyPlanItem(
        id: json['id'] ?? '',
        order: json['order'] ?? 1,
        title: json['title'] ?? '',
        suggestion: json['suggestion'] ?? '',
        emoji: json['emoji'] ?? '✨',
        status: json['status'] ?? 'pending',
      );
}

/// User-scoped AI Daily Wellness Coach & Smart Recovery Plan state.
class CoachProvider extends ChangeNotifier {
  String _userId = 'guest';
  List<DailyPlanItem> _todayPlan = [];
  List<RecoveryPlan> _recoveryPlans = [];
  String _planDateKey = '';
  int _loadEpoch = 0;

  List<DailyPlanItem> get todayPlan => List.unmodifiable(_todayPlan);
  List<RecoveryPlan> get recoveryPlans => List.unmodifiable(_recoveryPlans);

  int get completedCount =>
      _todayPlan.where((item) => item.status == 'done').length;

  int get skippedCount =>
      _todayPlan.where((item) => item.status == 'skipped').length;

  double get completionRatio =>
      _todayPlan.isEmpty ? 0.0 : completedCount / _todayPlan.length;

  CoachProvider() {
    _load();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _load();
  }

  Future<void> _load() async {
    final epoch = ++_loadEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      final tk = _dateKey(DateTime.now());
      final rawPlan =
          prefs.getString(AuthService.scopedKey(_userId, 'coach_plan_$tk'));
      final rawRec = prefs
          .getString(AuthService.scopedKey(_userId, 'coach_recovery_$tk'));
      if (epoch != _loadEpoch) return;

      _planDateKey = tk;
      if (rawPlan != null) {
        final list = jsonDecode(rawPlan) as List<dynamic>;
        _todayPlan = list
            .map((e) => DailyPlanItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _todayPlan = [];
      }
      if (rawRec != null) {
        final list = jsonDecode(rawRec) as List<dynamic>;
        _recoveryPlans = list
            .map((e) => RecoveryPlan.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _recoveryPlans = [];
      }
    } catch (e) {
      debugPrint('Error loading CoachProvider: $e');
    } finally {
      if (epoch == _loadEpoch) notifyListeners();
    }
  }

  /// Ensure today's 10-step personalized plan is generated and adapts to live progress.
  Future<void> ensureAndAdaptPlan({
    required UserProfile? profile,
    required PeriodProvider period,
    required StepProvider steps,
    required WaterProvider water,
    required WellnessProvider wellness,
  }) async {
    final tk = _dateKey(DateTime.now());
    final generated = _buildPlanItems(
      profile: profile,
      period: period,
      steps: steps,
      water: water,
      wellness: wellness,
    );

    if (_planDateKey != tk || _todayPlan.isEmpty) {
      _planDateKey = tk;
      _todayPlan = generated;
      await _save();
      notifyListeners();
      return;
    }

    // Adapt pending items' suggestions dynamically as the day progresses
    bool changed = false;
    for (int i = 0; i < _todayPlan.length && i < generated.length; i++) {
      if (_todayPlan[i].status == 'pending' &&
          _todayPlan[i].suggestion != generated[i].suggestion) {
        _todayPlan[i] =
            _todayPlan[i].copyWith(suggestion: generated[i].suggestion);
        changed = true;
      }
    }
    if (changed) {
      await _save();
      notifyListeners();
    }
  }

  List<DailyPlanItem> _buildPlanItems({
    required UserProfile? profile,
    required PeriodProvider period,
    required StepProvider steps,
    required WaterProvider water,
    required WellnessProvider wellness,
  }) {
    final onPeriod = period.isCurrentlyOnPeriod;
    final diet = profile?.normalizedDiet ?? 'Vegetarian';
    final hasPcos = profile?.hasPCOD ?? false;
    final avgSleep = wellness.averageSleep7Days;
    final lowSleep = avgSleep > 0 && avgSleep < 6.5;

    String breakfast;
    String lunch;
    String dinner;
    if (diet == 'Vegan') {
      breakfast = '2 ragi dosas or moong dal chilla with mint chutney + chia water.';
      lunch = 'Millet/brown rice with palak dal, sautéed tofu, and fresh salad.';
      dinner = 'Light vegetable moong khichdi with warm lemon soup.';
    } else if (diet == 'Non-Vegetarian') {
      breakfast = '2 boiled eggs / veggie omelette with 1–2 idlis & sambar.';
      lunch = '2 multigrain rotis with home-style grilled fish/chicken & greens.';
      dinner = 'Clear vegetable/chicken soup with sautéed veggies and 1 phulka.';
    } else {
      breakfast = '2 moong dal chillas or idli with thick vegetable sambar + soaked almonds.';
      lunch = '2 phulkas with rajma/dal, leafy sabzi, curd, and cucumber salad.';
      dinner = 'Light millet khichdi or paneer bhurji with 1–2 phulkas.';
    }

    final walkTarget = onPeriod
        ? 'Gentle ${(steps.goalSteps * 0.6).round()} steps (${steps.todaySteps} done) — listen to your body.'
        : 'Aim for ${steps.goalSteps} steps (${steps.todaySteps} done today).';

    final exerciseTip = onPeriod
        ? 'Period comfort: 10–15 min Butterfly Pose, Child\'s Pose, or gentle stretching.'
        : (lowSleep
            ? 'Short on sleep recently — keep it gentle: 15 min yoga or brisk walk.'
            : (hasPcos
                ? 'PCOS-supportive: 20 min brisk walk + 10 min strength/yoga flow.'
                : '15–20 min beginner yoga or moderate movement.'));

    final waterRemainingMl = water.remainingMl;
    final afternoonHydration = water.goalMet
        ? 'Hydration goal reached! Sip comfortably if thirsty.'
        : 'About $waterRemainingMl ml left today — take steady, comfortable sips.';

    return [
      const DailyPlanItem(
        id: 'wakeup',
        order: 1,
        title: 'Wake-up Reminder',
        emoji: '🌅',
        suggestion: 'Take 3 deep breaths and enjoy 10 minutes of natural morning light.',
      ),
      DailyPlanItem(
        id: 'morning_hydration',
        order: 2,
        title: 'Morning Hydration',
        emoji: '💧',
        suggestion: 'Start with a glass of warm water (${water.defaultCupMl} ml) to wake up digestion.',
      ),
      DailyPlanItem(
        id: 'breakfast',
        order: 3,
        title: 'Breakfast Suggestion',
        emoji: '🥣',
        suggestion: breakfast,
      ),
      DailyPlanItem(
        id: 'walking',
        order: 4,
        title: 'Walking Goal',
        emoji: '🚶‍♀️',
        suggestion: walkTarget,
      ),
      DailyPlanItem(
        id: 'exercise',
        order: 5,
        title: 'Exercise Suggestion',
        emoji: '🧘‍♀️',
        suggestion: exerciseTip,
      ),
      DailyPlanItem(
        id: 'lunch',
        order: 6,
        title: 'Lunch Recommendation',
        emoji: '🍽️',
        suggestion: lunch,
      ),
      DailyPlanItem(
        id: 'afternoon_hydration',
        order: 7,
        title: 'Afternoon Hydration',
        emoji: '🥤',
        suggestion: afternoonHydration,
      ),
      DailyPlanItem(
        id: 'evening_activity',
        order: 8,
        title: 'Evening Activity',
        emoji: '🌇',
        suggestion: onPeriod
            ? 'Warm spearmint or ginger tea + 5 min gentle breathing & rest.'
            : '10–15 min post-meal walk + roasted makhana or chana snack.',
      ),
      DailyPlanItem(
        id: 'dinner',
        order: 9,
        title: 'Dinner Suggestion',
        emoji: '🥗',
        suggestion: dinner,
      ),
      DailyPlanItem(
        id: 'bedtime',
        order: 10,
        title: 'Bedtime Reminder',
        emoji: '🌙',
        suggestion: lowSleep
            ? 'Aim for an earlier bedtime tonight (screens off 30 min prior for 7.5–8h sleep).'
            : 'Wind down 30 min before bed and aim for 7–8 hours of quality sleep.',
      ),
    ];
  }

  Future<void> setItemStatus(String id, String status) async {
    final idx = _todayPlan.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _todayPlan[idx] = _todayPlan[idx].copyWith(status: status);
    await _save();
    notifyListeners();
  }

  /// Create a Smart Recovery Plan WITHOUT marking missed tasks as completed.
  Future<RecoveryPlan> createRecoveryPlan({
    required String userInput,
    String? reason,
    bool tamil = false,
    String? languageCode,
  }) async {
    final plan = RecoveryCoachService.buildRecoveryPlan(
      userInput: userInput,
      reason: reason,
      tamil: tamil,
      languageCode: languageCode,
    );
    _recoveryPlans.insert(0, plan);
    await _save();
    notifyListeners();
    return plan;
  }

  Future<void> toggleRecoveryGoalDone(String id) async {
    final idx = _recoveryPlans.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    _recoveryPlans[idx] =
        _recoveryPlans[idx].copyWith(completed: !_recoveryPlans[idx].completed);
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tk = _planDateKey.isEmpty ? _dateKey(DateTime.now()) : _planDateKey;
      await prefs.setString(
        AuthService.scopedKey(_userId, 'coach_plan_$tk'),
        jsonEncode(_todayPlan.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        AuthService.scopedKey(_userId, 'coach_recovery_$tk'),
        jsonEncode(_recoveryPlans.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Error saving CoachProvider: $e');
    }
  }
}
