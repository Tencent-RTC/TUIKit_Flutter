library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart' hide RoomKitTheme;
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart'
    as ui;
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_mobile/settings_dialog_mobile.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view.dart';
import 'package:tencent_conference_uikit/src/pre_room/invitation/invitation.dart';
import 'package:tencent_conference_uikit/src/pre_room/room_entry/room_entry.dart';
import 'package:tencent_conference_uikit/src/pre_room/room_id_generator.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_form.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/preparation_mobile.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/preparation_view.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/room_password_dialog.dart';

/// Pre-room entry with the in-room view built in.
///
/// This is the UI counterpart of `RoomKitManager`: it reads `RoomStore` and
/// `DeviceStore` itself and switches between the pre-room page and
/// `ConferenceView` in place, so the host keeps its own route and the system
/// back gesture never ends the meeting.
///
/// The account has to be logged in first. Without a login session the page
/// only shows a notice; see `RoomKitManager.login`.
///
/// ```dart
/// PreRoomView(onLogout: () async => RoomKitManager.destroyInstance())
/// ```
class PreRoomView extends StatelessWidget {
  /// Creates the pre-room page with the in-room view built in.
  const PreRoomView({super.key, this.onLogout});

  /// Called after the user confirms log out. The entry is hidden when null.
  final Future<void> Function()? onLogout;

  @override
  Widget build(BuildContext context) {
    return ui.RoomKitThemeBinding(child: _PreRoomStage(onLogout: onLogout));
  }
}

class _PreRoomStage extends StatefulWidget {
  const _PreRoomStage({this.onLogout});

  final Future<void> Function()? onLogout;

  @override
  State<_PreRoomStage> createState() => _PreRoomStageState();
}

class _PreRoomStageState extends State<_PreRoomStage> {
  final _currentRoom = RoomStore.shared.state.currentRoom;
  late bool _isInRoom = _hasRoom;
  bool _isEntering = false;
  bool _isOpeningSchedule = false;

  bool _previewMicrophoneOn = true;
  bool _previewSpeakerOn = true;
  bool _previewCameraOn = true;
  bool _previewTestsActive = true;
  int _deviceTransitionGeneration = 0;
  late final RoomListener _roomListener = RoomListener(
    onRoomEnded: _onRoomEnded,
  );
  late final RoomParticipantListener _participantListener =
      RoomParticipantListener(onKickedFromRoom: _onKickedFromRoom);

  RoomParticipantStore? _participantStore;
  String _participantRoomID = '';

  String? _passiveExitMessage;

  RoomExitKind? _completedExitKind;

  String? _passwordRoomID;
  bool _isPasswordJoining = false;
  bool _isWrongPassword = false;

  bool get _hasRoom => _currentRoom.value?.roomID.isNotEmpty ?? false;

  String get _displayName {
    final user = LoginStore.shared.loginState.loginUserInfo;
    final nickname = user?.nickname?.trim() ?? '';
    return nickname.isNotEmpty ? nickname : user?.userID ?? '';
  }

  @override
  void initState() {
    super.initState();
    RoomKitConfig.applyDefaultMirror();
    if (!_isInRoom) {
      DeviceStore.shared.closeLocalMicrophone();
      DeviceStore.shared.closeLocalCamera();
    }
    _followParticipantEvents();
    RoomStore.shared.addRoomListener(_roomListener);
    _currentRoom.addListener(_onRoomChanged);
  }

  @override
  void dispose() {
    _currentRoom.removeListener(_onRoomChanged);
    RoomStore.shared.removeRoomListener(_roomListener);
    _participantStore?.removeRoomParticipantListener(_participantListener);
    super.dispose();
  }

  void _followParticipantEvents() {
    final roomID = _currentRoom.value?.roomID ?? '';
    if (roomID.isEmpty || roomID == _participantRoomID) {
      return;
    }
    _participantStore?.removeRoomParticipantListener(_participantListener);
    _participantRoomID = roomID;
    _participantStore = RoomParticipantStore.create(roomID)
      ..addRoomParticipantListener(_participantListener);
  }

  void _stopFollowingParticipantEvents() {
    if (_hasRoom) {
      return;
    }
    _participantStore?.removeRoomParticipantListener(_participantListener);
    _participantStore = null;
    _participantRoomID = '';
  }

  void _onRoomChanged() {
    final isInRoom = _hasRoom;
    _followParticipantEvents();
    if (isInRoom == _isInRoom || !mounted) {
      return;
    }
    final generation = ++_deviceTransitionGeneration;
    if (isInRoom) {
      final roomID = _currentRoom.value?.roomID ?? '';
      final microphoneOn = _previewMicrophoneOn;
      final speakerOn = _previewSpeakerOn;
      final cameraOn = _previewCameraOn;
      setState(() {
        _isInRoom = true;
        _previewTestsActive = false;
      });
      _stopPreviewTests();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(
          _applyInRoomDevices(
            roomID: roomID,
            microphoneOn: microphoneOn,
            speakerOn: speakerOn,
            cameraOn: cameraOn,
            generation: generation,
          ),
        );
      });
    } else {
      Navigator.of(
        context,
      ).popUntil((route) => route == ModalRoute.of(context));
      setState(() {
        _isInRoom = false;
        _previewMicrophoneOn = true;
        _previewSpeakerOn = true;
        _previewCameraOn = true;
        _previewTestsActive = true;
      });
      DeviceStore.shared.closeLocalMicrophone();
      DeviceStore.shared.closeLocalCamera();
      WidgetsBinding.instance.addPostFrameCallback((_) => _notifyRoomExit());
    }
  }

  void _stopPreviewTests() {
    DeviceStore.shared.stopMicrophoneTest();
    DeviceStore.shared.stopCameraTest();
  }

  Future<void> _applyInRoomDevices({
    required String roomID,
    required bool microphoneOn,
    required bool speakerOn,
    required bool cameraOn,
    required int generation,
  }) async {
    if (!mounted ||
        generation != _deviceTransitionGeneration ||
        roomID.isEmpty ||
        _currentRoom.value?.roomID != roomID) {
      return;
    }
    if (!ui.RoomKitTheme.of(context).isMobile) {
      return;
    }
    DeviceStore.shared.setAudioRoute(
      speakerOn ? AudioRoute.speakerphone : AudioRoute.earpiece,
    );
    // Reuse the store that already follows this room; creating a second one
    // would duplicate the participant listener for the same room.
    final participantStore = _participantStore;
    if (participantStore == null) {
      return;
    }
    if (!microphoneOn ||
        _isBlockedByRoom(
          participantStore,
          (room) => room.isAllMicrophoneDisabled,
        )) {
      participantStore.muteMicrophone();
      DeviceStore.shared.closeLocalMicrophone();
    } else {
      final opened = await DeviceStore.shared.openLocalMicrophone();
      if (mounted && _currentRoom.value?.roomID == roomID && opened.isSuccess) {
        final unmuted = await participantStore.unmuteMicrophone();
        if (mounted && !unmuted.isSuccess) {
          RoomError.showToast(context, unmuted);
        }
      }
    }

    if (!mounted ||
        generation != _deviceTransitionGeneration ||
        _currentRoom.value?.roomID != roomID) {
      return;
    }
    if (!cameraOn ||
        _isBlockedByRoom(
          participantStore,
          (room) => room.isAllCameraDisabled,
        )) {
      DeviceStore.shared.closeLocalCamera();
    } else {
      await DeviceStore.shared.openLocalCamera(
        DeviceStore.shared.state.isFrontCamera.value,
      );
    }
  }

  bool _isBlockedByRoom(
    RoomParticipantStore participantStore,
    bool Function(RoomInfo room) isAllDisabled,
  ) {
    final room = _currentRoom.value;
    if (room == null || !isAllDisabled(room)) {
      return false;
    }
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    final role = participantStore.state.localParticipant.value?.role;
    final isOwner = selfID.isNotEmpty && selfID == room.roomOwner.userID;
    return !isOwner &&
        role != ParticipantRole.owner &&
        role != ParticipantRole.admin;
  }

  void _onKickedFromRoom(KickedOutOfRoomReason reason, String _) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    _passiveExitMessage = switch (reason) {
      KickedOutOfRoomReason.kickedByAdmin =>
        l10n.roomNotificationsKickedByAdmin,
      KickedOutOfRoomReason.replacedByAnotherDevice =>
        l10n.roomNotificationsReplacedByAnotherDevice,
      KickedOutOfRoomReason.kickedByServer =>
        l10n.roomNotificationsKickedByServer,
      KickedOutOfRoomReason.connectionTimeout =>
        l10n.roomNotificationsConnectionTimeout,
      KickedOutOfRoomReason.invalidStatusOnReconnect =>
        l10n.roomNotificationsInvalidStatusOnReconnect,
      KickedOutOfRoomReason.roomLimitExceeded =>
        l10n.roomNotificationsRoomLimitExceeded,
    };
  }

  void _onRoomEnded(RoomInfo room) {
    if (!mounted || room.roomID != _currentRoom.value?.roomID) {
      return;
    }
    _passiveExitMessage = AppLocalizations.of(context).roomRoomEnded;
  }

  void _onExited(RoomExitKind kind) {
    _completedExitKind = kind;
  }

  void _notifyRoomExit() {
    _stopFollowingParticipantEvents();
    final passiveExitMessage = _passiveExitMessage;
    _passiveExitMessage = null;
    final completedExitKind = _completedExitKind;
    _completedExitKind = null;
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    if (passiveExitMessage == null) {
      RoomKitToast.show(
        context,
        message: completedExitKind == RoomExitKind.all
            ? l10n.roomEndedDone
            : l10n.roomLeft,
        showIcon: false,
      );
      return;
    }
    unawaited(
      RoomKitDialog.show<void>(
        context,
        title: l10n.roomCommonNotification,
        body: Text(passiveExitMessage),
        confirmText: l10n.roomCommonGotIt,
        cancelText: '',
        closable: false,
      ),
    );
  }

  Future<void> _createMeeting({String? roomName}) async {
    if (_isEntering) {
      return;
    }
    _setEntering(true);
    final l10n = AppLocalizations.of(context);
    final name = roomName == null
        ? RoomEntry.fitRoomName(_displayName, l10n.scheduleDefaultTopic)
        : RoomEntry.fitRoomName(roomName, (value) => value);
    final result = await RoomEntry.create(roomName: name);
    _finishEntry(result);
  }

  Future<void> _joinMeeting(String roomID) async {
    if (_isEntering) {
      return;
    }
    if (!RoomEntry.isValidRoomID(roomID)) {
      _showErrorToast(
        AppLocalizations.of(context).roomEntryFailureIllegalRoomId,
      );
      return;
    }
    _setEntering(true);
    final result = await RoomEntry.join(roomID);
    _finishEntry(result, roomID: roomID);
  }

  Future<void> _openSchedule() async {
    if (_isOpeningSchedule || _isEntering || _hasRoom) {
      return;
    }
    _isOpeningSchedule = true;
    try {
      final generated = await RoomIDGenerator.generate(
        getRoomInfo: RoomStore.shared.getRoomInfo,
      );
      if (!mounted || _isEntering || _hasRoom) {
        return;
      }
      final failure = generated.failure;
      if (failure != null) {
        RoomError.showToast(context, failure);
        return;
      }
      String? roomIDToJoin;
      await ScheduleForm.show(
        context,
        roomID: generated.roomID,
        onJoin: (roomID) => roomIDToJoin = roomID,
      );
      final roomID = roomIDToJoin;
      if (roomID == null || !mounted || _isEntering || _hasRoom) {
        return;
      }
      await _joinMeeting(roomID);
    } finally {
      _isOpeningSchedule = false;
    }
  }

  void _finishEntry(RoomEntryResult result, {String? roomID}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isEntering = false;
      if (!_hasRoom) {
        _previewTestsActive = true;
      }
    });
    if (result.isRoomIDTaken) {
      _showErrorToast(AppLocalizations.of(context).roomEntryFailureRoomExists);
      return;
    }
    final failure = result.failure;
    if (failure != null) {
      _handleEntryFailure(failure, roomID: roomID);
    }
  }

  void _showErrorToast(String message) {
    RoomKitToast.show(context, message: message, type: RoomKitToastType.error);
  }

  void _handleEntryFailure(CompletionHandler result, {String? roomID}) {
    if (!mounted) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    switch (result.errorCode) {
      case RoomErrorCode.passwordRequired || RoomErrorCode.wrongPassword
          when roomID != null && roomID.isNotEmpty:
        setState(() {
          _passwordRoomID = roomID;
          _isPasswordJoining = false;
          _isWrongPassword = result.errorCode == RoomErrorCode.wrongPassword;
        });
      case RoomErrorCode.roomNotFound || RoomErrorCode.roomFull:
        unawaited(
          RoomKitDialog.show<void>(
            context,
            title: l10n.roomEntryFailureJoin,
            body: Text(
              result.errorCode == RoomErrorCode.roomNotFound
                  ? l10n.roomEntryFailureRoomNotFound
                  : l10n.roomEntryFailureRoomFull,
            ),
            confirmText: l10n.roomCommonGotIt,
            cancelText: '',
            closable: false,
            closeOnBackdrop: false,
            closeOnEscape: false,
          ),
        );
      default:
        RoomError.showToast(context, result);
    }
  }

  Future<void> _joinWithPassword(String password) async {
    final roomID = _passwordRoomID;
    if (roomID == null || _isPasswordJoining) {
      return;
    }
    setState(() {
      _isPasswordJoining = true;
      _previewTestsActive = false;
    });
    _stopPreviewTests();
    final result = await RoomEntry.join(roomID, password: password);
    if (!mounted || _passwordRoomID != roomID) {
      return;
    }
    final failure = result.failure;
    if (failure?.errorCode == RoomErrorCode.wrongPassword) {
      setState(() {
        _isPasswordJoining = false;
        _isWrongPassword = true;
        _previewTestsActive = true;
      });
      return;
    }
    _closePasswordDialog();
    if (failure != null) {
      _handleEntryFailure(failure, roomID: roomID);
    }
  }

  void _closePasswordDialog() {
    setState(() {
      _passwordRoomID = null;
      _isPasswordJoining = false;
      _isWrongPassword = false;
      if (!_hasRoom) {
        _previewTestsActive = true;
      }
    });
  }

  void _setEntering(bool value) {
    if (mounted && _isEntering != value) {
      setState(() {
        _isEntering = value;
        if (!_hasRoom) {
          _previewTestsActive = !value;
        }
      });
      if (value) {
        _stopPreviewTests();
      }
    }
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await RoomKitDialog.show<bool>(
      context,
      title: l10n.preRoomLogout,
      confirmText: l10n.preRoomLogout,
      confirmVariant: RoomKitButtonVariant.danger,
      cancelText: l10n.roomCommonCancel,
      body: Text(l10n.preRoomLogoutConfirm),
      onConfirm: () => true,
    );
    if (confirmed != true) {
      return;
    }
    final result = await LoginStore.shared.logout();
    if (!result.isSuccess) {
      if (mounted) {
        RoomError.showToast(context, result);
      }
      return;
    }
    await widget.onLogout?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: LoginStore.shared,
      builder: (context, _) {
        final isLoggedIn =
            LoginStore.shared.loginState.loginStatus == LoginStatus.logined;
        if (!isLoggedIn && !_hasRoom) {
          return _SignedOutNotice(message: l10n.roomErrorFailureNotLoggedIn);
        }
        return _buildStage(context);
      },
    );
  }

  Widget _buildStage(BuildContext context) {
    final isMobile = ui.RoomKitTheme.of(context).isMobile;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_isInRoom)
          ConferenceView(
            microphoneOn: isMobile ? null : _previewMicrophoneOn,
            cameraOn: isMobile ? null : _previewCameraOn,
            onExited: _onExited,
          )
        else if (isMobile)
          PreparationMobile(
            busy: _isEntering,
            userName: _displayName,
            avatarURL: LoginStore.shared.loginState.loginUserInfo?.avatarURL,
            microphoneOn: _previewMicrophoneOn,
            speakerOn: _previewSpeakerOn,
            cameraOn: _previewCameraOn,
            onMicrophoneChanged: (value) =>
                setState(() => _previewMicrophoneOn = value),
            onSpeakerChanged: (value) =>
                setState(() => _previewSpeakerOn = value),
            onCameraChanged: (value) =>
                setState(() => _previewCameraOn = value),
            onCreate: (name) => _createMeeting(roomName: name),
            onJoin: _joinMeeting,
            onSchedule: _openSchedule,
            onOpenSettings: () => SettingsDialogMobile.open(context),
            onLogout: _logout,
          )
        else
          PreparationView(
            busy: _isEntering,
            microphoneOn: _previewMicrophoneOn,
            cameraOn: _previewCameraOn,
            previewTestsActive: _previewTestsActive,
            onMicrophoneChanged: (value) =>
                setState(() => _previewMicrophoneOn = value),
            onCameraChanged: (value) =>
                setState(() => _previewCameraOn = value),
            onCreate: () => _createMeeting(),
            onSchedule: _openSchedule,
            onJoin: _joinMeeting,
            onLogout: _logout,
          ),
        Invitation(
          onEnteringChanged: _setEntering,
          onAcceptFailed: (roomID, result) =>
              _handleEntryFailure(result, roomID: roomID),
        ),
        RoomPasswordDialog(
          open: _passwordRoomID != null && !_isInRoom,
          isJoining: _isPasswordJoining,
          isWrongPassword: _isWrongPassword,
          onSubmit: _joinWithPassword,
          onCancel: _closePasswordDialog,
          onEdited: () => setState(() => _isWrongPassword = false),
        ),
      ],
    );
  }
}

class _SignedOutNotice extends StatelessWidget {
  const _SignedOutNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = ui.RoomKitTheme.of(context);
    return Material(
      color: tokens.colors.backgroundCanvas,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: tokens.fontSizes.medium,
              color: tokens.colors.foregroundSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
