import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_name_and_role.dart';

class PendingParticipantsSection extends StatefulWidget {
  const PendingParticipantsSection({
    super.key,
    required this.participants,
    required this.headerBuilder,
  });

  final List<RoomParticipant> participants;
  final Widget Function(bool isCollapsed, VoidCallback onToggle, Widget? action) headerBuilder;

  static Future<void> callUserToRoom(BuildContext context, List<String> userIDs) async {
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    if (roomID.isEmpty || userIDs.isEmpty) {
      return;
    }
    final page = ModalRoute.of(context)?.subtreeContext ?? context;
    final result = await RoomStore.shared.callUserToRoom(
      roomID: roomID,
      userIDList: userIDs,
      timeout: 60,
    );
    if (!result.isSuccess && page.mounted) {
      RoomError.showToast(page, result);
    }
  }

  @override
  State<PendingParticipantsSection> createState() => _PendingParticipantsSectionState();
}

class _PendingParticipantsSectionState extends State<PendingParticipantsSection> {
  final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomListener _callListener = RoomListener(
    onCallRejected: (room, call, _) => _onCallRejectedOrTimeout(room, call),
    onCallTimeout: _onCallRejectedOrTimeout,
    onCallAccepted: _onCallAcceptedOrCancelled,
    onCallCancelled: _onCallAcceptedOrCancelled,
  );

  final Map<String, Timer> _noAnswerTimers = {};

  bool _isCollapsed = false;

  @override
  void initState() {
    super.initState();
    RoomStore.shared.addRoomListener(_callListener);
  }

  @override
  void dispose() {
    RoomStore.shared.removeRoomListener(_callListener);
    for (final timer in _noAnswerTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final participants = widget.participants;
    final callableUserIDs = [
      for (final participant in participants)
        if (!_noAnswerTimers.containsKey(participant.userID) &&
            participant.roomStatus != RoomParticipantStatus.inCalling)
          participant.userID,
    ];

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: widget.headerBuilder(
            _isCollapsed,
            () => setState(() => _isCollapsed = !_isCollapsed),
            participants.isEmpty
                ? null
                : SizedBox(
                    height: 22,
                    child: RoomKitButton(
                      variant: RoomKitButtonVariant.subtle,
                      size: RoomKitButtonSize.sm,
                      onPressed: callableUserIDs.isEmpty
                          ? null
                          : () => _callUserToRoom(callableUserIDs),
                      child: Text(AppLocalizations.of(context).participantsCallAll),
                    ),
                  ),
          ),
        ),
        if (!_isCollapsed) _buildRows(participants),
      ],
    );
  }

  Widget _buildRows(List<RoomParticipant> participants) {
    if (participants.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmpty());
    }

    return SliverList.builder(
      itemCount: participants.length,
      findChildIndexCallback: (key) {
        final index = participants.indexWhere((participant) => ValueKey(participant.userID) == key);
        return index < 0 ? null : index;
      },
      itemBuilder: (context, index) {
        final participant = participants[index];
        final hasNoAnswer = _noAnswerTimers.containsKey(participant.userID);
        return Padding(
          key: ValueKey(participant.userID),
          padding: EdgeInsets.only(top: index == 0 ? 0 : 2),
          child: _PendingRow(
            participant: participant,
            trailing: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 36),
              child: Align(
                alignment: Alignment.centerRight,
                widthFactor: 1,
                child: hasNoAnswer
                    ? _buildNoAnswer(context)
                    : participant.roomStatus == RoomParticipantStatus.inCalling
                    ? const _CallingLabel()
                    : _CallButton(onPressed: () => _callUserToRoom([participant.userID])),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmpty() {
    final tokens = RoomKitTheme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
      child: Text(
        AppLocalizations.of(context).participantsWaitingEmpty,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: tokens.fontSizes.small,
          height: 1.4,
          color: tokens.colors.foregroundTertiary,
        ),
      ),
    );
  }

  Widget _buildNoAnswer(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          AppLocalizations.of(context).participantsNoAnswer,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: tokens.fontSizes.small,
            fontWeight: FontWeight.w500,
            height: 1.25,
            color: tokens.colors.foregroundTertiary,
          ),
        ),
      ),
    );
  }

  void _callUserToRoom(List<String> userIDs) =>
      unawaited(PendingParticipantsSection.callUserToRoom(context, userIDs));

  void _onCallRejectedOrTimeout(RoomInfo room, RoomCall call) {
    if (!_isOwnCall(room, call)) {
      return;
    }
    final userID = call.callee.userID;
    _noAnswerTimers.remove(userID)?.cancel();
    setState(() {
      _noAnswerTimers[userID] = Timer(
        const Duration(seconds: 2),
        () => _clearNoAnswerStatus(userID),
      );
    });
  }

  void _onCallAcceptedOrCancelled(RoomInfo room, RoomCall call) {
    if (_isOwnCall(room, call)) {
      _clearNoAnswerStatus(call.callee.userID);
    }
  }

  void _clearNoAnswerStatus(String userID) {
    final timer = _noAnswerTimers.remove(userID);
    if (timer != null) {
      timer.cancel();
      setState(() {});
    }
  }

  bool _isOwnCall(RoomInfo room, RoomCall call) =>
      room.roomID == _roomID &&
      call.caller.userID == LoginStore.shared.loginState.loginUserInfo?.userID;
}

class _PendingRow extends StatefulWidget {
  const _PendingRow({required this.participant, required this.trailing});

  final RoomParticipant participant;
  final Widget trailing;

  @override
  State<_PendingRow> createState() => _PendingRowState();
}

class _PendingRowState extends State<_PendingRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final hover = tokens.colors.backgroundSurface;
    final participant = widget.participant;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.ease,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _isHovered && tokens.supportsHover ? hover : hover.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        ),
        child: Row(
          spacing: 10,
          children: [
            RoomKitAvatar(src: participant.avatarURL, alt: participant.displayName, size: 32),
            Expanded(
              child: Text(
                participant.displayName,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  fontWeight: FontWeight.w500,
                  height: 18 / tokens.fontSizes.medium,
                  color: tokens.colors.foregroundPrimary,
                ),
              ),
            ),
            widget.trailing,
          ],
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final background = tokens.skin.callIdleBackground;

    return RoomKitPressable(
      semanticsLabel: AppLocalizations.of(context).participantsCall,
      onPressed: onPressed,
      builder: (context, isHovered, isPressed) => Transform.scale(
        scale: isPressed ? 0.96 : 1,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isHovered
                ? background.withValues(
                    red: math.min(1, background.r * 1.08),
                    green: math.min(1, background.g * 1.08),
                    blue: math.min(1, background.b * 1.08),
                  )
                : background,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: RoomKitIcon(
            name: RoomKitIconName.phone,
            size: 14,
            color: tokens.skin.callIdleForeground,
          ),
        ),
      ),
    );
  }
}

class _CallingLabel extends StatefulWidget {
  const _CallingLabel();

  @override
  State<_CallingLabel> createState() => _CallingLabelState();
}

class _CallingLabelState extends State<_CallingLabel> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final color = tokens.colors.success;

    return Padding(
      padding: const EdgeInsets.only(right: 2),
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              child: RoomKitIcon(name: RoomKitIconName.phone, size: 14, color: color),
              builder: (context, child) {
                final progress = Curves.easeInOut.transform(_pulse.value);
                return Opacity(
                  opacity: 1 - 0.55 * progress,
                  child: Transform.scale(scale: 1 - 0.15 * progress, child: child),
                );
              },
            ),
            Text(
              AppLocalizations.of(context).participantsCalling,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
