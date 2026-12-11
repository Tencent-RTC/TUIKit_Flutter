import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

class ParticipantManageBar extends StatefulWidget {
  const ParticipantManageBar({super.key});

  @override
  State<ParticipantManageBar> createState() => _ParticipantManageBarState();
}

class _ParticipantManageBarState extends State<ParticipantManageBar> {
  late final RoomParticipantStore _store = RoomParticipantStore.create(
    RoomStore.shared.state.currentRoom.value?.roomID ?? '',
  );

  late final Listenable _changes = Listenable.merge([
    _store.state.localParticipant,
    RoomStore.shared.state.currentRoom,
  ]);

  bool _isMoreOpen = false;

  bool get _canManage =>
      (_store.state.localParticipant.value?.role ?? ParticipantRole.generalUser) !=
      ParticipantRole.generalUser;

  @override
  void initState() {
    super.initState();
    _changes.addListener(_closeIfNotAllowed);
  }

  @override
  void dispose() {
    _changes.removeListener(_closeIfNotAllowed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: _changes,
      builder: (context, _) {
        if (!_canManage) {
          return const SizedBox.shrink();
        }
        final room = RoomStore.shared.state.currentRoom.value;
        final isMicrophoneOff = room?.isAllMicrophoneDisabled ?? false;
        final isCameraOff = room?.isAllCameraDisabled ?? false;
        final isShareOwnerOnly = room?.isAllScreenShareDisabled ?? false;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: _ManageButton(
                  label: isMicrophoneOff ? l10n.participantsUnmuteAll : l10n.participantsMuteAll,
                  isOn: isMicrophoneOff,
                  onPressed: () => unawaited(
                    _disableAllDevices(
                      DeviceType.microphone,
                      disable: !isMicrophoneOff,
                      success: isMicrophoneOff
                          ? l10n.participantsUnmuteAllDone
                          : l10n.participantsMuteAllDone,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _ManageButton(
                  label: isCameraOff ? l10n.participantsCamOnAll : l10n.participantsCamOffAll,
                  isOn: isCameraOff,
                  onPressed: () => unawaited(
                    _disableAllDevices(
                      DeviceType.camera,
                      disable: !isCameraOff,
                      success: isCameraOff
                          ? l10n.participantsCamOnAllDone
                          : l10n.participantsCamOffAllDone,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RoomKitPopover(
                  open: _isMoreOpen,
                  alignment: RoomKitPopoverAlignment.end,
                  onClose: () => setState(() => _isMoreOpen = false),
                  content: [
                    _ShareMenuItem(
                      isOwnerOnly: isShareOwnerOnly,
                      onPressed: () {
                        setState(() => _isMoreOpen = false);
                        unawaited(
                          _disableAllDevices(
                            DeviceType.screenShare,
                            disable: !isShareOwnerOnly,
                            success: isShareOwnerOnly
                                ? l10n.participantsShareEveryoneDone
                                : l10n.participantsShareOwnerOnlyDone,
                          ),
                        );
                      },
                    ),
                  ],
                  child: _ManageButton(
                    label: l10n.roomMore,
                    onPressed: () => setState(() => _isMoreOpen = !_isMoreOpen),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _disableAllDevices(
    DeviceType device, {
    required bool disable,
    required String success,
  }) async {
    if (!_canManage) {
      return;
    }
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    final result = await _store.disableAllDevices(device: device, disable: disable);
    if (!page.mounted) {
      return;
    }
    if (result.isSuccess) {
      RoomKitToast.show(page, message: success);
    } else {
      RoomError.showToast(page, result);
    }
  }

  void _closeIfNotAllowed() {
    if (!_canManage) {
      _isMoreOpen = false;
    }
  }
}

class _ManageButton extends StatelessWidget {
  const _ManageButton({required this.label, required this.onPressed, this.isOn = false});

  final String label;
  final VoidCallback onPressed;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: RoomKitButton(
        variant: isOn ? RoomKitButtonVariant.primarySoft : RoomKitButtonVariant.secondary,
        size: RoomKitButtonSize.sm,
        pill: true,
        semanticsLabel: label,
        onPressed: onPressed,
        child: Flexible(
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

class _ShareMenuItem extends StatelessWidget {
  const _ShareMenuItem({required this.isOwnerOnly, required this.onPressed});

  final bool isOwnerOnly;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final label = isOwnerOnly ? l10n.participantsShareEveryone : l10n.participantsShareOwnerOnly;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, isHovered, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isHovered ? colors.backgroundHoverStrong : null,
          borderRadius: BorderRadius.circular(tokens.radii.small),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontSize: tokens.fontSizes.small,
            height: 1.35,
            color: isOwnerOnly ? colors.accent : colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }
}
