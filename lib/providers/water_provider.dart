import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider for managing daily water intake tracking.
/// Persists data locally using SharedPreferences.
class WaterProvider extends ChangeNotifier {
  int _glassesConsumed = 0;
  int _goalGlasses = 8; // default: 8 glasses (2 liters)
  DateTime _currentDate = DateTime.now();

  int get glassesConsumed => _glassesConsumed;
  int get goalGlasses => _goalGlasses;
  int get totalMl => _glassesConsumed * 250;
  double get totalLiters => totalMl / 1000;
  double get progress =>
      _goalGlasses > 0 ? (_glassesConsumed / _goalGlasses).clamp(0.0, 1.0) : 0.0;
  bool get goalMet => _glassesConsumed >= _goalGlasses;
  int get remainingGlasses => (_goalGlasses - _glassesConsumed).clamp(0, _goalGlasses);

  WaterProvider() {
    _loadTodayData();
  }

  /// Load today's water intake
  Future<void> _loadTodayData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = _dateKey(DateTime.now());
      _glassesConsumed = prefs.getInt('water_$todayKey') ?? 0;
      _goalGlasses = prefs.getInt('water_goal') ?? 8;
      _currentDate = DateTime.now();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading water data: $e');
    }
  }

  /// Add a glass of water
  Future<void> addGlass() async {
    _checkDateReset();
    _glassesConsumed++;
    await _saveData();
    notifyListeners();
  }

  /// Remove a glass of water (undo)
  Future<void> removeGlass() async {
    if (_glassesConsumed > 0) {
      _glassesConsumed--;
      await _saveData();
      notifyListeners();
    }
  }

  /// Set the daily goal (in number of glasses)
  Future<void> setGoal(int glasses) async {
    _goalGlasses = glasses;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('water_goal', glasses);
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving water goal: $e');
    }
  }

  /// Update goal based on user weight
  Future<void> updateGoalFromWeight(double weightKg) async {
    // ~30ml per kg, each glass = 250ml
    final glasses = ((weightKg * 30) / 250).ceil();
    await setGoal(glasses.clamp(6, 16));
  }

  /// Reset today's count
  Future<void> resetToday() async {
    _glassesConsumed = 0;
    await _saveData();
    notifyListeners();
  }

  /// Check if the date has changed and reset if needed
  void _checkDateReset() {
    final now = DateTime.now();
    if (_dateKey(now) != _dateKey(_currentDate)) {
      _glassesConsumed = 0;
      _currentDate = now;
    }
  }

  /// Save current data
  Future<void> _saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = _dateKey(DateTime.now());
      await prefs.setInt('water_$todayKey', _glassesConsumed);
    } catch (e) {
      debugPrint('Error saving water data: $e');
    }
  }

  /// Generate a date key string (YYYY-MM-DD)
  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
