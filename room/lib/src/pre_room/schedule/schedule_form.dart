import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

import 'schedule_mobile/schedule_details.dart';
import 'schedule_mobile/schedule_form_mobile.dart';
import 'schedule_pc/schedule_form_pc.dart';
import 'schedule_pc/schedule_invite_card.dart';
import 'schedule_time.dart';

/// One draft per route. Both platform layouts edit the same draft.
class ScheduleForm extends ChangeNotifier {
  ScheduleForm._(
    this._roomID,
    this._editing,
    this._account,
    String initialName,
    AppLocalizations l10n,
    bool mobile,
  ) {
    final self = LoginStore.shared.loginState.loginUserInfo;
    final nickname = self?.nickname?.trim() ?? '';
    defaultTopic = l10n.scheduleDefaultTopic(
      nickname.isNotEmpty ? nickname : self?.userID.trim() ?? '',
    );
    topic.text =
        _editing?.roomName ??
        (initialName.trim().isEmpty ? defaultTopic : initialName.trim());
    final now = DateTime.now();
    final step = mobile ? 5 : 15;
    final start =
        _editing?.localStartTime ??
        DateTime(
          now.year,
          now.month,
          now.day,
          now.hour,
          (now.minute ~/ step + 1) * step,
        );
    _day = start.dayOnly;
    _time = start.clockText;
    _zone = localScheduleTimeZone(at: start);
    final minutes = _editing?.durationMinutes ?? 60;
    _duration = scheduleDurations.contains(minutes) ? minutes : 60;
    password.text = _editing?.password ?? '';
    _passwordOn = password.text.trim().isNotEmpty;
    _muteAll = _editing?.isAllMicrophoneDisabled ?? false;
    _muteVideo = _editing?.isAllCameraDisabled ?? false;
    _attendees = _ids(_editing?.scheduleAttendees ?? []);
    if (isEditing) unawaited(_loadMembers());
  }

  final String _roomID;
  final RoomInfo? _editing;
  final (int, String)? _account;
  bool get _active =>
      !_disposed && _account != null && _account == scheduleAccount;
  final topic = TextEditingController();
  final password = TextEditingController();
  late final String defaultTopic;
  late DateTime _day;
  late String _time, _zone;
  late int _duration;
  late bool _passwordOn, _muteAll, _muteVideo;
  bool _passwordError = false, _submitting = false, _disposed = false;
  late Set<String> _attendees;
  Set<String>? _baseline;
  Future<bool>? _loading;
  bool _needsReconcile = false;
  (String, int, int)? _savedDetails;

  bool get submitting => _submitting;
  bool get isEditing => _editing != null;
  DateTime get day => _day;
  String get time => _time;
  String get zone => _zone;
  int get duration => _duration;
  bool get muteAll => _muteAll;
  bool get muteVideo => _muteVideo;
  bool get passwordError => _passwordError;
  bool get passwordOn => _passwordOn;
  List<String> get attendees => List.unmodifiable(_attendees);

  void setStart(DateTime day, String time) => _change(() {
    _day = day.dayOnly;
    _time = time;
  });
  set zone(String value) => _change(() => _zone = value);
  set duration(int value) => _change(() => _duration = value);
  set muteAll(bool value) => _change(() => _muteAll = value);
  set muteVideo(bool value) => _change(() => _muteVideo = value);
  set attendees(List<String> values) {
    if (!isEditing || _baseline != null) {
      _change(() => _attendees = _normalize(values));
    }
  }

  set passwordOn(bool enabled) => _change(() {
    _passwordOn = enabled;
    _passwordError = false;
    if (!enabled) {
      password.clear();
    } else if (password.text.isEmpty) {
      final random = math.Random.secure();
      password.text = List.generate(
        schedulePasswordLength,
        (_) => random.nextInt(10),
      ).join();
    }
  });

  void onPasswordInput(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final next = digits.substring(
      0,
      math.min(digits.length, schedulePasswordLength),
    );
    if (next != password.text) {
      password.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
    if (_passwordError) _change(() => _passwordError = false);
  }

  void _change(VoidCallback update) {
    if (_submitting || _disposed) return;
    update();
    notifyListeners();
  }

  Set<String> _normalize(Iterable<String> values) => {
    for (final id in values.map((value) => value.trim()))
      if (id.isNotEmpty && id != _editing?.roomOwner.userID.trim()) id,
  };
  Set<String> _ids(Iterable<RoomUser> users) =>
      _normalize(users.map((user) => user.userID));

  Widget guardAttendeeField(Widget child) {
    if (!isEditing || _baseline != null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => unawaited(_loadMembers()),
      child: ExcludeFocus(child: AbsorbPointer(child: child)),
    );
  }

  Future<bool> _loadMembers() =>
      _loading ??= _readMembers().whenComplete(() => _loading = null);

  Future<bool> _readMembers() async {
    final users = await fetchAllScheduledAttendees(
      _roomID,
      isActive: () => _active,
    );
    if (!_active || users == null) return false;
    final fetched = _ids(users);
    final prior = _baseline;
    // Reapply only the user's changes if a failed SDK batch applied some IDs.
    _attendees = prior == null
        ? {...fetched}
        : fetched
              .difference(prior.difference(_attendees))
              .union(_attendees.difference(prior));
    _baseline = fetched;
    _needsReconcile = false;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    topic.dispose();
    password.dispose();
    super.dispose();
  }

  static Future<RoomInfo?> show(
    BuildContext context, {
    required String roomID,
    String? defaultRoomName,
    ValueChanged<String>? onJoin,
  }) async {
    final mobile = _mobile(context);
    final account = scheduleAccount;
    final created = await _open(
      context,
      mobile,
      _FormPage(roomID.trim(), defaultRoomName ?? '', null, account),
    );
    if (account != scheduleAccount) return null;
    if (created != null && context.mounted) {
      if (mobile) {
        await ScheduleDetails.open(
          context,
          room: created,
          onJoin: onJoin,
          onEdit: (context, room) => edit(context, room: room),
        );
      } else {
        await ScheduleInviteCard.showSuccess(context, room: created);
      }
    }
    return created;
  }

  static Future<RoomInfo?> edit(
    BuildContext context, {
    required RoomInfo room,
  }) async {
    if (!room.canManageCurrentSchedule) return null;
    return _open(
      context,
      _mobile(context),
      _FormPage(room.roomID, '', room, scheduleAccount),
    );
  }

  static bool _mobile(BuildContext context) => RoomKitTheme.hasBinding(context)
      ? RoomKitTheme.of(context).isMobile
      : RoomKitTheme.tokens.isMobile;

  static Future<RoomInfo?> _open(
    BuildContext context,
    bool mobile,
    _FormPage form,
  ) {
    final page = RoomKitThemeBinding(child: form);
    if (!mobile) {
      return showGeneralDialog<RoomInfo>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => page,
      );
    }
    final reduceMotion = RoomKitTheme.tokens.reduceMotion;
    return Navigator.of(context).push<RoomInfo>(
      PageRouteBuilder<RoomInfo>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 420),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Cubic(0.32, 0.72, 0, 1),
              reverseCurve: Curves.linear,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Future<RoomInfo?> _save(BuildContext context) async {
    if (_submitting || _disposed) return null;
    final l10n = AppLocalizations.of(context);
    void error(String message) => RoomKitToast.show(
      context,
      message: message,
      type: RoomKitToastType.error,
    );
    final name = topic.text.trim();
    if (name.isEmpty || name.runes.length > scheduleTopicMaxLength) {
      error(l10n.scheduleErrorTopic('1', '$scheduleTopicMaxLength'));
      return null;
    }
    if (!isEditing &&
        passwordOn &&
        !RegExp(r'^\d{6}$').hasMatch(password.text)) {
      _change(() => _passwordError = true);
      error(l10n.scheduleErrorPassword('$schedulePasswordLength'));
      return null;
    }
    _submitting = true;
    notifyListeners();
    try {
      if (!_active) {
        error(l10n.roomErrorFailureNotLoggedIn);
        return null;
      }
      if (_needsReconcile && !await _loadMembers()) {
        if (_active) error(l10n.roomErrorFailureDefault);
        return null;
      }
      if (!_active) return null;
      final start = scheduleEpochFromWall(
        day,
        time,
        scheduleTimeZoneOffsetMinutes(zone),
      );
      if (!ScheduleTime.canSubmit(start, DateTime.now(), day: day)) {
        error(l10n.scheduleErrorStartTime);
        return null;
      }
      final seconds = start.millisecondsSinceEpoch ~/ 1000;
      final options = ScheduleRoomOptions(
        roomName: name,
        scheduleStartTime: seconds,
        scheduleEndTime: seconds + duration * 60,
        password: passwordOn ? password.text : '',
        scheduleAttendees: attendees,
        isAllMicrophoneDisabled: muteAll,
        isAllCameraDisabled: muteVideo,
      );
      final room = _editing;
      final self = LoginStore.shared.loginState.loginUserInfo;
      if (room == null) {
        _check(
          await RoomStore.shared.scheduleRoom(
            roomID: _roomID,
            options: options,
          ),
        );
      } else {
        if (!await _update(room, options)) return null;
      }
      if (!_active) return null;
      return RoomInfo(
        roomID: _roomID,
        roomName: name,
        roomOwner:
            room?.roomOwner ??
            RoomUser(
              userID: self?.userID ?? '',
              userName: self?.nickname ?? '',
              avatarURL: self?.avatarURL ?? '',
            ),
        scheduledStartTime: seconds,
        scheduledEndTime: options.scheduleEndTime,
        roomStatus: room?.roomStatus ?? RoomStatus.scheduled,
        password: options.password,
        scheduleAttendees: room != null && _baseline == null
            ? room.scheduleAttendees
            : [for (final id in _attendees) RoomUser(userID: id)],
        isAllMicrophoneDisabled: muteAll,
        isAllCameraDisabled: muteVideo,
      );
    } on CompletionHandler catch (result) {
      if (_active) {
        error(
          RoomError.messageOf(l10n, result.errorCode) ??
              l10n.roomErrorFailureDefault,
        );
      }
    } on Exception {
      if (_active) error(l10n.roomErrorFailureDefault);
    } finally {
      _submitting = false;
      if (!_disposed) notifyListeners();
    }
    return null;
  }

  Future<bool> _update(RoomInfo room, ScheduleRoomOptions options) async {
    final store = RoomStore.shared;
    final details = (
      options.roomName,
      options.scheduleStartTime,
      options.scheduleEndTime,
    );
    void checkOwner() {
      if (!room.canManageCurrentSchedule) {
        throw CompletionHandler()..errorCode = RoomErrorCode.noPermission;
      }
    }

    checkOwner();
    if (_savedDetails != details) {
      _check(
        await store.updateScheduledRoom(
          roomID: _roomID,
          options: options,
          modifyFlagList: const [
            ScheduleRoomOptionsModifyFlag.roomName,
            ScheduleRoomOptionsModifyFlag.scheduleStartTime,
            ScheduleRoomOptionsModifyFlag.scheduleEndTime,
          ],
        ),
      );
      if (!_active) return false;
      _savedDetails = details;
    }
    final baseline = _baseline;
    if (baseline == null) return true;
    final added = _attendees.difference(baseline);
    final removed = baseline.difference(_attendees);
    if (added.isNotEmpty) {
      checkOwner();
      _needsReconcile = true;
      _check(
        await store.addScheduledAttendees(
          roomID: _roomID,
          userIDList: added.toList(),
        ),
      );
      if (!_active) return false;
      baseline.addAll(added);
      _needsReconcile = false;
    }
    if (removed.isNotEmpty) {
      checkOwner();
      _needsReconcile = true;
      _check(
        await store.removeScheduledAttendees(
          roomID: _roomID,
          userIDList: removed.toList(),
        ),
      );
      if (!_active) return false;
      baseline.removeAll(removed);
      _needsReconcile = false;
    }
    return true;
  }

  static void _check(CompletionHandler result) {
    if (!result.isSuccess) throw result;
  }
}

class _FormPage extends StatefulWidget {
  const _FormPage(this.roomID, this.name, this.editing, this.account);
  final String roomID, name;
  final RoomInfo? editing;
  final (int, String)? account;
  @override
  State<_FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<_FormPage> {
  late final form = ScheduleForm._(
    widget.roomID,
    widget.editing,
    widget.account,
    widget.name,
    AppLocalizations.of(context),
    RoomKitTheme.of(context).isMobile,
  );

  @override
  void dispose() {
    form.dispose();
    super.dispose();
  }

  void _close([RoomInfo? result]) {
    if (!form.submitting && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(result);
    }
  }

  Future<void> _submit() async {
    final room = await form._save(context);
    if (!mounted || room == null) return;
    if (form.isEditing) {
      final l10n = AppLocalizations.of(context);
      RoomKitToast.show(
        context,
        message: RoomKitTheme.of(context).isMobile
            ? l10n.preRoomEditMeetingSuccess
            : l10n.scheduleUpdated,
        type: RoomKitToastType.success,
      );
    }
    _close(room);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: form,
    builder: (context, _) => PopScope(
      canPop: !form.submitting,
      child: AbsorbPointer(
        absorbing: form.submitting,
        child: RoomKitTheme.of(context).isMobile
            ? ScheduleFormMobile(form: form, onClose: _close, onSubmit: _submit)
            : ScheduleFormPC(form: form, onClose: _close, onSubmit: _submit),
      ),
    ),
  );
}
