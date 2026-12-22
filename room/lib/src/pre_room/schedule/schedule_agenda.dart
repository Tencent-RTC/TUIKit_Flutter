import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_mobile/scheduled_list_mobile.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_pc/scheduled_list_pc.dart';

class ScheduleAgenda extends StatefulWidget {
  const ScheduleAgenda({super.key, required this.onJoin});

  final ValueChanged<String> onJoin;

  @override
  State<ScheduleAgenda> createState() => _AgendaState();
}

class _AgendaState extends State<ScheduleAgenda> {
  final _rooms = RoomStore.shared.state.scheduledRoomList;
  bool _loading = true;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
    unawaited(_load());
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = RoomKitTheme.of(context).isMobile;
    return ValueListenableBuilder<List<RoomInfo>>(
      valueListenable: _rooms,
      builder: (context, value, _) {
        final now = DateTime.now();
        final today = now.dayOnly;
        final rooms = [
          for (final room in value)
            if (ScheduleTime.contains(room.localStartTime, now) &&
                !room.isOverAt(now))
              room,
        ]..sort((a, b) => a.scheduledStartTime.compareTo(b.scheduledStartTime));
        final self = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
        return mobile
            ? ScheduledListMobile(
                rooms: rooms,
                loading: _loading,
                selfUserID: self,
                onJoin: widget.onJoin,
              )
            : ScheduledListPC(
                rooms: rooms,
                today: today,
                now: now,
                loading: _loading,
                selfUserID: self,
                onJoin: widget.onJoin,
              );
      },
    );
  }

  Future<void> _load() async {
    String? cursor;
    final seen = <String>{};
    try {
      do {
        final result = await RoomStore.shared.getScheduledRoomList(cursor);
        if (!mounted) return;
        if (!result.isSuccess) {
          RoomError.showToast(context, result);
          break;
        }
        cursor = result.cursor;
      } while (cursor != null && cursor.isNotEmpty && seen.add(cursor));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
