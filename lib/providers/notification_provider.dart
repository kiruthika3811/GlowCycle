import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'water_provider.dart';

/// Represents a customizable daily notification slot.
class ReminderSetting {
  final String key;
  final int notificationId;
  final String title;
  final String body;
  final String emoji;
  final bool enabled;
  final int hour;
  final int minute;

  const ReminderSetting({
    required this.key,
    required this.notificationId,
    required this.title,
    required this.body,
    required this.emoji,
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  TimeOfDay get time => TimeOfDay(hour: hour, minute: minute);

  ReminderSetting copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    String? title,
    String? body,
  }) =>
      ReminderSetting(
        key: key,
        notificationId: notificationId,
        title: title ?? this.title,
        body: body ?? this.body,
        emoji: emoji,
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'notificationId': notificationId,
        'title': title,
        'body': body,
        'emoji': emoji,
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      };

  factory ReminderSetting.fromJson(Map<String, dynamic> json) =>
      ReminderSetting(
        key: json['key'] ?? '',
        notificationId: json['notificationId'] ?? 100,
        title: json['title'] ?? '',
        body: json['body'] ?? '',
        emoji: json['emoji'] ?? '🔔',
        enabled: json['enabled'] ?? true,
        hour: json['hour'] ?? 8,
        minute: json['minute'] ?? 0,
      );
}

/// Manages smart customizable notifications, interactive water reminders
/// (I Drank Water / Remind Me Later / Skip), quiet hours, and personal reminders.
class NotificationProvider extends ChangeNotifier {
  String _userId = 'guest';

  bool _waterEnabled = true;
  int _waterIntervalHours = 2;
  int _waterSnoozeMinutes = 15;
  int _quietStartHour = 22; // 10 PM
  int _quietEndHour = 7; // 7 AM
  int _waterRemindersSentToday = 0;
  static const int maxDailyWaterReminders = 8;
  bool _waterPromptPending = true;
  String? _lastWaterFeedback;
  String _languageCode = 'en';

  StreamSubscription<String>? _actionSub;
  WaterProvider? _waterProvider;

  List<ReminderSetting> _reminders = _defaultReminders();
  List<ReminderSetting> _personalReminders = [];

  bool get waterEnabled => _waterEnabled;
  int get waterIntervalHours => _waterIntervalHours;
  int get waterSnoozeMinutes => _waterSnoozeMinutes;
  int get quietStartHour => _quietStartHour;
  int get quietEndHour => _quietEndHour;
  bool get waterPromptPending => _waterPromptPending;
  String? get lastWaterFeedback => _lastWaterFeedback;
  List<ReminderSetting> get reminders => List.unmodifiable(_reminders);
  List<ReminderSetting> get personalReminders =>
      List.unmodifiable(_personalReminders);

  bool get isInQuietHours {
    final h = DateTime.now().hour;
    if (_quietStartHour > _quietEndHour) {
      return h >= _quietStartHour || h < _quietEndHour;
    }
    return h >= _quietStartHour && h < _quietEndHour;
  }

  static List<ReminderSetting> _defaultReminders() => const [
        ReminderSetting(
          key: 'wakeup',
          notificationId: 101,
          title: 'Good Morning! 🌅',
          body: 'Start your day with warm water and check today\'s Wellness Plan.',
          emoji: '🌅',
          enabled: true,
          hour: 7,
          minute: 0,
        ),
        ReminderSetting(
          key: 'breakfast',
          notificationId: 102,
          title: 'Breakfast Time 🥣',
          body: 'Fuel your morning with protein and fiber for steady energy.',
          emoji: '🥣',
          enabled: true,
          hour: 8,
          minute: 30,
        ),
        ReminderSetting(
          key: 'exercise',
          notificationId: 103,
          title: 'Exercise & Yoga Time 🧘‍♀️',
          body: '15–20 minutes of gentle movement or walking keeps hormones happy!',
          emoji: '🧘‍♀️',
          enabled: true,
          hour: 7,
          minute: 30,
        ),
        ReminderSetting(
          key: 'lunch',
          notificationId: 104,
          title: 'Lunch Reminder 🍽️',
          body: 'Enjoy a balanced Indian meal with dal, greens, and whole grains.',
          emoji: '🍽️',
          enabled: true,
          hour: 13,
          minute: 0,
        ),
        ReminderSetting(
          key: 'walk',
          notificationId: 105,
          title: 'Walking Break 🚶‍♀️',
          body: 'Take a refreshing 15-minute walk to support digestion and mood.',
          emoji: '🚶‍♀️',
          enabled: false,
          hour: 17,
          minute: 30,
        ),
        ReminderSetting(
          key: 'dinner',
          notificationId: 106,
          title: 'Dinner Reminder 🥗',
          body: 'Keep dinner light and nourishing at least 2 hours before sleep.',
          emoji: '🥗',
          enabled: true,
          hour: 19,
          minute: 30,
        ),
        ReminderSetting(
          key: 'period',
          notificationId: 107,
          title: 'Cycle & Symptom Check-in 🌸',
          body: 'Log your cycle dates, mood, or any symptoms in Glow Cycle.',
          emoji: '🌸',
          enabled: true,
          hour: 9,
          minute: 30,
        ),
        ReminderSetting(
          key: 'wellness',
          notificationId: 108,
          title: 'Daily Wellness Checklist ✨',
          body: 'Review today\'s water, steps, sleep, and self-care wins!',
          emoji: '✨',
          enabled: true,
          hour: 20,
          minute: 30,
        ),
        ReminderSetting(
          key: 'bedtime',
          notificationId: 109,
          title: 'Bedtime Wind-down 🌙',
          body: 'Put screens away and aim for 7–8 hours of restful sleep.',
          emoji: '🌙',
          enabled: true,
          hour: 22,
          minute: 0,
        ),
      ];

  NotificationProvider() {
    _load();
    _actionSub = NotificationService.waterActionStream.listen((actionId) {
      handleWaterAction(actionId);
    });
  }

  void setLanguageCode(String code) {
    if (_languageCode == code) return;
    _languageCode = code;
  }

  String _waterNotifTitle() {
    if (_languageCode == 'ta') return 'தண்ணீர் குடிக்கும் நேரம் 💧';
    if (_languageCode == 'tanglish') return 'Thanni Kudika Time Aachu 💧';
    return 'Time to Hydrate 💧';
  }

  String _waterNotifBody() {
    if (_languageCode == 'ta') {
      return 'சிறிது தண்ணீர் குடித்து உடலை நீரேற்றமாக வைத்திருங்கள்!';
    }
    if (_languageCode == 'tanglish') {
      return 'Hey! Oru glass thanni kudichitu fresh ah irunga!';
    }
    return "Hey! It's time to drink some water. Stay hydrated!";
  }

  void attachWaterProvider(WaterProvider wp) {
    _waterProvider = wp;
    _consumePendingBackgroundAction();
  }

  Future<void> _consumePendingBackgroundAction() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = prefs
          .getString(AuthService.scopedKey(_userId, 'pending_water_action'));
      if (pending != null && pending.isNotEmpty) {
        await prefs
            .remove(AuthService.scopedKey(_userId, 'pending_water_action'));
        await handleWaterAction(pending);
      }
    } catch (_) {}
  }

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _load();
    await _consumePendingBackgroundAction();
  }

  /// Handles "I Drank Water", "Remind Me Later", or "Skip" from notification or UI.
  Future<void> handleWaterAction(String actionId, {int? customMl}) async {
    await NotificationService.cancel(200);
    final wp = _waterProvider;

    if (actionId == NotificationService.waterActionDrank) {
      if (wp != null) {
        await wp.addMl(customMl ?? wp.defaultCupMl);
        if (wp.goalMet) {
          _waterPromptPending = false;
          _lastWaterFeedback =
              'Great job! You\'ve completed your hydration goal today. 💧🎉';
          await NotificationService.cancel(200);
          notifyListeners();
          return;
        }
      }
      _waterPromptPending = false;
      _lastWaterFeedback =
          'Logged! Next gentle reminder in $_waterIntervalHours hour(s).';
      if (_waterEnabled &&
          !isInQuietHours &&
          _waterRemindersSentToday < maxDailyWaterReminders) {
        await NotificationService.scheduleWaterAfter(
          id: 200,
          delay: Duration(hours: _waterIntervalHours),
        );
      }
    } else if (actionId == NotificationService.waterActionSnooze) {
      _waterPromptPending = false;
      _lastWaterFeedback =
          'Snoozed! I\'ll remind you again in $_waterSnoozeMinutes minutes.';
      if (_waterEnabled && !isInQuietHours) {
        await NotificationService.scheduleWaterAfter(
          id: 200,
          delay: Duration(minutes: _waterSnoozeMinutes),
        );
      }
    } else if (actionId == NotificationService.waterActionSkip) {
      _waterPromptPending = false;
      _lastWaterFeedback =
          'Skipped for now — no pressure! Next check-in in $_waterIntervalHours hour(s).';
      if (_waterEnabled &&
          !isInQuietHours &&
          _waterRemindersSentToday < maxDailyWaterReminders) {
        await NotificationService.scheduleWaterAfter(
          id: 200,
          delay: Duration(hours: _waterIntervalHours),
        );
      }
    }
    notifyListeners();
  }

  Future<void> sendInteractiveWaterCheckIn() async {
    if (_waterProvider?.goalMet == true) {
      _lastWaterFeedback =
          'Great job! You\'ve completed your hydration goal today. 💧🎉';
      notifyListeners();
      return;
    }
    if (isInQuietHours) {
      _lastWaterFeedback =
          'Quiet hours active ($_quietStartHour:00 – $_quietEndHour:00). Reminders paused.';
      notifyListeners();
      return;
    }
    if (_waterRemindersSentToday >= maxDailyWaterReminders) {
      _lastWaterFeedback =
          'Daily reminder limit reached to avoid disturbing you.';
      notifyListeners();
      return;
    }
    _waterRemindersSentToday++;
    _waterPromptPending = true;
    await NotificationService.requestPermissions();
    await NotificationService.showInteractiveWaterReminder(
      title: _waterNotifTitle(),
      body: _waterNotifBody(),
    );
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _waterEnabled = prefs.getBool(
              AuthService.scopedKey(_userId, 'notif_water_enabled')) ??
          true;
      _waterIntervalHours = prefs.getInt(
              AuthService.scopedKey(_userId, 'notif_water_interval')) ??
          2;
      _waterSnoozeMinutes = prefs.getInt(
              AuthService.scopedKey(_userId, 'notif_water_snooze')) ??
          15;
      _quietStartHour = prefs.getInt(
              AuthService.scopedKey(_userId, 'notif_quiet_start')) ??
          22;
      _quietEndHour =
          prefs.getInt(AuthService.scopedKey(_userId, 'notif_quiet_end')) ?? 7;

      final raw = prefs.getString(
          AuthService.scopedKey(_userId, 'notif_daily_reminders'));
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _reminders = list
            .map((e) => ReminderSetting.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _reminders = _defaultReminders();
      }

      final rawPersonal = prefs.getString(
          AuthService.scopedKey(_userId, 'notif_personal_reminders'));
      if (rawPersonal != null) {
        final list = jsonDecode(rawPersonal) as List<dynamic>;
        _personalReminders = list
            .map((e) => ReminderSetting.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _personalReminders = [];
      }
    } catch (e) {
      debugPrint('Error loading NotificationProvider: $e');
    } finally {
      notifyListeners();
    }
  }

  Future<void> _saveAndSchedule() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(
          AuthService.scopedKey(_userId, 'notif_water_enabled'), _waterEnabled);
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'notif_water_interval'),
          _waterIntervalHours);
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'notif_water_snooze'),
          _waterSnoozeMinutes);
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'notif_quiet_start'), _quietStartHour);
      await prefs.setInt(
          AuthService.scopedKey(_userId, 'notif_quiet_end'), _quietEndHour);
      await prefs.setString(
        AuthService.scopedKey(_userId, 'notif_daily_reminders'),
        jsonEncode(_reminders.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        AuthService.scopedKey(_userId, 'notif_personal_reminders'),
        jsonEncode(_personalReminders.map((e) => e.toJson()).toList()),
      );

      await syncAllNotifications();
    } catch (e) {
      debugPrint('Error saving notification settings: $e');
    }
  }

  Future<void> syncAllNotifications() async {
    await NotificationService.requestPermissions();
    if (_waterEnabled && !(_waterProvider?.goalMet ?? false) && !isInQuietHours) {
      await NotificationService.schedulePeriodicWater(
        id: 200,
        intervalHours: _waterIntervalHours,
        title: _waterNotifTitle(),
        body: _waterNotifBody(),
      );
    } else {
      await NotificationService.cancel(200);
    }

    for (final r in _reminders) {
      if (r.enabled) {
        await NotificationService.scheduleDaily(
          id: r.notificationId,
          time: r.time,
          title: r.title,
          body: r.body,
        );
      } else {
        await NotificationService.cancel(r.notificationId);
      }
    }

    for (final r in _personalReminders) {
      if (r.enabled) {
        await NotificationService.scheduleDaily(
          id: r.notificationId,
          time: r.time,
          title: r.title,
          body: r.body,
        );
      } else {
        await NotificationService.cancel(r.notificationId);
      }
    }
  }

  Future<void> setWaterReminder({
    bool? enabled,
    int? intervalHours,
    int? snoozeMinutes,
    int? quietStart,
    int? quietEnd,
  }) async {
    if (enabled != null) _waterEnabled = enabled;
    if (intervalHours != null) _waterIntervalHours = intervalHours.clamp(1, 6);
    if (snoozeMinutes != null) _waterSnoozeMinutes = snoozeMinutes.clamp(5, 60);
    if (quietStart != null) _quietStartHour = quietStart.clamp(0, 23);
    if (quietEnd != null) _quietEndHour = quietEnd.clamp(0, 23);
    notifyListeners();
    await _saveAndSchedule();
  }

  Future<void> updateReminder(String key,
      {bool? enabled, TimeOfDay? time}) async {
    final idx = _reminders.indexWhere((r) => r.key == key);
    if (idx == -1) return;
    _reminders[idx] = _reminders[idx].copyWith(
      enabled: enabled,
      hour: time?.hour,
      minute: time?.minute,
    );
    notifyListeners();
    await _saveAndSchedule();
  }

  Future<void> addPersonalReminder({
    required String title,
    required TimeOfDay time,
  }) async {
    final id = 300 +
        (_personalReminders.length % 500) +
        DateTime.now().millisecond % 50;
    _personalReminders.add(ReminderSetting(
      key: 'personal_${DateTime.now().millisecondsSinceEpoch}',
      notificationId: id,
      title: title,
      body: 'Glow Cycle personal wellness reminder 💜',
      emoji: '⏰',
      enabled: true,
      hour: time.hour,
      minute: time.minute,
    ));
    notifyListeners();
    await _saveAndSchedule();
  }

  Future<void> togglePersonalReminder(int index, bool enabled) async {
    if (index < 0 || index >= _personalReminders.length) return;
    _personalReminders[index] =
        _personalReminders[index].copyWith(enabled: enabled);
    notifyListeners();
    await _saveAndSchedule();
  }

  Future<void> removePersonalReminder(int index) async {
    if (index < 0 || index >= _personalReminders.length) return;
    final id = _personalReminders[index].notificationId;
    _personalReminders.removeAt(index);
    await NotificationService.cancel(id);
    notifyListeners();
    await _saveAndSchedule();
  }

  Future<void> sendTestNotification() async {
    await NotificationService.requestPermissions();
    await NotificationService.showInteractiveWaterReminder(
      id: 200,
      title: 'Hey! Time to Hydrate 💧',
      body: "Hey! It's time to drink some water. Stay hydrated!",
    );
  }

  @override
  void dispose() {
    _actionSub?.cancel();
    super.dispose();
  }
}
