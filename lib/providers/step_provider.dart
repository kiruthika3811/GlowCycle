import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/step_sensor_service.dart';

/// User-scoped Smart Walking & Step Counter provider.
/// Integrates hardware step counter/detector sensors, prevents double-counting,
/// estimates distance & calories, saves history, and triggers 25/50/75/100% milestones.
class StepProvider extends ChangeNotifier {
  String _userId = 'guest';
  UserProfile? _profile;

  int _todaySteps = 0;
  int _goalSteps = 8000;
  double _todayMinutes = 0;
  int? _lastRawCounter;
  String _lastCounterDateKey = '';
  DateTime? _lastActiveStepTime;

  bool _sensorAvailable = false;
  bool _hasPermission = false;
  String _sensorType = 'none';
  bool _listening = false;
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
  String get sensorType => _sensorType;
  bool get isListening => _listening;

  double get progress =>
      _goalSteps > 0 ? (_todaySteps / _goalSteps).clamp(0.0, 1.0) : 0.0;

  int get progressPercent => (progress * 100).round().clamp(0, 100);

  /// Stride length in meters estimated from user height (cm)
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

    // Gentle MET factor for walking (3.3–3.8 based on user activity intensity & age)
    double met = 3.5;
    if (activity == 'High') met = 3.8;
    if (activity == 'Low') met = 3.3;
    if (age > 45) met -= 0.15;

    final kcal = (met * 3.5 * weightKg / 200.0) * effectiveMinutes;
    return kcal < 0 ? 0 : kcal;
  }

  StepProvider() {
    _loadData();
  }

  Future<void> bindUser(String uid, {UserProfile? profile}) async {
    _profile = profile;
    if (_userId == uid) {
      notifyListeners();
      return;
    }
    _userId = uid;
    await _loadData();
    await initSensors();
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

      _todaySteps =
          prefs.getInt(AuthService.scopedKey(_userId, 'steps_$todayKey')) ?? 0;
      _todayMinutes = prefs.getDouble(
              AuthService.scopedKey(_userId, 'walk_mins_$todayKey')) ??
          (_todaySteps / 105.0);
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

      _historyByDateKey.clear();
      _minutesByDateKey.clear();
      for (int i = 0; i < 30; i++) {
        final d = now.subtract(Duration(days: i));
        final dk = _dateKey(d);
        _historyByDateKey[dk] =
            prefs.getInt(AuthService.scopedKey(_userId, 'steps_$dk')) ?? 0;
        _minutesByDateKey[dk] =
            prefs.getDouble(AuthService.scopedKey(_userId, 'walk_mins_$dk')) ??
                0.0;
      }
    } catch (e) {
      debugPrint('Error loading step data: $e');
    } finally {
      if (epoch == _loadEpoch) notifyListeners();
    }
  }

  Future<void> initSensors() async {
    _sensorAvailable = await StepSensorService.isSensorAvailable();
    _sensorType = await StepSensorService.getSensorType();
    _hasPermission = await StepSensorService.hasPermission();
    if (_sensorAvailable && _hasPermission && !_listening) {
      _startListening();
    }
    notifyListeners();
  }

  Future<bool> requestPermissionAndStart() async {
    final granted = await StepSensorService.requestPermission();
    _hasPermission = granted;
    _sensorAvailable = await StepSensorService.isSensorAvailable();
    _sensorType = await StepSensorService.getSensorType();
    if (granted && _sensorAvailable && !_listening) {
      _startListening();
    }
    notifyListeners();
    return granted;
  }

  void _startListening() {
    _sub?.cancel();
    _listening = true;
    _sub = StepSensorService.stepStream().listen((reading) {
      if (reading.type == 'counter') {
        handleCounterReading(reading.value);
      } else {
        addSteps(reading.value);
      }
    });
  }

  /// Processes cumulative hardware TYPE_STEP_COUNTER reading safely
  /// (handles date rollover and device reboots, preventing double-counting).
  Future<void> handleCounterReading(int rawTotal) async {
    final todayKey = _dateKey(DateTime.now());
    int delta = 0;

    if (_lastCounterDateKey != todayKey) {
      // Midnight rolled over
      _todaySteps = 0;
      _todayMinutes = 0;
      _notifiedMilestones.clear();
      _lastCounterDateKey = todayKey;
      _lastRawCounter = rawTotal;
    } else if (_lastRawCounter == null) {
      // First binding in session: baseline without jumping steps from boot
      _lastRawCounter = rawTotal;
    } else if (rawTotal >= _lastRawCounter!) {
      delta = rawTotal - _lastRawCounter!;
      _lastRawCounter = rawTotal;
    } else {
      // Device rebooted so cumulative hardware counter restarted
      delta = rawTotal;
      _lastRawCounter = rawTotal;
    }

    if (delta > 0) {
      await _applyStepDelta(delta);
    } else {
      await _saveState();
      notifyListeners();
    }
  }

  /// Add step increments (from detector sensor or manual quick test)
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
    final now = DateTime.now();

    if (extraMinutes != null) {
      _todayMinutes += extraMinutes;
    } else if (_lastActiveStepTime != null) {
      final elapsedSec = now.difference(_lastActiveStepTime!).inSeconds;
      if (elapsedSec > 0 && elapsedSec <= 120) {
        _todayMinutes += elapsedSec / 60.0;
      } else {
        _todayMinutes += delta / 105.0;
      }
    } else {
      _todayMinutes += delta / 105.0;
    }
    _lastActiveStepTime = now;

    await _saveState();
    await _checkMilestones();
    notifyListeners();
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
        await NotificationService.showInstant(
          id: 500 + m,
          title: m == 100
              ? 'Walking Goal Completed! 🎉'
              : '$m% Walking Goal Reached! 🚶‍♀️',
          body: m == 100
              ? 'Amazing! You hit $_todaySteps steps today (${distanceKm.toStringAsFixed(2)} km).'
              : 'You\'ve walked $_todaySteps of $_goalSteps steps today. Keep going at your own pace!',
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

  Future<void> _saveState() async {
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
      debugPrint('Error saving step state: $e');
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
    _sub?.cancel();
    super.dispose();
  }
}
