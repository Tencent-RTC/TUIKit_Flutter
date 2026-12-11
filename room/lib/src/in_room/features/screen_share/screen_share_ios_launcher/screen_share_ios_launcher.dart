import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class ScreenShareIOSLauncher {
  static const _method = MethodChannel('room_kit/screen_share');
  static const _events = EventChannel('room_kit/screen_share_state');

  static StreamSubscription<dynamic>? _subscription;

  static void attach() {
    if (defaultTargetPlatform != TargetPlatform.iOS || _subscription != null) {
      return;
    }
    _subscription = _events.receiveBroadcastStream().listen(_onCaptureChanged);
  }

  static void detach() {
    _subscription?.cancel();
    _subscription = null;
  }

  static void _onCaptureChanged(dynamic isCaptured) {
    if (isCaptured == true) {
      ScreenShareStore.shared.startScreenShare();
    } else {
      ScreenShareStore.shared.stopScreenShare();
    }
  }

  static Future<void> start() async {
    await _method.invokeMethod<bool>('launchBroadcastPicker');
  }
}
