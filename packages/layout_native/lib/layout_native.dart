/// Dart side of the native camera + ArUco plugin.
library;

import 'package:flutter/services.dart';

class LayoutNative {
  LayoutNative._();

  /// Platform view type of the CameraX preview.
  static const String previewViewType = 'layout_native/camera_preview';

  static const MethodChannel _methods = MethodChannel('layout_native/methods');
  static const EventChannel _events = EventChannel('layout_native/frames');

  /// One map per analysed frame (`type: frame`) or error (`type: error`).
  /// Frames only arrive while the preview view is on screen.
  static Stream<Map<Object?, Object?>> events() {
    return _events
        .receiveBroadcastStream()
        .where((e) => e is Map)
        .map((e) => e as Map<Object?, Object?>);
  }

  /// `{openCvLoaded: bool, openCvVersion: String}`.
  static Future<Map<Object?, Object?>> status() async {
    final result = await _methods.invokeMethod<Map<Object?, Object?>>('status');
    return result ?? <Object?, Object?>{};
  }

  /// Stops the camera (e.g. app went to background).
  static Future<void> pause() => _methods.invokeMethod<void>('pause');

  /// Starts the camera again after [pause].
  static Future<void> resume() => _methods.invokeMethod<void>('resume');
}
