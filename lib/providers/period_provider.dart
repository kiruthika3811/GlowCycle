import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';

/// Provider for managing period/menstrual cycle tracking.
/// Stores entries locally and predicts next period dates.
class PeriodProvider extends ChangeNotifier {
  List<PeriodEntry> _entries = [];
  bool _isLoading = true;

  List<PeriodEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;
  PeriodEntry? get latestEntry => _entries.isNotEmpty ? _entries.first : null;

  /// Average cycle length based on logged entries
  int get averageCycleLength {
    if (_entries.length < 2) return 28; // default
    int total = 0;
    int count = 0;
    for (int i = 0; i < _entries.length - 1; i++) {
      final diff = _entries[i].startDate.difference(_entries[i + 1].startDate).inDays;
      if (diff > 0 && diff < 60) {
        total += diff;
        count++;
      }
    }
    return count > 0 ? (total / count).round() : 28;
  }

  /// Predicted next period date
  DateTime? get predictedNextPeriod {
    if (_entries.isEmpty) return null;
    return _entries.first.startDate.add(Duration(days: averageCycleLength));
  }

  /// Days until next predicted period
  int? get daysUntilNext {
    if (predictedNextPeriod == null) return null;
    return predictedNextPeriod!.difference(DateTime.now()).inDays;
  }

  /// Whether the period is considered late (more than 5 days past predicted)
  bool get isPeriodLate {
    if (daysUntilNext == null) return false;
    return daysUntilNext! < -5;
  }

  /// Friendly message about period status
  String get statusMessage {
    if (_entries.isEmpty) {
      return 'Add your last period date to start tracking 📅';
    }
    final days = daysUntilNext;
    if (days == null) return 'Keep logging to get predictions! 📝';
    if (days > 7) return 'Your next period is about $days days away 🌸';
    if (days > 0) return 'Your period might start in $days days. Take care! 💕';
    if (days == 0) return 'Your period is expected today. Be gentle with yourself 🌷';
    if (days > -5) return 'Your period is ${-days} days late. Don\'t stress — it varies! 🤗';
    return 'Your period seems delayed. Stay calm and consider checking in with your doctor 💜';
  }

  PeriodProvider() {
    _loadEntries();
  }

  /// Load entries from local storage
  Future<void> _loadEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson = prefs.getString('periodEntries');
      if (entriesJson != null) {
        final List<dynamic> decoded = jsonDecode(entriesJson);
        _entries = decoded.map((e) => PeriodEntry.fromJson(e)).toList();
        // Sort by start date, most recent first
        _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
      }
    } catch (e) {
      debugPrint('Error loading period entries: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new period entry
  Future<void> addEntry(PeriodEntry entry) async {
    _entries.insert(0, entry);
    _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
    await _saveEntries();
    notifyListeners();
  }

  /// Update an existing entry
  Future<void> updateEntry(int index, PeriodEntry entry) async {
    if (index >= 0 && index < _entries.length) {
      _entries[index] = entry;
      _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
      await _saveEntries();
      notifyListeners();
    }
  }

  /// Remove an entry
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
      await prefs.setString('periodEntries', entriesJson);
    } catch (e) {
      debugPrint('Error saving period entries: $e');
    }
  }
}
