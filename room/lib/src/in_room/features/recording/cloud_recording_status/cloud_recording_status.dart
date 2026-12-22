import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

class CloudRecordingStatus extends StatefulWidget {
  const CloudRecordingStatus({super.key});

  @override
  State<CloudRecordingStatus> createState() => _CloudRecordingStatusState();
}

class _CloudRecordingStatusState extends State<CloudRecordingStatus> {
  bool _isBusy = false;

  Future<void> _stopRecording() async {
    if (_isBusy) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final confirmed = await RoomKitDialog.show<bool>(
      context,
      title: l10n.cloudRecordingStopTitle,
      body: Text(l10n.cloudRecordingStopContent),
      confirmText: l10n.cloudRecordingStopConfirm,
      cancelText: l10n.roomCommonCancel,
      confirmVariant: RoomKitButtonVariant.danger,
      closable: false,
      onConfirm: () => true,
    );
    if (!mounted || confirmed != true) {
      return;
    }

    final room = RoomStore.shared.state.currentRoom.value;
    if (room == null ||
        room.roomID.isEmpty ||
        room.recordingInfo.status != RecordingStatus.recording ||
        !_isManager(room, _localParticipant(room.roomID))) {
      return;
    }

    setState(() => _isBusy = true);
    try {
      final result = await RoomStore.shared.stopRecording();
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
    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, room, _) {
        if (room?.recordingInfo.status != RecordingStatus.recording) {
          return const SizedBox.shrink();
        }
        return ValueListenableBuilder<RoomParticipant?>(
          valueListenable: RoomParticipantStore.create(
            room!.roomID,
          ).state.localParticipant,
          builder: (context, localParticipant, _) {
            final canStop = !_isBusy && _isManager(room, localParticipant);
            return _RecordingChip(
              canStop: canStop,
              onPressed: canStop ? _stopRecording : null,
            );
          },
        );
      },
    );
  }
}

RoomParticipant? _localParticipant(String roomID) =>
    RoomParticipantStore.create(roomID).state.localParticipant.value;

bool _isManager(RoomInfo room, RoomParticipant? localParticipant) {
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

class _RecordingChip extends StatelessWidget {
  const _RecordingChip({required this.canStop, required this.onPressed});

  final bool canStop;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);

    return RoomKitTooltip(
      content: l10n.cloudRecordingStopConfirm,
      child: RoomKitPressable(
        onPressed: canStop ? onPressed : null,
        semanticsLabel: l10n.cloudRecordingRecordingLabel,
        disabledCursor: SystemMouseCursors.basic,
        builder: (context, isHovered, _) => Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isHovered
                ? Color.lerp(colors.dangerSoft, colors.danger, 0.18)!
                : colors.dangerSoft,
            borderRadius: BorderRadius.circular(tokens.radii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              _PulsingDot(color: colors.danger, animate: !tokens.reduceMotion),
              Text(
                l10n.cloudRecordingRecordingLabel,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w600,
                  color: colors.danger,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color, required this.animate});

  final Color color;
  final bool animate;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  late final Animation<double> _opacity = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0.35,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0.35,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 1,
    ),
  ]).animate(_controller);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_PulsingDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _sync();
    }
  }

  void _sync() {
    if (widget.animate) {
      _controller.repeat();
    } else {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
