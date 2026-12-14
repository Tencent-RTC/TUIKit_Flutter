library;

import '../confirm/voice_lounge_confirmation.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../settings/audioeffect/voice_lounge_audio_effect_panel.dart';
import '../../settings/seatlayout/voice_lounge_seat_layout_panel.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../music/voice_lounge_music_view.dart';

class VoiceLoungeLivingMorePanel extends StatelessWidget {
  const VoiceLoungeLivingMorePanel(
      {super.key, required this.onEnd, required this.onComment});

  final VoidCallback onEnd;
  final VoidCallback onComment;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final NavigatorState navigator = Navigator.of(context);
    return SafeArea(
      top: false,
      child: LayoutBuilder(builder: (context, constraints) {
        final double slotWidth =
            ((constraints.maxWidth - 68) / 3).clamp(0.0, 76.0).toDouble();
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _MoreSection(
                  title: vl('tuilivekit.voicelounge.living.sound_settings'),
                  slotWidth: slotWidth,
                  children: <Widget>[
                    _MoreItem(
                        key: const ValueKey<String>('voice_lounge_more_music'),
                        label: vl('tuilivekit.voicelounge.living.bgm'),
                        asset: 'voice_livekit_living_setting_music',
                        onTap: () {
                          navigator.pop();
                          unawaited(showVoiceLoungeSheet<void>(
                              context: navigator.context,
                              session: session,
                              builder: (context) =>
                                  const VoiceLoungeMusicView()));
                        }),
                    _MoreItem(
                        key: const ValueKey<String>('voice_lounge_more_audio'),
                        label:
                            vl('tuilivekit.voicelounge.living.audio_setting'),
                        icon: const CustomPaint(
                            painter: _AudioSettingsGlyphPainter()),
                        onTap: () {
                          navigator.pop();
                          unawaited(showVoiceLoungeSheet<void>(
                              context: navigator.context,
                              session: session,
                              builder: (context) =>
                                  const VoiceLoungeAudioEffectPanel()));
                        }),
                  ],
                ),
                const SizedBox(height: 24),
                _MoreSection(
                  title:
                      vl('tuilivekit.voicelounge.living.interaction_features'),
                  slotWidth: slotWidth,
                  children: <Widget>[
                    _MoreItem(
                        key: const ValueKey<String>('voice_lounge_more_layout'),
                        label:
                            vl('tuilivekit.voicelounge.living.layout_setting'),
                        asset: 'voice_livekit_living_more',
                        onTap: () {
                          navigator.pop();
                          unawaited(showVoiceLoungeSheet<void>(
                              context: navigator.context,
                              session: session,
                              builder: (context) =>
                                  const VoiceLoungeSeatLayoutPanel()));
                        }),
                    _MoreItem(
                        key:
                            const ValueKey<String>('voice_lounge_more_comment'),
                        label: vl('tuilivekit.voicelounge.living.comment'),
                        asset: 'voice_livekit_living_setting_comment',
                        onTap: () {
                          navigator.pop();
                          onComment();
                        }),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _MoreSection extends StatelessWidget {
  const _MoreSection(
      {required this.title, required this.slotWidth, required this.children});

  final String title;
  final double slotWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
              height: 18,
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(title,
                      maxLines: 1,
                      style: const TextStyle(
                          color: Color(0x80FFFFFF), fontSize: 13)))),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
            for (int index = 0; index < children.length; index++) ...<Widget>[
              if (index > 0) const SizedBox(width: 14),
              SizedBox(width: slotWidth, child: children[index]),
            ],
          ]),
        ],
      );
}

class _MoreItem extends StatelessWidget {
  const _MoreItem(
      {super.key,
      required this.label,
      required this.onTap,
      this.asset,
      this.icon});

  final String label;
  final VoidCallback onTap;
  final String? asset;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                  color: Color(0x14FFFFFF), shape: BoxShape.circle),
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: icon ??
                      Image.asset('assets/$asset.png',
                          package: 'tencent_live_uikit', width: 28, height: 28),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
                height: 16,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                  ),
                )),
          ]),
        ),
      );
}

class _AudioSettingsGlyphPainter extends CustomPainter {
  const _AudioSettingsGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xEBFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    for (final (double, double) control in const <(double, double)>[
      (15, 6),
      (8, 12),
      (15, 18)
    ]) {
      canvas.drawLine(
          Offset(3, control.$2), Offset(control.$1 - 2.3, control.$2), paint);
      canvas.drawLine(
          Offset(control.$1 + 2.3, control.$2), Offset(21, control.$2), paint);
      canvas.drawCircle(Offset(control.$1, control.$2), 2.3, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AudioSettingsGlyphPainter oldDelegate) => false;
}
