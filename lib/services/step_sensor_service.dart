import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Event emitted by the native Android/iOS step hardware sensors.
class StepSensorReading {
  final String type; // 'counter' or 'detector'
  final int value;

  const StepSensorReading({required this.type, required this.value});
}

/// Bridges native step counter/detector hardware sensors and activity permissions.
class StepSensorService {
  static const MethodChannel _channel =
      MethodChannel('com.glowcycle.glow_cycle/sensors');
  static const EventChannel _streamChannel =
      EventChannel('com.glowcycle.glow_cycle/step_stream');

  static Future<bool> isSensorAvailable() async {
    if (kIsWeb) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isStepSensorAvailable');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> getSensorType() async {
    if (kIsWeb) return 'none';
    try {
      final res = await _channel.invokeMethod<String>('sensorType');
      return res ?? 'none';
    } catch (_) {
      return 'none';
    }
  }

  static Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      final res = await _channel.invokeMethod<bool>('hasActivityPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      final res =
          await _channel.invokeMethod<bool>('requestActivityPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Stream<StepSensorReading> stepStream() {
    if (kIsWeb) return const Stream.empty();
    return _streamChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        final type = (event['type'] ?? 'detector').toString();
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
