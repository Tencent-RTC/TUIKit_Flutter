import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/overflow_toolbar/overflow_toolbar.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/chat/chat_button/chat_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/chat/room_chat_pc/room_chat_pc.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/camera_button/camera_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/mic_button/mic_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/speaker_button/speaker_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_button/participant_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_list.dart';
import 'package:tencent_conference_uikit/src/in_room/features/recording/cloud_recording_button/cloud_recording_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/recording/cloud_recording_status/cloud_recording_status.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/current_room_info/current_room_info.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/local_network_info/local_network_info.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_mobile/screen_share_button_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_ios_launcher/screen_share_ios_launcher.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_placeholder_mobile/screen_share_placeholder_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/setting_button/setting_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_mobile/settings_dialog_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_mobile/room_foreground_service.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_mobile/screen_wake_lock.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/room_events.dart';

enum _Sheet { participants, chat }

class ConferenceViewMobile extends StatefulWidget {
  const ConferenceViewMobile({
    super.key,
    this.onExited,
    this.microphoneOn,
    this.cameraOn,
  });

  final ValueChanged<RoomExitKind>? onExited;
  final bool? microphoneOn;
  final bool? cameraOn;

  @override
  State<ConferenceViewMobile> createState() => _ConferenceViewMobileState();
}

class _ConferenceViewMobileState extends State<ConferenceViewMobile>
    with DeviceFaultPage<ConferenceViewMobile> {
  final _device = DeviceStore.shared.state;
  final _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  _Sheet? _openSheet;
  final _leaveButton = GlobalKey<LeaveRoomButtonState>();
  Orientation? _orientation;
  bool _areBarsHidden = false;
  late final ValueListenable<bool> _canRecord = CloudRecordingButton.canRecord(
    _roomID,
  );

  @override
  void initState() {
    super.initState();
    RoomKitConfig.applyDefaultMirror();
    ScreenWakeLock.enable();
    ScreenShareIOSLauncher.attach();
    RoomForegroundService.attach();
    _device.microphoneLastError.addListener(_onMicrophoneError);
    _device.cameraLastError.addListener(_onCameraError);
    if (widget.microphoneOn != null || widget.cameraOn != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_applyDevices());
        }
      });
    }
  }

  bool get _isCurrentRoom =>
      mounted &&
      _roomID.isNotEmpty &&
      RoomStore.shared.state.currentRoom.value?.roomID == _roomID;

  bool _isDeviceBlocked(DeviceFaultTarget target) {
    final room = RoomStore.shared.state.currentRoom.value;
    final role = RoomParticipantStore.create(
      _roomID,
    ).state.localParticipant.value?.role;
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    return room != null &&
        selfID != room.roomOwner.userID &&
        role != ParticipantRole.owner &&
        role != ParticipantRole.admin &&
        (target == DeviceFaultTarget.camera
            ? room.isAllCameraDisabled
            : room.isAllMicrophoneDisabled);
  }

  Future<void> _applyDevices() async {
    if (!_isCurrentRoom) {
      return;
    }
    final participant = RoomParticipantStore.create(_roomID);
    if (widget.microphoneOn != null) {
      if (widget.microphoneOn! &&
          !_isDeviceBlocked(DeviceFaultTarget.microphone)) {
        await _openDevice(DeviceFaultTarget.microphone);
      } else {
        participant.muteMicrophone();
        DeviceStore.shared.closeLocalMicrophone();
      }
    }
    if (!_isCurrentRoom) {
      return;
    }
    if (widget.cameraOn != null) {
      if (widget.cameraOn! && !_isDeviceBlocked(DeviceFaultTarget.camera)) {
        await _openDevice(DeviceFaultTarget.camera);
      } else {
        DeviceStore.shared.closeLocalCamera();
      }
    }
  }

  Future<void> _openDevice(DeviceFaultTarget target) async {
    if (!_isCurrentRoom) {
      return;
    }
    final isCamera = target == DeviceFaultTarget.camera;
    if (_isDeviceBlocked(target)) {
      final l10n = AppLocalizations.of(context);
      RoomKitToast.show(
        context,
        message: isCamera
            ? l10n.deviceAllCamDisabled
            : l10n.deviceAllMicDisabled,
        type: RoomKitToastType.warning,
      );
      return;
    }
    final opened = isCamera
        ? await DeviceStore.shared.openLocalCamera(_device.isFrontCamera.value)
        : await DeviceStore.shared.openLocalMicrophone();
    if (!mounted || !_isCurrentRoom) {
      return;
    }
    if (!opened.isSuccess) {
      DeviceFault.handleOpenFailure(
        context,
        opened,
        retry: () => _openDevice(target),
      );
    } else if (!isCamera) {
      final unmuted = await RoomParticipantStore.create(
        _roomID,
      ).unmuteMicrophone();
      if (mounted && _isCurrentRoom && !unmuted.isSuccess) {
        RoomError.showToast(context, unmuted);
      }
    }
  }

  void _onMicrophoneError() => DeviceFault.handleDeviceError(
    context,
    DeviceFaultTarget.microphone,
    _device.microphoneLastError.value,
    retry: () => _openDevice(DeviceFaultTarget.microphone),
  );

  void _onCameraError() => DeviceFault.handleDeviceError(
    context,
    DeviceFaultTarget.camera,
    _device.cameraLastError.value,
    retry: () => _openDevice(DeviceFaultTarget.camera),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final orientation = MediaQuery.orientationOf(context);
    if (orientation != _orientation) {
      _orientation = orientation;
      _areBarsHidden = orientation == Orientation.landscape;
    }
  }

  @override
  void dispose() {
    _device.microphoneLastError.removeListener(_onMicrophoneError);
    _device.cameraLastError.removeListener(_onCameraError);
    RoomForegroundService.detach();
    ScreenShareIOSLauncher.detach();
    ScreenWakeLock.disable();
    super.dispose();
  }

  void _toggleBars() => setState(() => _areBarsHidden = !_areBarsHidden);

  void _toggleSheet(_Sheet sheet) {
    setState(() => _openSheet = _openSheet == sheet ? null : sheet);
  }

  void _closeSheet() => setState(() => _openSheet = null);

  void _onBack() {
    if (_openSheet != null) {
      _closeSheet();
      return;
    }
    if (_areBarsHidden) {
      setState(() => _areBarsHidden = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onStageTap = _orientation == Orientation.landscape
        ? _toggleBars
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onBack();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: RoomKitTheme.of(context).skin.meetingBackground,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Visibility(
                      visible: !_areBarsHidden,
                      child: _TopBar(
                        leaveButtonKey: _leaveButton,
                        onExited: widget.onExited,
                      ),
                    ),
                    Expanded(
                      child: RoomKitToastStage(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            RoomView(onTap: onStageTap),
                            GestureDetector(
                              onTap: onStageTap,
                              child: const ScreenSharePlaceholderMobile(),
                            ),
                            const RoomEvents(),
                          ],
                        ),
                      ),
                    ),
                    Visibility(
                      visible: !_areBarsHidden,
                      child: _Toolbar(
                        canRecord: _canRecord,
                        openSheet: _openSheet,
                        onToggleSheet: _toggleSheet,
                        onOpenSettings: () =>
                            SettingsDialogMobile.open(context),
                      ),
                    ),
                  ],
                ),
              ),
              RoomKitPopup(
                open: _openSheet == _Sheet.chat,
                heightFactor: 0.84,
                title: l10n.roomChatTitle,
                onClose: (_) => _closeSheet(),
                child: RoomChatPC(isActive: _openSheet == _Sheet.chat),
              ),
              ValueListenableBuilder<RoomInfo?>(
                valueListenable: RoomStore.shared.state.currentRoom,
                builder: (context, room, _) {
                  final count = room?.participantCount ?? 0;
                  return RoomKitPopup(
                    open: _openSheet == _Sheet.participants,
                    heightFactor: 0.84,
                    title: l10n.participantsPanelCount(
                      count > 99 ? '99+' : '$count',
                    ),
                    onClose: (_) => _closeSheet(),
                    child: const ParticipantList(),
                  );
                },
              ),
              deviceFaultOverlay,
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.leaveButtonKey, required this.onExited});

  final GlobalKey<LeaveRoomButtonState> leaveButtonKey;
  final ValueChanged<RoomExitKind>? onExited;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          spacing: 4,
          children: [
            const Expanded(
              child: Row(
                spacing: 4,
                children: [
                  Flexible(child: CurrentRoomInfo()),
                  LocalNetworkInfo(),
                  CloudRecordingStatus(),
                ],
              ),
            ),
            LeaveRoomButton(key: leaveButtonKey, onExited: onExited),
          ],
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.canRecord,
    required this.openSheet,
    required this.onToggleSheet,
    required this.onOpenSettings,
  });

  final ValueListenable<bool> canRecord;
  final _Sheet? openSheet;
  final ValueChanged<_Sheet> onToggleSheet;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: RoomKitTheme.of(context).skin.toolbarGap,
        children: [
          const MicButton(),
          CameraButton(onOpenSetting: (_) => onOpenSettings()),
          const SpeakerButton(),
          Flexible(
            child: ValueListenableBuilder<bool>(
              valueListenable: canRecord,
              builder: (context, canRecord, _) => OverflowToolbar(
                menuOnlyChildren: const [ScreenShareButtonMobile()],
                children: [
                  ParticipantButton(
                    active: openSheet == _Sheet.participants,
                    onPressed: () => onToggleSheet(_Sheet.participants),
                  ),
                  ChatButton(
                    active: openSheet == _Sheet.chat,
                    onPressed: () => onToggleSheet(_Sheet.chat),
                  ),
                  if (canRecord) const CloudRecordingButton(),
                  SettingButton(onPressed: onOpenSettings),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
