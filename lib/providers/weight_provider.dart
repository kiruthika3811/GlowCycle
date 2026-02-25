import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';

/// Provider for managing weekly weight tracking.
/// Stores weight entries locally and provides progress data.
class WeightProvider extends ChangeNotifier {
  List<WeightEntry> _entries = [];
  bool _isLoading = true;

  List<WeightEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  /// Latest weight entry
  WeightEntry? get latestEntry => _entries.isNotEmpty ? _entries.last : null;

  /// Current weight
  double? get currentWeight => latestEntry?.weight;

  /// Weight change from first to last entry
  double? get totalChange {
    if (_entries.length < 2) return null;
    return _entries.last.weight - _entries.first.weight;
  }

  /// Weekly weight change (from last two entries)
  double? get weeklyChange {
    if (_entries.length < 2) return null;
    return _entries.last.weight - _entries[_entries.length - 2].weight;
  }

  /// Motivational message based on progress
  String get motivationalMessage {
    if (_entries.isEmpty) {
      return 'Start tracking your weight journey today! 🌟';
    }
    if (_entries.length < 2) {
      return 'Great start! Keep logging weekly to see progress 📊';
    }
    final change = weeklyChange!;
    if (change < -0.5) {
      return 'Amazing progress! You\'re doing wonderful! 🎉';
    }
    if (change < 0) {
      return 'Small steps count! You\'re on the right track 💪';
    }
    if (change == 0) {
      return 'Staying steady is also great! Keep going 🌸';
    }
    if (change < 0.5) {
      return 'Don\'t worry, weight fluctuates naturally. You\'re doing fine! 🤗';
    }
    return 'Remember, it\'s a journey not a race. Be kind to yourself! 💕';
  }

  WeightProvider() {
    _loadEntries();
  }

  /// Load entries from local storage
  Future<void> _loadEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson = prefs.getString('weightEntries');
      if (entriesJson != null) {
        final List<dynamic> decoded = jsonDecode(entriesJson);
        _entries = decoded.map((e) => WeightEntry.fromJson(e)).toList();
        _entries.sort((a, b) => a.date.compareTo(b.date));
      }
    } catch (e) {
      debugPrint('Error loading weight entries: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new weight entry
  Future<void> addEntry(double weight) async {
    final entry = WeightEntry(date: DateTime.now(), weight: weight);
    _entries.add(entry);
    _entries.sort((a, b) => a.date.compareTo(b.date));
    await _saveEntries();
    notifyListeners();
  }

  /// Remove an entry by index
  Future<void> removeEntry(int index) async {
    if (index >= 0 && index < _entries.length) {
      _entries.removeAt(index);
      await _saveEntries();
      notifyListeners();
    }
  }

  /// Save entries to local storage
  Future<void> _saveEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson = jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString('weightEntries', entriesJson);
    } catch (e) {
      debugPrint('Error saving weight entries: $e');
    }
  }

  /// Get entries for the last N weeks (for chart display)
  List<WeightEntry> getRecentEntries(int count) {
    if (_entries.length <= count) return List.from(_entries);
    return _entries.sublist(_entries.length - count);
  }
}
