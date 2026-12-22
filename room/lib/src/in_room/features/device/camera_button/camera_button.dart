import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_badge.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/video_device_menu/video_device_menu.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';

class CameraButton extends StatefulWidget {
  const CameraButton({super.key, required this.onOpenSetting});

  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  State<CameraButton> createState() => _CameraButtonState();
}

class _CameraButtonState extends State<CameraButton> {
  final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomParticipantStore _participantStore =
      RoomParticipantStore.create(_roomID);

  bool _isOpening = false;

  bool get _isBlocked {
    final role = _participantStore.state.localParticipant.value?.role;
    final isAllDisabled =
        RoomStore.shared.state.currentRoom.value?.isAllCameraDisabled ?? false;
    return isAllDisabled &&
        role == ParticipantRole.generalUser &&
        DeviceStore.shared.state.cameraStatus.value != DeviceStatus.on;
  }

  Future<void> _toggle() async {
    if (_isOpening) {
      return;
    }
    if (DeviceStore.shared.state.cameraStatus.value == DeviceStatus.on) {
      DeviceStore.shared.closeLocalCamera();
      return;
    }
    await _open();
  }

  Future<void> _open() async {
    final device = DeviceStore.shared.state;
    if (!mounted ||
        _isOpening ||
        device.cameraStatus.value == DeviceStatus.on) {
      return;
    }
    if (_isBlocked) {
      RoomKitToast.show(
        context,
        message: AppLocalizations.of(context).deviceAllCamDisabled,
        type: RoomKitToastType.warning,
      );
      return;
    }
    _isOpening = true;
    try {
      final opened = await DeviceStore.shared.openLocalCamera(
        device.isFrontCamera.value,
      );
      if (!opened.isSuccess && mounted) {
        DeviceFault.handleOpenFailure(context, opened, retry: _open);
      }
    } finally {
      _isOpening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        DeviceStore.shared.state.cameraStatus,
        RoomStore.shared.state.currentRoom,
        _participantStore.state.localParticipant,
      ]),
      builder: (context, _) {
        final isOn =
            DeviceStore.shared.state.cameraStatus.value == DeviceStatus.on;
        final button = ToolbarButton(
          icon: DeviceFaultBadge(
            target: DeviceFaultTarget.camera,
            child: RoomKitIcon(
              name: isOn ? RoomKitIconName.cam : RoomKitIconName.camOff,
            ),
          ),
          label: isOn ? l10n.deviceCamClose : l10n.deviceCamOpen,
          menuLabel: l10n.cameraSettings,
          menu: (close) => [
            VideoDeviceMenu(
              onOpenSetting: (tab) {
                close();
                widget.onOpenSetting(tab);
              },
            ),
          ],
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
