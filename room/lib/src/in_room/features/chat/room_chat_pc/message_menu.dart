import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class MessageMenu extends StatelessWidget {
  const MessageMenu({super.key, required this.onDelete, this.onRecall});

  final VoidCallback? onRecall;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return Container(
      width: 112,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: tokens.colors.backgroundRaised,
        borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        border: Border.all(color: tokens.colors.borderStrong),
        boxShadow: [
          BoxShadow(
            color: tokens.colors.backgroundInverse.withValues(alpha: 0.18),
            offset: const Offset(0, 6),
            blurRadius: 14.72,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onRecall != null)
            _MessageMenuItem(
              label: l10n.roomChatRecall,
              icon: RoomKitIconName.recall,
              onPressed: onRecall!,
            ),
          _MessageMenuItem(
            label: l10n.roomChatDelete,
            icon: RoomKitIconName.delete,
            danger: true,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MessageMenuItem extends StatefulWidget {
  const _MessageMenuItem({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final RoomKitIconName icon;
  final VoidCallback onPressed;
  final bool danger;

  @override
  State<_MessageMenuItem> createState() => _MessageMenuItemState();
}

class _MessageMenuItemState extends State<_MessageMenuItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final color = widget.danger
        ? tokens.colors.danger
        : tokens.colors.foregroundPrimary;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: _hovered && tokens.supportsHover
                ? tokens.colors.backgroundHoverStrong
                : null,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: Row(
            spacing: 8,
            children: [
              RoomKitIcon(name: widget.icon, size: 14, color: color),
              Flexible(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.small,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
