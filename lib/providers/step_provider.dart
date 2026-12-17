import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_keys.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/step_sensor_service.dart';

/// User-scoped 24/7 Offline Background Step Counter provider.
/// Backed by native Android SQLite + Foreground Health Service (and iOS CoreMotion),
/// with automatic midnight rollover, reboot recovery, milestone alerts, and offline-first sync.
class StepProvider extends ChangeNotifier with WidgetsBindingObserver {
  String _userId = 'guest';
  UserProfile? _profile;

  int _todaySteps = 0;
  int _goalSteps = 8000;
  double _todayMinutes = 0;
  int? _lastRawCounter;
  String _lastCounterDateKey = '';

  bool _sensorAvailable = false;
  bool _hasPermission = false;
  bool _backgroundRunning = false;
  bool _batteryOptimizationIgnored = true;
  bool _isOnline = false;
  int _unsyncedDaysCount = 0;
  String _sensorType = 'none';
  bool _listening = false;
  String _languageCode = 'en';
  StreamSubscription<StepSensorReading>? _sub;

  final Set<int> _notifiedMilestones = {};
  final Map<String, int> _historyByDateKey = {};
  final Map<String, double> _minutesByDateKey = {};
  int _loadEpoch = 0;

  int get todaySteps => _todaySteps;
  int get goalSteps => _goalSteps;
  int get walkingMinutes => _todayMinutes.round();
  bool get sensorAvailable => _sensorAvailable;
  bool get hasPermission => _hasPermission;
  bool get backgroundRunning => _backgroundRunning;
  bool get batteryOptimizationIgnored => _batteryOptimizationIgnored;
  bool get isOnline => _isOnline;
  int get unsyncedDaysCount => _unsyncedDaysCount;
  String get sensorType => _sensorType;
  bool get isListening => _listening;

  double get progress =>
      _goalSteps > 0 ? (_todaySteps / _goalSteps).clamp(0.0, 1.0) : 0.0;

  int get progressPercent => (progress * 100).round().clamp(0, 100);

  double get _strideMeters {
    final h = _profile?.height;
    if (h != null && h > 100 && h < 230) {
      return (h * 0.415) / 100.0;
    }
    return 0.70;
  }

  double get distanceKm => (_todaySteps * _strideMeters) / 1000.0;

  /// MET-based estimated calories burned using weight, height, age, duration & intensity
  double get estimatedCaloriesKcal {
    if (_todaySteps <= 0) return 0;
    final weightKg = (_profile?.weight != null && _profile!.weight! > 25)
        ? _profile!.weight!
        : 58.0;
    final age = _profile?.age ?? 25;
    final activity = _profile?.activityLevel ?? 'Low';
    final effectiveMinutes =
        _todayMinutes > 0 ? _todayMinutes : (_todaySteps / 105.0);

    double met = 3.5;
    if (activity == 'High') met = 3.8;
    if (activity == 'Low') met = 3.3;
    if (age > 45) met -= 0.15;

    final kcal = (met * 3.5 * weightKg / 200.0) * effectiveMinutes;
    return kcal < 0 ? 0 : kcal;
  }

  StepProvider() {
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshFromDatabase();
    }
  }

  Future<void> bindUser(String uid, {UserProfile? profile}) async {
    _profile = profile;
    await StepSensorService.setActiveUserId(uid);
    if (_userId == uid) {
      await refreshFromDatabase();
      return;
    }
    _userId = uid;
    await _loadData();
    await initSensors();
  }

  void setLanguageCode(String code) {
    _languageCode = code;
  }

  void syncProfile(UserProfile? profile) {
    _profile = profile;
    notifyListeners();
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadData() async {
    final epoch = ++_loadEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (epoch != _loadEpoch) return;

      final now = DateTime.now();
      final todayKey = _dateKey(now);

      _goalSteps =
          prefs.getInt(AuthService.scopedKey(_userId, 'step_goal')) ?? 8000;
      _lastRawCounter = prefs
          .getInt(AuthService.scopedKey(_userId, 'step_last_raw_counter'));
      _lastCounterDateKey = prefs.getString(
              AuthService.scopedKey(_userId, 'step_last_counter_date')) ??
          todayKey;

      final ms = prefs.getStringList(
              AuthService.scopedKey(_userId, 'step_milestones_$todayKey')) ??
          [];
      _notifiedMilestones
        ..clear()
        ..addAll(ms.map((e) => int.tryParse(e) ?? 0).where((e) => e > 0));

      // Prefer native SQLite rows if available, otherwise fallback to SharedPreferences
      final nativeHistory =
          await StepSensorService.getStepHistory(_userId, days: 30);
      if (epoch != _loadEpoch) return;

      _historyByDateKey.clear();
      _minutesByDateKey.clear();

      if (nativeHistory != null) {
        for (final row in nativeHistory) {
          final dk = (row['dateKey'] ?? '').toString();
          final steps = (row['steps'] as num?)?.toInt() ?? 0;
          final sec = (row['activeSeconds'] as num?)?.toInt() ?? 0;
          if (dk.isNotEmpty) {
            _historyByDateKey[dk] = steps;
            _minutesByDateKey[dk] = sec / 60.0;
          }
        }
        final todayNative = await StepSensorService.getTodaySteps(_userId);
        if (todayNative != null) {
          _todaySteps = (todayNative['steps'] as num?)?.toInt() ?? 0;
          _todayMinutes =
              ((todayNative['activeSeconds'] as num?)?.toInt() ?? 0) / 60.0;
          _historyByDateKey[todayKey] = _todaySteps;
          _minutesByDateKey[todayKey] = _todayMinutes;
        } else {
          _todaySteps = _historyByDateKey[todayKey] ?? 0;
          _todayMinutes = _minutesByDateKey[todayKey] ?? 0;
        }
      } else {
        _todaySteps =
            prefs.getInt(AuthService.scopedKey(_userId, 'steps_$todayKey')) ??
                0;
        _todayMinutes = prefs.getDouble(
                AuthService.scopedKey(_userId, 'walk_mins_$todayKey')) ??
            (_todaySteps / 105.0);
        for (int i = 0; i < 30; i++) {
          final d = now.subtract(Duration(days: i));
          final dk = _dateKey(d);
          _historyByDateKey[dk] =
              prefs.getInt(AuthService.scopedKey(_userId, 'steps_$dk')) ?? 0;
          _minutesByDateKey[dk] = prefs.getDouble(
                  AuthService.scopedKey(_userId, 'walk_mins_$dk')) ??
              0.0;
        }
      }
    } catch (e) {
      debugPrint('Error loading step data: $e');
    } finally {
      if (epoch == _loadEpoch) notifyListeners();
    }
  }

  /// Refreshes today's steps and history from native SQLite (e.g. after screen unlock).
  Future<void> refreshFromDatabase() async {
    final todayKey = _dateKey(DateTime.now());
    if (_lastCounterDateKey != todayKey) {
      _notifiedMilestones.clear();
      _lastCounterDateKey = todayKey;
    }

    _sensorAvailable = await StepSensorService.isSensorAvailable();
    _sensorType = await StepSensorService.getSensorType();
    _hasPermission = await StepSensorService.hasPermission();
    _backgroundRunning = await StepSensorService.isBackgroundTrackingRunning();
    _batteryOptimizationIgnored =
        await StepSensorService.isBatteryOptimizationIgnored();
    _isOnline = await StepSensorService.isOnline();

    final nativeToday = await StepSensorService.getTodaySteps(_userId);
    if (nativeToday != null) {
      _todaySteps = (nativeToday['steps'] as num?)?.toInt() ?? 0;
      _todayMinutes =
          ((nativeToday['activeSeconds'] as num?)?.toInt() ?? 0) / 60.0;
      _historyByDateKey[todayKey] = _todaySteps;
      _minutesByDateKey[todayKey] = _todayMinutes;
      await _checkMilestones();
    }

    final nativeHistory =
        await StepSensorService.getStepHistory(_userId, days: 30);
    if (nativeHistory != null) {
      for (final row in nativeHistory) {
        final dk = (row['dateKey'] ?? '').toString();
        final steps = (row['steps'] as num?)?.toInt() ?? 0;
        final sec = (row['activeSeconds'] as num?)?.toInt() ?? 0;
        if (dk.isNotEmpty) {
          _historyByDateKey[dk] = steps;
          _minutesByDateKey[dk] = sec / 60.0;
        }
      }
    }

    await syncPendingStepsIfOnline();
    notifyListeners();
  }

  Future<void> initSensors() async {
    _sensorAvailable = await StepSensorService.isSensorAvailable();
    _sensorType = await StepSensorService.getSensorType();
    _hasPermission = await StepSensorService.hasPermission();
    _batteryOptimizationIgnored =
        await StepSensorService.isBatteryOptimizationIgnored();
    _isOnline = await StepSensorService.isOnline();

    if (_sensorAvailable && _hasPermission) {
      _backgroundRunning = await StepSensorService.startBackgroundTracking();
      if (!_listening) _startListening();
    }
    await refreshFromDatabase();
  }

  Future<bool> requestPermissionAndStart() async {
    final granted = await StepSensorService.requestPermission();
    _hasPermission = granted;
    _sensorAvailable = await StepSensorService.isSensorAvailable();
    _sensorType = await StepSensorService.getSensorType();
    if (granted && _sensorAvailable) {
      _backgroundRunning = await StepSensorService.startBackgroundTracking();
      if (!_listening) _startListening();
    }
    notifyListeners();
    return granted;
  }

  Future<void> openBatterySettings() async {
    await StepSensorService.openBatteryOptimizationSettings();
  }

  void _startListening() {
    _sub?.cancel();
    _listening = true;
    _sub = StepSensorService.stepStream().listen((reading) async {
      if (reading.type == 'sqlite_sync') {
        final todayKey = _dateKey(DateTime.now());
        if (reading.dateKey != null && reading.dateKey != todayKey) {
          // Date rolled over at midnight while open
          _historyByDateKey[reading.dateKey!] = reading.value;
          _todaySteps = 0;
          _todayMinutes = 0;
          _notifiedMilestones.clear();
          _lastCounterDateKey = todayKey;
        } else {
          _todaySteps = reading.value;
          _todayMinutes = reading.activeSeconds / 60.0;
          _historyByDateKey[todayKey] = _todaySteps;
          _minutesByDateKey[todayKey] = _todayMinutes;
        }
        await _checkMilestones();
        notifyListeners();
      } else if (reading.type == 'counter') {
        await handleCounterReading(reading.value);
      } else {
        await addSteps(reading.value);
      }
    });
  }

  /// Processes cumulative hardware TYPE_STEP_COUNTER reading safely
  /// (handles date rollover and device reboots, preventing double-counting).
  Future<void> handleCounterReading(int rawTotal) async {
    final todayKey = _dateKey(DateTime.now());
    int delta = 0;

    if (_lastCounterDateKey != todayKey) {
      _todaySteps = 0;
      _todayMinutes = 0;
      _notifiedMilestones.clear();
      _lastCounterDateKey = todayKey;
      _lastRawCounter = rawTotal;
    } else if (_lastRawCounter == null) {
      _lastRawCounter = rawTotal;
    } else if (rawTotal >= _lastRawCounter!) {
      delta = rawTotal - _lastRawCounter!;
      _lastRawCounter = rawTotal;
    } else {
      delta = rawTotal;
      _lastRawCounter = rawTotal;
    }

    if (delta > 0) {
      await _applyStepDelta(delta);
    } else {
      await _saveFallbackState();
      notifyListeners();
    }
  }

  Future<void> addSteps(int delta, {int? extraMinutes}) async {
    if (delta <= 0) return;
    final todayKey = _dateKey(DateTime.now());
    if (_lastCounterDateKey != todayKey) {
      _todaySteps = 0;
      _todayMinutes = 0;
      _notifiedMilestones.clear();
      _lastCounterDateKey = todayKey;
    }
    await _applyStepDelta(delta, extraMinutes: extraMinutes);
  }

  Future<void> _applyStepDelta(int delta, {int? extraMinutes}) async {
    _loadEpoch++;
    _todaySteps += delta;
    _todayMinutes += extraMinutes ?? (delta / 105.0);
    await _saveFallbackState();
    await _checkMilestones();
    notifyListeners();
  }

  /// Idempotent cloud sync for offline SQLite step records when online.
  /// Prevents duplicates by keying records on (userId, dateKey).
  Future<void> syncPendingStepsIfOnline() async {
    final unsynced = await StepSensorService.getUnsyncedSteps(_userId);
    _unsyncedDaysCount = unsynced.length;
    if (unsynced.isEmpty) return;

    _isOnline = await StepSensorService.isOnline();
    final backend = ApiKeys.backendBaseUrl.trim();
    if (!_isOnline || backend.isEmpty) return;

    try {
      final resp = await http
          .post(
            Uri.parse('$backend/steps/sync'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'userId': _userId,
              'records': unsynced,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final syncedKeys =
            unsynced.map((e) => (e['dateKey'] ?? '').toString()).toList();
        await StepSensorService.markStepsSynced(_userId, syncedKeys);
        _unsyncedDaysCount = 0;
      }
    } catch (e) {
      debugPrint('Offline-safe step sync deferred: $e');
    }
  }

  Future<void> _checkMilestones() async {
    if (_goalSteps <= 0) return;
    final pct = (_todaySteps / _goalSteps) * 100;
    final todayKey = _dateKey(DateTime.now());

    for (final m in [25, 50, 75, 100]) {
      if (pct >= m && !_notifiedMilestones.contains(m)) {
        _notifiedMilestones.add(m);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(
          AuthService.scopedKey(_userId, 'step_milestones_$todayKey'),
          _notifiedMilestones.map((e) => e.toString()).toList(),
        );
        String title;
        String body;
        if (_languageCode == 'ta') {
          title = m == 100
              ? 'நடை இலக்கு முடிந்தது! 🎉'
              : '$m% நடை இலக்கு எட்டப்பட்டது! 🚶‍♀️';
          body = m == 100
              ? 'சிறப்பு! இன்று $_todaySteps அடிகள் (${distanceKm.toStringAsFixed(2)} கி.மீ) நடந்துள்ளீர்கள்.'
              : 'இன்று $_todaySteps / $_goalSteps அடிகள் நடந்துள்ளீர்கள். தொடருங்கள்!';
        } else if (_languageCode == 'tanglish') {
          title = m == 100
              ? 'Walking Goal Mudinjathu! 🎉'
              : '$m% Walking Goal Reached! 🚶‍♀️';
          body = m == 100
              ? 'Super! Innaiku $_todaySteps steps (${distanceKm.toStringAsFixed(2)} km) nadanthurukeenga.'
              : 'Innaiku $_todaySteps / $_goalSteps steps nadanthurukeenga. Keep going!';
        } else {
          title = m == 100
              ? 'Walking Goal Completed! 🎉'
              : '$m% Walking Goal Reached! 🚶‍♀️';
          body = m == 100
              ? 'Amazing! You hit $_todaySteps steps today (${distanceKm.toStringAsFixed(2)} km).'
              : 'You\'ve walked $_todaySteps of $_goalSteps steps today. Keep going at your own pace!';
        }
        await NotificationService.showInstant(
          id: 500 + m,
          title: title,
          body: body,
        );
      }
    }
  }

  Future<void> setGoal(int steps) async {
    _goalSteps = steps.clamp(1000, 30000);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        AuthService.scopedKey(_userId, 'step_goal'), _goalSteps);
    notifyListeners();
  }

  Future<void> _saveFallbackState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayKey = _dateKey(DateTime.now());
      _historyByDateKey[todayKey] = _todaySteps;
      _minutesByDateKey[todayKey] = _todayMinutes;

      await prefs.setInt(
          AuthService.scopedKey(_userId, 'steps_$todayKey'), _todaySteps);
      await prefs.setDouble(
          AuthService.scopedKey(_userId, 'walk_mins_$todayKey'), _todayMinutes);
      await prefs.setString(
          AuthService.scopedKey(_userId, 'step_last_counter_date'),
          _lastCounterDateKey);
      if (_lastRawCounter != null) {
        await prefs.setInt(
            AuthService.scopedKey(_userId, 'step_last_raw_counter'),
            _lastRawCounter!);
      }
    } catch (e) {
      debugPrint('Error saving step fallback state: $e');
    }
  }

  List<MapEntry<DateTime, int>> getHistoryDays(int days) {
    final now = DateTime.now();
    return List.generate(days, (i) {
      final d = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: days - 1 - i));
      final dk = _dateKey(d);
      final steps =
          (dk == _dateKey(now)) ? _todaySteps : (_historyByDateKey[dk] ?? 0);
      return MapEntry(d, steps);
    });
  }

  int getWeeklyTotalSteps() =>
      getHistoryDays(7).fold<int>(0, (s, e) => s + e.value);

  int getMonthlyTotalSteps() =>
      getHistoryDays(28).fold<int>(0, (s, e) => s + e.value);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }
}
