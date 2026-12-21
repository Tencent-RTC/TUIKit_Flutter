import 'package:flutter/services.dart';

/// Physical device orientation of the audience player. [landscape] rotates the
/// device, so Flutter lays out every widget again, including the video widget.
enum PlayerOrientation { portrait, landscape }

/// Applies the physical device orientation. Flutter re-lays out the whole
/// widget tree, including AtomicLiveWidget, panels and like animations.
class LandscapeManager {
  static Future<void> apply(PlayerOrientation orientation) {
    return SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      if (orientation == PlayerOrientation.landscape) ...<DeviceOrientation>[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ] else
        DeviceOrientation.portraitUp,
    ]);
  }
}
