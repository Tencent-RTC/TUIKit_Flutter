library;

import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../../pusher/living/status/pusher_live_status_view.dart' show PusherLiveStatisticsView;
import '../../voice_lounge_session.dart';

class VoiceLoungeStatusPanel extends StatelessWidget {
  const VoiceLoungeStatusPanel({super.key});

  static const double _panelHeight = 460;
  static const double _listTop = 92;
  static const double _statisticsHeight = 334;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeStoreBinding? stores = session.stores;
    final double height = math.min(_panelHeight, MediaQuery.sizeOf(context).height);
    return SizedBox(
      height: height,
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: session,
          builder: (BuildContext context, Widget? child) => Stack(
            children: <Widget>[
              Positioned(
                left: 26,
                top: 40,
                height: 28,
                child: Text(
                  vl('tuilivekit.voicelounge.living.status_title'),
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              Positioned(
                right: 16,
                top: 41,
                width: 79,
                height: 24,
                child: Center(
                  child: Text(
                    _formatDuration(session.elapsedSeconds),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xFFE6E6E6),
                        fontSize: 11,
                        fontFeatures: <FontFeature>[FontFeature.tabularFigures()]),
                  ),
                ),
              ),
              const Positioned(
                right: 92,
                top: 50,
                width: 6,
                height: 6,
                child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFF3370FF), shape: BoxShape.circle)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: _listTop,
                child: ListenableBuilder(
                  listenable: Listenable.merge(<Listenable?>[
                    stores?.summary.liveSummaryState.summaryData,
                    stores?.audience.liveAudienceState.audienceCount,
                    stores?.like.likeState.totalLikeCount,
                  ]),
                  builder: (BuildContext context, Widget? child) {
                    final LiveSummaryData? data = stores?.summary.liveSummaryState.summaryData.value;
                    return PusherLiveStatisticsView(
                      height: _statisticsHeight,
                      values: <int>[
                        data?.totalGiftCoins ?? 0,
                        data?.totalGiftUniqueSenders ?? 0,
                        data?.totalGiftsSent ?? 0,
                        stores?.audience.liveAudienceState.audienceCount.value ?? 0,
                        stores?.like.likeState.totalLikeCount.value ?? 0,
                        data?.totalMessageSent ?? 0,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDuration(int seconds) {
    final int value = seconds < 0 ? 0 : seconds;
    final String h = (value ~/ 3600).toString().padLeft(2, '0');
    final String m = (value % 3600 ~/ 60).toString().padLeft(2, '0');
    final String s = (value % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
