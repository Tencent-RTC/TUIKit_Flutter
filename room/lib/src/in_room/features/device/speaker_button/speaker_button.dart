import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class SpeakerButton extends StatefulWidget {
  const SpeakerButton({super.key});

  @override
  State<SpeakerButton> createState() => _SpeakerButtonState();
}

class _SpeakerButtonState extends State<SpeakerButton> {
  bool _isPopupOpen = false;

  void _setPopupOpen(bool value) => setState(() => _isPopupOpen = value);

  void _selectRoute(AudioRoute route) {
    DeviceStore.shared.setAudioRoute(route);
    _setPopupOpen(false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<AudioRoute>(
      valueListenable: DeviceStore.shared.state.currentAudioRoute,
      builder: (context, route, _) {
        final isSpeaker = route == AudioRoute.speakerphone;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            ToolbarButton(
              icon: RoomKitIcon(
                name: isSpeaker
                    ? RoomKitIconName.speaker
                    : RoomKitIconName.earpiece,
              ),
              label: isSpeaker ? l10n.deviceSpeaker : l10n.deviceEarpiece,
              onPressed: () => _setPopupOpen(true),
            ),
            RoomKitPopup(
              open: _isPopupOpen,
              onClose: (_) => _setPopupOpen(false),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RouteRow(
                    icon: RoomKitIconName.speaker,
                    label: l10n.deviceSpeaker,
                    isSelected: isSpeaker,
                    onPressed: () => _selectRoute(AudioRoute.speakerphone),
                  ),
                  _RouteRow(
                    icon: RoomKitIconName.earpiece,
                    label: l10n.deviceEarpiece,
                    isSelected: !isSpeaker,
                    onPressed: () => _selectRoute(AudioRoute.earpiece),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final RoomKitIconName icon;
  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final foreground = isSelected
        ? tokens.colors.accent
        : tokens.colors.foregroundPrimary;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _, _) => Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          spacing: 12,
          children: [
            RoomKitIcon(name: icon, size: 20, color: foreground),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  color: foreground,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            if (isSelected)
              RoomKitIcon(
                name: RoomKitIconName.checkSm,
                size: 16,
                color: foreground,
              ),
          ],
        ),
      ),
    );
  }
}
