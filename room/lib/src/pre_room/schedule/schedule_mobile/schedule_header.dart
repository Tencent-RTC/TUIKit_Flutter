import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class ScheduleHeader extends StatelessWidget {
  const ScheduleHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final color = tokens.colors.foregroundPrimary;
    return ColoredBox(
      color: tokens.colors.backgroundSurface,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              RoomKitPressable(
                onPressed: onBack,
                semanticsLabel: AppLocalizations.of(context).preRoomBack,
                builder: (_, _, pressed) => Opacity(
                  opacity: onBack == null
                      ? tokens.disabledOpacity
                      : pressed
                      ? 0.72
                      : 1,
                  child: SizedBox.square(
                    dimension: 40,
                    child: Center(
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: RoomKitIcon(
                          name: RoomKitIconName.collapse,
                          size: 22,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.extraLarge,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
              SizedBox.square(
                dimension: 40,
                child: trailing == null ? null : Center(child: trailing),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget scheduleGroup(RoomKitTokens tokens, List<Widget> children) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  decoration: BoxDecoration(
    color: tokens.colors.backgroundSurface,
    borderRadius: BorderRadius.circular(
      tokens.product == RoomKitProduct.meeting ? 8 : tokens.radii.control,
    ),
  ),
  child: Column(children: children),
);

Widget scheduleLabel(RoomKitTokens tokens, String text) => ConstrainedBox(
  constraints: const BoxConstraints(minWidth: 88),
  child: Text(
    text,
    style: TextStyle(
      fontSize: tokens.fontSizes.large,
      color: tokens.colors.foregroundPrimary,
    ),
  ),
);

Widget scheduleRow(
  RoomKitTokens tokens,
  String label,
  Widget value, {
  double? height,
}) {
  final row = Row(
    spacing: 16,
    children: [
      scheduleLabel(tokens, label),
      Expanded(child: value),
    ],
  );
  return height == null
      ? ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: row,
        )
      : SizedBox(height: height, child: row);
}

Widget scheduleValue(
  RoomKitTokens tokens,
  String text, {
  bool placeholder = false,
}) => Text(
  text,
  textAlign: TextAlign.end,
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  style: TextStyle(
    fontSize: tokens.fontSizes.large,
    color: placeholder
        ? tokens.colors.foregroundTertiary
        : tokens.colors.foregroundSecondary,
  ),
);

Widget scheduleChevron(RoomKitTokens tokens) => Transform.rotate(
  angle: -math.pi / 2,
  child: RoomKitIcon(
    name: RoomKitIconName.collapse,
    size: 16,
    color: tokens.colors.foregroundTertiary,
  ),
);
