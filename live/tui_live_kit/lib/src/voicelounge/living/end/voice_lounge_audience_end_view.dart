library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../player/summary/summary_view.dart';
import '../../voice_lounge_session.dart';

class VoiceLoungeAudienceEndView extends StatelessWidget {
  const VoiceLoungeAudienceEndView({super.key});

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final LoungeInfo lounge = session.currentLounge;
    final LiveInfo liveInfo = LiveInfo()
      ..liveID = session.liveID
      ..backgroundURL = lounge.backgroundURL
      ..liveOwner = LiveUserInfo(
        userID: lounge.ownerInfo.userID,
        userName: lounge.ownerInfo.userName,
        avatarURL: lounge.ownerInfo.avatarURL,
      );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -600) session.switchToNextLive();
      },
      child: Stack(fit: StackFit.expand, children: <Widget>[
        ColoredBox(
            color: const Color(0xFF0F121A), child: SummaryView(liveInfo: liveInfo, reason: session.audienceEndReason)),
        Positioned(
          left: 12,
          top: MediaQuery.paddingOf(context).top + 8,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: session.leave,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Image.asset('assets/livekit_summary_back.png', package: 'tencent_live_uikit', fit: BoxFit.contain),
            ),
          ),
        ),
      ]),
    );
  }
}
