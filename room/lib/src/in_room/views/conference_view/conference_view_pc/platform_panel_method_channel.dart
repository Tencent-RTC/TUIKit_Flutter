import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_pc/platform_panel.dart';

class MethodChannelPlatformPanel {
  @visibleForTesting
  final methodChannel = const MethodChannel('platform_panel');

  Future<HostWindowState?> getHostWindowState() async {
    try {
      final raw = await methodChannel.invokeMethod<Map<Object?, Object?>>(
        'getHostWindowState',
      );
      return raw == null ? null : HostWindowState.fromMap(_toStringMap(raw));
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> setHostWindowFrame(Rect frame, Duration duration) async {
    await methodChannel.invokeMethod<void>('setHostWindowFrame', {
      'left': frame.left,
      'top': frame.top,
      'width': frame.width,
      'height': frame.height,
      'durationMs': duration.inMicroseconds / 1000,
    });
  }

  Future<void> maximizeHostWindow() async {
    await methodChannel.invokeMethod<void>('maximizeHostWindow');
  }

  Future<void> restoreHostWindow() async {
    await methodChannel.invokeMethod<void>('restoreHostWindow');
  }

  Map<String, Object?> _toStringMap(Map<Object?, Object?> raw) {
    return {
      for (final entry in raw.entries)
        entry.key.toString(): _decode(entry.value),
    };
  }

  Object? _decode(Object? value) {
    if (value is Map) {
      return _toStringMap(value);
    }
    if (value is List) {
      return [for (final item in value) _decode(item)];
    }
    return value;
  }
}
