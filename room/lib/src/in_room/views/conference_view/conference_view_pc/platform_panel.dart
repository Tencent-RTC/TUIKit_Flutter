import 'dart:ui' show Rect;

import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_pc/platform_panel_method_channel.dart';

class HostWindowState {
  const HostWindowState({
    required this.frame,
    required this.workArea,
    required this.isMaximized,
    required this.isFullScreen,
    required this.isMinimized,
  });

  factory HostWindowState.fromMap(Map<String, Object?> map) {
    Rect readRect(String key) {
      final raw = map[key];
      if (raw is! Map) {
        return Rect.zero;
      }
      double read(String name) => (raw[name] as num?)?.toDouble() ?? 0;
      return Rect.fromLTWH(
        read('left'),
        read('top'),
        read('width'),
        read('height'),
      );
    }

    return HostWindowState(
      frame: readRect('frame'),
      workArea: readRect('workArea'),
      isMaximized: map['isMaximized'] as bool? ?? false,
      isFullScreen: map['isFullScreen'] as bool? ?? false,
      isMinimized: map['isMinimized'] as bool? ?? false,
    );
  }

  final Rect frame;

  final Rect workArea;
  final bool isMaximized;
  final bool isFullScreen;
  final bool isMinimized;
}

class PlatformPanel {
  PlatformPanel._();

  static final MethodChannelPlatformPanel _channel =
      MethodChannelPlatformPanel();

  static Future<HostWindowState?> getHostWindowState() {
    return _channel.getHostWindowState();
  }

  static Future<void> setHostWindowFrame(
    Rect frame, {
    Duration duration = Duration.zero,
  }) {
    return _channel.setHostWindowFrame(frame, duration);
  }

  static Future<void> maximizeHostWindow() {
    return _channel.maximizeHostWindow();
  }

  static Future<void> restoreHostWindow() {
    return _channel.restoreHostWindow();
  }
}
