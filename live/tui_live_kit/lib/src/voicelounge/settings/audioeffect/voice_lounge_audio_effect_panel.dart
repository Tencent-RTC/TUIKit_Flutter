library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../theme/voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import 'voice_lounge_audio_effect_view.dart';

class VoiceLoungeAudioEffectPanel extends StatelessWidget {
  const VoiceLoungeAudioEffectPanel({super.key, this.title});

  static double panelHeight = 440;

  final String? title;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final DeviceStore device = session.prepareStores.device;
    return SizedBox(
      key: const ValueKey<String>('voice_lounge_audio_fixed_height'),
      height: panelHeight,
      child: SafeArea(
        top: false,
        child: Column(children: <Widget>[
          SizedBox(
            height: 58,
            child: VoiceLoungeSheetHeader(
              key: const ValueKey<String>('voice_lounge_audio_header'),
              title: title ?? vl('tuilivekit.voicelounge.living.audio_setting'),
              showClose: false,
            ),
          ),
          Expanded(
            child: VoiceLoungeAudioEffectView(
              audioEffectStore: session.prepareStores.audioEffect,
              captureVolume: device.state.microphoneVolume,
              onSetCaptureVolume: device.setMicrophoneVolume,
              color: VoiceLoungeTheme(session.config.skin).mid,
            ),
          ),
        ]),
      ),
    );
  }
}
