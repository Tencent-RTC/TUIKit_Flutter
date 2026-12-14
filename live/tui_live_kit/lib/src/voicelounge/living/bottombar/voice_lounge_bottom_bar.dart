library;

import '../confirm/voice_lounge_confirmation.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../settings/audioeffect/voice_lounge_audio_effect_panel.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../coguest/voice_lounge_co_guest_panel.dart';
import 'voice_lounge_living_more_panel.dart';

class VoiceLoungeBottomBar extends StatefulWidget {
  const VoiceLoungeBottomBar({
    super.key,
    required this.onEnd,
    this.onGift,
    this.onCommentTap,
  });

  final VoidCallback onEnd;
  final VoidCallback? onGift;
  final VoidCallback? onCommentTap;

  @override
  State<VoiceLoungeBottomBar> createState() => _VoiceLoungeBottomBarState();
}

class _VoiceLoungeBottomBarState extends State<VoiceLoungeBottomBar> {
  void _openSheet(WidgetBuilder builder) {
    unawaited(showVoiceLoungeSheet<void>(context: context, builder: builder));
  }

  void _openComposer() => widget.onCommentTap?.call();

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable?>[
            session.stores?.seat.liveSeatState.seatList,
            session.stores?.coGuest.coGuestState.applicants,
          ]),
          builder: (context, child) {
            final List<SeatInfo> seats = session.stores?.seat.liveSeatState.seatList.value ?? <SeatInfo>[];
            final List<SeatInfo> own = seats.where((seat) => seat.userInfo.userID == session.selfUserID).toList();
            final bool muted = own.isEmpty ? session.isMuted : own.first.userInfo.microphoneStatus != DeviceStatus.on;
            if (session.isHost) {
              return SizedBox(
                height: 46,
                child: Row(children: <Widget>[
                  _ToolbarAction(
                      key: const ValueKey<String>('voice_lounge_host_comic'),
                      asset: 'livekit_voiceroom_comic',
                      label: vl('tuilivekit.voicelounge.coguest.title'),
                      size: 46,
                      iconSize: 28,
                      badge: session.stores?.coGuest.coGuestState.applicants.value.isNotEmpty ?? false,
                      onTap: () => _openSheet((context) => const VoiceLoungeCoGuestPanel())),
                  const Spacer(),
                  _ToolbarAction(
                      asset: muted ? 'livekit_voicelounge_bar_muted' : 'livekit_voicelounge_bar_mic',
                      iconSize: 28,
                      label: vl(muted ? 'tuilivekit.voicelounge.living.unmute' : 'tuilivekit.voicelounge.living.mute'),
                      gradient: true,
                      onTap: () => session.setMuted(!muted)),
                  const SizedBox(width: 12),
                  // _ToolbarAction(
                  //     key: const ValueKey<String>(
                  //         'tuilivekit.voicelounge.audio.changer'),
                  //     icon: const CustomPaint(
                  //         painter: _VoiceChangerGlyphPainter()),
                  //     iconSize: 28,
                  //     label: vl('tuilivekit.voicelounge.audio.changer'),
                  //     gradient: true,
                  //     badge: true,
                  //     onTap: () => _openSheet(
                  //         (context) => const VoiceLoungeAudioEffectPanel())),
                  // const SizedBox(width: 12),
                  _ToolbarAction(
                      key: const ValueKey<String>('tuilivekit.voicelounge.common.more'),
                      asset: 'voice_livekit_living_more',
                      label: vl('tuilivekit.voicelounge.common.more'),
                      onTap: () => _openSheet(
                          (context) => VoiceLoungeLivingMorePanel(onEnd: widget.onEnd, onComment: _openComposer))),
                ]),
              );
            }
            return Row(children: <Widget>[
              Expanded(
                  child: GestureDetector(
                onTap: _openComposer,
                child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(color: const Color(0x4D000000), borderRadius: BorderRadius.circular(18)),
                    child: Text(vl('tuilivekit.voicelounge.living.comment_hint'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white60, fontSize: 12))),
              )),
              if (session.isGuestOnSeat) ...<Widget>[
                const SizedBox(width: 8),
                _ToolbarAction(
                    asset: muted ? 'livekit_voicelounge_bar_muted' : 'livekit_voicelounge_bar_mic',
                    iconSize: 28,
                    gradient: true,
                    circle: true,
                    size: 36,
                    onTap: () => session.setMuted(!muted)),
                const SizedBox(width: 8),
                Semantics(
                  label: vl('tuilivekit.voicelounge.audio.changer'),
                  button: true,
                  child: _ToolbarAction(
                      key: const ValueKey<String>('tuilivekit.voicelounge.audio.changer'),
                      icon: const CustomPaint(painter: _VoiceChangerGlyphPainter()),
                      iconSize: 20,
                      gradient: true,
                      circle: true,
                      size: 36,
                      onTap: () => _openSheet((context) => const VoiceLoungeAudioEffectPanel())),
                ),
              ],
              const SizedBox(width: 8),
              _ToolbarAction(
                  asset: 'livekit_voiceroom_comic',
                  circle: true,
                  size: 36,
                  badge: own.isNotEmpty,
                  onTap: () {
                    if (session.isGuestOnSeat) {
                      session.promptLeaveSeat();
                    } else if (session.promptPendingInvitation()) {
                      return;
                    } else if (session.isApplyingForSeat) {
                      session.promptSeatApplication();
                    } else {
                      unawaited(session.applyForSeat(-1));
                    }
                  }),
              const SizedBox(width: 8),
              _ToolbarAction(
                  asset: 'livekit_voiceroom_gift', circle: true, size: 36, onTap: () => widget.onGift?.call()),
            ]);
          },
        ),
      ),
    );
  }
}

class _ToolbarAction extends StatelessWidget {
  const _ToolbarAction(
      {super.key,
      required this.onTap,
      this.asset,
      this.icon,
      this.label,
      this.circle = false,
      this.gradient = false,
      this.badge = false,
      this.size = 44,
      this.iconSize = 26})
      : assert((asset == null) != (icon == null));

  final String? asset;
  final Widget? icon;
  final VoidCallback onTap;
  final String? label;
  final bool circle;
  final bool gradient;
  final bool badge;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final Widget glyph =
        icon ?? Image.asset('assets/$asset.png', package: 'tencent_live_uikit', width: iconSize, height: iconSize);
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: label != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          child: Stack(clipBehavior: Clip.none, children: <Widget>[
            Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
              Container(
                  width: size,
                  height: circle ? size : 27,
                  decoration: circle
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0x59000000),
                          border: Border.all(color: const Color(0x1FFFFFFF)))
                      : null,
                  child: Center(
                    child: SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: gradient
                          ? ShaderMask(
                              blendMode: BlendMode.srcIn,
                              shaderCallback: (bounds) => const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[Color(0xFFE27CEE), Color(0xFF975CE8)]).createShader(bounds),
                              child: glyph)
                          : glyph,
                    ),
                  )),
              if (label != null) ...<Widget>[
                const SizedBox(height: 3),
                SizedBox(
                  height: 16,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label!,
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1, shadows: <Shadow>[
                            Shadow(color: Color(0x59000000), offset: Offset(0, 1), blurRadius: 2)
                          ])),
                    ),
                  ),
                ),
              ],
            ]),
            if (badge)
              Positioned(
                  right: circle ? 0 : (size - iconSize) / 2 - 2,
                  top: 0,
                  child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: Color(0xFFFF536F), shape: BoxShape.circle))),
          ]),
        ),
      ),
    );
  }
}

class _VoiceChangerGlyphPainter extends CustomPainter {
  const _VoiceChangerGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    for (final (double, double, double) bar in const <(double, double, double)>[
      (3, 8, 16),
      (7.5, 5, 19),
      (12, 2, 22),
      (16.5, 4, 20),
      (21, 8, 16),
    ]) {
      canvas.drawLine(Offset(bar.$1, bar.$2), Offset(bar.$1, bar.$3), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VoiceChangerGlyphPainter oldDelegate) => false;
}
