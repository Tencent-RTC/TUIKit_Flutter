import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import '../schedule_form.dart';
import '../schedule_time.dart';
import 'schedule_details.dart';

class ScheduledListMobile extends StatelessWidget {
  const ScheduledListMobile({
    super.key,
    required this.rooms,
    required this.loading,
    required this.selfUserID,
    required this.onJoin,
  });

  final List<RoomInfo> rooms;
  final bool loading;
  final String selfUserID;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final radius = tokens.product == RoomKitProduct.meeting
        ? 8.0
        : tokens.radii.large;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.colors.backgroundSurface,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context, tokens),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, RoomKitTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Row(
        spacing: 8,
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: tokens.colors.accent,
              borderRadius: BorderRadius.circular(tokens.radii.pill),
            ),
          ),
          Text(
            AppLocalizations.of(context).preRoomAgenda,
            style: TextStyle(
              fontSize: tokens.fontSizes.large,
              fontWeight: FontWeight.w600,
              color: tokens.colors.foregroundPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (loading) {
      return Center(
        child: RoomKitLoading(
          size: 36,
          tip: AppLocalizations.of(context).calendarLoading,
        ),
      );
    }
    if (rooms.isEmpty) {
      return const _MobileEmpty();
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: _groupedByDay(context),
    );
  }

  List<Widget> _groupedByDay(BuildContext context) {
    final rows = <Widget>[];
    DateTime? lastDay;
    for (final room in rooms) {
      final day = room.startDay;
      if (lastDay == null || !day.isSameDayAs(lastDay)) {
        rows.add(_DayLabel(day: day, isFirst: lastDay == null));
        lastDay = day;
      }
      rows.add(
        _RoomRow(
          key: ValueKey(room.roomID),
          room: room,
          isOwner: room.isScheduledBy(selfUserID),
          onJoin: onJoin,
        ),
      );
    }
    return rows;
  }
}

class _MobileEmpty extends StatelessWidget {
  const _MobileEmpty();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final artWidth = math.min(232.0, constraints.maxWidth * 0.78);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 64),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  SizedBox(
                    width: artWidth,
                    height: artWidth / 2,
                    child: RoomKitIcon(
                      name: RoomKitIconName.agendaEmpty,
                      size: artWidth,
                      color: tokens.colors.accent,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).calendarEmptyRecent,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: tokens.fontSizes.large,
                      height: 1.3,
                      color: tokens.colors.foregroundSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel({required this.day, required this.isFirst});

  final DateTime day;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: EdgeInsets.only(top: isFirst ? 10 : 18, bottom: 2),
      decoration: isFirst
          ? null
          : BoxDecoration(
              border: Border(top: BorderSide(color: tokens.colors.border)),
            ),
      child: Text(
        day.dateWithWeekday(AppLocalizations.of(context)),
        style: TextStyle(
          fontSize: tokens.fontSizes.medium,
          fontWeight: FontWeight.w500,
          color: tokens.colors.foregroundTertiary,
        ),
      ),
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    super.key,
    required this.room,
    required this.isOwner,
    required this.onJoin,
  });

  final RoomInfo room;
  final bool isOwner;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final isLive = room.isRunning;
    final metaStyle = TextStyle(
      fontSize: tokens.fontSizes.small,
      height: 1.2,
      color: colors.foregroundTertiary,
    );
    final metaDot = Container(
      width: 2,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.foregroundTertiary.withValues(alpha: 0.55),
      ),
    );
    return RoomKitPressable(
      onPressed: () => unawaited(
        ScheduleDetails.open(
          context,
          room: room,
          onJoin: onJoin,
          onEdit: (context, target) => ScheduleForm.edit(context, room: target),
        ),
      ),
      semanticsLabel: room.roomName,
      builder: (context, _, isPressed) => Opacity(
        opacity: isPressed ? 0.92 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              SizedBox(
                width: 48,
                child: Column(
                  spacing: 2,
                  children: [
                    Text(
                      room.startClock,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.large,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        letterSpacing: tokens.fontSizes.large * -0.02,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: isLive
                            ? colors.accent
                            : colors.foregroundPrimary,
                      ),
                    ),
                    Text(
                      isLive
                          ? l10n.calendarStatusLive
                          : l10n.calendarStatusSoon,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.small,
                        fontWeight: isLive ? FontWeight.w700 : FontWeight.w600,
                        height: 1.2,
                        color: isLive
                            ? colors.accent
                            : colors.foregroundTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      room.roomName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.large,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: colors.foregroundPrimary,
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 2,
                      children: [
                        if (isOwner) ...[
                          const UnconstrainedBox(child: _OwnerBadge()),
                          metaDot,
                        ],
                        Text(room.clockRange, style: metaStyle),
                        if (room.roomID.isNotEmpty) ...[
                          metaDot,
                          Text(room.roomID, style: metaStyle),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              _EnterButton(
                isLive: isLive,
                onPressed: () => onJoin(room.roomID),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerBadge extends StatelessWidget {
  const _OwnerBadge();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.colors.accentSoft,
        borderRadius: BorderRadius.circular(tokens.radii.small),
      ),
      child: Text(
        AppLocalizations.of(context).calendarOwner,
        style: TextStyle(
          fontSize: tokens.fontSizes.extraSmall,
          fontWeight: FontWeight.w600,
          height: 1,
          color: tokens.colors.accent,
        ),
      ),
    );
  }
}

class _EnterButton extends StatelessWidget {
  const _EnterButton({required this.isLive, required this.onPressed});

  final bool isLive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final label = AppLocalizations.of(context).calendarEnter;
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Opacity(
        opacity: isPressed ? 0.88 : 1,
        child: Transform.scale(
          scale: isPressed ? 0.98 : 1,
          child: Container(
            height: 30,
            constraints: const BoxConstraints(minWidth: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isLive
                  ? colors.accentSoft
                  : colors.backgroundSurfaceSecondary,
              borderRadius: BorderRadius.circular(tokens.radii.pill),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                fontWeight: isLive ? FontWeight.w600 : FontWeight.w500,
                color: isLive ? colors.accent : colors.foregroundSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
