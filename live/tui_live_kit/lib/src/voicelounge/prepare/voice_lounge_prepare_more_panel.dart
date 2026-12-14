library;

import '../living/confirm/voice_lounge_confirmation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../settings/seatlayout/voice_lounge_seat_layout_panel.dart';
import '../settings/audioeffect/voice_lounge_audio_effect_panel.dart';
import '../../common/live_kit_resources.dart';
import '../voice_lounge_session.dart';
import '../settings/theme/voice_lounge_theme.dart';

class VoiceLoungePrepareMorePanel extends StatelessWidget {
  const VoiceLoungePrepareMorePanel({super.key, this.onLayout, this.onAudio});

  final VoidCallback? onLayout;
  final VoidCallback? onAudio;

  void _open(BuildContext context, Widget panel, VoidCallback? onTap) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final NavigatorState navigator = Navigator.of(context);
    navigator.pop();
    if (onTap != null) {
      onTap();
    } else {
      unawaited(showVoiceLoungeSheet<void>(
        context: navigator.context,
        builder: (context) => panel,
        session: session,
      ));
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SizedBox(
          height: 138,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _MoreToolButton(
                    label: vl('tuilivekit.voicelounge.prepare.more_layout'),
                    asset: 'livekit_living_more',
                    size: 22,
                    onTap: () => _open(
                        context, const VoiceLoungeSeatLayoutPanel(), onLayout),
                  ),
                ),
                Expanded(
                  child: _MoreToolButton(
                    label: vl('tuilivekit.voicelounge.prepare.more_audio'),
                    asset: 'livekit_living_setting_audio',
                    size: 18,
                    onTap: () => _open(
                        context, const VoiceLoungeAudioEffectPanel(), onAudio),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _MoreToolButton extends StatelessWidget {
  const _MoreToolButton({
    required this.label,
    required this.asset,
    required this.size,
    required this.onTap,
  });

  final String label;
  final String asset;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VoiceLoungeTheme.prepareIconBackground,
                  border: Border.all(color: VoiceLoungeTheme.prepareIconBorder),
                ),
                alignment: Alignment.center,
                child: Image.asset('assets/$asset.png',
                    package: 'tencent_live_uikit',
                    width: size,
                    height: size,
                    color: const Color(0xEBFFFFFF)),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    style: const TextStyle(
                        color: Color(0xBFFFFFFF),
                        fontSize: 13,
                        height: 1.2,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
}
