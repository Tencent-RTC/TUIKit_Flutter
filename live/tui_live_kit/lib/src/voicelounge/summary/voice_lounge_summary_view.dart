library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_kit_resources.dart';
import '../voice_lounge_session.dart';
import '../settings/theme/voice_lounge_theme.dart';

class VoiceLoungeSummaryView extends StatelessWidget {
  const VoiceLoungeSummaryView({super.key});

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final LiveSummaryData? data = session.summaryData;
    final List<(String, int?, Color, String)> stats = <(String, int?, Color, String)>[
      ('gifts', data?.totalGiftsSent, const Color(0xFFF0BC5F), 'items'),
      ('coins', data?.totalGiftCoins, const Color(0xFFFF6E9D), 'coins'),
      ('viewers', data?.totalViewers, const Color(0xFF69A8FF), 'people'),
      ('messages', data?.totalMessageSent, const Color(0xFFBE83FF), 'messages'),
      ('gifters', data?.totalGiftUniqueSenders, const Color(0xFF57D5BF), 'people'),
      ('likes', data?.totalLikesReceived, const Color(0xFFFF7B72), 'times'),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF13131C), Color(0xFF0D0B12), Color(0xFF08080D)],
          stops: <double>[0, 0.52, 1],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                height: 44,
                child: Stack(children: <Widget>[
                  Center(
                      child: Text(vl('tuilivekit.voicelounge.summary.title'),
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))),
                  Positioned(
                      left: 12,
                      top: 5,
                      child: GestureDetector(
                        key: const ValueKey<String>('voice_lounge_summary_back'),
                        onTap: session.closeSummary,
                        child: SizedBox(
                            width: 34,
                            height: 34,
                            child: Image.asset('assets/livekit_summary_back.png',
                                package: 'tencent_live_uikit', fit: BoxFit.contain)),
                      )),
                ]),
              ),
              Container(
                key: const ValueKey<String>('voice_lounge_summary_hero'),
                height: 210,
                margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0x16FFFFFF)),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0x294A9EFF), Color(0x06FFFFFF)],
                  ),
                ),
                child: Column(children: <Widget>[
                  const SizedBox(height: 16),
                  Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: Color(0x1A4A9EFF), shape: BoxShape.circle),
                    child: Container(
                      decoration: BoxDecoration(
                          color: const Color(0xFF193E6B),
                          shape: BoxShape.circle,
                          border: Border.all(color: VoiceLoungeTheme.brandBlue)),
                      child: Image.asset('assets/livekit_summary_done.png',
                          package: 'tencent_live_uikit', width: 20, height: 16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(vl('tuilivekit.voicelounge.summary.ended'),
                      style: const TextStyle(color: Color(0xF2FFFFFF), fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('${_time(session.startedAt)} ~ ${_time(session.endedAt)}',
                      style: const TextStyle(color: Color(0x7AFFFFFF), fontSize: 11)),
                  const SizedBox(height: 14),
                  Text(vl('tuilivekit.voicelounge.summary.duration'),
                      style: const TextStyle(color: Color(0x7AFFFFFF), fontSize: 9)),
                  const SizedBox(height: 4),
                  Text(
                      session.startedAt == null || session.endedAt == null
                          ? '--:--:--'
                          : _duration(session.summaryDuration),
                      key: const ValueKey<String>('voice_lounge_summary_duration'),
                      style: const TextStyle(
                          color: VoiceLoungeTheme.statHighlight, fontSize: 28, fontWeight: FontWeight.bold)),
                ]),
              ),
              Padding(
                  padding: const EdgeInsets.fromLTRB(19, 20, 19, 10),
                  child: Text(vl('tuilivekit.voicelounge.summary.section'),
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(children: <Widget>[
                  for (int row = 0; row < 3; row++) ...<Widget>[
                    if (row > 0) const SizedBox(height: 10),
                    Row(children: <Widget>[
                      for (int column = 0; column < 2; column++) ...<Widget>[
                        if (column > 0) const SizedBox(width: 10),
                        Expanded(
                            child: _SummaryStat(
                          metric: stats[row * 2 + column].$1,
                          value: stats[row * 2 + column].$2,
                          accent: stats[row * 2 + column].$3,
                          unit: stats[row * 2 + column].$4,
                        )),
                      ],
                    ]),
                  ],
                ]),
              ),
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(vl('tuilivekit.voicelounge.summary.note'),
                      textAlign: TextAlign.center, style: const TextStyle(color: Color(0x7AFFFFFF), fontSize: 10))),
            ],
          ),
        ),
      ),
    );
  }

  String _time(DateTime? value) =>
      value == null ? '--:--' : '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  String _duration(int seconds) => <int>[seconds ~/ 3600, seconds % 3600 ~/ 60, seconds % 60]
      .map((value) => value.toString().padLeft(2, '0'))
      .join(':');
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.metric, required this.value, required this.accent, required this.unit});

  final String metric;
  final int? value;
  final Color accent;
  final String unit;

  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey<String>('voice_lounge_summary_$metric'),
        height: 77,
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x11FFFFFF)),
          gradient: LinearGradient(colors: <Color>[const Color(0x0EFFFFFF), accent.withAlpha(22)]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
          Container(
              width: 16, height: 4, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 9),
          Text(vl('tuilivekit.voicelounge.summary.$metric'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0x7AFFFFFF), fontSize: 10, height: 1)),
          const SizedBox(height: 6),
          Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: <Widget>[
            Expanded(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value == null ? '—' : '${value! < 0 ? 0 : value}',
                        style: const TextStyle(
                            color: Color(0xF0FFFFFF), fontSize: 24, height: 1, fontWeight: FontWeight.bold)))),
            if (value != null) ...<Widget>[
              const SizedBox(width: 5),
              Text(vl('tuilivekit.voicelounge.summary.unit_$unit'),
                  style: const TextStyle(color: Color(0x61FFFFFF), fontSize: 10)),
            ],
          ])),
        ]),
      );
}
