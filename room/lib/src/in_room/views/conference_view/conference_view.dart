import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_mobile/conference_view_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_pc/conference_view_pc.dart';

class ConferenceView extends StatelessWidget {
  const ConferenceView({
    super.key,
    this.onExited,
    this.microphoneOn,
    this.cameraOn,
  });

  final ValueChanged<RoomExitKind>? onExited;
  final bool? microphoneOn;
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
