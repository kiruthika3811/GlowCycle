import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/health_data.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Provider for managing period/menstrual cycle tracking.
/// Supports start & end dates, symptoms, calendar markers, irregular cycles,
/// and uncertain ovulation/fertile window estimates.
class PeriodProvider extends ChangeNotifier {
  String _userId = 'guest';
  List<PeriodEntry> _entries = [];
  bool _isLoading = true;
  bool _profileMarksIrregular = false;
  int _loadEpoch = 0;

  List<PeriodEntry> get entries => List.unmodifiable(_entries);
  bool get isLoading => _isLoading;
  PeriodEntry? get latestEntry => _entries.isNotEmpty ? _entries.first : null;

  PeriodProvider() {
    _loadEntries();
  }

  Future<void> bindUser(String uid, {UserProfile? profile}) async {
    _profileMarksIrregular = profile?.isCycleIrregular ?? false;
    if (_userId == uid) {
      notifyListeners();
      return;
    }
    _userId = uid;
    await _loadEntries();
  }

  void syncProfile(UserProfile? profile) {
    final next = profile?.isCycleIrregular ?? false;
    if (next != _profileMarksIrregular) {
      _profileMarksIrregular = next;
      notifyListeners();
    }
  }

  /// Individual observed cycle lengths (newest -> oldest)
  List<int> get observedCycleLengths {
    if (_entries.length < 2) return [];
    final lengths = <int>[];
    for (int i = 0; i < _entries.length - 1; i++) {
      final diff =
          _entries[i].startDate.difference(_entries[i + 1].startDate).inDays;
      if (diff > 10 && diff < 90) {
        lengths.add(diff);
      }
    }
    return lengths;
  }

  /// Average cycle length based on logged entries
  int get averageCycleLength {
    final lengths = observedCycleLengths;
    if (lengths.isEmpty) {
      return _entries.isNotEmpty ? _entries.first.cycleLength : 28;
    }
    final total = lengths.fold<int>(0, (s, v) => s + v);
    return (total / lengths.length).round().clamp(21, 45);
  }

  /// Detect whether user's cycles are irregular (from profile or >7 day variation)
  bool get isIrregular {
    if (_profileMarksIrregular) return true;
    final lengths = observedCycleLengths;
    if (lengths.any((l) => l < 21 || l > 35)) return true;
    if (lengths.length >= 2) {
      final minLen = lengths.reduce((a, b) => a < b ? a : b);
      final maxLen = lengths.reduce((a, b) => a > b ? a : b);
      if (maxLen - minLen > 7) return true;
    }
    return false;
  }

  /// Whether today falls within any logged period start..end range
  bool get isCurrentlyOnPeriod {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return isPeriodDay(today);
  }

  bool isPeriodDay(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    for (final entry in _entries) {
      final start = DateTime(
          entry.startDate.year, entry.startDate.month, entry.startDate.day);
      final end = DateTime(entry.effectiveEndDate.year,
          entry.effectiveEndDate.month, entry.effectiveEndDate.day);
      if (!d.isBefore(start) && !d.isAfter(end)) return true;
    }
    return false;
  }

  /// Predicted next period date (null if no logs; for irregular cycles, use predictedRange)
  DateTime? get predictedNextPeriod {
    if (_entries.isEmpty) return null;
    return _entries.first.startDate.add(Duration(days: averageCycleLength));
  }

  /// Predicted window [earliest, latest] — wider for irregular cycles
  List<DateTime>? get predictedPeriodWindow {
    if (_entries.isEmpty) return null;
    final base = predictedNextPeriod!;
    final margin = isIrregular ? 7 : 2;
    return [
      base.subtract(Duration(days: margin)),
      base.add(Duration(days: margin)),
    ];
  }

  bool isPredictedPeriodDay(DateTime day) {
    if (_entries.isEmpty) return false;
    final d = DateTime(day.year, day.month, day.day);
    final next = predictedNextPeriod!;
    final start = DateTime(next.year, next.month, next.day);
    final end = start.add(const Duration(days: 4));
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// Estimated ovulation day (only provided when cycles are NOT irregular)
  DateTime? get estimatedOvulationDate {
    if (_entries.isEmpty || isIrregular) return null;
    return _entries.first.startDate
        .add(Duration(days: (averageCycleLength - 14).clamp(7, 30)));
  }

  /// Estimated fertile window [start, end] (only when cycles are NOT irregular)
  List<DateTime>? get estimatedFertileWindow {
    final ov = estimatedOvulationDate;
    if (ov == null) return null;
    return [
      ov.subtract(const Duration(days: 5)),
      ov.add(const Duration(days: 1)),
    ];
  }

  bool isFertileWindowDay(DateTime day) {
    final win = estimatedFertileWindow;
    if (win == null) return false;
    final d = DateTime(day.year, day.month, day.day);
    final s = DateTime(win[0].year, win[0].month, win[0].day);
    final e = DateTime(win[1].year, win[1].month, win[1].day);
    return !d.isBefore(s) && !d.isAfter(e);
  }

  /// Current day of cycle (1-based)
  int? get currentCycleDay {
    if (_entries.isEmpty) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final latest = DateTime(_entries.first.startDate.year,
        _entries.first.startDate.month, _entries.first.startDate.day);
    final diff = today.difference(latest).inDays + 1;
    return diff > 0 ? diff : null;
  }

  /// Days until next predicted period
  int? get daysUntilNext {
    if (predictedNextPeriod == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final next = DateTime(predictedNextPeriod!.year,
        predictedNextPeriod!.month, predictedNextPeriod!.day);
    return next.difference(today).inDays;
  }

  bool get isPeriodLate {
    if (daysUntilNext == null) return false;
    return daysUntilNext! < -5;
  }

  /// Friendly, honest status message (respects irregular cycle uncertainty)
  String get statusMessage {
    if (_entries.isEmpty) {
      return 'Log your period start date to begin tracking your cycle 📅';
    }
    if (isCurrentlyOnPeriod) {
      return 'You are currently in your period phase. Stay hydrated, rest well, and choose gentle movement 🌸';
    }
    if (isIrregular) {
      return 'Your cycle patterns vary, so predictions show an approximate range only. Keep logging symptoms to spot your personal patterns 💜';
    }
    final days = daysUntilNext;
    if (days == null) return 'Keep logging to get cycle insights! 📝';
    if (days > 7) return 'Your next period is estimated in about $days days 🌸';
    if (days > 0) return 'Your period may start in about $days days. Take care! 💕';
    if (days == 0) return 'Your period is estimated around today. Be gentle with yourself 🌷';
    if (days > -5) {
      return 'Your period is ${-days} days past the estimate — normal cycles can shift by a few days 🤗';
    }
    return 'Your cycle is delayed compared to past logs. Consider logging symptoms and checking in with a doctor if concerned 💜';
  }

  Future<void> _loadEntries() async {
    final epoch = ++_loadEpoch;
    _isLoading = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final entriesJson =
          prefs.getString(AuthService.scopedKey(_userId, 'periodEntries'));
      if (epoch != _loadEpoch) return;
      if (entriesJson != null) {
        final List<dynamic> decoded = jsonDecode(entriesJson);
        _entries = decoded.map((e) => PeriodEntry.fromJson(e)).toList();
        _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
      } else {
        _entries = [];
      }
    } catch (e) {
      debugPrint('Error loading period entries: $e');
      if (epoch == _loadEpoch) _entries = [];
    } finally {
      if (epoch == _loadEpoch) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> addEntry(PeriodEntry entry) async {
    _loadEpoch++;
    _entries.insert(0, entry);
    _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
    await _saveEntries();
    notifyListeners();
  }

  Future<void> updateEntry(int index, PeriodEntry entry) async {
    if (index >= 0 && index < _entries.length) {
      _loadEpoch++;
      _entries[index] = entry;
      _entries.sort((a, b) => b.startDate.compareTo(a.startDate));
      await _saveEntries();
      notifyListeners();
    }
  }

  Future<void> removeEntry(int index) async {
    if (index >= 0 && index < _entries.length) {
      _loadEpoch++;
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
        AuthService.scopedKey(_userId, 'periodEntries'),
        entriesJson,
      );
    } catch (e) {
      debugPrint('Error saving period entries: $e');
    }
  }
}
