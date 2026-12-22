import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';

class ScheduleCalendar extends StatefulWidget {
  const ScheduleCalendar({
    super.key,
    required this.day,
    required this.onChanged,
  });

  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  @override
  State<ScheduleCalendar> createState() => _ScheduleCalendarState();
}

class _ScheduleCalendarState extends State<ScheduleCalendar> {
  bool _open = false;
  DateTime get _selectedMonth => DateTime(widget.day.year, widget.day.month);
  late DateTime _month = _selectedMonth;

  @override
  void didUpdateWidget(covariant ScheduleCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.day.isSameDayAs(oldWidget.day)) _month = _selectedMonth;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final colors = tokens.colors;
    return RoomKitPopover(
      open: _open,
      placement: RoomKitPopoverPlacement.bottom,
      alignment: RoomKitPopoverAlignment.start,
      onClose: () => setState(() => _open = false),
      content: [_calendar(tokens, l10n)],
      child: RoomKitPressable(
        onPressed: () => setState(() {
          _open = !_open;
          _month = _selectedMonth;
        }),
        semanticsLabel: l10n.scheduleStart,
        builder: (_, hovered, _) => Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colors.backgroundRaised,
            border: Border.all(
              color: _open || hovered ? colors.accent : colors.border,
            ),
            borderRadius: BorderRadius.circular(tokens.radii.control),
          ),
          child: Row(
            spacing: 6,
            children: [
              RoomKitIcon(
                name: RoomKitIconName.calendar,
                size: 14,
                color: colors.foregroundTertiary,
              ),
              Expanded(
                child: Text(
                  widget.day.fullDateText(l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    color: colors.foregroundPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar(RoomKitTokens tokens, AppLocalizations l10n) {
    final colors = tokens.colors;
    final gridStart = _month.plusDays(-(_month.weekday % 7));
    final days = ScheduleTime.days(DateTime.now());
    final today = days.first;
    final lastDay = days.last;
    final weekdays = [
      l10n.scheduleCalSun,
      l10n.scheduleCalMon,
      l10n.scheduleCalTue,
      l10n.scheduleCalWed,
      l10n.scheduleCalThu,
      l10n.scheduleCalFri,
      l10n.scheduleCalSat,
    ];
    final weekdayStyle = TextStyle(
      fontSize: tokens.fontSizes.small,
      fontWeight: FontWeight.w500,
      color: colors.foregroundTertiary,
    );
    Widget weekRow(Widget Function(int) cell) => Row(
      children: [
        for (var index = 0; index < 7; index++) Expanded(child: cell(index)),
      ],
    );
    return Container(
      width: 292,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.radii.small),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.calendarMonthFull('${_month.year}', '${_month.month}'),
                    style: TextStyle(
                      fontSize: tokens.fontSizes.medium,
                      fontWeight: FontWeight.w600,
                      color: colors.foregroundPrimary,
                    ),
                  ),
                ),
                _monthNav(
                  tokens,
                  -1,
                  _month.isAfter(DateTime(today.year, today.month)),
                ),
                _monthNav(
                  tokens,
                  1,
                  _month.isBefore(DateTime(lastDay.year, lastDay.month)),
                ),
              ],
            ),
          ),
          weekRow(
            (index) => SizedBox(
              height: 24,
              child: Center(child: Text(weekdays[index], style: weekdayStyle)),
            ),
          ),
          for (var week = 0; week < 6; week++)
            weekRow((index) {
              final day = gridStart.plusDays(week * 7 + index);
              return _dayCell(
                tokens,
                day,
                today,
                enabled: !day.isBefore(today) && !day.isAfter(lastDay),
              );
            }),
        ],
      ),
    );
  }

  Widget _monthNav(RoomKitTokens tokens, int delta, bool enabled) {
    final colors = tokens.colors;
    return Opacity(
      opacity: enabled ? 1 : tokens.disabledOpacity,
      child: RoomKitPressable(
        onPressed: enabled
            ? () => setState(
                () => _month = DateTime(_month.year, _month.month + delta),
              )
            : null,
        builder: (_, hovered, _) => Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hovered ? colors.backgroundHoverStrong : null,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: RoomKitIcon(
            name: delta < 0
                ? RoomKitIconName.chevronLeft
                : RoomKitIconName.chevronRight,
            size: 14,
            color: hovered
                ? colors.foregroundPrimary
                : colors.foregroundSecondary,
          ),
        ),
      ),
    );
  }

  Widget _dayCell(
    RoomKitTokens tokens,
    DateTime day,
    DateTime today, {
    required bool enabled,
  }) {
    final colors = tokens.colors;
    final selected = day.isSameDayAs(widget.day);
    final color = selected
        ? colors.foregroundOnAccent
        : !enabled
        ? colors.foregroundTertiary.withValues(alpha: 0.3)
        : day.month != _month.month
        ? colors.foregroundTertiary.withValues(alpha: 0.45)
        : day.isSameDayAs(today)
        ? colors.accent
        : colors.foregroundPrimary;
    return RoomKitPressable(
      onPressed: enabled
          ? () {
              widget.onChanged(day);
              setState(() => _open = false);
            }
          : null,
      selected: selected,
      semanticsLabel: '${day.day}',
      builder: (_, hovered, _) => Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? colors.accent
              : hovered
              ? colors.accentSoft
              : null,
          borderRadius: BorderRadius.circular(tokens.radii.small),
        ),
        child: Text(
          '${day.day}',
          style: TextStyle(
            fontSize: tokens.fontSizes.small,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }
}
