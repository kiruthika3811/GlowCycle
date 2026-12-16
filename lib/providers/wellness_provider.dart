import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';
import '../services/auth_service.dart';

/// User-scoped provider for daily wellness tracking:
/// - Sleep logs (today + 30-day history)
/// - Workout completion logs & walking tracking
/// - Daily diet meal completion (5 meals)
/// - Daily wellness checklist
/// - Daily self-care challenges
class WellnessProvider extends ChangeNotifier {
  String _userId = 'guest';

  List<SleepEntry> _sleepLogs = [];
  List<WorkoutLog> _workoutLogs = [];
  Set<String> _todayMealsDone = {};
  Set<String> _todayChecklistDone = {};
  Set<String> _todayChallengesDone = {};
  int _challengeStreak = 0;

  static const List<String> mealSlots = [
    'Breakfast',
    'Morning Snack',
    'Lunch',
    'Evening Snack',
    'Dinner',
  ];

  static const List<Map<String, String>> defaultChecklist = [
    {'id': 'water', 'title': 'Drink 8+ glasses of water', 'emoji': '💧'},
    {'id': 'move', 'title': '20 min gentle exercise or walk', 'emoji': '🚶‍♀️'},
    {'id': 'meals', 'title': 'Eat balanced whole-food meals', 'emoji': '🥗'},
    {'id': 'sleep', 'title': 'Sleep 7–8 hours & screen break', 'emoji': '🌙'},
    {'id': 'mind', 'title': '5 min deep breathing / stress pause', 'emoji': '🧘'},
  ];

  static const List<Map<String, String>> selfCareChallenges = [
    {
      'id': 'no_sugar',
      'title': 'Sugar-Free Day',
      'desc': 'Skip sugary drinks and packaged sweets today.',
      'emoji': '🍵',
    },
    {
      'id': 'walk_20',
      'title': '20-Minute Mindful Walk',
      'desc': 'Step outside or walk indoors after a meal.',
      'emoji': '🚶‍♀️',
    },
    {
      'id': 'early_bed',
      'title': 'Digital Sunset',
      'desc': 'Put away screens 30 minutes before bedtime.',
      'emoji': '📵',
    },
    {
      'id': 'gratitude',
      'title': '3 Gratitude Notes',
      'desc': 'Pause to appreciate 3 small wins today.',
      'emoji': '💜',
    },
    {
      'id': 'sunlight',
      'title': 'Morning Sunlight',
      'desc': 'Spend 10 minutes in natural morning light.',
      'emoji': '☀️',
    },
  ];

  List<SleepEntry> get sleepLogs => List.unmodifiable(_sleepLogs);
  List<WorkoutLog> get workoutLogs => List.unmodifiable(_workoutLogs);
  Set<String> get todayMealsDone => Set.unmodifiable(_todayMealsDone);
  Set<String> get todayChecklistDone => Set.unmodifiable(_todayChecklistDone);
  Set<String> get todayChallengesDone => Set.unmodifiable(_todayChallengesDone);
  int get challengeStreak => _challengeStreak;

  WellnessProvider() {
    _loadAll();
  }

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _loadAll();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _todayKey => _dateKey(DateTime.now());

  double? get todaySleepHours {
    final tk = _todayKey;
    for (final s in _sleepLogs) {
      if (_dateKey(s.date) == tk) return s.hours;
    }
    return null;
  }

  double get averageSleep7Days {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final recent = _sleepLogs.where((s) => s.date.isAfter(cutoff)).toList();
    if (recent.isEmpty) return 0;
    return recent.fold<double>(0, (sum, e) => sum + e.hours) / recent.length;
  }

  List<WorkoutLog> get todayWorkouts {
    final tk = _todayKey;
    return _workoutLogs.where((w) => _dateKey(w.date) == tk).toList();
  }

  int get weeklyWorkoutCount {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _workoutLogs.where((w) => w.date.isAfter(cutoff)).length;
  }

  int get monthlyWorkoutCount {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    return _workoutLogs.where((w) => w.date.isAfter(cutoff)).length;
  }

  int get weeklyWorkoutMinutes {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _workoutLogs
        .where((w) => w.date.isAfter(cutoff))
        .fold<int>(0, (s, w) => s + w.durationMinutes);
  }

  bool isWorkoutDoneToday(String title) =>
      todayWorkouts.any((w) => w.title == title);

  double get dietCompletionProgress =>
      _todayMealsDone.length / mealSlots.length;

  double get checklistProgress =>
      _todayChecklistDone.length / defaultChecklist.length;

  Future<void> _loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final sleepStr =
          prefs.getString(AuthService.scopedKey(_userId, 'sleep_logs'));
      if (sleepStr != null) {
        final list = jsonDecode(sleepStr) as List<dynamic>;
        _sleepLogs = list.map((e) => SleepEntry.fromJson(e)).toList();
      } else {
        _sleepLogs = [];
      }

      final workoutStr =
          prefs.getString(AuthService.scopedKey(_userId, 'workout_logs'));
      if (workoutStr != null) {
        final list = jsonDecode(workoutStr) as List<dynamic>;
        _workoutLogs = list.map((e) => WorkoutLog.fromJson(e)).toList();
      } else {
        _workoutLogs = [];
      }

      _todayMealsDone = (prefs.getStringList(
                  AuthService.scopedKey(_userId, 'meals_$_todayKey')) ??
              [])
          .toSet();
      _todayChecklistDone = (prefs.getStringList(
                  AuthService.scopedKey(_userId, 'checklist_$_todayKey')) ??
              [])
          .toSet();
      _todayChallengesDone = (prefs.getStringList(
                  AuthService.scopedKey(_userId, 'challenges_$_todayKey')) ??
              [])
          .toSet();
      _challengeStreak = prefs.getInt(
              AuthService.scopedKey(_userId, 'challenge_streak')) ??
          0;
    } catch (e) {
      debugPrint('Error loading wellness data: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> logSleep(double hours) async {
    final now = DateTime.now();
    _sleepLogs.removeWhere((s) => _dateKey(s.date) == _todayKey);
    _sleepLogs.add(SleepEntry(date: now, hours: hours));
    _sleepLogs.sort((a, b) => a.date.compareTo(b.date));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AuthService.scopedKey(_userId, 'sleep_logs'),
      jsonEncode(_sleepLogs.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> toggleWorkout({
    required String title,
    required String category,
    int durationMinutes = 15,
  }) async {
    final existingIdx = _workoutLogs.indexWhere(
      (w) => _dateKey(w.date) == _todayKey && w.title == title,
    );
    if (existingIdx != -1) {
      _workoutLogs.removeAt(existingIdx);
    } else {
      _workoutLogs.add(WorkoutLog(
        date: DateTime.now(),
        title: title,
        category: category,
        durationMinutes: durationMinutes,
      ));
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AuthService.scopedKey(_userId, 'workout_logs'),
      jsonEncode(_workoutLogs.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> toggleMeal(String slot) async {
    if (_todayMealsDone.contains(slot)) {
      _todayMealsDone.remove(slot);
    } else {
      _todayMealsDone.add(slot);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      AuthService.scopedKey(_userId, 'meals_$_todayKey'),
      _todayMealsDone.toList(),
    );
    notifyListeners();
  }

  Future<void> toggleChecklist(String id) async {
    if (_todayChecklistDone.contains(id)) {
      _todayChecklistDone.remove(id);
    } else {
      _todayChecklistDone.add(id);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      AuthService.scopedKey(_userId, 'checklist_$_todayKey'),
      _todayChecklistDone.toList(),
    );
    notifyListeners();
  }

  Future<void> toggleChallenge(String id) async {
    final wasEmpty = _todayChallengesDone.isEmpty;
    if (_todayChallengesDone.contains(id)) {
      _todayChallengesDone.remove(id);
    } else {
      _todayChallengesDone.add(id);
      if (wasEmpty) {
        _challengeStreak++;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      AuthService.scopedKey(_userId, 'challenges_$_todayKey'),
      _todayChallengesDone.toList(),
    );
    await prefs.setInt(
      AuthService.scopedKey(_userId, 'challenge_streak'),
      _challengeStreak,
    );
    notifyListeners();
  }
}
