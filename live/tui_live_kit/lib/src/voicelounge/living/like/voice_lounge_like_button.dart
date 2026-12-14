library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../voice_lounge_session.dart';

class VoiceLoungeLikeButton extends StatelessWidget {
  const VoiceLoungeLikeButton({super.key, required this.onLike});

  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final LikeStore? like = session.stores?.like;
    return GestureDetector(
      onTap: () {
        if (like != null) {
          onLike();
          unawaited(like.sendLike(1));
        }
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          border: Border.fromBorderSide(BorderSide(color: Color(0x59FFFFFF), width: 0.8)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x667B4DFF),
              blurRadius: 14,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Color(0x330A0620),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipOval(
          child: Stack(children: <Widget>[
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.38, -0.5),
                    radius: 1.05,
                    colors: <Color>[
                      Color(0xFFD3B8FF),
                      Color(0xFF9B6BFF),
                      Color(0xFF7B4DFF),
                      Color(0xFF4321A8),
                    ],
                    stops: <double>[0, 0.32, 0.68, 1],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.72, 0.78),
                    radius: 0.9,
                    colors: <Color>[Color(0x5CFF7AD9), Color(0x00FF7AD9)],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0x00FFFFFF), Color(0x4D210B55)],
                    stops: <double>[0.4, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 6,
              top: 4,
              child: Container(
                width: 23,
                height: 15,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.elliptical(11.5, 7.5)),
                  gradient: RadialGradient(
                    colors: <Color>[Color(0x8CFFFFFF), Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
            Center(
              child: Image.asset('assets/livekit_voicelounge_like_thumb.png',
                  package: 'tencent_live_uikit', width: 24, height: 24),
            ),
          ]),
        ),
      ),
    );
  }
}
