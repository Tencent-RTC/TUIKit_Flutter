import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class Invitation extends StatefulWidget {
  const Invitation({
    super.key,
    required this.onEnteringChanged,
    required this.onAcceptFailed,
  });

  final ValueChanged<bool> onEnteringChanged;

  final void Function(String roomID, CompletionHandler result) onAcceptFailed;

  @override
  State<Invitation> createState() => _InvitationState();
}

class _InvitationState extends State<Invitation> {
  late final RoomListener _roomListener;
  Timer? _countdownTimer;
  RoomInfo? _incomingRoom;
  RoomUser? _inviter;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _roomListener = RoomListener(
      onCallReceived: _onCallReceived,
      onCallCancelled: (room, _) => _closeInvitation(room.roomID),
      onCallTimeout: (room, _) => _closeInvitation(room.roomID),
      onCallHandledByOtherDevice: (room, _) => _closeInvitation(room.roomID),
    );
    RoomStore.shared.addRoomListener(_roomListener);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    RoomStore.shared.removeRoomListener(_roomListener);
    super.dispose();
  }

  void _onCallReceived(RoomInfo room, RoomCall call, String extensionInfo) {
    final incomingRoomID = room.roomID.trim();
    if (incomingRoomID.isEmpty) {
      return;
    }
    final currentRoomID =
        RoomStore.shared.state.currentRoom.value?.roomID.trim() ?? '';
    if (currentRoomID.isNotEmpty) {
      unawaited(
        RoomStore.shared.rejectCall(
          roomID: incomingRoomID,
          reason: CallRejectionReason.inOtherRoom,
        ),
      );
      return;
    }

    final existingRoomID = _incomingRoom?.roomID.trim();
    if (existingRoomID != null && existingRoomID != incomingRoomID) {
      unawaited(
        RoomStore.shared.rejectCall(
          roomID: existingRoomID,
          reason: CallRejectionReason.rejected,
        ),
      );
    }

    _countdownTimer?.cancel();
    setState(() {
      _incomingRoom = room;
      _inviter = call.caller;
      _remainingSeconds = 60;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _incomingRoom?.roomID.trim() != incomingRoomID) {
        return;
      }
      if (_remainingSeconds <= 1) {
        _rejectCurrentCall(isTimeout: true);
        return;
      }
      setState(() => _remainingSeconds -= 1);
    });
  }

  void _closeInvitation(String incomingRoomID) {
    if (_incomingRoom?.roomID.trim() == incomingRoomID.trim()) {
      _hideInvitation();
    }
  }

  void _hideInvitation() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (!mounted || _incomingRoom == null) {
      return;
    }
    setState(() {
      _incomingRoom = null;
      _inviter = null;
      _remainingSeconds = 0;
    });
  }

  void _rejectCurrentCall({bool isTimeout = false}) {
    final roomID = _incomingRoom?.roomID.trim();
    if (roomID == null || roomID.isEmpty) {
      return;
    }
    _hideInvitation();
    if (isTimeout) {
      RoomKitToast.show(
        context,
        message: AppLocalizations.of(context).roomInviteTimedOut,
        showIcon: false,
      );
    }
    unawaited(
      RoomStore.shared.rejectCall(
        roomID: roomID,
        reason: CallRejectionReason.rejected,
      ),
    );
  }

  Future<void> _acceptCall() async {
    final roomID = _incomingRoom?.roomID.trim();
    if (roomID == null || roomID.isEmpty) {
      return;
    }
    _hideInvitation();
    widget.onEnteringChanged(true);
    final result = await RoomStore.shared.acceptCall(roomID);
    if (!mounted) {
      return;
    }
    widget.onEnteringChanged(false);
    if (!result.isSuccess) {
      widget.onAcceptFailed(roomID, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = _incomingRoom;
    final inviter = _inviter;
    final isInvitationVisible = room != null && inviter != null;
    return RoomKitDialog(
      open: isInvitationVisible,
      width: 340,
      closable: false,
      closeOnBackdrop: false,
      closeOnEscape: false,
      header: inviter == null ? null : _InvitationHeader(inviter: inviter),
      body: room == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _InvitationDetails(room: room),
            ),
      footer: !isInvitationVisible
          ? null
          : _InvitationActions(
              remainingSeconds: _remainingSeconds,
              onReject: _rejectCurrentCall,
              onAccept: _acceptCall,
            ),
    );
  }
}

class _InvitationHeader extends StatelessWidget {
  const _InvitationHeader({required this.inviter});

  final RoomUser inviter;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final nameFontSize = tokens.fontSizes.large;
    final inviterName = inviter.userName.trim().isEmpty
        ? inviter.userID
        : inviter.userName.trim();
    return Row(
      spacing: 12,
      children: [
        _InvitationAvatar(
          inviterName: inviterName,
          inviterAvatar: inviter.avatarURL,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                inviterName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.colors.foregroundPrimary,
                  fontSize: nameFontSize,
                  fontWeight: FontWeight.w600,
                  letterSpacing: nameFontSize * -0.01,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                AppLocalizations.of(context).roomInviteInvitesYou,
                style: TextStyle(
                  color: tokens.colors.foregroundSecondary,
                  fontSize: tokens.fontSizes.small,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InvitationAvatar extends StatefulWidget {
  const _InvitationAvatar({
    required this.inviterName,
    required this.inviterAvatar,
  });

  final String inviterName;
  final String inviterAvatar;

  @override
  State<_InvitationAvatar> createState() => _InvitationAvatarState();
}

class _InvitationAvatarState extends State<_InvitationAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return SizedBox.square(
      dimension: 46,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          RoomKitAvatar(
            src: widget.inviterAvatar,
            alt: widget.inviterName,
            size: 46,
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Transform.scale(
                scale: 1 + 0.45 * _controller.value,
                child: Opacity(
                  opacity: 0.5 * (1 - _controller.value),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.colors.accent, width: 2),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InvitationDetails extends StatelessWidget {
  const _InvitationDetails({required this.room});

  final RoomInfo room;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final roomID = room.roomID.trim();
    final roomName = room.roomName.trim();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.colors.backgroundHover,
        borderRadius: BorderRadius.circular(tokens.radii.control),
      ),
      child: Column(
        spacing: 6,
        children: [
          _InvitationDetailRow(
            label: l10n.invitationRoomName,
            value: roomName.isEmpty ? roomID : roomName,
          ),
          _InvitationDetailRow(
            label: l10n.invitationRoomId,
            value: _formatRoomID(roomID),
          ),
        ],
      ),
    );
  }

  String _formatRoomID(String roomID) {
    return roomID.replaceAllMapped(
      RegExp(r'(\d{3})(?=\d)'),
      (match) => '${match.group(1)} ',
    );
  }
}

class _InvitationDetailRow extends StatelessWidget {
  const _InvitationDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Row(
      spacing: 12,
      children: [
        Text(
          label,
          style: TextStyle(
            color: tokens.colors.foregroundSecondary,
            fontSize: tokens.fontSizes.small,
            decoration: TextDecoration.none,
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: tokens.colors.foregroundPrimary,
              fontSize: tokens.fontSizes.small,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _InvitationActions extends StatelessWidget {
  const _InvitationActions({
    required this.remainingSeconds,
    required this.onReject,
    required this.onAccept,
  });

  final int remainingSeconds;
  final VoidCallback onReject;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: RoomKitButton(
              variant: RoomKitButtonVariant.ghost,
              onPressed: onReject,
              child: Text.rich(
                TextSpan(
                  text: l10n.roomInviteDecline,
                  children: [
                    TextSpan(
                      text: ' (${remainingSeconds}s)',
                      style: TextStyle(
                        color: tokens.colors.foregroundSecondary,
                        fontWeight: FontWeight.w400,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 42,
            child: RoomKitButton(
              variant: RoomKitButtonVariant.primary,
              onPressed: onAccept,
              child: Text(l10n.roomInviteAcceptJoin),
            ),
          ),
        ),
      ],
    );
  }
}
