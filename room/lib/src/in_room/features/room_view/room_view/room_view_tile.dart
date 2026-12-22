import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/participant_view_overlay/participant_view_overlay.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_stream.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_pc/share_controller.dart';

class RoomViewParticipantTile extends StatelessWidget {
  const RoomViewParticipantTile({
    super.key,
    required this.stream,
    required this.participantAvatarSize,
    this.moreButtonClaimsTap = false,
  });

  final ParticipantStream stream;
  final ParticipantAvatarSize participantAvatarSize;

  final bool moreButtonClaimsTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    final borderRadius = BorderRadius.circular(tokens.radii.tile);
    final participant = stream.participant;
    final streamType = stream.type;
    final isScreen = streamType == VideoStreamType.screen;

    final Widget picture;
    if (isScreen && participant.userID == selfID) {
      picture = const _LocalSharePlaceholder();
    } else if (isScreen || participant.cameraStatus == DeviceStatus.on) {
      picture = _ParticipantVideo(
        participant: participant,
        streamType: streamType,
      );
    } else {
      picture = const SizedBox.expand();
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.skin.videoBackground,
        borderRadius: borderRadius,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(borderRadius: borderRadius, child: picture),
          ),
          Positioned.fill(
            child: ParticipantViewOverlay(
              participant: participant,
              streamType: streamType,
              borderRadius: borderRadius,
              participantAvatarSize: participantAvatarSize,
              moreButtonClaimsTap: moreButtonClaimsTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticipantVideo extends StatefulWidget {
  const _ParticipantVideo({
    required this.participant,
    required this.streamType,
  });

  final RoomParticipant participant;
  final VideoStreamType streamType;

  @override
  State<_ParticipantVideo> createState() => _ParticipantVideoState();
}

class _ParticipantVideoState extends State<_ParticipantVideo> {
  late final RoomParticipantController _controller =
      RoomParticipantController.create(
        streamType: widget.streamType,
        participant: widget.participant,
      );

  @override
  void initState() {
    super.initState();
    _controller.setFillMode(
      widget.streamType == VideoStreamType.screen
          ? FillMode.fit
          : FillMode.fill,
    );
    _controller.setActive(true);
  }

  @override
  void dispose() {
    _controller.setActive(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = RoomParticipantWidget(controller: _controller);
    return ColoredBox(
      color: widget.streamType == VideoStreamType.screen
          ? const Color(0xFF000000)
          : RoomKitTheme.of(context).skin.videoBackground,
      child: widget.streamType == VideoStreamType.camera
          ? IgnorePointer(child: view)
          : view,
    );
  }
}

class _LocalSharePlaceholder extends StatelessWidget {
  const _LocalSharePlaceholder();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return ListenableBuilder(
      listenable: ShareController.instance,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final label = ShareController.instance.state == ShareState.paused
            ? l10n.roomViewSharePaused
            : l10n.roomViewSharingScreen;
        return ColoredBox(
          color: const Color(0xFF000000),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                const RoomKitIcon(
                  name: RoomKitIconName.share,
                  size: 32,
                  color: Color(0xFFFFFFFF),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
