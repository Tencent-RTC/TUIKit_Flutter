import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/audio_device_menu/audio_device_menu.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_badge.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/mic_button/mic_level_icon.dart';

class MicButton extends StatefulWidget {
  const MicButton({super.key});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomParticipantStore _participantStore =
      RoomParticipantStore.create(_roomID);

  bool _isTurningOnMicrophone = false;

  bool get _isOn =>
      _participantStore.state.localParticipant.value?.microphoneStatus ==
      DeviceStatus.on;

  bool get _isBlocked {
    final role = _participantStore.state.localParticipant.value?.role;
    final isAllDisabled =
        RoomStore.shared.state.currentRoom.value?.isAllMicrophoneDisabled ??
        false;
    return isAllDisabled && role == ParticipantRole.generalUser && !_isOn;
  }

  Future<void> _toggle() async {
    if (_isTurningOnMicrophone) {
      return;
    }
    if (_isOn) {
      _participantStore.muteMicrophone();
      return;
    }
    await _turnOnMicrophone();
  }

  Future<void> _turnOnMicrophone() async {
    if (!mounted || _isTurningOnMicrophone || _isOn) {
      return;
    }
    if (_isBlocked) {
      RoomKitToast.show(
        context,
        message: AppLocalizations.of(context).deviceAllMicDisabled,
        type: RoomKitToastType.warning,
      );
      return;
    }
    _isTurningOnMicrophone = true;
    try {
      final openResult = await DeviceStore.shared.openLocalMicrophone();
      if (!mounted) {
        return;
      }
      if (!openResult.isSuccess) {
        DeviceFault.handleOpenFailure(
          context,
          openResult,
          retry: _turnOnMicrophone,
        );
        return;
      }
      final unmuteResult = await _participantStore.unmuteMicrophone();
      if (!unmuteResult.isSuccess && mounted) {
        RoomError.showToast(context, unmuteResult);
      }
    } finally {
      _isTurningOnMicrophone = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        RoomStore.shared.state.currentRoom,
        _participantStore.state.localParticipant,
      ]),
      builder: (context, _) {
        final isOn = _isOn;
        final button = ToolbarButton(
          icon: DeviceFaultBadge(
            target: DeviceFaultTarget.microphone,
            child: isOn
                ? const MicLevelIcon()
                : const RoomKitIcon(name: RoomKitIconName.micOff),
          ),
          label: isOn ? l10n.deviceMicClose : l10n.deviceMicOpen,
          menuLabel: l10n.micSettings,
          menu: (_) => const [AudioDeviceMenu()],
          onPressed: _toggle,
        );
        return Opacity(
          opacity: _isBlocked ? RoomKitTheme.of(context).disabledOpacity : 1,
          child: button,
        );
      },
    );
  }
}
