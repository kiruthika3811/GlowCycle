import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Event emitted by the native Android/iOS step background sensors & SQLite DB.
class StepSensorReading {
  final String type; // 'sqlite_sync', 'counter', or 'detector'
  final String? dateKey;
  final int value;
  final int activeSeconds;

  const StepSensorReading({
    required this.type,
    this.dateKey,
    required this.value,
    this.activeSeconds = 0,
  });
}

/// Bridges native hardware step sensors, SQLite database, foreground service,
/// battery optimization settings, and network availability.
class StepSensorService {
  static const MethodChannel _channel =
      MethodChannel('com.glowcycle.glow_cycle/sensors');
  static const EventChannel _streamChannel =
      EventChannel('com.glowcycle.glow_cycle/step_stream');

  static Future<bool> isSensorAvailable() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('isStepSensorAvailable') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> getSensorType() async {
    if (kIsWeb) return 'none';
    try {
      return await _channel.invokeMethod<String>('sensorType') ?? 'none';
    } catch (_) {
      return 'none';
    }
  }

  static Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('hasActivityPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('requestActivityPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> startBackgroundTracking() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('startBackgroundTracking') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> stopBackgroundTracking() async {
    if (kIsWeb) return false;
    try {
      return await _channel.invokeMethod<bool>('stopBackgroundTracking') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isBackgroundTrackingRunning() async {
    if (kIsWeb) return false;
    try {
      return await _channel
              .invokeMethod<bool>('isBackgroundTrackingRunning') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isBatteryOptimizationIgnored() async {
    if (kIsWeb) return true;
    try {
      return await _channel
              .invokeMethod<bool>('isBatteryOptimizationIgnored') ??
          true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> openBatteryOptimizationSettings() async {
    if (kIsWeb) return false;
    try {
      return await _channel
              .invokeMethod<bool>('openBatteryOptimizationSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isOnline() async {
    if (kIsWeb) return true;
    try {
      return await _channel.invokeMethod<bool>('isOnline') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setActiveUserId(String userId) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('setActiveUserId', {'userId': userId});
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> getTodaySteps(String userId) async {
    if (kIsWeb) return null;
    try {
      final raw = await _channel
          .invokeMethod<Map>('getTodaySteps', {'userId': userId});
      return raw?.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>?> getStepHistory(
    String userId, {
    int days = 30,
  }) async {
    if (kIsWeb) return null;
    try {
      final raw = await _channel.invokeMethod<List>(
        'getStepHistory',
        {'userId': userId, 'days': days},
      );
      if (raw == null) return null;
      return raw
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getUnsyncedSteps(
      String userId) async {
    if (kIsWeb) return const [];
    try {
      final raw = await _channel
          .invokeMethod<List>('getUnsyncedSteps', {'userId': userId});
      if (raw == null) return const [];
      return raw
          .whereType<Map>()
          .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> markStepsSynced(
      String userId, List<String> dateKeys) async {
    if (kIsWeb || dateKeys.isEmpty) return;
    try {
      await _channel.invokeMethod(
          'markStepsSynced', {'userId': userId, 'dateKeys': dateKeys});
    } catch (_) {}
  }

  static Stream<StepSensorReading> stepStream() {
    if (kIsWeb) return const Stream.empty();
    return _streamChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        final type = (event['type'] ?? 'detector').toString();
        if (type == 'sqlite_sync') {
          return StepSensorReading(
            type: type,
            dateKey: event['dateKey']?.toString(),
            value: (event['steps'] as num?)?.toInt() ?? 0,
            activeSeconds: (event['activeSeconds'] as num?)?.toInt() ?? 0,
          );
        }
        final value = type == 'counter'
            ? ((event['total'] as num?)?.toInt() ?? 0)
            : ((event['delta'] as num?)?.toInt() ?? 1);
        return StepSensorReading(type: type, value: value);
      }
      return const StepSensorReading(type: 'detector', value: 1);
    }).handleError((e) {
      debugPrint('Step stream error: $e');
    });
  }
}
