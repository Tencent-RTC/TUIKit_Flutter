import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_mobile/conference_view_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_pc/conference_view_pc.dart';

/// The in-room UI, adaptive for desktop and mobile.
///
/// Reads `RoomStore` and `DeviceStore` itself. Render it only while a room
/// session is active; enter and leave the room through `RoomStore`.
class ConferenceView extends StatelessWidget {
  /// Creates the in-room view.
  const ConferenceView({
    super.key,
    this.onExited,
    this.microphoneOn,
    this.cameraOn,
  });

  /// Called when the user leaves the room or the room ends.
  final ValueChanged<RoomExitKind>? onExited;

  /// Whether to open the microphone on entry; `null` leaves it unchanged.
  final bool? microphoneOn;

  /// Whether to open the camera on entry; `null` leaves it unchanged.
  final bool? cameraOn;

  @override
  Widget build(BuildContext context) {
    return RoomKitThemeBinding(
      child: Builder(
        builder: (context) {
          if (RoomKitTheme.of(context).isMobile) {
            return ConferenceViewMobile(
              onExited: onExited,
              microphoneOn: microphoneOn,
              cameraOn: cameraOn,
            );
          } else {
            return ConferenceViewPC(
              onExited: onExited,
              microphoneOn: microphoneOn,
              cameraOn: cameraOn,
            );
          }
        },
      ),
    );
  }
}
