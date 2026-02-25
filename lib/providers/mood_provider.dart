import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';

/// Provider for mood and symptom tracking.
/// Stores entries locally using SharedPreferences.
class MoodProvider extends ChangeNotifier {
  List<MoodEntry> _entries = [];
  bool _isLoading = true;

  MoodProvider() {
    loadEntries();
  }

  List<MoodEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  /// Today's mood entry if it exists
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

  /// Whether user has logged mood today
  bool get hasLoggedToday => todayEntry != null;

  /// Get recent entries (last N days)
  List<MoodEntry> getRecentEntries(int count) {
    final sorted = List<MoodEntry>.from(_entries)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(count).toList();
  }

  /// Most common mood over recent entries
  String? get mostCommonMood {
    if (_entries.isEmpty) return null;
    final recent = getRecentEntries(7);
    if (recent.isEmpty) return null;
    final moodCount = <String, int>{};
    for (final entry in recent) {
      moodCount[entry.mood] = (moodCount[entry.mood] ?? 0) + 1;
    }
    return moodCount.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  /// Average energy level over recent entries
  double get averageEnergy {
    if (_entries.isEmpty) return 3.0;
    final recent = getRecentEntries(7);
    if (recent.isEmpty) return 3.0;
    final total = recent.fold<int>(0, (sum, e) => sum + e.energyLevel);
    return total / recent.length;
  }

  /// Most common symptoms over recent entries
  List<String> get topSymptoms {
    if (_entries.isEmpty) return [];
    final recent = getRecentEntries(14);
    final symptomCount = <String, int>{};
    for (final entry in recent) {
      for (final symptom in entry.symptoms) {
        symptomCount[symptom] = (symptomCount[symptom] ?? 0) + 1;
      }
    }
    final sorted = symptomCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(5).map((e) => e.key).toList();
  }

  /// Get a supportive message based on today's mood
  String get supportMessage {
    final today = todayEntry;
    if (today == null) {
      return 'How are you feeling today? Log your mood to get personalized support! 💕';
    }
    switch (today.mood) {
      case '😊 Happy':
        return 'So glad you\'re feeling happy! Keep spreading that joy! ✨';
      case '😌 Calm':
        return 'Inner peace is a superpower. Enjoy this calmness! 🧘';
      case '😐 Neutral':
        return 'A quiet day is also a good day. Be kind to yourself! 🌿';
      case '😢 Sad':
        return 'It\'s okay to feel sad. Tomorrow brings new light. You\'re not alone. 💕';
      case '😤 Irritable':
        return 'Take a deep breath. This feeling will pass. Try some gentle stretching! 🌸';
      case '😴 Tired':
        return 'Your body needs rest — and that\'s okay! Prioritize sleep tonight. 🌙';
      case '🤢 Nauseous':
        return 'Ginger tea or plain crackers might help. Take it easy today! 🫚';
      case '😰 Anxious':
        return 'Try 5 slow deep breaths. In for 4, hold for 4, out for 6. You\'ve got this! 🌬️';
      case '🥰 Grateful':
        return 'Gratitude is the most beautiful emotion! You\'re glowing! 🌟';
      case '💪 Energetic':
        return 'What a great day to crush your goals! Channel that energy! 🔥';
      default:
        return 'Whatever you\'re feeling, it\'s valid. You\'re doing great! 💜';
    }
  }

  // ---- Persistence ----

  /// Load entries from local storage
  Future<void> loadEntries() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('mood_entries');
      if (jsonStr != null) {
        final List<dynamic> jsonList = jsonDecode(jsonStr);
        _entries = jsonList.map((j) => MoodEntry.fromJson(j)).toList();
      }
    } catch (e) {
      debugPrint('Error loading mood entries: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Save entries to local storage
  Future<void> _saveEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString('mood_entries', jsonStr);
    } catch (e) {
      debugPrint('Error saving mood entries: $e');
    }
  }

  /// Add or update today's mood entry
  Future<void> logMood(MoodEntry entry) async {
    // Remove existing entry for today if any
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

  /// Remove a mood entry
  Future<void> removeEntry(int index) async {
    if (index >= 0 && index < _entries.length) {
      _entries.removeAt(index);
      await _saveEntries();
      notifyListeners();
    }
  }
}
