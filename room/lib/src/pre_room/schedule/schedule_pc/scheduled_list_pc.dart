import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_cancel_dialog.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_form.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_pc/schedule_invite_card.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';

class ScheduledListPC extends StatefulWidget {
  const ScheduledListPC({
    super.key,
    required this.rooms,
    required this.today,
    required this.now,
    required this.loading,
    required this.selfUserID,
    required this.onJoin,
  });

  final List<RoomInfo> rooms;
  final DateTime today;
  final DateTime now;
  final bool loading;
  final String selfUserID;
  final ValueChanged<String> onJoin;

  @override
  State<ScheduledListPC> createState() => _ScheduledListPCState();
}

class _ScheduledListPCState extends State<ScheduledListPC> {
  late DateTime _selectedDay = widget.today;
  int _weekOffset = 0;

  DateTime get _firstDay => widget.today.plusDays(_weekOffset * 7);

  @override
  void didUpdateWidget(covariant ScheduledListPC oldWidget) {
    super.didUpdateWidget(oldWidget);
    final today = widget.today;
    if (today.isSameDayAs(oldWidget.today)) return;
    if (!_selectedDay.isWithinScheduleWindow(today)) _selectedDay = today;
    // Compare calendar dates without counting a DST transition as a short day.
    DateTime utcDate(DateTime day) =>
        DateTime.utc(day.year, day.month, day.day);
    _weekOffset = utcDate(_selectedDay).difference(utcDate(today)).inDays ~/ 7;
  }

  void _selectWeek(int offset) {
    setState(() {
      _weekOffset = offset;
      _selectedDay = _firstDay;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(28),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.colors.backgroundSurface,
        borderRadius: BorderRadius.circular(
          tokens.product == RoomKitProduct.meeting
              ? 8
              : tokens.radii.extraLarge,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(tokens, l10n),
          if (!widget.loading) _dayStrip(tokens, l10n),
          Expanded(child: _body(tokens, l10n)),
        ],
      ),
    );
  }

  Widget _header(RoomKitTokens tokens, AppLocalizations l10n) {
    final colors = tokens.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n.calendarTitle,
            style: TextStyle(
              fontSize: tokens.fontSizes.large,
              fontWeight: FontWeight.w600,
              color: colors.foregroundPrimary,
            ),
          ),
          const Spacer(),
          if (!widget.loading)
            Row(
              spacing: 4,
              children: [
                _navButton(
                  tokens,
                  icon: RoomKitIconName.chevronLeft,
                  onPressed: _weekOffset > 0
                      ? () => _selectWeek(_weekOffset - 1)
                      : null,
                ),
                _navButton(
                  tokens,
                  icon: RoomKitIconName.chevronRight,
                  onPressed: _weekOffset < scheduleWindowWeeks - 1
                      ? () => _selectWeek(_weekOffset + 1)
                      : null,
                ),
                _navButton(
                  tokens,
                  text: l10n.calendarToday,
                  onPressed: () => _selectWeek(0),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _navButton(
    RoomKitTokens tokens, {
    RoomKitIconName? icon,
    String? text,
    required VoidCallback? onPressed,
  }) {
    final colors = tokens.colors;
    return Opacity(
      opacity: onPressed == null ? tokens.disabledOpacity : 1,
      child: RoomKitPressable(
        onPressed: onPressed,
        semanticsLabel: text,
        builder: (_, hovered, _) {
          final foreground = hovered
              ? colors.foregroundPrimary
              : colors.foregroundSecondary;
          return Container(
            width: icon == null ? null : 28,
            height: 28,
            padding: EdgeInsets.symmetric(horizontal: icon == null ? 10 : 0),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hovered
                  ? colors.backgroundHoverStrong
                  : colors.backgroundSurfaceSecondary,
              borderRadius: BorderRadius.circular(tokens.radii.small),
            ),
            child: icon != null
                ? RoomKitIcon(name: icon, size: 14, color: foreground)
                : Text(
                    text!,
                    style: TextStyle(
                      fontSize: tokens.fontSizes.small,
                      fontWeight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _dayStrip(RoomKitTokens tokens, AppLocalizations l10n) {
    final eventDays = {for (final room in widget.rooms) room.startDay};
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        spacing: 6,
        children: [
          for (var index = 0; index < 7; index++)
            Expanded(
              child: _dayCell(
                tokens,
                l10n,
                _firstDay.plusDays(index),
                eventDays,
              ),
            ),
        ],
      ),
    );
  }

  Widget _dayCell(
    RoomKitTokens tokens,
    AppLocalizations l10n,
    DateTime day,
    Set<DateTime> eventDays,
  ) {
    final colors = tokens.colors;
    final selected = day.isSameDayAs(_selectedDay);
    final today = day.isSameDayAs(widget.now);
    final weekday = today ? l10n.calendarToday : day.weekdayLabel(l10n);
    final foreground = selected
        ? colors.foregroundOnAccent
        : today
        ? colors.accent
        : colors.foregroundPrimary;
    return RoomKitPressable(
      onPressed: () => setState(() => _selectedDay = day),
      selected: selected,
      semanticsLabel: weekday,
      builder: (_, hovered, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? colors.accent
              : hovered
              ? colors.backgroundSurfaceSecondary
              : null,
          borderRadius: BorderRadius.circular(tokens.radii.control),
        ),
        child: Column(
          children: [
            Text(
              weekday,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.extraSmall,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.6,
                color: selected || today
                    ? foreground
                    : foreground.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: foreground,
              ),
            ),
            Container(
              width: 3,
              height: 3,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: eventDays.contains(day)
                    ? (selected ? colors.foregroundOnAccent : colors.accent)
                    : colors.accent.withValues(alpha: 0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(RoomKitTokens tokens, AppLocalizations l10n) {
    if (widget.loading) {
      return Center(
        child: RoomKitLoading(
          variant: RoomKitLoadingVariant.card,
          tip: l10n.calendarLoading,
        ),
      );
    }
    final rooms = widget.rooms
        .where((room) => room.startDay.isSameDayAs(_selectedDay))
        .toList();
    if (rooms.isEmpty) return _emptyDay(tokens, l10n.calendarEmptyDay);
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 2),
        itemCount: rooms.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (_, index) => _ScheduleRow(
          key: ValueKey(rooms[index].roomID),
          room: rooms[index],
          selfUserID: widget.selfUserID,
          now: widget.now,
          onJoin: widget.onJoin,
        ),
      ),
    );
  }

  Widget _emptyDay(RoomKitTokens tokens, String message) {
    final colors = tokens.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.backgroundSurfaceSecondary,
                borderRadius: BorderRadius.circular(tokens.radii.control),
              ),
              child: RoomKitIcon(
                name: RoomKitIconName.calendar,
                size: 18,
                color: colors.foregroundTertiary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                color: colors.foregroundTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleRow extends StatefulWidget {
  const _ScheduleRow({
    super.key,
    required this.room,
    required this.selfUserID,
    required this.now,
    required this.onJoin,
  });

  final RoomInfo room;
  final String selfUserID;
  final DateTime now;
  final ValueChanged<String> onJoin;

  @override
  State<_ScheduleRow> createState() => _ScheduleRowState();
}

class _ScheduleRowState extends State<_ScheduleRow> {
  bool _menuOpen = false;
  bool _hovered = false;

  bool get _canManage =>
      widget.room.canManageSchedule(widget.selfUserID, widget.now);

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final colors = tokens.colors;
    final room = widget.room;
    final isLive = room.isRunning;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            colors.foregroundPrimary.withValues(alpha: _hovered ? 0.062 : 0.03),
            colors.backgroundSurface,
          ),
          borderRadius: BorderRadius.circular(tokens.radii.control),
        ),
        child: IntrinsicHeight(
          child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 48,
                child: Column(
                  spacing: 2,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      room.startClock,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.medium,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.28,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: colors.foregroundSecondary,
                      ),
                    ),
                    Text(
                      isLive
                          ? l10n.calendarStatusLive
                          : l10n.calendarStatusUpcoming,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.small,
                        fontWeight: isLive ? FontWeight.w700 : FontWeight.w600,
                        color: isLive
                            ? colors.accent
                            : colors.foregroundTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: isLive
                      ? colors.accent
                      : colors.accent.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(tokens.radii.extraLarge),
                ),
              ),
              Expanded(
                child: Column(
                  spacing: 4,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.roomName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.medium,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: colors.foregroundPrimary,
                      ),
                    ),
                    _meta(tokens, l10n),
                  ],
                ),
              ),
              Row(
                spacing: 4,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _menu(tokens, l10n),
                  _action(
                    tokens,
                    l10n.calendarShare,
                    icon: RoomKitIconName.shareLink,
                    onPressed: () =>
                        ScheduleInviteCard.showInvite(context, room: room),
                  ),
                  _action(
                    tokens,
                    l10n.calendarJoin,
                    highlighted: isLive,
                    onPressed: () => widget.onJoin(room.roomID),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(RoomKitTokens tokens, AppLocalizations l10n) {
    final room = widget.room;
    final colors = tokens.colors;
    final style = TextStyle(
      fontSize: tokens.fontSizes.small,
      height: 1.2,
      color: colors.foregroundTertiary,
    );
    final separator = Container(
      width: 2,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.foregroundTertiary.withValues(alpha: 0.55),
      ),
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 2,
      children: [
        if (room.isScheduledBy(widget.selfUserID)) ...[
          UnconstrainedBox(
            child: Container(
              height: 16,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                l10n.calendarOwner,
                maxLines: 1,
                style: TextStyle(
                  fontSize: tokens.fontSizes.extraSmall,
                  fontWeight: FontWeight.w600,
                  height: 1,
                  color: colors.accent,
                ),
              ),
            ),
          ),
          separator,
        ],
        Text(room.clockRange, style: style),
        if (room.roomID.isNotEmpty) ...[
          separator,
          Text(room.roomID, style: style),
        ],
      ],
    );
  }

  Widget _menu(RoomKitTokens tokens, AppLocalizations l10n) {
    final room = widget.room;
    return RoomKitPopover(
      open: _menuOpen,
      placement: RoomKitPopoverPlacement.bottom,
      alignment: RoomKitPopoverAlignment.end,
      onClose: () => setState(() => _menuOpen = false),
      content: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _menuItem(
              tokens,
              l10n.scheduleViewDetail,
              () => ScheduleInviteCard.showDetail(context, room: room),
            ),
            if (_canManage) ...[
              _menuItem(
                tokens,
                l10n.scheduleEditRoom,
                () => ScheduleForm.edit(context, room: room),
              ),
              _menuItem(
                tokens,
                l10n.scheduleCancelRoom,
                () => ScheduleCancelDialog.show(context, room: room),
                danger: true,
              ),
            ],
          ],
        ),
      ],
      child: _action(
        tokens,
        l10n.calendarMore,
        icon: RoomKitIconName.more,
        highlighted: _menuOpen,
        onPressed: () => setState(() => _menuOpen = !_menuOpen),
      ),
    );
  }

  Widget _menuItem(
    RoomKitTokens tokens,
    String label,
    Future<void> Function() action, {
    bool danger = false,
  }) {
    final colors = tokens.colors;
    return RoomKitPressable(
      onPressed: () {
        setState(() => _menuOpen = false);
        unawaited(action());
      },
      builder: (_, hovered, _) => Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: hovered ? colors.backgroundHover : null,
          borderRadius: BorderRadius.circular(tokens.radii.small),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: tokens.fontSizes.medium,
            color: danger ? colors.danger : colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }

  Widget _action(
    RoomKitTokens tokens,
    String label, {
    required VoidCallback onPressed,
    RoomKitIconName? icon,
    bool highlighted = false,
  }) {
    final colors = tokens.colors;
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: icon == null ? null : label,
      builder: (_, hovered, _) {
        final active = hovered || highlighted;
        final color = active ? colors.accent : colors.foregroundSecondary;
        return Container(
          width: icon == null ? null : 28,
          height: 28,
          padding: icon == null
              ? const EdgeInsets.symmetric(horizontal: 12)
              : null,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: icon != null
                ? (active ? colors.backgroundHover : null)
                : active
                ? colors.accentSoft
                : Color.alphaBlend(
                    colors.foregroundPrimary.withValues(alpha: 0.075),
                    colors.backgroundSurface,
                  ),
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: icon != null
              ? RoomKitIcon(name: icon, size: 16, color: color)
              : Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.small,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
        );
      },
    );
  }
}
