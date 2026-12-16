import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'auth_service.dart';

/// Top-level background notification action handler (required by flutter_local_notifications).
@pragma('vm:entry-point')
void onBackgroundNotificationResponse(NotificationResponse response) {
  NotificationService.handleBackgroundAction(response);
}

/// Real notification engine backed by flutter_local_notifications,
/// supporting scheduled daily reminders and interactive water actions.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static final StreamController<String> _waterActionStream =
      StreamController<String>.broadcast();
  static Stream<String> get waterActionStream => _waterActionStream.stream;

  static const String waterActionDrank = 'water_drank';
  static const String waterActionSnooze = 'water_snooze';
  static const String waterActionSkip = 'water_skip';

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      } catch (_) {}

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (resp) {
          final id = resp.actionId ?? '';
          if (id.isNotEmpty) {
            _waterActionStream.add(id);
          }
        },
        onDidReceiveBackgroundNotificationResponse:
            onBackgroundNotificationResponse,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  /// Persist background tap action if user pressed an action while app was closed.
  static Future<void> handleBackgroundAction(
      NotificationResponse response) async {
    final actionId = response.actionId ?? '';
    if (actionId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = await AuthService.getActiveUserId() ?? 'guest';
      await prefs.setString(
        AuthService.scopedKey(uid, 'pending_water_action'),
        actionId,
      );
    } catch (e) {
      debugPrint('Background action persist error: $e');
    }
  }

  static Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    await init();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('Permission request error: $e');
      return false;
    }
  }

  static NotificationDetails _details(String channelId, String channelName) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Glow Cycle personalized wellness reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  static NotificationDetails _interactiveWaterDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'glow_water',
        'Smart Water Reminders',
        channelDescription: 'Interactive hydration reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            waterActionDrank,
            'I Drank Water',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            waterActionSnooze,
            'Remind Me Later',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            waterActionSkip,
            'Skip',
            showsUserInterface: true,
            cancelNotification: true,
          ),
        ],
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  static Future<void> showInstant({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails:
            _details('glow_instant', 'Glow Cycle Notifications'),
      );
    } catch (e) {
      debugPrint('showInstant error: $e');
    }
  }

  /// Show interactive water reminder notification with 3 response actions.
  static Future<void> showInteractiveWaterReminder({
    int id = 200,
    String title = 'Time to Hydrate 💧',
    String body = "Hey! It's time to drink some water. Stay hydrated!",
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _interactiveWaterDetails(),
        payload: 'water_reminder',
      );
    } catch (e) {
      debugPrint('showInteractiveWaterReminder error: $e');
    }
  }

  /// Schedule an interactive water reminder after [delay].
  static Future<void> scheduleWaterAfter({
    required int id,
    required Duration delay,
    String title = 'Time to Hydrate 💧',
    String body = "Hey! It's time to drink some water. Stay hydrated!",
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      final scheduled = tz.TZDateTime.now(tz.local).add(delay);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _interactiveWaterDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('scheduleWaterAfter error: $e');
    }
  }

  static Future<void> scheduleDaily({
    required int id,
    required TimeOfDay time,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        time.hour,
        time.minute,
      );
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails:
            _details('glow_daily', 'Daily Wellness Reminders'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('scheduleDaily error for id=$id: $e');
    }
  }

  static Future<void> schedulePeriodicWater({
    required int id,
    required int intervalHours,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      await _plugin.cancel(id: id);
      await _plugin.periodicallyShowWithDuration(
        id: id,
        title: title,
        body: body,
        repeatDurationInterval: Duration(hours: intervalHours.clamp(1, 6)),
        notificationDetails: _interactiveWaterDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('schedulePeriodicWater error: $e');
    }
  }

  static Future<void> cancel(int id) async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('cancel error: $e');
    }
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAll error: $e');
    }
  }
}
