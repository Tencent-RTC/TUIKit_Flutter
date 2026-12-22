import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class RoomForegroundService {
  static const _channel = MethodChannel('room_kit/foreground_service');

  static bool get _isSupported =>
      defaultTargetPlatform == TargetPlatform.android;

  static void attach() {
    if (!_isSupported) {
      return;
    }
    final device = DeviceStore.shared.state;
    device.cameraStatus.addListener(_onDeviceStatusChanged);
    device.microphoneStatus.addListener(_onDeviceStatusChanged);
    _onDeviceStatusChanged();
  }

  static void detach() {
    if (!_isSupported) {
      return;
    }
    final device = DeviceStore.shared.state;
    device.cameraStatus.removeListener(_onDeviceStatusChanged);
    device.microphoneStatus.removeListener(_onDeviceStatusChanged);
    unawaited(_channel.invokeMethod<void>('stop'));
  }

  static void _onDeviceStatusChanged() {
    final device = DeviceStore.shared.state;
    final isCapturing =
        device.cameraStatus.value == DeviceStatus.on ||
        device.microphoneStatus.value == DeviceStatus.on;
    if (isCapturing) {
      unawaited(_channel.invokeMethod<void>('start'));
    }
  }
}
