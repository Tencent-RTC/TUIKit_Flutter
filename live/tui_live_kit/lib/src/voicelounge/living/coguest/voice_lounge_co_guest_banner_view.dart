library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import 'voice_lounge_co_guest_store.dart';

class VoiceLoungeCoGuestBannerView extends StatelessWidget {
  const VoiceLoungeCoGuestBannerView({super.key});

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (session.isHost) return const SizedBox.shrink();
    final VoiceLoungeCoGuestBannerKind? bannerKind = session.coGuest.bannerKind;
    final String? kind = bannerKind?.name;
    final bool invitation = bannerKind == VoiceLoungeCoGuestBannerKind.invitation;
    final bool leaving = bannerKind == VoiceLoungeCoGuestBannerKind.leaving;
    final bool requesting = bannerKind == VoiceLoungeCoGuestBannerKind.requesting;
    final VoiceLoungeTheme theme = VoiceLoungeTheme(session.config.skin);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: kind == null
          ? const SizedBox.shrink(key: ValueKey<String>('voice_lounge_banner_hidden'))
          : SizedBox(
              key: ValueKey<String>('voice_lounge_banner_$kind'),
              height: 52,
              child: Row(children: <Widget>[
                Expanded(
                    child: Container(
                  height: 52,
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  decoration: BoxDecoration(color: VoiceLoungeTheme.card, borderRadius: BorderRadius.circular(22)),
                  child: Row(children: <Widget>[
                    Image.asset('assets/livekit_voiceroom_comic.png',
                        package: 'tencent_live_uikit',
                        width: requesting ? 20 : 22,
                        height: requesting ? 20 : 22,
                        color: theme.light),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(vl('tuilivekit.voicelounge.coguest.${kind}_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 14))),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: requesting ? 68 : 84,
                      height: requesting ? 36 : 40,
                      child: TextButton(
                        onPressed: session.pendingCoGuestUsers.contains(session.selfUserID)
                            ? null
                            : () {
                                if (invitation) {
                                  unawaited(session.respondToSeatInvitation(true));
                                } else if (leaving) {
                                  unawaited(session.leaveGuestSeat());
                                } else {
                                  unawaited(session.cancelSeatApplication());
                                }
                              },
                        style: TextButton.styleFrom(
                            backgroundColor: theme.mid,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(requesting ? 18 : 20))),
                        child: Text(
                            vl(invitation
                                ? 'tuilivekit.voicelounge.coguest.connect'
                                : leaving
                                    ? 'tuilivekit.voicelounge.common.confirm'
                                    : 'tuilivekit.voicelounge.coguest.retract'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ]),
                )),
                const SizedBox(width: 8),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: requesting
                      ? null
                      : GestureDetector(
                          key: ValueKey<String>('voice_lounge_banner_close_$kind'),
                          onTap: () {
                            if (invitation) {
                              unawaited(session.respondToSeatInvitation(false));
                            } else {
                              session.dismissLeaveSeatPrompt();
                            }
                          },
                          child: Container(
                            decoration: const BoxDecoration(color: VoiceLoungeTheme.card, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Image.asset('assets/livekit_voiceprepare_close.png',
                                package: 'tencent_live_uikit', width: 12, height: 12, color: theme.light),
                          ),
                        ),
                ),
              ]),
            ),
    );
  }
}
