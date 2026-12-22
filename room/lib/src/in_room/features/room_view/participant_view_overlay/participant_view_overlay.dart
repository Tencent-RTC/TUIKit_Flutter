import 'dart:ui';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_name_and_role.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_more_menu.dart';

enum ParticipantAvatarSize { gallery, speakerStage, participantThumbnail }

class ParticipantViewOverlay extends StatefulWidget {
  const ParticipantViewOverlay({
    super.key,
    required this.participant,
    required this.streamType,
    required this.borderRadius,
    required this.participantAvatarSize,
    this.moreButtonClaimsTap = false,
  });

  final RoomParticipant participant;
  final VideoStreamType streamType;
  final BorderRadius borderRadius;
  final ParticipantAvatarSize participantAvatarSize;

  final bool moreButtonClaimsTap;

  @override
  State<ParticipantViewOverlay> createState() => _ParticipantViewOverlayState();
}

class _ParticipantViewOverlayState extends State<ParticipantViewOverlay> {
  bool _isHovered = false;

  void _setHovered(bool value) {
    if (_isHovered != value) {
      setState(() => _isHovered = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    final participantState = RoomParticipantStore.create(roomID).state;
    final isThumbnail =
        widget.participantAvatarSize ==
        ParticipantAvatarSize.participantThumbnail;
    final avatarSize = switch (widget.participantAvatarSize) {
      ParticipantAvatarSize.gallery => 72.0,
      ParticipantAvatarSize.speakerStage => 56.0,
      ParticipantAvatarSize.participantThumbnail => 44.0,
    };

    return ListenableBuilder(
      listenable: Listenable.merge([
        participantState.speakingUsers,
        participantState.networkQualities,
        participantState.localParticipant,
        DeviceStore.shared.state.microphoneInputLevel,
      ]),
      builder: (context, _) {
        final participant = widget.participant;
        final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
        final isSelf = participant.userID == selfID;
        final volume = isSelf
            ? DeviceStore.shared.state.microphoneInputLevel.value
            : participantState.speakingUsers.value[participant.userID] ?? 0;
        final name = participant.displayName;
        final micOn = isSelf
            ? participantState.localParticipant.value?.microphoneStatus ==
                  DeviceStatus.on
            : participant.microphoneStatus == DeviceStatus.on;
        final isSpeaking = micOn && volume > 0;
        final networkQuality = participantState
            .networkQualities
            .value[participant.userID]
            ?.quality;
        final tokens = RoomKitTheme.of(context);

        return MouseRegion(
          opaque: false,
          onEnter: (_) => _setHovered(true),
          onExit: (_) => _setHovered(false),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (widget.streamType == VideoStreamType.camera) ...[
                if (participant.cameraStatus != DeviceStatus.on)
                  Positioned.fill(
                    child: _CameraOffPlaceholder(
                      participant: participant,
                      name: name,
                      avatarSize: avatarSize,
                      borderRadius: widget.borderRadius,
                    ),
                  ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: isSpeaking ? 1 : 0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.ease,
                      child: CustomPaint(
                        painter: _SpeakingBorderPainter(
                          borderRadius: widget.borderRadius,
                          borderColor: tokens.colors.success.withValues(
                            alpha: 0.70,
                          ),
                          shadows: tokens.skin.speakingShadow,
                        ),
                      ),
                    ),
                  ),
                ),
                if (tokens.isMobile &&
                    isSelf &&
                    participant.cameraStatus == DeviceStatus.on)
                  const Positioned(top: 8, left: 8, child: _FlipCameraButton()),
              ] else if (widget.streamType == VideoStreamType.screen)
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _ShareBadge(
                      label: AppLocalizations.of(context).roomViewSharingScreen,
                    ),
                  ),
                ),
              if (widget.streamType == VideoStreamType.camera)
                Positioned(
                  top: isThumbnail ? 8 : 12,
                  right: isThumbnail ? 8 : 12,
                  child: ParticipantMoreMenu(
                    participant: participant,
                    builder: (context, isOpen, onPressed) => _MoreButton(
                      isVisible: _isHovered || isOpen,
                      isOpen: isOpen,
                      compact: isThumbnail,
                      claimsTap: widget.moreButtonClaimsTap,
                      onPressed: onPressed,
                    ),
                  ),
                ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: _ParticipantInfoRow(
                  participant: participant,
                  name: name,
                  isSelf: isSelf,
                  isSpeaking: isSpeaking,
                  isMicOn: micOn,
                  volume: volume,
                  networkQuality: networkQuality,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CameraOffPlaceholder extends StatelessWidget {
  const _CameraOffPlaceholder({
    required this.participant,
    required this.name,
    required this.avatarSize,
    required this.borderRadius,
  });

  final RoomParticipant participant;
  final String name;
  final double avatarSize;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: ColoredBox(
        color: RoomKitTheme.of(context).skin.videoBackground,
        child: Center(
          child: RoomKitAvatar(
            src: participant.avatarURL,
            alt: name,
            size: avatarSize,
          ),
        ),
      ),
    );
  }
}

class _SpeakingBorderPainter extends CustomPainter {
  const _SpeakingBorderPainter({
    required this.borderRadius,
    required this.borderColor,
    required this.shadows,
  });

  final BorderRadius borderRadius;
  final Color borderColor;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final border = borderRadius.toRRect(Offset.zero & size).deflate(1);
    for (final shadow in shadows.reversed) {
      final paint = Paint()
        ..color = shadow.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..maskFilter = shadow.blurSigma <= 0
            ? null
            : MaskFilter.blur(BlurStyle.normal, shadow.blurSigma);
      canvas.drawRRect(
        border.shift(shadow.offset).inflate(shadow.spreadRadius),
        paint,
      );
    }
    canvas.drawRRect(
      border,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpeakingBorderPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadows != shadows;
  }
}

class _FlipCameraButton extends StatelessWidget {
  const _FlipCameraButton();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final device = DeviceStore.shared;

    return RoomKitPressable(
      semanticsLabel: AppLocalizations.of(context).deviceFlipCamera,
      onPressed: () => device.switchCamera(!device.state.isFrontCamera.value),
      builder: (context, isHovered, isPressed) => Transform.scale(
        scale: isPressed ? 0.96 : 1,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.colors.backgroundOnMedia,
            borderRadius: BorderRadius.circular(
              tokens.product == RoomKitProduct.meeting ? 8 : 14,
            ),
          ),
          child: const RoomKitIcon(
            name: RoomKitIconName.flipCam,
            size: 16,
            color: Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}

class _ShareBadge extends StatelessWidget {
  const _ShareBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final accent = tokens.colors.accent;

    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(tokens.radii.pill),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.35),
            offset: const Offset(0, 2),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          const RoomKitIcon(
            name: RoomKitIconName.share,
            size: 10,
            color: Color(0xFFFFFFFF),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.extraSmall,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: const Color(0xFFFFFFFF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreButton extends StatefulWidget {
  const _MoreButton({
    required this.isVisible,
    required this.isOpen,
    required this.compact,
    required this.claimsTap,
    required this.onPressed,
  });

  final bool isVisible;
  final bool isOpen;
  final bool compact;
  final bool claimsTap;
  final VoidCallback onPressed;

  @override
  State<_MoreButton> createState() => _MoreButtonState();
}

class _MoreButtonState extends State<_MoreButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final size = widget.compact ? 24.0 : 32.0;
    final isHovered = _isHovered && tokens.supportsHover;

    return IgnorePointer(
      ignoring: !widget.isVisible,
      child: AnimatedOpacity(
        opacity: widget.isVisible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.ease,
        child: AnimatedScale(
          scale: isHovered ? 1.06 : 1,
          duration: const Duration(milliseconds: 150),
          curve: Curves.ease,
          child: Semantics(
            button: true,
            expanded: widget.isOpen,
            label: AppLocalizations.of(context).roomMore,
            excludeSemantics: true,
            onTap: widget.onPressed,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: _MoreButtonHitTarget(
                claimsTap: widget.claimsTap,
                onPressed: widget.onPressed,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    widget.compact ? 8 : tokens.skin.controlRadius,
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: AnimatedContainer(
                      width: size,
                      height: size,
                      alignment: Alignment.center,
                      duration: const Duration(milliseconds: 150),
                      color: isHovered
                          ? tokens.colors.tileChipBackgroundHover
                          : tokens.colors.tileChipBackground,
                      child: RoomKitIcon(
                        name: RoomKitIconName.more,
                        size: widget.compact ? 12 : 14,
                        color: const Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreButtonHitTarget extends StatelessWidget {
  const _MoreButtonHitTarget({
    required this.claimsTap,
    required this.onPressed,
    required this.child,
  });

  final bool claimsTap;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!claimsTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: child,
      );
    }
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        _ImmediateTapRecognizer:
            GestureRecognizerFactoryWithHandlers<_ImmediateTapRecognizer>(
              _ImmediateTapRecognizer.new,
              (instance) => instance.onTap = onPressed,
            ),
      },
      child: child,
    );
  }
}

class _ImmediateTapRecognizer extends TapGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _ParticipantInfoRow extends StatelessWidget {
  const _ParticipantInfoRow({
    required this.participant,
    required this.name,
    required this.isSelf,
    required this.isSpeaking,
    required this.isMicOn,
    required this.volume,
    required this.networkQuality,
  });

  final RoomParticipant participant;
  final String name;
  final bool isSelf;
  final bool isSpeaking;
  final bool isMicOn;
  final int volume;
  final NetworkQuality? networkQuality;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final networkMessage = switch (networkQuality) {
      NetworkQuality.bad || NetworkQuality.veryBad => l10n.networkWeak,
      NetworkQuality.down => l10n.networkDisconnected,
      _ => null,
    };

    return Row(
      spacing: 6,
      children: [
        Flexible(
          child: _ParticipantNameLabel(
            participant: participant,
            name: name,
            isSelf: isSelf,
            isSpeaking: isSpeaking,
            isMicOn: isMicOn,
            volume: volume,
          ),
        ),
        if (networkMessage != null)
          RoomKitTooltip(
            content: networkMessage,
            child: _NetworkBars(color: RoomKitTheme.of(context).colors.danger),
          ),
      ],
    );
  }
}

class _ParticipantNameLabel extends StatelessWidget {
  const _ParticipantNameLabel({
    required this.participant,
    required this.name,
    required this.isSelf,
    required this.isSpeaking,
    required this.isMicOn,
    required this.volume,
  });

  final RoomParticipant participant;
  final String name;
  final bool isSelf;
  final bool isSpeaking;
  final bool isMicOn;
  final int volume;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final isMobile = tokens.isMobile;
    final roleColor = switch (participant.role) {
      ParticipantRole.owner => colors.accent,
      ParticipantRole.admin => colors.warning,
      _ => null,
    };

    return Container(
      constraints: BoxConstraints(maxWidth: isMobile ? 200 : 240),
      padding: isMobile
          ? const EdgeInsets.fromLTRB(4, 2, 6, 2)
          : const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.backgroundOnMedia,
        borderRadius: BorderRadius.circular(tokens.radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: isMobile ? 4 : 5,
        children: [
          _MicrophoneIcon(
            isOn: isMicOn,
            isSpeaking: isSpeaking,
            volume: volume,
          ),
          if (isMobile && roleColor != null) _RoleMark(color: roleColor),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
                color: colors.foregroundOnMedia,
                shadows: tokens.isLight
                    ? null
                    : const [
                        Shadow(
                          color: Color.fromRGBO(0, 0, 0, 0.5),
                          offset: Offset(0, 1),
                          blurRadius: 3,
                        ),
                        Shadow(
                          color: Color.fromRGBO(0, 0, 0, 0.35),
                          offset: Offset(0, 1),
                          blurRadius: 8,
                        ),
                      ],
              ),
            ),
          ),
          if (isMobile && isSelf) const _SelfMark(),
          if (!isMobile) ..._buildTags(context),
        ],
      ),
    );
  }

  List<Widget> _buildTags(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);

    return [
      if (isSelf)
        _ParticipantTag(
          text: l10n.participantsMe,
          background: Color.lerp(
            colors.backgroundSurface,
            colors.foregroundPrimary,
            0.10,
          )!,
          foreground: colors.foregroundSecondary,
        ),
      if (participant.role == ParticipantRole.owner)
        _ParticipantTag(
          text: l10n.participantsOwner,
          background: colors.roleOwnerSoft,
          foreground: colors.roleOwnerSoftForeground,
        ),
      if (participant.role == ParticipantRole.admin)
        _ParticipantTag(
          text: l10n.participantsAdmin,
          background: colors.roleAdminSoft,
          foreground: colors.roleAdminSoftForeground,
        ),
    ];
  }
}

class _MicrophoneIcon extends StatelessWidget {
  const _MicrophoneIcon({
    required this.isOn,
    required this.isSpeaking,
    required this.volume,
  });

  final bool isOn;
  final bool isSpeaking;
  final int volume;

  @override
  Widget build(BuildContext context) {
    final icon = _buildIcon(context);
    if (!RoomKitTheme.of(context).isMobile) {
      return icon;
    }
    return SizedBox.square(dimension: 14, child: FittedBox(child: icon));
  }

  Widget _buildIcon(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    if (!isOn) {
      return RoomKitIcon(
        name: RoomKitIconName.micOff,
        size: 16,
        color: colors.foregroundOnMedia,
      );
    }

    final normalizedVolume = (volume / 40).clamp(0.0, 1.0);
    final coreScale = 0.3 + normalizedVolume * 0.7;
    return SizedBox.square(
      dimension: 16,
      child: Stack(
        children: [
          if (isSpeaking)
            Positioned(
              left: 5.5,
              top: 2,
              width: 5,
              height: 8.5,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                transformAlignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(1, coreScale, 1),
                decoration: BoxDecoration(
                  color: colors.success,
                  borderRadius: BorderRadius.circular(tokens.radii.pill),
                ),
              ),
            ),
          RoomKitIcon(
            name: RoomKitIconName.mic,
            size: 16,
            color: colors.foregroundOnMedia,
          ),
        ],
      ),
    );
  }
}

class _RoleMark extends StatelessWidget {
  const _RoleMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const RoomKitIcon(
        name: RoomKitIconName.roleUser,
        size: 14,
        color: Color(0xFFFFFFFF),
      ),
    );
  }
}

class _SelfMark extends StatelessWidget {
  const _SelfMark();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return Container(
      constraints: const BoxConstraints(minWidth: 14),
      height: 14,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.colors.backgroundPressedOnMedia,
        borderRadius: BorderRadius.circular(tokens.radii.pill),
      ),
      child: Text(
        AppLocalizations.of(context).participantsMe,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: tokens.fontSizes.extraSmall,
          fontWeight: FontWeight.w500,
          height: 1,
          letterSpacing: 0,
          color: tokens.colors.foregroundOnMedia,
        ),
      ),
    );
  }
}

class _ParticipantTag extends StatelessWidget {
  const _ParticipantTag({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final fontSize = tokens.fontSizes.extraSmall;

    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(tokens.radii.pill),
      ),
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          height: 1,
          letterSpacing: 0,
          color: foreground,
        ),
      ),
    );
  }
}

class _NetworkBars extends StatelessWidget {
  const _NetworkBars({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 2,
        children: [
          for (final (index, height) in const [4.0, 8.0, 12.0].indexed)
            Container(
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: index == 0
                    ? color
                    : color.withValues(alpha: color.a * 0.18),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
        ],
      ),
    );
  }
}
