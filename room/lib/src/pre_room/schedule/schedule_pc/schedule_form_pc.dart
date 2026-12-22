import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_form.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_pc/schedule_attendee_field.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_pc/schedule_calendar.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';

class ScheduleFormPC extends StatelessWidget {
  const ScheduleFormPC({
    super.key,
    required this.form,
    required this.onSubmit,
    required this.onClose,
  });

  final ScheduleForm form;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return RoomKitDialog(
      open: true,
      width: 540,
      closable: !form.submitting,
      closeOnBackdrop: !form.submitting,
      closeOnEscape: !form.submitting,
      onClose: onClose,
      header: _header(tokens, l10n),
      body: _body(tokens, l10n),
      footer: _footer(tokens, l10n),
    );
  }

  Widget _header(RoomKitTokens tokens, AppLocalizations l10n) {
    final colors = tokens.colors;
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            form.isEditing ? l10n.scheduleEditTitle : l10n.scheduleTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tokens.fontSizes.extraLarge,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.36,
              color: colors.foregroundPrimary,
            ),
          ),
        ),
        RoomKitPressable(
          onPressed: form.submitting ? null : onClose,
          semanticsLabel: l10n.roomCommonClose,
          builder: (_, hovered, _) => Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hovered ? colors.backgroundHover : null,
              borderRadius: BorderRadius.circular(tokens.radii.small),
            ),
            child: RoomKitIcon(
              name: RoomKitIconName.close,
              size: 16,
              color: colors.foregroundSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _footer(RoomKitTokens tokens, AppLocalizations l10n) {
    Widget button(
      String label,
      VoidCallback onPressed, {
      bool primary = false,
    }) => ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: 80,
        minHeight: 36,
        maxHeight: 36,
      ),
      child: RoomKitButton(
        variant: primary
            ? RoomKitButtonVariant.primary
            : RoomKitButtonVariant.secondary,
        loading: primary && form.submitting,
        disabled: form.submitting,
        onPressed: onPressed,
        child: Text(label),
      ),
    );
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.colors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 10,
        children: [
          button(l10n.scheduleCancel, onClose),
          button(
            form.isEditing ? l10n.scheduleSave : l10n.scheduleConfirm,
            onSubmit,
            primary: true,
          ),
        ],
      ),
    );
  }

  Widget _body(RoomKitTokens tokens, AppLocalizations l10n) {
    Widget checkbox(String label, bool checked, ValueChanged<bool> onChanged) =>
        RoomKitCheckbox(
          checked: checked,
          onChanged: onChanged,
          child: Text(label, style: _fieldStyle(tokens, primary: true)),
        );
    Widget field(String? label, Widget child, {bool alignStart = false}) => Row(
      spacing: 16,
      crossAxisAlignment: alignStart
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: label == null
              ? null
              : Padding(
                  padding: EdgeInsets.only(top: alignStart ? 10 : 0),
                  child: Text(label, style: _fieldStyle(tokens)),
                ),
        ),
        Expanded(child: child),
      ],
    );
    Widget options(List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: rows,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        field(
          l10n.scheduleTopic,
          RoomKitInput(
            controller: form.topic,
            placeholder: l10n.scheduleTopicPlaceholder,
            maxLength: scheduleTopicMaxLength,
          ),
        ),
        field(
          l10n.scheduleStart,
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: ScheduleCalendar(
                  day: form.day,
                  onChanged: (day) => form.setStart(day, form.time),
                ),
              ),
              Expanded(
                child: RoomKitSelect(
                  size: RoomKitSelectSize.lg,
                  value: form.time,
                  options: _timeSlots,
                  onChanged: (time) => form.setStart(form.day, time),
                ),
              ),
            ],
          ),
        ),
        field(
          l10n.scheduleDuration,
          RoomKitSelect(
            size: RoomKitSelectSize.lg,
            value: '${form.duration}',
            options: [
              for (final minutes in scheduleDurations)
                RoomKitSelectOption(
                  value: '$minutes',
                  label: scheduleDurationLabel(l10n, minutes),
                ),
            ],
            onChanged: (value) => form.duration = int.tryParse(value) ?? 60,
          ),
        ),
        field(
          l10n.scheduleTimezone,
          RoomKitSelect(
            size: RoomKitSelectSize.lg,
            value: form.zone,
            options: [
              for (final zone in scheduleTimeZones)
                RoomKitSelectOption(
                  value: zone,
                  label: scheduleTimeZoneLabel(l10n, zone),
                ),
            ],
            onChanged: (value) => form.zone = value,
          ),
        ),
        field(
          l10n.scheduleParticipants,
          form.guardAttendeeField(
            ScheduleAttendeeField(
              userIDs: form.attendees,
              onChanged: (ids) => form.attendees = ids,
            ),
          ),
          alignStart: true,
        ),
        if (!form.isEditing) ...[
          options([
            field(
              l10n.scheduleSecurity,
              checkbox(
                l10n.scheduleRoomPassword,
                form.passwordOn,
                (value) => form.passwordOn = value,
              ),
            ),
            if (form.passwordOn) field(null, _passwordField(tokens, l10n)),
          ]),
          options([
            field(
              l10n.scheduleMembers,
              checkbox(
                l10n.scheduleOptionMuteAll,
                form.muteAll,
                (value) => form.muteAll = value,
              ),
            ),
            field(
              null,
              checkbox(
                l10n.scheduleMuteVideo,
                form.muteVideo,
                (value) => form.muteVideo = value,
              ),
            ),
          ]),
        ],
      ],
    );
  }

  Widget _passwordField(RoomKitTokens tokens, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        spacing: 6,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RoomKitInput(
            controller: form.password,
            type: RoomKitInputType.password,
            showPassword: true,
            maxLength: schedulePasswordLength,
            status: form.passwordError
                ? RoomKitInputStatus.error
                : RoomKitInputStatus.normal,
            placeholder: l10n.schedulePasswordHint,
            onInput: form.onPasswordInput,
          ),
          if (form.passwordError)
            Text(
              l10n.scheduleErrorPassword('$schedulePasswordLength'),
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                color: tokens.colors.danger,
              ),
            ),
        ],
      ),
    );
  }

  TextStyle _fieldStyle(RoomKitTokens tokens, {bool primary = false}) =>
      TextStyle(
        fontSize: tokens.fontSizes.medium,
        height: 20 / tokens.fontSizes.medium,
        color: primary
            ? tokens.colors.foregroundPrimary
            : tokens.colors.foregroundSecondary,
      );
}

final _timeSlots = [
  for (var hour = 0; hour < 24; hour++)
    for (var minute = 0; minute < 60; minute += 15)
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
].map((slot) => RoomKitSelectOption(value: slot, label: slot)).toList();
