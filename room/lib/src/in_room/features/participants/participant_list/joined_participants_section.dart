import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_name_and_role.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_more_menu.dart';

class JoinedParticipantsSection extends StatefulWidget {
  const JoinedParticipantsSection({
    super.key,
    required this.store,
    required this.participants,
    required this.headerBuilder,
  });

  final RoomParticipantStore store;
  final List<RoomParticipant> participants;
  final Widget Function(bool isCollapsed, VoidCallback onToggle) headerBuilder;

  @override
  State<JoinedParticipantsSection> createState() => _JoinedParticipantsSectionState();
}

class _JoinedParticipantsSectionState extends State<JoinedParticipantsSection> {
  bool _isCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final participants = widget.participants;
    return ListenableBuilder(
      listenable: RoomStore.shared.state.currentRoom,
      builder: (context, _) => SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: widget.headerBuilder(
              _isCollapsed,
              () => setState(() => _isCollapsed = !_isCollapsed),
            ),
          ),
          if (!_isCollapsed)
            SliverList.builder(
              itemCount: participants.length,
              findChildIndexCallback: (key) {
                final index = participants.indexWhere((p) => ValueKey(p.userID) == key);
                return index < 0 ? null : index;
              },
              itemBuilder: (context, index) => Padding(
                key: ValueKey(participants[index].userID),
                padding: EdgeInsets.only(top: index == 0 ? 0 : 2),
                child: _JoinedRow(store: widget.store, participant: participants[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _JoinedRow extends StatefulWidget {
  const _JoinedRow({required this.store, required this.participant});

  final RoomParticipantStore store;
  final RoomParticipant participant;

  @override
  State<_JoinedRow> createState() => _JoinedRowState();
}

class _JoinedRowState extends State<_JoinedRow> {
  bool _isHovered = false;

  bool get _isSelf =>
      widget.participant.userID.isNotEmpty &&
      widget.participant.userID == LoginStore.shared.loginState.loginUserInfo?.userID;

  bool get _canOperate =>
      _isSelf ||
      (widget.store.state.localParticipant.value?.role.canManage(widget.participant.role) ?? false);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.store.state.localParticipant,
        if (_isSelf) DeviceStore.shared.state.cameraStatus,
      ]),
      builder: (context, _) {
        final tokens = RoomKitTheme.of(context);
        final hoverColor = tokens.colors.backgroundSurface;
        final isHovered = _isHovered && tokens.supportsHover;
        return MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            curve: Curves.ease,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isHovered ? hoverColor : hoverColor.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
            ),
            child: Row(
              spacing: 10,
              children: [
                RoomKitAvatar(
                  src: widget.participant.avatarURL,
                  alt: widget.participant.displayName,
                  size: 32,
                ),
                Expanded(child: _buildName(tokens)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMicrophoneButton(),
                    const SizedBox(width: 6),
                    _buildCameraButton(),
                    ParticipantMoreMenu(
                      participant: widget.participant,
                      builder: (context, isOpen, onPressed) => Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: _IconButton(
                          icon: RoomKitIconName.more,
                          label: AppLocalizations.of(context).roomMore,
                          opacity: isOpen || isHovered ? 1 : 0.55,
                          onPressed: onPressed,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildName(RoomKitTokens tokens) {
    final fontSize = tokens.fontSizes.medium;
    final name = Text(
      widget.participant.displayName,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        height: 18 / fontSize,
        color: tokens.colors.foregroundPrimary,
      ),
    );
    final tags = _buildTags();
    if (tags.isEmpty) {
      return name;
    }
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Flexible(child: name),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.max(0, constraints.maxWidth - 6 - fontSize)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: tags),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTags() {
    final colors = RoomKitTheme.of(context).colors;
    final l10n = AppLocalizations.of(context);
    final participant = widget.participant;
    return [
      if (_isSelf)
        _Tag(
          text: l10n.participantsMe,
          background: Color.lerp(colors.backgroundSurface, colors.foregroundPrimary, 0.10)!,
          foreground: colors.foregroundSecondary,
        ),
      if (participant.role == ParticipantRole.owner)
        _Tag(
          text: l10n.participantsOwner,
          background: colors.roleOwnerSoft,
          foreground: colors.roleOwnerSoftForeground,
        ),
      if (participant.role == ParticipantRole.admin)
        _Tag(
          text: l10n.participantsAdmin,
          background: colors.roleAdminSoft,
          foreground: colors.roleAdminSoftForeground,
        ),
      if (participant.screenShareStatus == DeviceStatus.on)
        _Tag(
          text: l10n.participantsSharing,
          icon: RoomKitIconName.share,
          background: colors.roleOwnerSoft,
          foreground: colors.roleOwnerSoftForeground,
        ),
    ];
  }

  Widget _buildMicrophoneButton() {
    final l10n = AppLocalizations.of(context);
    final participant = widget.participant;
    final microphoneStatus = _isSelf
        ? widget.store.state.localParticipant.value?.microphoneStatus
        : participant.microphoneStatus;
    final isMicrophoneOn = microphoneStatus == DeviceStatus.on;
    return _IconButton(
      icon: isMicrophoneOn ? RoomKitIconName.mic : RoomKitIconName.micOff,
      label: switch ((_isSelf, isMicrophoneOn)) {
        (true, true) => l10n.participantsMicClose,
        (true, false) => l10n.participantsMicOpen,
        (false, true) => l10n.participantsAudioDisable,
        (false, false) => l10n.participantsAudioAllow,
      },
      onPressed: _canOperate
          ? () => unawaited(ParticipantMoreMenu.toggleMicrophone(context, participant))
          : null,
    );
  }

  Widget _buildCameraButton() {
    final l10n = AppLocalizations.of(context);
    final participant = widget.participant;
    final cameraStatus = _isSelf
        ? DeviceStore.shared.state.cameraStatus.value
        : participant.cameraStatus;
    final isCameraOn = cameraStatus == DeviceStatus.on;
    return _IconButton(
      icon: isCameraOn ? RoomKitIconName.cam : RoomKitIconName.camOff,
      label: switch ((_isSelf, isCameraOn)) {
        (true, true) => l10n.participantsCamClose,
        (true, false) => l10n.participantsCamOpen,
        (false, true) => l10n.participantsVideoDisable,
        (false, false) => l10n.participantsVideoAllow,
      },
      onPressed: _canOperate
          ? () => unawaited(ParticipantMoreMenu.toggleCamera(context, participant))
          : null,
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.background, required this.foreground, this.icon});

  final String text;
  final Color background;
  final Color foreground;
  final RoomKitIconName? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final fontSize = tokens.fontSizes.extraSmall;
    return Container(
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(tokens.radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          if (icon != null) RoomKitIcon(name: icon!, size: 10, color: foreground),
          Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              height: 1,
              letterSpacing: fontSize * 0.02,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.opacity = 1,
  });

  final RoomKitIconName icon;
  final String label;
  final VoidCallback? onPressed;
  final double opacity;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: opacity,
    duration: const Duration(milliseconds: 120),
    child: SizedBox.square(
      dimension: 26,
      child: onPressed == null
          ? Center(
              child: RoomKitIcon(
                name: icon,
                size: 15,
                color: RoomKitTheme.of(context).colors.foregroundSecondary,
              ),
            )
          : RoomKitButton(
              icon: icon,
              variant: RoomKitButtonVariant.subtle,
              semanticsLabel: label,
              onPressed: onPressed,
            ),
    ),
  );
}
