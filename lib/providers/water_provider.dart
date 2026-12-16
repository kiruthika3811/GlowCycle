import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';

/// Provider for managing daily water intake tracking (ml + glasses) with 30-day history.
/// Supports customizable cup size and medical fluid-restriction caution mode.
class WaterProvider extends ChangeNotifier {
  String _userId = 'guest';
  int _totalMlConsumed = 0;
  int _goalMl = 2000; // default: 2.0 L (8 x 250 ml)
  int _defaultCupMl = 250;
  bool _medicalFluidCaution = false;
  DateTime _currentDate = DateTime.now();
  final Map<String, int> _historyMlByDateKey = {};
  int _loadEpoch = 0;

  int get totalMl => _totalMlConsumed;
  int get goalMl => _goalMl;
  int get defaultCupMl => _defaultCupMl;
  bool get medicalFluidCaution => _medicalFluidCaution;

  int get glassesConsumed => (_totalMlConsumed / 250).round();
  int get goalGlasses => (_goalMl / 250).ceil().clamp(4, 20);
  double get totalLiters => _totalMlConsumed / 1000.0;
  double get goalLiters => _goalMl / 1000.0;
  double get progress =>
      _goalMl > 0 ? (_totalMlConsumed / _goalMl).clamp(0.0, 1.0) : 0.0;
  bool get goalMet => _totalMlConsumed >= _goalMl;
  int get remainingGlasses => (goalGlasses - glassesConsumed).clamp(0, goalGlasses);
  int get remainingMl => (_goalMl - _totalMlConsumed).clamp(0, _goalMl);

  WaterProvider() {
    _loadTodayData();
  }

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _loadTodayData();
  }

  Future<void> _loadTodayData() async {
    final epoch = ++_loadEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (epoch != _loadEpoch) return;
      final now = DateTime.now();
      final todayKey = _dateKey(now);

      final legacyGlasses =
          prefs.getInt(AuthService.scopedKey(_userId, 'water_$todayKey')) ?? 0;
      _totalMlConsumed = prefs.getInt(
              AuthService.scopedKey(_userId, 'water_ml_$todayKey')) ??
          (legacyGlasses * 250);

      final legacyGoalGlasses =
          prefs.getInt(AuthService.scopedKey(_userId, 'water_goal')) ?? 8;
      _goalMl =
          prefs.getInt(AuthService.scopedKey(_userId, 'water_goal_ml')) ??
              (legacyGoalGlasses * 250);

      _defaultCupMl =
          prefs.getInt(AuthService.scopedKey(_userId, 'water_cup_ml')) ?? 250;
      _medicalFluidCaution = prefs.getBool(
              AuthService.scopedKey(_userId, 'water_medical_caution')) ??
          false;

      _currentDate = now;
      _historyMlByDateKey.clear();
      for (int i = 0; i < 30; i++) {
        final d = now.subtract(Duration(days: i));
        final dk = _dateKey(d);
        final ml =
            prefs.getInt(AuthService.scopedKey(_userId, 'water_ml_$dk')) ??
                ((prefs.getInt(AuthService.scopedKey(_userId, 'water_$dk')) ??
                        0) *
                    250);
        _historyMlByDateKey[dk] = ml;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading water data: $e');
    }
  }

  List<MapEntry<DateTime, int>> getHistoryDays(int days) {
    final now = DateTime.now();
    final List<MapEntry<DateTime, int>> list = [];
    for (int i = days - 1; i >= 0; i--) {
      final d =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final dk = _dateKey(d);
      final ml = i == 0 ? _totalMlConsumed : (_historyMlByDateKey[dk] ?? 0);
      list.add(MapEntry(d, (ml / 250).round()));
    }
    return list;
  }

  int get weeklyGoalDaysMet =>
      getHistoryDays(7).where((e) => e.value >= goalGlasses).length;

  double get weeklyAverageGlasses {
    final h = getHistoryDays(7);
    if (h.isEmpty) return 0;
    return h.fold<int>(0, (s, e) => s + e.value) / h.length;
  }

  Future<void> addMl(int ml) async {
    if (ml <= 0) return;
    _loadEpoch++;
    _checkDateReset();
    _totalMlConsumed += ml;
    await _saveData();
    notifyListeners();
  }

  Future<void> addGlass() => addMl(_defaultCupMl);

  Future<void> removeGlass() async {
    _loadEpoch++;
    _checkDateReset();
    if (_totalMlConsumed > 0) {
      _totalMlConsumed = (_totalMlConsumed - _defaultCupMl).clamp(0, 10000);
      await _saveData();
      notifyListeners();
    }
  }

  Future<void> setDefaultCupMl(int ml) async {
    _loadEpoch++;
    _defaultCupMl = ml.clamp(100, 500);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        AuthService.scopedKey(_userId, 'water_cup_ml'), _defaultCupMl);
    notifyListeners();
  }

  Future<void> setMedicalFluidCaution(bool value) async {
    _loadEpoch++;
    _medicalFluidCaution = value;
    if (value && _goalMl > 1800) {
      _goalMl = 1500;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
        AuthService.scopedKey(_userId, 'water_medical_caution'), value);
    await prefs.setInt(AuthService.scopedKey(_userId, 'water_goal_ml'), _goalMl);
    notifyListeners();
  }

  Future<void> setGoal(int glasses) async {
    _loadEpoch++;
    final clamped = glasses.clamp(4, 16);
    _goalMl = clamped * 250;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'water_goal'), clamped);
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'water_goal_ml'), _goalMl);
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving water goal: $e');
    }
  }

  Future<void> updateGoalFromWeight(double? weightKg,
      {String activityLevel = 'Low'}) async {
    if (_medicalFluidCaution) return;
    double liters =
        (weightKg != null && weightKg > 0) ? (weightKg * 30 / 1000) : 2.0;
    if (activityLevel == 'Medium' || activityLevel == 'Moderate') liters += 0.3;
    if (activityLevel == 'High') liters += 0.5;
    final glasses = ((liters * 1000) / 250).ceil();
    await setGoal(glasses.clamp(6, 14));
  }

  Future<void> resetToday() async {
    _totalMlConsumed = 0;
    await _saveData();
    notifyListeners();
  }

  void _checkDateReset() {
    final now = DateTime.now();
    if (_dateKey(now) != _dateKey(_currentDate)) {
      _totalMlConsumed = 0;
      _currentDate = now;
    }
  }

  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = _dateKey(DateTime.now());
      _historyMlByDateKey[todayKey] = _totalMlConsumed;
      await prefs.setInt(
        AuthService.scopedKey(_userId, 'water_ml_$todayKey'),
        _totalMlConsumed,
      );
      await prefs.setInt(
        AuthService.scopedKey(_userId, 'water_$todayKey'),
        glassesConsumed,
      );
    } catch (e) {
      debugPrint('Error saving water data: $e');
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
