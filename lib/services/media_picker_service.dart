import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges native camera capture and gallery image upload without external plugins.
class MediaPickerService {
  static const MethodChannel _channel =
      MethodChannel('com.glowcycle.glow_cycle/media');

  /// Picks an image from 'camera' or 'gallery' and returns a local JPEG path.
  static Future<String?> pickFoodImage({required String source}) async {
    if (kIsWeb) return null;
    try {
      final path = await _channel.invokeMethod<String>(
        'pickImage',
        {'source': source},
      );
      return path;
    } catch (e) {
      debugPrint('MediaPickerService error ($source): $e');
      rethrow;
    }
  }
}
