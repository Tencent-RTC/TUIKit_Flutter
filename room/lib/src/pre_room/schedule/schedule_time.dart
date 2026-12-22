import 'package:atomic_x_core/atomicxcore.dart';

import 'package:tencent_conference_uikit/src/base/config/room_kit_config.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

const scheduleWindowWeeks = 4;
const scheduleWindowDays = scheduleWindowWeeks * 7;
const scheduleTopicMaxLength = 25;
const schedulePasswordLength = 6;

const scheduleDurations = <int>[15, 30, 45, 60, 120, 180];

const scheduleTimeZones = <String>[
  'UTC-12:00',
  'UTC-11:00',
  'UTC-10:00',
  'UTC-09:00',
  'UTC-08:00',
  'UTC-07:00',
  'UTC-06:00',
  'UTC-05:00',
  'UTC-04:00',
  'UTC-03:00',
  'UTC-02:00',
  'UTC-01:00',
  'UTC+00:00',
  'UTC+01:00',
  'UTC+02:00',
  'UTC+03:00',
  'UTC+04:00',
  'UTC+05:00',
  'UTC+05:30',
  'UTC+06:00',
  'UTC+07:00',
  'UTC+08:00',
  'UTC+09:00',
  'UTC+10:00',
  'UTC+11:00',
  'UTC+12:00',
];

abstract final class ScheduleTime {
  static bool contains(DateTime start, DateTime now) {
    final today = now.toLocal().dayOnly;
    return !start.isBefore(today) &&
        start.isBefore(today.plusDays(scheduleWindowDays));
  }

  static bool canSubmit(DateTime start, DateTime now, {DateTime? day}) =>
      start.isAfter(now) &&
      contains(start, now) &&
      (day == null || contains(day.dayOnly, now));

  static List<DateTime> days(DateTime now) {
    final today = now.toLocal().dayOnly;
    return List.generate(scheduleWindowDays, today.plusDays);
  }
}

(int, String)? get scheduleAccount {
  final store = LoginStore.shared;
  final state = store.loginState;
  final id = state.loginUserInfo?.userID;
  return state.loginStatus == LoginStatus.logined && id != null && id.isNotEmpty
      ? (store.sdkAppID, id)
      : null;
}

extension RoomInfoTime on RoomInfo {
  DateTime get localStartTime =>
      DateTime.fromMillisecondsSinceEpoch(scheduledStartTime * 1000);

  DateTime get localEndTime =>
      DateTime.fromMillisecondsSinceEpoch(scheduledEndTime * 1000);

  DateTime get startDay => localStartTime.dayOnly;

  int get durationMinutes => localEndTime.difference(localStartTime).inMinutes;

  bool get isRunning => roomStatus == RoomStatus.running;

  bool isOverAt(DateTime now) => !localEndTime.isAfter(now);

  bool isScheduledBy(String userID) =>
      userID.isNotEmpty && roomOwner.userID == userID;

  bool canManageSchedule(String userID, DateTime now) =>
      roomID.isNotEmpty &&
      isScheduledBy(userID) &&
      !isRunning &&
      !isOverAt(now);

  bool get canManageCurrentSchedule {
    final self = scheduleAccount?.$2;
    if (self == null) return false;
    final now = DateTime.now();
    if (!canManageSchedule(self, now)) return false;
    final latest = RoomStore.shared.state.scheduledRoomList.value
        .where((room) => room.roomID == roomID)
        .firstOrNull;
    return latest == null || latest.canManageSchedule(self, now);
  }

  String get startClock => localStartTime.clockText;

  String get clockRange => '$startClock-${localEndTime.clockText}';

  String get formattedRoomID => roomID
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAllMapped(
        RegExp(r'(\d{3})(?=\d)'),
        (match) => '${match.group(1)} ',
      )
      .trim();
}

extension ScheduleDay on DateTime {
  DateTime get dayOnly => DateTime(year, month, day);

  DateTime plusDays(int days) => DateTime(year, month, day + days);

  bool isSameDayAs(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  bool isWithinScheduleWindow(DateTime today) =>
      ScheduleTime.contains(dayOnly, today);

  String get clockText =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';

  String weekdayLabel(AppLocalizations l10n) => switch (weekday) {
    DateTime.monday => l10n.calendarMon,
    DateTime.tuesday => l10n.calendarTue,
    DateTime.wednesday => l10n.calendarWed,
    DateTime.thursday => l10n.calendarThu,
    DateTime.friday => l10n.calendarFri,
    DateTime.saturday => l10n.calendarSat,
    _ => l10n.calendarSun,
  };

  String dateWithWeekday(AppLocalizations l10n) =>
      l10n.calendarDateWk('$month', '$day', weekdayLabel(l10n));

  String fullDateText(AppLocalizations l10n) =>
      l10n.calendarDateFull('$year', '$month', '$day');
}

String scheduleDurationLabel(AppLocalizations l10n, int minutes) {
  if (minutes < 60) {
    return l10n.scheduleDurationMinutes('$minutes');
  }
  return minutes == 60
      ? l10n.scheduleDurationHour('1')
      : l10n.scheduleDurationHours('${minutes ~/ 60}');
}

String localScheduleTimeZone({DateTime? at}) {
  final offset = (at ?? DateTime.now()).toLocal().timeZoneOffset.inMinutes;
  final sign = offset < 0 ? '-' : '+';
  final absolute = offset.abs();
  final zone =
      'UTC$sign${(absolute ~/ 60).toString().padLeft(2, '0')}:'
      '${(absolute % 60).toString().padLeft(2, '0')}';
  return scheduleTimeZones.contains(zone) ? zone : 'UTC+08:00';
}

int scheduleTimeZoneOffsetMinutes(String zone) {
  final match = RegExp(r'^UTC([+-])(\d{2}):(\d{2})$').firstMatch(zone);
  if (match == null) {
    return 0;
  }
  final sign = match.group(1) == '-' ? -1 : 1;
  return sign * (int.parse(match.group(2)!) * 60 + int.parse(match.group(3)!));
}

DateTime scheduleEpochFromWall(DateTime day, String time, int offsetMinutes) {
  final parts = time.split(':');
  final wall = DateTime.utc(
    day.year,
    day.month,
    day.day,
    int.tryParse(parts.first) ?? 0,
    parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
  return wall.subtract(Duration(minutes: offsetMinutes));
}

String scheduleTimeZoneLabel(AppLocalizations l10n, String zone) =>
    switch (zone) {
      'UTC-12:00' => l10n.scheduleTZUTCMinus1200,
      'UTC-11:00' => l10n.scheduleTZUTCMinus1100,
      'UTC-10:00' => l10n.scheduleTZUTCMinus1000,
      'UTC-09:00' => l10n.scheduleTZUTCMinus0900,
      'UTC-08:00' => l10n.scheduleTZUTCMinus0800,
      'UTC-07:00' => l10n.scheduleTZUTCMinus0700,
      'UTC-06:00' => l10n.scheduleTZUTCMinus0600,
      'UTC-05:00' => l10n.scheduleTZUTCMinus0500,
      'UTC-04:00' => l10n.scheduleTZUTCMinus0400,
      'UTC-03:00' => l10n.scheduleTZUTCMinus0300,
      'UTC-02:00' => l10n.scheduleTZUTCMinus0200,
      'UTC-01:00' => l10n.scheduleTZUTCMinus0100,
      'UTC+00:00' => l10n.scheduleTZUTCPlus0000,
      'UTC+01:00' => l10n.scheduleTZUTCPlus0100,
      'UTC+02:00' => l10n.scheduleTZUTCPlus0200,
      'UTC+03:00' => l10n.scheduleTZUTCPlus0300,
      'UTC+04:00' => l10n.scheduleTZUTCPlus0400,
      'UTC+05:00' => l10n.scheduleTZUTCPlus0500,
      'UTC+05:30' => l10n.scheduleTZUTCPlus0530,
      'UTC+06:00' => l10n.scheduleTZUTCPlus0600,
      'UTC+07:00' => l10n.scheduleTZUTCPlus0700,
      'UTC+08:00' => l10n.scheduleTZUTCPlus0800,
      'UTC+09:00' => l10n.scheduleTZUTCPlus0900,
      'UTC+10:00' => l10n.scheduleTZUTCPlus1000,
      'UTC+11:00' => l10n.scheduleTZUTCPlus1100,
      _ => l10n.scheduleTZUTCPlus1200,
    };

Map<String, ContactInfo> scheduleContactsByUserID({bool excludeSelf = true}) {
  final selfUserID = excludeSelf
      ? LoginStore.shared.loginState.loginUserInfo?.userID.trim() ?? ''
      : '';
  final contacts =
      RoomKitConfig.contacts.value ??
      ContactStore.shared.state.friendList.value;
  return {
    for (final contact in contacts)
      if (contact.userID.trim().isNotEmpty &&
          contact.userID.trim() != selfUserID)
        contact.userID.trim(): contact,
  };
}

String scheduleContactDisplayName(ContactInfo contact) {
  for (final name in [contact.nickname, contact.friendRemark]) {
    final value = name?.trim() ?? '';
    if (value.isNotEmpty) {
      return value;
    }
  }
  return contact.userID;
}

List<RoomUser> scheduleMembers(RoomInfo room, [Iterable<RoomUser>? attendees]) {
  final seen = {room.roomOwner.userID.trim()};
  return [
    room.roomOwner,
    for (final user in attendees ?? room.scheduleAttendees)
      if (user.userID.trim().isEmpty || seen.add(user.userID.trim())) user,
  ];
}

Future<List<RoomUser>?> fetchAllScheduledAttendees(
  String roomID, {
  bool allowPartial = false,
  bool Function()? isActive,
}) async {
  if (roomID.isEmpty) return const [];
  final fetched = <RoomUser>[];
  final seen = <String>{};
  String? cursor;
  try {
    do {
      if (isActive?.call() == false) return null;
      final result = await RoomStore.shared.getScheduledAttendees(
        roomID: roomID,
        cursor: cursor,
      );
      if (isActive?.call() == false) return null;
      final page = result.data;
      if (!result.isSuccess || page == null) break;
      fetched.addAll(page);
      cursor = result.cursor;
      if (cursor == null || cursor.isEmpty) return fetched;
    } while (seen.add(cursor));
  } on Exception {
    // An interrupted page sequence is never an edit baseline.
  }
  return allowPartial ? fetched : null;
}
