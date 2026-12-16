import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';
import '../services/auth_service.dart';

/// Provider for mood and symptom tracking (user-scoped)
/// with weekly and monthly history analytics.
class MoodProvider extends ChangeNotifier {
  String _userId = 'guest';
  List<MoodEntry> _entries = [];
  bool _isLoading = true;

  MoodProvider() {
    loadEntries();
  }

  List<MoodEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await loadEntries();
  }

  MoodEntry? get todayEntry {
    final now = DateTime.now();
    try {
      return _entries.firstWhere(
        (e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day,
      );
    } catch (_) {
      return null;
    }
  }

  bool get hasLoggedToday => todayEntry != null;

  List<MoodEntry> getRecentEntries(int count) {
    final sorted = List<MoodEntry>.from(_entries)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(count).toList();
  }

  /// Entries logged within the last N days
  List<MoodEntry> getEntriesInDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return _entries.where((e) => e.date.isAfter(cutoff)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Mood frequency map over the last N days
  Map<String, int> getMoodFrequency(int days) {
    final map = <String, int>{};
    for (final entry in getEntriesInDays(days)) {
      map[entry.mood] = (map[entry.mood] ?? 0) + 1;
    }
    return map;
  }

  /// Symptom frequency map over the last N days
  Map<String, int> getSymptomFrequency(int days) {
    final map = <String, int>{};
    for (final entry in getEntriesInDays(days)) {
      for (final s in entry.symptoms) {
        map[s] = (map[s] ?? 0) + 1;
      }
    }
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  String? get mostCommonMood {
    final recent = getEntriesInDays(7);
    if (recent.isEmpty) return null;
    final moodCount = <String, int>{};
    for (final entry in recent) {
      moodCount[entry.mood] = (moodCount[entry.mood] ?? 0) + 1;
    }
    return moodCount.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  double get averageEnergy {
    final recent = getEntriesInDays(7);
    if (recent.isEmpty) return 3.0;
    final total = recent.fold<int>(0, (sum, e) => sum + e.energyLevel);
    return total / recent.length;
  }

  List<String> get topSymptoms {
    final freq = getSymptomFrequency(30);
    return freq.keys.take(5).toList();
  }

  String get supportMessage {
    final today = todayEntry;
    if (today == null) {
      return 'How are you feeling today? Log your mood & symptoms to track weekly patterns 💕';
    }
    if (today.mood.contains('Happy')) {
      return 'So glad you\'re feeling happy! Keep spreading that positive energy ✨';
    }
    if (today.mood.contains('Calm')) {
      return 'Inner peace is a superpower. Enjoy this calmness 🧘';
    }
    if (today.mood.contains('Sad')) {
      return 'It\'s okay to feel sad. Be gentle with yourself — you are not alone 💕';
    }
    if (today.mood.contains('Stress') || today.mood.contains('Irritable')) {
      return 'Take 5 slow deep breaths and try a gentle stretch to ease tension 🌸';
    }
    if (today.mood.contains('Tired')) {
      return 'Your body needs rest — prioritize hydration and good sleep tonight 🌙';
    }
    if (today.mood.contains('Anxious')) {
      return 'Inhale for 4 seconds, hold for 4, exhale for 6. You\'ve got this 🌬️';
    }
    if (today.mood.contains('Grateful')) {
      return 'Gratitude brings calm and joy. You\'re glowing! 🌟';
    }
    if (today.mood.contains('Energetic')) {
      return 'Great energy today! Channel it into movement or self-care 💪';
    }
    return 'Whatever you\'re feeling, it\'s valid. Take care of yourself today 💜';
  }

  Future<void> loadEntries() async {
    _isLoading = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr =
          prefs.getString(AuthService.scopedKey(_userId, 'mood_entries'));
      if (jsonStr != null) {
        final List<dynamic> jsonList = jsonDecode(jsonStr);
        _entries = jsonList.map((j) => MoodEntry.fromJson(j)).toList();
      } else {
        _entries = [];
      }
    } catch (e) {
      debugPrint('Error loading mood entries: $e');
      _entries = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString(
        AuthService.scopedKey(_userId, 'mood_entries'),
        jsonStr,
      );
    } catch (e) {
      debugPrint('Error saving mood entries: $e');
    }
  }

  Future<void> logMood(MoodEntry entry) async {
    final now = DateTime.now();
    _entries.removeWhere(
      (e) =>
          e.date.year == now.year &&
          e.date.month == now.month &&
          e.date.day == now.day,
    );
    _entries.add(entry);
    await _saveEntries();
    notifyListeners();
  }

  Future<void> removeEntry(int index) async {
    if (index >= 0 && index < _entries.length) {
      _entries.removeAt(index);
      await _saveEntries();
      notifyListeners();
    }
  }
}
