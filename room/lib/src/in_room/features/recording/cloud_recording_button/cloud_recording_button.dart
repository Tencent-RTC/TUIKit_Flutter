import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class CloudRecordingButton extends StatefulWidget {
  const CloudRecordingButton({super.key});

  static ValueListenable<bool> canRecord(String roomID) =>
      _CanRecordListenable(roomID);

  @override
  State<CloudRecordingButton> createState() => _CloudRecordingButtonState();
}

class _CloudRecordingButtonState extends State<CloudRecordingButton> {
  bool _isBusy = false;

  Future<void> _toggleRecording(bool isRecording) async {
    if (_isBusy) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final confirmed = await RoomKitDialog.show<bool>(
      context,
      title: isRecording
          ? l10n.cloudRecordingStopTitle
          : l10n.cloudRecordingStartTitle,
      body: Text(
        isRecording
            ? l10n.cloudRecordingStopContent
            : l10n.cloudRecordingStartContent,
      ),
      confirmText: isRecording
          ? l10n.cloudRecordingStopConfirm
          : l10n.cloudRecordingStartConfirm,
      cancelText: l10n.roomCommonCancel,
      confirmVariant: isRecording
          ? RoomKitButtonVariant.danger
          : RoomKitButtonVariant.primary,
      closable: false,
      onConfirm: () => true,
    );
    if (!mounted || confirmed != true) {
      return;
    }

    final room = RoomStore.shared.state.currentRoom.value;
    if (room == null ||
        room.roomID.isEmpty ||
        !_canRecord(room, _localParticipant(room.roomID)) ||
        (room.recordingInfo.status == RecordingStatus.recording) !=
            isRecording) {
      return;
    }

    setState(() => _isBusy = true);
    try {
      final result = isRecording
          ? await RoomStore.shared.stopRecording()
          : await RoomStore.shared.startRecording();
      if (!mounted) {
        return;
      }
      if (result.isSuccess) {
        return;
      }
      RoomError.showToast(context, result);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, room, _) {
        final isRecording =
            room?.recordingInfo.status == RecordingStatus.recording;
        return ToolbarButton(
          icon: Stack(
            alignment: Alignment.center,
            children: [
              const RoomKitIcon(name: RoomKitIconName.record),
              if (isRecording)
                Builder(
                  builder: (context) {
                    final size = IconTheme.of(context).size! * 7 / 24;
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: tokens.colors.danger,
                        shape: BoxShape.circle,
                      ),
                    );
                  },
                ),
            ],
          ),
          label: isRecording
              ? l10n.cloudRecordingStopConfirm
              : l10n.cloudRecordingRecordLabel,
          onPressed: _isBusy ? null : () => _toggleRecording(isRecording),
        );
      },
    );
  }
}

RoomParticipant? _localParticipant(String roomID) =>
    RoomParticipantStore.create(roomID).state.localParticipant.value;

bool _canRecord(RoomInfo room, RoomParticipant? localParticipant) {
  final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
  if (selfID == null || selfID.isEmpty) {
    return false;
  }
  if (room.roomOwner.userID == selfID) {
    return true;
  }
  if (localParticipant?.userID != selfID) {
    return false;
  }
  return localParticipant?.role == ParticipantRole.admin;
}

class _CanRecordListenable extends ChangeNotifier
    implements ValueListenable<bool> {
  _CanRecordListenable(String roomID)
    : _room = RoomStore.shared.state.currentRoom,
      _localParticipant = RoomParticipantStore.create(
        roomID,
      ).state.localParticipant;

  final ValueListenable<RoomInfo?> _room;
  final ValueListenable<RoomParticipant?> _localParticipant;
  bool _lastValue = false;

  @override
  bool get value => _room.value == null
      ? false
      : _canRecord(_room.value!, _localParticipant.value);

  void _handleStateChanged() {
    final value = this.value;
    if (value == _lastValue) {
      return;
    }
    _lastValue = value;
    notifyListeners();
  }

  @override
  void addListener(VoidCallback listener) {
    if (!hasListeners) {
      _lastValue = value;
      _room.addListener(_handleStateChanged);
      _localParticipant.addListener(_handleStateChanged);
    }
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _room.removeListener(_handleStateChanged);
      _localParticipant.removeListener(_handleStateChanged);
    }
  }
}
