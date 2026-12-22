import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_pc/share_controller.dart';

class RoomEvents extends StatefulWidget {
  const RoomEvents({super.key});

  @override
  State<RoomEvents> createState() => _RoomEventsState();
}

class _RoomEventsState extends State<RoomEvents> {
  final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomParticipantStore _participantStore =
      RoomParticipantStore.create(_roomID);
  late final RoomParticipantListener _participantListener =
      RoomParticipantListener(
        onOwnerChanged: _onOwnerChanged,
        onAdminSet: _onAdminSet,
        onAdminRevoked: _onAdminRevoked,
        onParticipantDeviceClosed: _onParticipantDeviceClosed,
        onUserMessageDisabled: _onUserMessageDisabled,
        onAllDevicesDisabled: _onAllDevicesDisabled,
      );
  late final RoomListener _roomListener = RoomListener(
    onRecordingStarted: (_, operator) =>
        setState(() => _onRecordingStarted(operator)),
    onRecordingStopped: _onRecordingStopped,
  );

  bool _isAnsweringInvitation = false;

  bool _hasHandledRecording = false;

  String? _recordingOperatorName;
  bool _isLeaving = false;

  bool get _isGeneralMember =>
      (_participantStore.state.localParticipant.value?.role ??
          ParticipantRole.generalUser) ==
      ParticipantRole.generalUser;

  @override
  void initState() {
    super.initState();
    _participantStore.addRoomParticipantListener(_participantListener);
    RoomStore.shared.addRoomListener(_roomListener);
    RoomStore.shared.state.currentRoom.addListener(_onRoomChanged);
    final recording = RoomStore.shared.state.currentRoom.value?.recordingInfo;
    if (recording?.status == RecordingStatus.recording) {
      _onRecordingStarted(recording!.operatorUser);
    }
  }

  @override
  void dispose() {
    _participantStore.removeRoomParticipantListener(_participantListener);
    RoomStore.shared.removeRoomListener(_roomListener);
    RoomStore.shared.state.currentRoom.removeListener(_onRoomChanged);
    super.dispose();
  }

  bool _isSelf(String userID) =>
      userID.isNotEmpty &&
      userID == LoginStore.shared.loginState.loginUserInfo?.userID;

  String _displayName(RoomUser user) {
    final userName = user.userName.trim();
    return userName.isEmpty ? user.userID : userName;
  }

  void _showRoomNotice(String message) {
    RoomKitToast.show(
      context,
      message: message,
      placement: RoomKitToastPlacement.stage,
      duration: const Duration(milliseconds: 4200),
    );
  }

  void _onOwnerChanged(RoomUser newOwner, RoomUser _) {
    if (!_isSelf(newOwner.userID)) {
      return;
    }
    _showRoomNotice(AppLocalizations.of(context).roomNotificationsBecomeOwner);
    unawaited(_allowOwnMessage(newOwner.userID));
  }

  Future<void> _allowOwnMessage(String userID) async {
    if (_participantStore.state.localParticipant.value?.isMessageDisabled !=
        true) {
      return;
    }
    await _participantStore.disableUserMessage(userID: userID, disable: false);
  }

  void _onAdminSet(RoomUser user) {
    if (_isSelf(user.userID)) {
      _showRoomNotice(
        AppLocalizations.of(context).roomNotificationsBecomeAdmin,
      );
    }
  }

  void _onAdminRevoked(RoomUser user) {
    if (_isSelf(user.userID)) {
      _showRoomNotice(
        AppLocalizations.of(context).roomNotificationsAdminRevoked,
      );
    }
  }

  void _onParticipantDeviceClosed(DeviceType device, RoomUser operator) {
    final l10n = AppLocalizations.of(context);
    final operatorName = _displayName(operator);
    _showRoomNotice(switch (device) {
      DeviceType.microphone => l10n.roomNotificationsMicrophoneClosed(
        operatorName,
      ),
      DeviceType.camera => l10n.roomNotificationsCameraClosed(operatorName),
      DeviceType.screenShare => l10n.roomNotificationsScreenShareClosed(
        operatorName,
      ),
    });
  }

  void _onUserMessageDisabled(bool disable, RoomUser _) {
    final l10n = AppLocalizations.of(context);
    _showRoomNotice(
      disable
          ? l10n.roomNotificationsMessageMuted
          : l10n.roomNotificationsMessageUnmuted,
    );
  }

  void _onAllDevicesDisabled(
    DeviceType device,
    bool disable,
    RoomUser operator,
  ) {
    if (_isSelf(operator.userID)) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    _showRoomNotice(
      _isGeneralMember
          ? switch ((device, disable)) {
              (DeviceType.microphone, true) => l10n.deviceFaultHostMutedAll,
              (DeviceType.microphone, false) => l10n.deviceFaultHostUnmutedAll,
              (DeviceType.camera, true) => l10n.deviceFaultHostCamOffAll,
              (DeviceType.camera, false) => l10n.deviceFaultHostCamOnAll,
              (DeviceType.screenShare, true) =>
                l10n.deviceFaultHostShareOwnerOnly,
              (DeviceType.screenShare, false) =>
                l10n.deviceFaultHostShareEveryone,
            }
          : switch ((device, disable)) {
              (DeviceType.microphone, true) =>
                l10n.roomNotificationsAllMicrophonesDisabled,
              (DeviceType.microphone, false) =>
                l10n.roomNotificationsAllMicrophonesEnabled,
              (DeviceType.camera, true) =>
                l10n.roomNotificationsAllCamerasDisabled,
              (DeviceType.camera, false) =>
                l10n.roomNotificationsAllCamerasEnabled,
              (DeviceType.screenShare, true) =>
                l10n.roomNotificationsAllScreenSharesDisabled,
              (DeviceType.screenShare, false) =>
                l10n.roomNotificationsAllScreenSharesEnabled,
            },
    );
  }

  Future<void> _answerInvitation(
    DeviceRequestInfo invitation, {
    required bool accept,
  }) async {
    if (_isAnsweringInvitation) {
      return;
    }
    setState(() => _isAnsweringInvitation = true);
    final result = accept
        ? await _participantStore.acceptOpenDeviceInvitation(
            userID: invitation.senderUserID,
            device: invitation.device,
          )
        : await _participantStore.declineOpenDeviceInvitation(
            userID: invitation.senderUserID,
            device: invitation.device,
          );
    if (!mounted) {
      return;
    }
    setState(() => _isAnsweringInvitation = false);
    if (!result.isSuccess) {
      RoomError.showToast(context, result);
    }
  }

  void _onRoomChanged() {
    final recording = RoomStore.shared.state.currentRoom.value?.recordingInfo;
    if (recording?.status == RecordingStatus.recording ||
        !_hasHandledRecording) {
      return;
    }
    setState(() {
      _hasHandledRecording = false;
      _recordingOperatorName = null;
    });
  }

  void _onRecordingStarted(RoomUser operator) {
    if (_hasHandledRecording || operator.userID.isEmpty) {
      return;
    }
    _hasHandledRecording = true;
    if (!_isSelf(operator.userID)) {
      _recordingOperatorName = _displayName(operator);
    }
  }

  void _onRecordingStopped(
    RoomInfo _,
    RoomUser operator,
    RecordingStopReason _,
  ) {
    if (_isSelf(operator.userID)) {
      return;
    }
    RoomKitToast.show(
      context,
      message: AppLocalizations.of(context).cloudRecordingEndTitle,
    );
  }

  Future<void> _leaveRoom() async {
    if (_isLeaving) {
      return;
    }
    setState(() => _isLeaving = true);
    await ShareController.instance.stop();
    final result = await RoomStore.shared.leaveRoom();
    if (!mounted || result.isSuccess) {
      return;
    }
    setState(() => _isLeaving = false);
    RoomError.showToast(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ValueListenableBuilder<List<DeviceRequestInfo>>(
          valueListenable: _participantStore.state.pendingDeviceInvitations,
          builder: (context, invitations, _) => _DeviceInvitationDialog(
            invitation: invitations
                .where((item) => item.device != DeviceType.screenShare)
                .firstOrNull,
            isAnswering: _isAnsweringInvitation,
            onAccept: (invitation) =>
                _answerInvitation(invitation, accept: true),
            onDecline: (invitation) =>
                _answerInvitation(invitation, accept: false),
          ),
        ),
        _RecordingNoticeDialog(
          operatorName: _recordingOperatorName,
          isLeaving: _isLeaving,
          onStay: () => setState(() => _recordingOperatorName = null),
          onLeave: _leaveRoom,
        ),
      ],
    );
  }
}

class _DeviceInvitationDialog extends StatelessWidget {
  const _DeviceInvitationDialog({
    required this.invitation,
    required this.isAnswering,
    required this.onAccept,
    required this.onDecline,
  });

  final DeviceRequestInfo? invitation;
  final bool isAnswering;
  final ValueChanged<DeviceRequestInfo> onAccept;
  final ValueChanged<DeviceRequestInfo> onDecline;

  @override
  Widget build(BuildContext context) {
    final invitation = this.invitation;
    if (invitation == null) {
      return const RoomKitDialog();
    }
    final l10n = AppLocalizations.of(context);
    final senderName =
        [
              invitation.senderNameCard,
              invitation.senderUserName,
              invitation.senderUserID,
            ]
            .map((name) => name.trim())
            .firstWhere((name) => name.isNotEmpty, orElse: () => '');
    final isCamera = invitation.device == DeviceType.camera;

    return RoomKitDialog(
      open: true,
      title: l10n.roomCommonNotification,
      closable: false,
      closeOnBackdrop: false,
      closeOnEscape: false,
      body: Text(
        isCamera
            ? l10n.roomNotificationsCameraInvitationReceived(senderName)
            : l10n.roomNotificationsMicrophoneInvitationReceived(senderName),
      ),
      cancelText: l10n.roomNotificationsKeepMute,
      confirmText: isCamera
          ? l10n.roomNotificationsOpenCamera
          : l10n.roomNotificationsOpenMicrophone,
      cancelDisabled: isAnswering,
      confirmDisabled: isAnswering,
      onCancel: () => onDecline(invitation),
      onConfirm: () => onAccept(invitation),
    );
  }
}

class _RecordingNoticeDialog extends StatelessWidget {
  const _RecordingNoticeDialog({
    required this.operatorName,
    required this.isLeaving,
    required this.onStay,
    required this.onLeave,
  });

  final String? operatorName;
  final bool isLeaving;
  final VoidCallback onStay;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final operatorName = this.operatorName;
    if (operatorName == null) {
      return const RoomKitDialog();
    }
    final l10n = AppLocalizations.of(context);

    return RoomKitDialog(
      open: true,
      title: l10n.cloudRecordingNotifyTitle,
      closable: false,
      closeOnBackdrop: false,
      closeOnEscape: false,
      body: Text(l10n.cloudRecordingNotifyContent(operatorName)),
      cancelText: l10n.cloudRecordingNotifyCancel,
      confirmText: l10n.cloudRecordingNotifyConfirm,
      cancelDisabled: isLeaving,
      confirmDisabled: isLeaving,
      onCancel: onLeave,
      onConfirm: onStay,
    );
  }
}
