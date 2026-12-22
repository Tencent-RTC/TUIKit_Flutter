import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

/// Entry card of the pre-room page: quick meeting, schedule, join by number.
///
/// Hosts the whole "how to enter a room" surface so the stage page only needs
/// to supply callbacks. It never touches the SDK itself.
class JoinCard extends StatefulWidget {
  const JoinCard({
    super.key,
    required this.busy,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
  });

  final bool busy;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;

  @override
  State<JoinCard> createState() => _JoinCardState();
}

class _JoinCardState extends State<JoinCard> {
  final TextEditingController _roomID = TextEditingController();

  bool get _canJoin => _roomID.text.trim().isNotEmpty && !widget.busy;

  @override
  void dispose() {
    _roomID.dispose();
    super.dispose();
  }

  void _join() {
    if (_canJoin) {
      widget.onJoin(_roomID.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
      decoration: BoxDecoration(
        color: colors.backgroundSurface,
        borderRadius: BorderRadius.circular(
          tokens.product == RoomKitProduct.meeting
              ? 8
              : tokens.radii.extraLarge,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: _ActionButton(
                      isPrimary: true,
                      icon: RoomKitIconName.cam,
                      title: l10n.preRoomCreateTitle,
                      subtitle: l10n.preRoomCreateSub,
                      onPressed: widget.busy ? null : widget.onCreate,
                    ),
                  ),
                  Expanded(
                    child: _ActionButton(
                      isPrimary: false,
                      icon: RoomKitIconName.calendar,
                      title: l10n.preRoomScheduleTitle,
                      subtitle: l10n.preRoomScheduleSub,
                      onPressed: widget.busy ? null : widget.onSchedule,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(child: Container(height: 1, color: colors.border)),
              Text(
                l10n.preRoomOrJoin,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  color: colors.foregroundTertiary,
                ),
              ),
              Expanded(child: Container(height: 1, color: colors.border)),
            ],
          ),
          RoomKitInput(
            controller: _roomID,
            maxLength: 13,
            height: 52,
            placeholder: l10n.preRoomRoomIdPlaceholder,
            disabled: widget.busy,
            prefix: const RoomKitIcon(name: RoomKitIconName.hash, size: 16),
            suffix: _JoinButton(onPressed: _canJoin ? _join : null),
            onInput: (_) => setState(() {}),
            onSubmitted: (_) => _join(),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.isPrimary,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final bool isPrimary;
  final RoomKitIconName icon;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.product == RoomKitProduct.meeting
        ? tokens.skin.controlRadius
        : tokens.skin.panelRadius;

    return RoomKitPressable(
      excludeSemantics: false,
      onPressed: onPressed,
      semanticsLabel: '$title, $subtitle',
      builder: (context, isHovered, _) {
        final foreground = isPrimary
            ? colors.foregroundOnAccent
            : colors.foregroundPrimary;
        final background = isPrimary
            ? isHovered
                  ? colors.accentHover
                  : colors.accent
            : isHovered
            ? colors.accentSoft
            : tokens.isLight
            ? colors.backgroundRaised
            : colors.backgroundSurface;
        final button = AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            border: Border.all(
              color: isPrimary ? Colors.transparent : colors.border,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: ExcludeSemantics(
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? colors.foregroundOnAccent.withValues(
                            alpha: colors.foregroundOnAccent.a * 0.22,
                          )
                        : colors.accentSoft,
                    borderRadius: BorderRadius.circular(
                      tokens.skin.controlRadius,
                    ),
                  ),
                  child: RoomKitIcon(
                    name: icon,
                    size: 16,
                    color: isPrimary
                        ? colors.foregroundOnAccent
                        : colors.accent,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.medium,
                          fontWeight: FontWeight.w600,
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Opacity(
                        opacity: 0.75,
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: tokens.fontSizes.small,
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isPrimary
                      ? 0.7
                      : isHovered
                      ? 0.8
                      : 0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    transform: Matrix4.translationValues(
                      isPrimary || isHovered ? 0 : -6,
                      0,
                      0,
                    ),
                    child: RoomKitIcon(
                      name: RoomKitIconName.arrowRight,
                      size: 16,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        if (!isPrimary) {
          return button;
        }
        return TweenAnimationBuilder<double>(
          tween: Tween(end: isHovered ? 1.06 : 1),
          duration: const Duration(milliseconds: 200),
          curve: Curves.ease,
          child: button,
          builder: (context, brightness, child) => ColorFiltered(
            colorFilter: ColorFilter.matrix([
              brightness, 0, 0, 0, 0, //
              0, brightness, 0, 0, 0, //
              0, 0, brightness, 0, 0, //
              0, 0, 0, 1, 0, //
            ]),
            child: child,
          ),
        );
      },
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final enabled = onPressed != null;
    final label = AppLocalizations.of(context).roomEntryJoin;

    return RoomKitTooltip(
      content: label,
      placement: RoomKitTooltipPlacement.top,
      size: RoomKitTooltipSize.sm,
      child: RoomKitPressable(
        excludeSemantics: false,
        onPressed: onPressed,
        semanticsLabel: label,
        builder: (context, isHovered, _) => Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled
                ? isHovered
                      ? colors.accentHover
                      : colors.accent
                : colors.backgroundHover,
            border: Border.all(
              color: enabled ? colors.accent : Colors.transparent,
            ),
            borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: colors.accent.withValues(
                        alpha: colors.accent.a * 0.35,
                      ),
                      offset: const Offset(0, 4),
                      blurRadius: 11.258,
                    ),
                  ]
                : null,
          ),
          child: RoomKitIcon(
            name: RoomKitIconName.arrowRight,
            size: 16,
            color: enabled
                ? colors.foregroundOnAccent
                : colors.foregroundTertiary,
          ),
        ),
      ),
    );
  }
}
