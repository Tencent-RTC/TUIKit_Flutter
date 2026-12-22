import 'package:flutter/services.dart';

abstract final class ScreenWakeLock {
  static const _channel = MethodChannel('room_kit/screen_wake_lock');

  static Future<void> enable() => _channel.invokeMethod<void>('enable');

  static Future<void> disable() => _channel.invokeMethod<void>('disable');
}
