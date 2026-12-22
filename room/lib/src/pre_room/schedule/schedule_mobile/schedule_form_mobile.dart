import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/user_picker/user_picker.dart';

import '../schedule_form.dart';
import '../schedule_time.dart';
import 'schedule_header.dart';
import 'schedule_members.dart';

enum _ScheduleWheel { start, duration, timezone }

class ScheduleFormMobile extends StatefulWidget {
  const ScheduleFormMobile({
    super.key,
    required this.form,
    required this.onSubmit,
    required this.onClose,
  });

  final ScheduleForm form;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  State<ScheduleFormMobile> createState() => _ScheduleFormMobileState();
}

class _ScheduleFormMobileState extends State<ScheduleFormMobile> {
  ScheduleForm get form => widget.form;

  _ScheduleWheel? _wheel;
  List<DateTime> _days = const [];
  bool _pickingMembers = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: RoomKitTheme.of(context).colors.backgroundCanvas,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScheduleHeader(
                title: form.isEditing
                    ? l10n.preRoomEditMeetingInfo
                    : l10n.scheduleTitle,
                onBack: form.submitting ? null : widget.onClose,
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: _form(l10n),
                  ),
                ),
              ),
            ],
          ),
          RoomKitWheelPicker(
            open: _wheel != null,
            title: switch (_wheel) {
              _ScheduleWheel.start => l10n.scheduleStartTime,
              _ScheduleWheel.duration => l10n.scheduleDuration,
              _ScheduleWheel.timezone || null => l10n.scheduleTimezone,
            },
            columns: _wheelColumns(l10n),
            onConfirm: _applyWheel,
            onClose: () => setState(() => _wheel = null),
          ),
          UserPicker(
            open: _pickingMembers,
            isScheduling: true,
            initialSelectedUserIDs: {...form.attendees},
            onConfirm: (ids) {
              setState(() => _pickingMembers = false);
              form.attendees = ids;
            },
            onClose: () => setState(() => _pickingMembers = false),
          ),
        ],
      ),
    );
  }

  Widget _form(AppLocalizations l10n) {
    final tokens = RoomKitTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              spacing: 12,
              children: [
                scheduleGroup(tokens, [
                  _input(
                    l10n.preRoomMeetingName,
                    form.topic,
                    form.defaultTopic,
                  ),
                  _picker(
                    l10n.scheduleStartTime,
                    _ScheduleWheel.start,
                    '${form.day.fullDateText(l10n)} ${form.time}',
                  ),
                  _picker(
                    l10n.scheduleDuration,
                    _ScheduleWheel.duration,
                    scheduleDurationLabel(l10n, form.duration),
                  ),
                  _picker(
                    l10n.scheduleTimezone,
                    _ScheduleWheel.timezone,
                    scheduleTimeZoneLabel(l10n, form.zone),
                  ),
                  form.guardAttendeeField(
                    _pickRow(
                      l10n.scheduleParticipants,
                      _members(l10n),
                      () => setState(() => _pickingMembers = true),
                    ),
                  ),
                ]),
                if (!form.isEditing) ...[
                  scheduleGroup(tokens, [
                    _toggle(
                      l10n.preRoomEntryPassword,
                      form.passwordOn,
                      (value) => form.passwordOn = value,
                    ),
                    if (form.passwordOn)
                      _input(
                        l10n.schedulePassword,
                        form.password,
                        l10n.schedulePasswordHint,
                        password: true,
                      ),
                  ]),
                  scheduleGroup(tokens, [
                    _toggle(
                      l10n.scheduleOptionMuteAll,
                      form.muteAll,
                      (value) => form.muteAll = value,
                    ),
                    _toggle(
                      l10n.scheduleMuteVideo,
                      form.muteVideo,
                      (value) => form.muteVideo = value,
                    ),
                  ]),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: SizedBox(
            height: 48,
            child: RoomKitButton(
              variant: RoomKitButtonVariant.primary,
              loading: form.submitting,
              disabled: form.submitting,
              onPressed: widget.onSubmit,
              child: Text(
                form.isEditing ? l10n.preRoomSaveMeeting : l10n.scheduleTitle,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _input(
    String label,
    TextEditingController controller,
    String hint, {
    bool password = false,
  }) {
    final tokens = RoomKitTheme.of(context);
    final style = TextStyle(
      fontSize: tokens.fontSizes.large,
      color: tokens.colors.foregroundSecondary,
    );
    return scheduleRow(
      tokens,
      label,
      SizedBox(
        height: 32,
        child: Center(
          child: TextField(
            controller: controller,
            enabled: !form.submitting,
            textAlign: TextAlign.end,
            style: style,
            cursorColor: tokens.colors.accent,
            keyboardType: password ? TextInputType.number : TextInputType.text,
            inputFormatters: [
              LengthLimitingTextInputFormatter(
                password ? schedulePasswordLength : scheduleTopicMaxLength,
              ),
            ],
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: hint,
              hintStyle: style.copyWith(
                color: tokens.colors.foregroundTertiary,
              ),
            ),
            onChanged: password ? form.onPasswordInput : null,
          ),
        ),
      ),
      height: password ? 48 : 56,
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          scheduleLabel(RoomKitTheme.of(context), label),
          const Spacer(),
          RoomKitSwitch(
            size: RoomKitSwitchSize.lg,
            checked: value,
            disabled: form.submitting,
            onChanged: onChanged,
            semanticsLabel: label,
          ),
        ],
      ),
    );
  }

  Widget _picker(String label, _ScheduleWheel wheel, String text) =>
      _pickRow(label, scheduleValue(RoomKitTheme.of(context), text), () {
        setState(() {
          if (wheel == _ScheduleWheel.start) {
            _days = ScheduleTime.days(DateTime.now());
          }
          _wheel = wheel;
        });
      });

  Widget _pickRow(String label, Widget value, VoidCallback open) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: form.submitting
          ? null
          : () {
              FocusManager.instance.primaryFocus?.unfocus();
              open();
            },
      semanticsLabel: label,
      builder: (_, _, pressed) => Opacity(
        opacity: pressed ? 0.72 : 1,
        child: scheduleRow(
          tokens,
          label,
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 4,
            children: [
              Flexible(child: value),
              scheduleChevron(tokens),
            ],
          ),
          height: 56,
        ),
      ),
    );
  }

  Widget _members(AppLocalizations l10n) {
    final tokens = RoomKitTheme.of(context);
    final attendeeIDs = form.attendees;
    if (attendeeIDs.isEmpty) {
      return scheduleValue(tokens, l10n.preRoomAddMember, placeholder: true);
    }
    final self = LoginStore.shared.loginState.loginUserInfo;
    final contacts = scheduleContactsByUserID();
    final nickname = self?.nickname?.trim() ?? '';
    final faces = [
      (
        name: nickname.isNotEmpty ? nickname : self?.userID.trim() ?? '',
        avatarURL: self?.avatarURL,
      ),
      for (final id in attendeeIDs.take(2))
        (
          name: contacts[id] == null
              ? id
              : scheduleContactDisplayName(contacts[id]!),
          avatarURL: contacts[id]?.avatarURL,
        ),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        scheduleFaceStack(tokens, faces),
        scheduleValue(
          tokens,
          scheduleMemberCount(l10n, attendeeIDs.length + 1),
        ),
      ],
    );
  }

  List<RoomKitWheelColumn> _wheelColumns(AppLocalizations l10n) {
    final clock = form.time.split(':');
    RoomKitWheelColumn clockColumn(
      int count,
      int step,
      int initial,
      String unit,
    ) => RoomKitWheelColumn(
      labels: [
        for (var i = 0; i < count; i++) (i * step).toString().padLeft(2, '0'),
      ],
      initialIndex: (initial / step).round().clamp(0, count - 1),
      flex: 0.7,
      unit: unit,
    );
    return switch (_wheel) {
      null => const [],
      _ScheduleWheel.start => [
        RoomKitWheelColumn(
          labels: [for (final day in _days) day.dateWithWeekday(l10n)],
          initialIndex: math.max(
            0,
            _days.indexWhere((day) => day.isSameDayAs(form.day)),
          ),
          flex: 1.45,
        ),
        clockColumn(
          24,
          1,
          int.tryParse(clock.first) ?? 0,
          l10n.scheduleHourUnit,
        ),
        clockColumn(
          12,
          5,
          clock.length > 1 ? int.tryParse(clock[1]) ?? 0 : 0,
          l10n.scheduleMinuteUnit,
        ),
      ],
      _ScheduleWheel.duration => [
        RoomKitWheelColumn(
          labels: [
            for (final minutes in scheduleDurations)
              scheduleDurationLabel(l10n, minutes),
          ],
          initialIndex: math.max(0, scheduleDurations.indexOf(form.duration)),
        ),
      ],
      _ScheduleWheel.timezone => [
        RoomKitWheelColumn(
          labels: [
            for (final zone in scheduleTimeZones)
              scheduleTimeZoneLabel(l10n, zone),
          ],
          initialIndex: math.max(0, scheduleTimeZones.indexOf(form.zone)),
        ),
      ],
    };
  }

  void _applyWheel(List<int> indexes) {
    final wheel = _wheel;
    setState(() => _wheel = null);
    switch (wheel) {
      case _ScheduleWheel.start:
        final day = _days[indexes[0]];
        final hour = indexes[1].toString().padLeft(2, '0');
        final minute = (indexes[2] * 5).toString().padLeft(2, '0');
        form.setStart(day, '$hour:$minute');
      case _ScheduleWheel.duration:
        form.duration = scheduleDurations[indexes.single];
      case _ScheduleWheel.timezone:
        form.zone = scheduleTimeZones[indexes.single];
      case null:
        break;
    }
  }
}
