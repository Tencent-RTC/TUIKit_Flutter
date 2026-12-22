library;

import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_agenda.dart';

/// Scheduled meetings for the coming weeks.
///
/// Reads `RoomStore` and `LoginStore` itself. [onJoin] receives the room ID
/// when the user picks a scheduled meeting to join.
///
/// ```dart
/// ScheduleView(onJoin: joinMeeting)
/// ```
class ScheduleView extends StatelessWidget {
  const ScheduleView({super.key, this.onJoin});

  /// Called with the room ID of the meeting the user chose to join.
  final ValueChanged<String>? onJoin;

  @override
  Widget build(BuildContext context) {
    return RoomKitThemeBinding(child: ScheduleAgenda(onJoin: onJoin ?? (_) {}));
  }
}
