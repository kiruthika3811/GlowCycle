import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';
import '../services/auth_service.dart';

/// Provider for managing weekly weight tracking (user-scoped).
class WeightProvider extends ChangeNotifier {
  String _userId = 'guest';
  List<WeightEntry> _entries = [];
  bool _isLoading = true;

  List<WeightEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;

  WeightEntry? get latestEntry => _entries.isNotEmpty ? _entries.last : null;
  double? get currentWeight => latestEntry?.weight;

  double? get totalChange {
    if (_entries.length < 2) return null;
    return _entries.last.weight - _entries.first.weight;
  }

  double? get weeklyChange {
    if (_entries.length < 2) return null;
    return _entries.last.weight - _entries[_entries.length - 2].weight;
  }

  String get motivationalMessage {
    if (_entries.isEmpty) {
      return 'Start tracking your weight journey today! 🌟';
    }
    if (_entries.length < 2) {
      return 'Great start! Keep logging weekly to see progress 📊';
    }
    final change = weeklyChange!;
    if (change < -0.5) return 'Amazing steady progress! You\'re doing wonderful! 🎉';
    if (change < 0) return 'Small steps count! You\'re on the right track 💪';
    if (change == 0) return 'Staying steady is also great! Keep going 🌸';
    if (change < 0.5) {
      return 'Weight fluctuates naturally with your cycle. You\'re doing fine! 🤗';
    }
    return 'Remember, wellness is a journey, not a race. Be kind to yourself! 💕';
  }

  WeightProvider() {
    _loadEntries();
  }

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _loadEntries();
  }

  Future<void> _loadEntries() async {
    _isLoading = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson =
          prefs.getString(AuthService.scopedKey(_userId, 'weightEntries'));
      if (entriesJson != null) {
        final List<dynamic> decoded = jsonDecode(entriesJson);
        _entries = decoded.map((e) => WeightEntry.fromJson(e)).toList();
        _entries.sort((a, b) => a.date.compareTo(b.date));
      } else {
        _entries = [];
      }
    } catch (e) {
      debugPrint('Error loading weight entries: $e');
      _entries = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addEntry(double weight) async {
    final entry = WeightEntry(date: DateTime.now(), weight: weight);
    _entries.add(entry);
    _entries.sort((a, b) => a.date.compareTo(b.date));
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

  Future<void> _saveEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson =
          jsonEncode(_entries.map((e) => e.toJson()).toList());
      await prefs.setString(
        AuthService.scopedKey(_userId, 'weightEntries'),
        entriesJson,
      );
    } catch (e) {
      debugPrint('Error saving weight entries: $e');
    }
  }

  List<WeightEntry> getRecentEntries(int count) {
    if (_entries.length <= count) return List.from(_entries);
    return _entries.sublist(_entries.length - count);
  }
}
