import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class ParticipantButton extends StatelessWidget {
  const ParticipantButton({super.key, this.active = false, this.onPressed});

  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, room, _) {
        final count = room?.participantCount ?? 0;
        return ToolbarButton(
          icon: const RoomKitIcon(name: RoomKitIconName.members),
          label: l10n.participantsPanel,
          active: active,
          onPressed: onPressed,
          badge: Positioned(
            top: tokens.isMobile ? 4 : 2,
            left: tokens.isMobile ? 30 : null,
            right: tokens.isMobile ? null : 3,
            height: 12,
            child: IgnorePointer(
              child: Center(
                child: Text(
                  count > 99 ? '99+' : '$count',
                  style: TextStyle(
                    fontSize: tokens.fontSizes.extraSmall,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1,
                    letterSpacing: tokens.fontSizes.extraSmall * -0.03,
                    color: active
                        ? tokens.colors.accent
                        : tokens.colors.foregroundPrimary,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
