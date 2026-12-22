import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

import '../schedule_cancel_dialog.dart';
import '../schedule_time.dart';
import 'schedule_header.dart';
import 'schedule_members.dart';

class ScheduleDetails extends StatefulWidget {
  const ScheduleDetails({
    super.key,
    required this.room,
    this.onJoin,
    this.onEdit,
  });

  final RoomInfo room;
  final ValueChanged<String>? onJoin;
  final Future<RoomInfo?> Function(BuildContext context, RoomInfo room)? onEdit;

  static Future<void> open(
    BuildContext context, {
    required RoomInfo room,
    ValueChanged<String>? onJoin,
    Future<RoomInfo?> Function(BuildContext context, RoomInfo room)? onEdit,
  }) => _push(
    context,
    ScheduleDetails(room: room, onJoin: onJoin, onEdit: onEdit),
  );

  @override
  State<ScheduleDetails> createState() => _ScheduleDetailsState();
}

class _ScheduleDetailsState extends State<ScheduleDetails> {
  final _rooms = RoomStore.shared.state.scheduledRoomList;
  late RoomInfo _fallback = widget.room;
  String? _fetchedPassword;
  List<RoomUser>? _attendees;
  int _request = 0;
  String? _copied;
  Timer? _copyTimer;
  bool _menuOpen = false;

  RoomInfo get _room => _rooms.value.firstWhere(
    (item) => item.roomID == widget.room.roomID,
    orElse: () => _fallback,
  );
  String _password(RoomInfo room) =>
      _fetchedPassword ?? room.password?.trim() ?? '';

  @override
  void initState() {
    super.initState();
    unawaited(_loadDetails());
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Material(
      color: tokens.colors.backgroundCanvas,
      child: ListenableBuilder(
        listenable: _rooms,
        builder: (_, _) {
          final room = _room;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScheduleHeader(
                title: l10n.scheduleShareTitleDetail,
                onBack: _back,
                trailing: room.canManageCurrentSchedule
                    ? _menu(tokens, l10n)
                    : null,
              ),
              Expanded(child: _body(tokens, l10n, room)),
              _footer(tokens, l10n, room),
            ],
          );
        },
      ),
    );
  }

  Widget _menu(RoomKitTokens tokens, AppLocalizations l10n) {
    final colors = tokens.colors;
    Widget action(
      RoomKitIconName icon,
      String label,
      Future<void> Function(RoomInfo) run, {
      bool danger = false,
    }) {
      final foreground = danger ? colors.danger : colors.foregroundPrimary;
      return RoomKitPressable(
        onPressed: () {
          setState(() => _menuOpen = false);
          final room = _room;
          if (room.canManageCurrentSchedule) unawaited(run(room));
        },
        builder: (_, _, pressed) => Container(
          height: 44,
          padding: const EdgeInsets.fromLTRB(12, 0, 16, 0),
          decoration: BoxDecoration(
            color: pressed ? colors.backgroundHover : null,
            borderRadius: BorderRadius.circular(tokens.radii.control),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              RoomKitIcon(name: icon, size: 20, color: foreground),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RoomKitPopover(
      open: _menuOpen,
      placement: RoomKitPopoverPlacement.bottom,
      alignment: RoomKitPopoverAlignment.end,
      onClose: () => setState(() => _menuOpen = false),
      content: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            if (widget.onEdit != null)
              action(
                RoomKitIconName.editMeeting,
                l10n.preRoomEditMeeting,
                _edit,
              ),
            action(
              RoomKitIconName.calendarCancel,
              l10n.preRoomCancelMeeting,
              _cancel,
              danger: true,
            ),
          ],
        ),
      ],
      child: _iconButton(
        l10n.calendarMore,
        RoomKitIconName.more,
        colors.foregroundSecondary,
        () => setState(() => _menuOpen = !_menuOpen),
        extent: 32,
        iconSize: 20,
        pressedOpacity: 0.72,
      ),
    );
  }

  Widget _iconButton(
    String label,
    RoomKitIconName icon,
    Color color,
    VoidCallback onPressed, {
    required double extent,
    required double iconSize,
    required double pressedOpacity,
  }) {
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (_, _, pressed) => Opacity(
        opacity: pressed ? pressedOpacity : 1,
        child: SizedBox.square(
          dimension: extent,
          child: Center(
            child: RoomKitIcon(name: icon, size: iconSize, color: color),
          ),
        ),
      ),
    );
  }

  Widget _body(RoomKitTokens tokens, AppLocalizations l10n, RoomInfo room) {
    final members = resolveScheduleMembers(room, _attendees);
    final host = members.first;
    final password = _password(room);
    Widget textRow(String label, String text) =>
        scheduleRow(tokens, label, scheduleValue(tokens, text));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          scheduleGroup(tokens, [
            textRow(l10n.preRoomMeetingName, room.roomName.trim()),
            scheduleRow(
              tokens,
              l10n.calendarOwner,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  scheduleFace(tokens, (
                    name: host.name,
                    avatarURL: host.avatarURL,
                  )),
                  Flexible(child: scheduleValue(tokens, host.name)),
                ],
              ),
            ),
            textRow(l10n.scheduleStartTime, _startLabel(l10n, room)),
            textRow(
              l10n.scheduleDuration,
              scheduleDurationLabel(l10n, math.max(0, room.durationMinutes)),
            ),
            textRow(
              l10n.scheduleTimezone,
              scheduleTimeZoneLabel(l10n, localScheduleTimeZone()),
            ),
            if (members.length > 1)
              RoomKitPressable(
                semanticsLabel: l10n.scheduleParticipants,
                onPressed: () {
                  setState(() => _menuOpen = false);
                  unawaited(_push(context, ScheduleMembers(members: members)));
                },
                builder: (_, _, pressed) => Opacity(
                  opacity: pressed ? 0.72 : 1,
                  child: scheduleRow(
                    tokens,
                    l10n.scheduleParticipants,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      spacing: 4,
                      children: [
                        scheduleFaceStack(tokens, [
                          for (final m in members.take(3))
                            (name: m.name, avatarURL: m.avatarURL),
                        ]),
                        const SizedBox(width: 4),
                        Flexible(
                          child: scheduleValue(
                            tokens,
                            scheduleMemberCount(l10n, members.length),
                          ),
                        ),
                        scheduleChevron(tokens),
                      ],
                    ),
                  ),
                ),
              ),
          ]),
          scheduleGroup(tokens, [
            _copyRow(
              tokens,
              l10n.invitationRoomId,
              l10n.scheduleCopyRoomId,
              'roomId',
              room.roomID,
              display: room.formattedRoomID,
            ),
            if (password.isNotEmpty)
              _copyRow(
                tokens,
                l10n.schedulePassword,
                l10n.scheduleCopyPassword,
                'password',
                password,
              ),
          ]),
        ],
      ),
    );
  }

  Widget _copyRow(
    RoomKitTokens tokens,
    String label,
    String semantics,
    String key,
    String value, {
    String? display,
  }) {
    final copied = _copied == key;
    return scheduleRow(
      tokens,
      label,
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 4,
        children: [
          Flexible(child: scheduleValue(tokens, display ?? value)),
          _iconButton(
            semantics,
            copied ? RoomKitIconName.checkSm : RoomKitIconName.copy,
            copied ? tokens.colors.accent : tokens.colors.foregroundSecondary,
            () => unawaited(_copyField(key, value)),
            extent: 28,
            iconSize: 14,
            pressedOpacity: 0.65,
          ),
        ],
      ),
    );
  }

  Widget _footer(RoomKitTokens tokens, AppLocalizations l10n, RoomInfo room) {
    final colors = tokens.colors;
    Widget button(
      String label,
      Color background,
      Color foreground,
      VoidCallback onPressed,
    ) => Expanded(
      child: RoomKitPressable(
        onPressed: onPressed,
        semanticsLabel: label,
        builder: (_, _, pressed) => Opacity(
          opacity: pressed ? 0.88 : 1,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(tokens.radii.control),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: Row(
          spacing: 12,
          children: [
            button(
              l10n.preRoomCopyInvite,
              colors.backgroundSurface,
              colors.foregroundPrimary,
              () => unawaited(_copyInvite(l10n, room)),
            ),
            button(
              l10n.calendarEnter,
              colors.accent,
              colors.foregroundOnAccent,
              () => _join(room),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadDetails() async {
    final id = widget.room.roomID;
    if (id.isEmpty) return;
    final request = ++_request;
    bool isActive() => mounted && request == _request;
    final (info, attendees) = await (
      RoomStore.shared.getRoomInfo(id),
      fetchAllScheduledAttendees(id, isActive: isActive),
    ).wait;
    if (!isActive()) return;
    setState(() {
      if (info.isSuccess && info.roomInfo != null) {
        _fetchedPassword = info.roomInfo?.password?.trim() ?? '';
      }
      if (attendees != null) _attendees = attendees;
    });
  }

  Future<void> _edit(RoomInfo room) async {
    final updated = await widget.onEdit!(context, room);
    if (!mounted) return;
    if (updated != null) setState(() => _fallback = updated);
    unawaited(_loadDetails());
  }

  Future<void> _cancel(RoomInfo room) async {
    final cancelled = await ScheduleCancelDialog.show(context, room: room);
    if (cancelled && mounted) _back();
  }

  Future<void> _copyField(String key, String value) async {
    if (value.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value.trim()));
    if (!mounted) return;
    setState(() => _copied = key);
    _copyTimer?.cancel();
    _copyTimer = Timer(
      const Duration(milliseconds: 1600),
      () => setState(() => _copied = null),
    );
  }

  String _startLabel(AppLocalizations l10n, RoomInfo room) =>
      '${room.localStartTime.fullDateText(l10n)} ${room.startClock}';

  Future<void> _copyInvite(AppLocalizations l10n, RoomInfo room) async {
    final sep = l10n.preRoomLabelSep;
    final password = _password(room);
    final link = RoomKitConfig.shareLinkOf(room.roomID);
    final lines = [
      '${l10n.preRoomMeetingName}$sep${room.roomName.trim()}',
      '${l10n.scheduleStartTime}$sep${_startLabel(l10n, room)}',
      '${l10n.invitationRoomId}$sep${room.formattedRoomID}',
      if (password.isNotEmpty) '${l10n.schedulePassword}$sep$password',
      if (link != null && link.isNotEmpty) '${l10n.invitationLink}$sep$link',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (mounted) {
      RoomKitToast.show(
        context,
        message: l10n.preRoomInviteCopied,
        showIcon: false,
      );
    }
  }

  void _back() {
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
  }

  void _join(RoomInfo room) {
    final onJoin = widget.onJoin;
    _back();
    onJoin?.call(room.roomID);
  }
}

Future<void> _push(BuildContext context, Widget page) {
  final reduceMotion = RoomKitTheme.tokens.reduceMotion;
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => RoomKitThemeBinding(child: page),
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        Animation<Offset> slide(
          Animation<double> parent,
          Offset begin,
          Offset end,
        ) => Tween(begin: begin, end: end).animate(
          CurvedAnimation(
            parent: parent,
            curve: const Cubic(0.32, 0.72, 0, 1),
            reverseCurve: Curves.linear,
          ),
        );
        return SlideTransition(
          position: slide(
            secondaryAnimation,
            Offset.zero,
            const Offset(-0.3, 0),
          ),
          child: SlideTransition(
            position: slide(animation, const Offset(1, 0), Offset.zero),
            child: child,
          ),
        );
      },
    ),
  );
}
