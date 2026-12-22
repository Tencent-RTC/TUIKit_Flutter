import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';

enum _InviteMode { invite, detail, success }

class ScheduleInviteCard extends StatefulWidget {
  const ScheduleInviteCard._(this.room, this._mode);

  final RoomInfo room;
  final _InviteMode _mode;

  static Future<void> showSuccess(
    BuildContext context, {
    required RoomInfo room,
  }) => _show(context, room, _InviteMode.success);

  static Future<void> showDetail(
    BuildContext context, {
    required RoomInfo room,
  }) => _show(context, room, _InviteMode.detail);

  static Future<void> showInvite(
    BuildContext context, {
    required RoomInfo room,
  }) => _show(context, room, _InviteMode.invite);

  static Future<void> _show(
    BuildContext context,
    RoomInfo room,
    _InviteMode mode,
  ) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (_, _, _) =>
          RoomKitThemeBinding(child: ScheduleInviteCard._(room, mode)),
    );
  }

  @override
  State<ScheduleInviteCard> createState() => _ScheduleInviteCardState();
}

class _ScheduleInviteCardState extends State<ScheduleInviteCard> {
  String? _copiedKey;
  Timer? _copiedTimer;
  String? _fetchedPassword;
  List<RoomUser>? _fetchedAttendees;

  @override
  void initState() {
    super.initState();
    if (widget.room.roomID.isEmpty) return;
    if (widget._mode != _InviteMode.success) unawaited(_loadRoomInfo());
    if (widget._mode == _InviteMode.detail) unawaited(_loadAttendees());
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRoomInfo() async {
    final result = await RoomStore.shared.getRoomInfo(widget.room.roomID);
    if (mounted && result.isSuccess) {
      setState(
        () => _fetchedPassword = result.roomInfo?.password?.trim() ?? '',
      );
    }
  }

  Future<void> _loadAttendees() async {
    final attendees = await fetchAllScheduledAttendees(
      widget.room.roomID,
      allowPartial: true,
      isActive: () => mounted,
    );
    if (mounted && attendees != null) {
      setState(() => _fetchedAttendees = attendees);
    }
  }

  List<String> _attendeeNames(RoomInfo room) {
    final self = LoginStore.shared.loginState.loginUserInfo;
    final names = <String>[];
    for (final user in scheduleMembers(room, _fetchedAttendees)) {
      final id = user.userID.trim();
      final name = [
        user.userName.trim(),
        if (id.isNotEmpty && id == self?.userID.trim())
          self?.nickname?.trim() ?? '',
        id,
      ].firstWhere((name) => name.isNotEmpty, orElse: () => '');
      if (name.isNotEmpty) names.add(name);
    }
    return names;
  }

  Future<void> _copy(String key, String value) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    setState(() => _copiedKey = key);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(
      const Duration(milliseconds: 1600),
      () => setState(() => _copiedKey = null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final room = widget.room;
    final rows = <({String? key, String label, String value})>[
      (key: null, label: l10n.invitationRoomName, value: room.roomName.trim()),
      (
        key: null,
        label: l10n.invitationTime,
        value: '${room.localStartTime.fullDateText(l10n)} ${room.clockRange}',
      ),
      (key: 'room', label: l10n.scheduleShareRoomId, value: room.roomID),
      (
        key: 'password',
        label: l10n.scheduleRoomPassword,
        value: _fetchedPassword ?? room.password?.trim() ?? '',
      ),
      (
        key: 'link',
        label: l10n.invitationLink,
        value: RoomKitConfig.shareLinkOf(room.roomID) ?? '',
      ),
    ].where((row) => row.value.isNotEmpty);
    final detail = widget._mode == _InviteMode.detail;
    return RoomKitDialog(
      open: true,
      title: _title(l10n),
      width: 420,
      cancelText: '',
      confirmText: '',
      onClose: () {
        if (ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      },
      footer: detail
          ? null
          : RoomKitButton(
              variant: RoomKitButtonVariant.primary,
              onPressed: () => _copy(
                'all',
                rows.map((row) => '${row.label}: ${row.value}').join('\n'),
              ),
              child: Text(
                _copiedKey == 'all'
                    ? l10n.roomCommonCopied
                    : l10n.scheduleShareCopyAll,
              ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final row in rows)
            _row(
              tokens,
              row.label,
              Text(
                row.value,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  height: 1.5,
                  color: tokens.colors.foregroundPrimary,
                ),
              ),
              copyKey: row.key,
              value: row.value,
            ),
          if (detail)
            _row(
              tokens,
              l10n.scheduleShareAttendees,
              _attendees(tokens, l10n, _attendeeNames(room)),
            ),
        ],
      ),
    );
  }

  String _title(AppLocalizations l10n) {
    switch (widget._mode) {
      case _InviteMode.success:
        return l10n.scheduleShareTitleSuccess;
      case _InviteMode.detail:
        return l10n.scheduleShareTitleDetail;
      case _InviteMode.invite:
        final user = LoginStore.shared.loginState.loginUserInfo;
        final owner = widget.room.roomOwner;
        final inviter = [
          user?.nickname?.trim() ?? '',
          user?.userID.trim() ?? '',
          owner.userName.trim(),
          owner.userID.trim(),
        ].firstWhere((value) => value.isNotEmpty, orElse: () => '');
        return inviter.isEmpty
            ? l10n.scheduleShareTitleInvitePlain
            : l10n.scheduleShareTitleInvite(inviter);
    }
  }

  Widget _row(
    RoomKitTokens tokens,
    String label,
    Widget content, {
    String? copyKey,
    String value = '',
  }) {
    final colors = tokens.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  height: 20 / tokens.fontSizes.medium,
                  color: colors.foregroundTertiary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: content),
          if (copyKey != null)
            SizedBox(
              height: 20,
              width: 28,
              child: OverflowBox(
                maxHeight: 28,
                alignment: Alignment.center,
                child: RoomKitPressable(
                  onPressed: () => _copy(copyKey, value),
                  semanticsLabel: label,
                  builder: (_, hovered, _) => Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      color: hovered ? colors.backgroundHover : null,
                      borderRadius: BorderRadius.circular(tokens.radii.small),
                    ),
                    alignment: Alignment.center,
                    child: RoomKitIcon(
                      name: _copiedKey == copyKey
                          ? RoomKitIconName.checkSm
                          : RoomKitIconName.copy,
                      size: 12,
                      color: colors.foregroundSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _attendees(
    RoomKitTokens tokens,
    AppLocalizations l10n,
    List<String> names,
  ) {
    Widget label(String text, {bool pill = false}) {
      final colors = tokens.colors;
      return Container(
        height: 24,
        constraints: pill ? const BoxConstraints(maxWidth: 120) : null,
        padding: pill ? const EdgeInsets.symmetric(horizontal: 8) : null,
        decoration: pill
            ? BoxDecoration(
                color: colors.backgroundHover,
                borderRadius: BorderRadius.circular(tokens.radii.pill),
              )
            : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              maxLines: 1,
              softWrap: false,
              overflow: pill ? TextOverflow.ellipsis : null,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                height: 1,
                fontFeatures: pill
                    ? null
                    : const [FontFeature.tabularFigures()],
                color: pill
                    ? colors.foregroundPrimary
                    : colors.foregroundTertiary,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final name in names.take(15)) label(name, pill: true),
        if (names.length > 15) label('…'),
        label(l10n.scheduleAttendeeCount('${names.length}')),
      ],
    );
  }
}
