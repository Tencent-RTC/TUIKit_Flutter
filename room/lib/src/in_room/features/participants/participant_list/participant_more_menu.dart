import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_name_and_role.dart';

class ParticipantMoreMenu extends StatefulWidget {
  const ParticipantMoreMenu({super.key, required this.participant, required this.builder});

  final RoomParticipant participant;
  final Widget Function(BuildContext context, bool isOpen, VoidCallback onPressed) builder;

  static Future<void> toggleMicrophone(BuildContext context, RoomParticipant participant) async {
    final room = RoomStore.shared.state.currentRoom.value;
    final selfUserID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    final userID = participant.userID;
    if (room == null || room.roomID.isEmpty || userID.isEmpty || selfUserID.isEmpty) {
      return;
    }

    final store = RoomParticipantStore.create(room.roomID);
    final local = store.state.localParticipant.value;
    final page = _getPageContext(context);
    if (userID == selfUserID) {
      if (local?.microphoneStatus == DeviceStatus.on) {
        store.muteMicrophone();
      } else {
        await _openLocalMicrophone(page, room.roomID);
      }
    } else {
      final target = store.state.participantList.value.where((p) => p.userID == userID).firstOrNull;
      if (target != null && (local?.role.canManage(target.role) ?? false)) {
        final l10n = AppLocalizations.of(page);
        final name = target.displayName;
        if (target.microphoneStatus == DeviceStatus.on) {
          final result = await store.closeParticipantDevice(
            userID: userID,
            device: DeviceType.microphone,
          );
          if (page.mounted) {
            _showOperationResult(page, result, successMessage: l10n.participantsMuteDone(name));
          }
        } else {
          final result = await store.inviteToOpenDevice(
            userID: userID,
            device: DeviceType.microphone,
            timeout: 30,
          );
          if (page.mounted) {
            _showOperationResult(
              page,
              result,
              successMessage: l10n.participantsUnmuteRequested(name),
            );
          }
        }
      }
    }
  }

  static Future<void> toggleCamera(BuildContext context, RoomParticipant participant) async {
    final room = RoomStore.shared.state.currentRoom.value;
    final selfUserID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    final userID = participant.userID;
    if (room == null || room.roomID.isEmpty || userID.isEmpty || selfUserID.isEmpty) {
      return;
    }

    final store = RoomParticipantStore.create(room.roomID);
    final local = store.state.localParticipant.value;
    final page = _getPageContext(context);
    if (userID == selfUserID) {
      if (DeviceStore.shared.state.cameraStatus.value == DeviceStatus.on) {
        DeviceStore.shared.closeLocalCamera();
      } else {
        await _openLocalCamera(page, room.roomID);
      }
    } else {
      final target = store.state.participantList.value.where((p) => p.userID == userID).firstOrNull;
      if (target != null && (local?.role.canManage(target.role) ?? false)) {
        final l10n = AppLocalizations.of(page);
        final name = target.displayName;
        if (target.cameraStatus == DeviceStatus.on) {
          final result = await store.closeParticipantDevice(
            userID: userID,
            device: DeviceType.camera,
          );
          if (page.mounted) {
            _showOperationResult(page, result, successMessage: l10n.participantsCamStopDone(name));
          }
        } else {
          final result = await store.inviteToOpenDevice(
            userID: userID,
            device: DeviceType.camera,
            timeout: 30,
          );
          if (page.mounted) {
            _showOperationResult(page, result, successMessage: l10n.participantsCamRequested(name));
          }
        }
      }
    }
  }

  @override
  State<ParticipantMoreMenu> createState() => _ParticipantMoreMenuState();

  static Future<void> _openLocalMicrophone(BuildContext page, String roomID) async {
    final room = RoomStore.shared.state.currentRoom.value;
    if (!page.mounted || room?.roomID != roomID) {
      return;
    }
    final store = RoomParticipantStore.create(roomID);
    final role = store.state.localParticipant.value?.role ?? ParticipantRole.generalUser;
    if (room?.isAllMicrophoneDisabled == true && role == ParticipantRole.generalUser) {
      RoomKitToast.show(
        page,
        message: AppLocalizations.of(page).deviceAllMicDisabled,
        type: RoomKitToastType.warning,
      );
    } else {
      final opened = await DeviceStore.shared.openLocalMicrophone();
      if (!page.mounted || RoomStore.shared.state.currentRoom.value?.roomID != roomID) {
        return;
      }
      if (opened.isSuccess) {
        final result = await store.unmuteMicrophone();
        if (page.mounted) {
          _showOperationResult(page, result);
        }
      } else {
        DeviceFault.handleOpenFailure(
          page,
          opened,
          retry: () => _openLocalMicrophone(page, roomID),
        );
      }
    }
  }

  static Future<void> _openLocalCamera(BuildContext page, String roomID) async {
    final room = RoomStore.shared.state.currentRoom.value;
    if (!page.mounted || room?.roomID != roomID) {
      return;
    }
    final store = RoomParticipantStore.create(roomID);
    final role = store.state.localParticipant.value?.role ?? ParticipantRole.generalUser;
    if (room?.isAllCameraDisabled == true && role == ParticipantRole.generalUser) {
      RoomKitToast.show(
        page,
        message: AppLocalizations.of(page).deviceAllCamDisabled,
        type: RoomKitToastType.warning,
      );
    } else {
      final opened = await DeviceStore.shared.openLocalCamera(
        DeviceStore.shared.state.isFrontCamera.value,
      );
      if (!page.mounted || RoomStore.shared.state.currentRoom.value?.roomID != roomID) {
        return;
      }
      if (!opened.isSuccess) {
        DeviceFault.handleOpenFailure(page, opened, retry: () => _openLocalCamera(page, roomID));
      }
    }
  }

  static BuildContext _getPageContext(BuildContext context) =>
      DeviceFault.maybePageContextOf(context) ??
      ModalRoute.of(context)?.subtreeContext ??
      context;

  static void _showOperationResult(
    BuildContext context,
    CompletionHandler result, {
    String? successMessage,
  }) {
    if (!result.isSuccess) {
      RoomError.showToast(context, result);
    } else if (successMessage != null) {
      RoomKitToast.show(context, message: successMessage);
    }
  }
}

class _ParticipantMoreMenuState extends State<ParticipantMoreMenu> {
  late final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomParticipantStore _store = RoomParticipantStore.create(_roomID);
  late final Listenable _changes = Listenable.merge([
    _store.state.localParticipant,
    RoomStore.shared.state.currentRoom,
  ]);

  bool _isMenuOpen = false;
  bool _isRenameDialogOpen = false;

  String get _userID => widget.participant.userID;
  BuildContext get _pageContext => ParticipantMoreMenu._getPageContext(context);

  ParticipantRole get _selfRole =>
      _store.state.localParticipant.value?.role ?? ParticipantRole.generalUser;
  bool get _isSelf =>
      _userID.isNotEmpty && _userID == LoginStore.shared.loginState.loginUserInfo?.userID;
  bool get _canManage => !_isSelf && _selfRole.canManage(widget.participant.role);
  bool get _isMicrophoneOn => _isSelf
      ? _store.state.localParticipant.value?.microphoneStatus == DeviceStatus.on
      : widget.participant.microphoneStatus == DeviceStatus.on;
  bool get _isCameraOn => _isSelf
      ? DeviceStore.shared.state.cameraStatus.value == DeviceStatus.on
      : widget.participant.cameraStatus == DeviceStatus.on;

  @override
  void initState() {
    super.initState();
    _changes.addListener(_onParticipantsChanged);
  }

  @override
  void didUpdateWidget(covariant ParticipantMoreMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    _closeIfNoItems();
  }

  @override
  void dispose() {
    _changes.removeListener(_onParticipantsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSelf && !_canManage) {
      return const SizedBox.shrink();
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        RoomKitPopover(
          open: _isMenuOpen,
          placement: RoomKitPopoverPlacement.bottom,
          alignment: RoomKitPopoverAlignment.end,
          onClose: () => setState(() => _isMenuOpen = false),
          content: [
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: _buildMenuContent()),
          ],
          child: widget.builder(
            context,
            _isMenuOpen,
            () => setState(() => _isMenuOpen = !_isMenuOpen),
          ),
        ),
        if (_isRenameDialogOpen)
          _RenameDialog(
            name: widget.participant.displayName,
            onSubmit: _updateParticipantNameCard,
            onClose: () => setState(() => _isRenameDialogOpen = false),
          ),
      ],
    );
  }

  List<Widget> _buildMenuContent() {
    final l10n = AppLocalizations.of(context);
    final participant = widget.participant;
    final isSelf = _isSelf;
    final isMicrophoneOn = _isMicrophoneOn;
    final microphoneItem = _buildActionButton(
      icon: isMicrophoneOn ? RoomKitIconName.mic : RoomKitIconName.micOff,
      label: switch ((isSelf, isMicrophoneOn)) {
        (true, true) => l10n.participantsMicClose,
        (true, false) => l10n.participantsMicOpen,
        (false, true) => l10n.participantsAudioDisable,
        (false, false) => l10n.participantsAudioAllow,
      },
      onPressed: () => unawaited(ParticipantMoreMenu.toggleMicrophone(context, participant)),
    );
    final cameraItem = isSelf
        ? ListenableBuilder(
            listenable: DeviceStore.shared.state.cameraStatus,
            builder: (context, _) => _buildCameraItem(),
          )
        : _buildCameraItem();
    final renameItem = _buildActionButton(
      icon: RoomKitIconName.rename,
      label: l10n.participantsRename,
      onPressed: () => setState(() => _isRenameDialogOpen = true),
    );
    if (_isSelf) {
      return [microphoneItem, cameraItem, renameItem];
    }
    final isAdmin = participant.role == ParticipantRole.admin;
    return [
      renameItem,
      if (_selfRole == ParticipantRole.owner) ...[
        _buildActionButton(
          icon: RoomKitIconName.transferOwner,
          label: l10n.participantsTransferOwner,
          onPressed: () => unawaited(_transferOwner()),
        ),
        _buildActionButton(
          icon: isAdmin ? RoomKitIconName.revokeAdmin : RoomKitIconName.setAdmin,
          label: isAdmin ? l10n.participantsRevokeAdmin : l10n.participantsSetAdmin,
          onPressed: () => unawaited(_setAdminRole(isAdmin: !isAdmin)),
        ),
      ],
      _buildDivider(),
      microphoneItem,
      cameraItem,
      _buildActionButton(
        icon: participant.isMessageDisabled ? RoomKitIconName.chatOff : RoomKitIconName.chat,
        label: participant.isMessageDisabled
            ? l10n.participantsChatUnmute
            : l10n.participantsChatMute,
        onPressed: () => unawaited(_disableUserMessage(isDisabled: !participant.isMessageDisabled)),
      ),
      _buildDivider(),
      _buildActionButton(
        icon: RoomKitIconName.kick,
        label: l10n.participantsKick,
        isDanger: true,
        onPressed: () => unawaited(_kickUser()),
      ),
    ];
  }

  Widget _buildCameraItem() {
    final l10n = AppLocalizations.of(context);
    final isCameraOn = _isCameraOn;
    return _buildActionButton(
      icon: isCameraOn ? RoomKitIconName.cam : RoomKitIconName.camOff,
      label: switch ((_isSelf, isCameraOn)) {
        (true, true) => l10n.participantsCamClose,
        (true, false) => l10n.participantsCamOpen,
        (false, true) => l10n.participantsVideoDisable,
        (false, false) => l10n.participantsVideoAllow,
      },
      onPressed: () => unawaited(ParticipantMoreMenu.toggleCamera(context, widget.participant)),
    );
  }

  Widget _buildActionButton({
    required RoomKitIconName icon,
    required String label,
    required VoidCallback onPressed,
    bool isDanger = false,
  }) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final hover = colors.backgroundHoverStrong;
    return RoomKitPressable(
      onPressed: () {
        setState(() => _isMenuOpen = false);
        onPressed();
      },
      semanticsLabel: label,
      builder: (context, isHovered, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isHovered ? hover : hover.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        ),
        child: Row(
          spacing: 8,
          children: [
            RoomKitIcon(
              name: icon,
              size: 15,
              color: isDanger ? colors.danger : colors.foregroundSecondary,
            ),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                height: 1.35,
                color: isDanger ? colors.danger : colors.foregroundPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    color: RoomKitTheme.of(context).colors.border,
  );

  Future<bool> _updateParticipantNameCard(String nameCard) async {
    if (!_isSelf && !_canStillManage()) {
      return false;
    }
    final page = _pageContext;
    final result = await _store.updateParticipantNameCard(userID: _userID, nameCard: nameCard);
    if (page.mounted) {
      ParticipantMoreMenu._showOperationResult(page, result);
    }
    return result.isSuccess;
  }

  Future<void> _transferOwner() {
    final l10n = AppLocalizations.of(_pageContext);
    final name = widget.participant.displayName;
    return _confirmAndSend(
      title: l10n.participantsTransferOwner,
      message: l10n.participantsTransferOwnerMessage(name),
      confirmText: l10n.participantsTransferOwnerConfirm,
      isOwnerOnly: true,
      request: () => _store.transferOwner(_userID),
      success: l10n.participantsTransferOwnerDone(name),
    );
  }

  Future<void> _setAdminRole({required bool isAdmin}) async {
    if (!_canStillManage() || _selfRole != ParticipantRole.owner) {
      return;
    }
    final page = _pageContext;
    final l10n = AppLocalizations.of(page);
    final name = widget.participant.displayName;
    final result = await (isAdmin ? _store.setAdmin(_userID) : _store.revokeAdmin(_userID));
    if (page.mounted) {
      ParticipantMoreMenu._showOperationResult(
        page,
        result,
        successMessage: isAdmin
            ? l10n.participantsSetAdminDone(name)
            : l10n.participantsRevokeAdminDone(name),
      );
    }
  }

  Future<void> _disableUserMessage({required bool isDisabled}) async {
    if (!_canStillManage()) {
      return;
    }
    final page = _pageContext;
    final l10n = AppLocalizations.of(page);
    final name = widget.participant.displayName;
    final result = await _store.disableUserMessage(userID: _userID, disable: isDisabled);
    if (page.mounted) {
      ParticipantMoreMenu._showOperationResult(
        page,
        result,
        successMessage: isDisabled
            ? l10n.participantsChatMuted(name)
            : l10n.participantsChatUnmuted(name),
      );
    }
  }

  Future<void> _kickUser() {
    final l10n = AppLocalizations.of(_pageContext);
    final name = widget.participant.displayName;
    return _confirmAndSend(
      title: l10n.roomCommonNotification,
      message: l10n.participantsKickMessage(name),
      confirmText: l10n.participantsKickConfirm,
      isDanger: true,
      request: () => _store.kickUser(_userID),
      success: l10n.participantsKickDone(name),
    );
  }

  void _onParticipantsChanged() => setState(_closeIfNoItems);

  void _closeIfNoItems() {
    if (!_isSelf && !_canManage) {
      _isMenuOpen = false;
      _isRenameDialogOpen = false;
    }
  }

  bool _canStillManage() {
    final target = _store.state.participantList.value.where((p) => p.userID == _userID).firstOrNull;
    return RoomStore.shared.state.currentRoom.value?.roomID == _roomID &&
        target != null &&
        !_isSelf &&
        _selfRole.canManage(target.role);
  }

  Future<void> _confirmAndSend({
    required String title,
    required String message,
    required String confirmText,
    required Future<CompletionHandler> Function() request,
    required String success,
    bool isDanger = false,
    bool isOwnerOnly = false,
  }) async {
    final page = _pageContext;
    final isConfirmed = await RoomKitDialog.show<bool>(
      page,
      title: title,
      body: Text(message),
      confirmText: confirmText,
      confirmVariant: isDanger ? RoomKitButtonVariant.danger : RoomKitButtonVariant.primary,
      cancelText: AppLocalizations.of(page).roomCommonCancel,
      closable: false,
      onConfirm: () => true,
    );
    if (isConfirmed != true ||
        !page.mounted ||
        !_canStillManage() ||
        (isOwnerOnly && _selfRole != ParticipantRole.owner)) {
      return;
    }
    final result = await request();
    if (page.mounted) {
      ParticipantMoreMenu._showOperationResult(page, result, successMessage: success);
    }
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.name, required this.onSubmit, required this.onClose});

  final String name;
  final Future<bool> Function(String nameCard) onSubmit;
  final VoidCallback onClose;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.name)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);
  bool _isSubmitting = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _name,
      builder: (context, _) => RoomKitDialog(
        open: true,
        title: l10n.participantsRename,
        closable: false,
        centerOnMobile: false,
        confirmText: l10n.participantsConfirm,
        cancelText: l10n.roomCommonCancel,
        confirmDisabled: _name.text.trim().isEmpty,
        confirmLoading: _isSubmitting,
        onConfirm: () => unawaited(_submit()),
        onClose: () {
          if (!_isSubmitting) widget.onClose();
        },
        body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text(l10n.participantsRenameDesc),
            RoomKitInput(
              controller: _name,
              maxLength: 10,
              autofocus: true,
              placeholder: l10n.participantsRenamePlaceholder,
              onSubmitted: (_) => unawaited(_submit()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final nameCard = _name.text.trim();
    if (nameCard.isEmpty || _isSubmitting) {
      return;
    }
    if (nameCard == widget.name) {
      widget.onClose();
      return;
    }
    setState(() => _isSubmitting = true);
    final isDone = await widget.onSubmit(nameCard);
    if (!mounted) {
      return;
    }
    if (isDone) {
      widget.onClose();
    } else {
      setState(() => _isSubmitting = false);
    }
  }
}
