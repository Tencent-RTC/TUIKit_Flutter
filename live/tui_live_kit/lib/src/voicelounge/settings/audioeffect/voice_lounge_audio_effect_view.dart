library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../common/live_kit_resources.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import 'voice_lounge_voice_tuner.dart';

class VoiceLoungeAudioEffectView extends StatelessWidget {
  const VoiceLoungeAudioEffectView({
    super.key,
    required this.audioEffectStore,
    required this.captureVolume,
    required this.onSetCaptureVolume,
    required this.color,
  });

  final AudioEffectStore audioEffectStore;
  final ValueListenable<int> captureVolume;
  final ValueChanged<int> onSetCaptureVolume;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AudioEffectState state = audioEffectStore.audioEffectState;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        state.isEarMonitorOpened,
        state.earMonitorVolume,
        state.audioReverbType,
        state.audioChangerType,
        captureVolume,
      ]),
      builder: (context, child) => SingleChildScrollView(
        key: const ValueKey<String>('voice_lounge_audio_scroll'),
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                key: const ValueKey<String>('voice_lounge_audio_settings_card'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF16171F),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0x14FFFFFF)),
                ),
                child: Column(children: <Widget>[
                  SizedBox(
                    height: 44,
                    child: Row(children: <Widget>[
                      Expanded(
                        child: Text(
                          vl('tuilivekit.voicelounge.audio.ear_monitor'),
                          style: const TextStyle(color: Colors.white, fontSize: 14.5),
                        ),
                      ),
                      VoiceLoungeSwitch(
                        key: const ValueKey<String>('voice_lounge_ear_monitor'),
                        value: state.isEarMonitorOpened.value,
                        color: color,
                        width: 40,
                        height: 24,
                        onChanged: (bool value) =>
                            VoiceLoungeVoiceTuner.setVoiceEarMonitorEnable(audioEffectStore, value),
                      ),
                    ]),
                  ),
                  _SliderRow(
                    label: vl('tuilivekit.voicelounge.audio.ear_volume'),
                    value: state.earMonitorVolume.value,
                    color: color,
                    onChanged: audioEffectStore.setVoiceEarMonitorVolume,
                  ),
                  _SliderRow(
                    label: vl('tuilivekit.voicelounge.audio.voice_volume'),
                    value: captureVolume.value,
                    color: color,
                    onChanged: onSetCaptureVolume,
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            _EffectSectionTitle(vl('tuilivekit.voicelounge.audio.reverb')),
            _EffectCardStrip<AudioReverbType>(
              options: const <(AudioReverbType, String, String)>[
                (AudioReverbType.none, 'none', 'r_none'),
                (AudioReverbType.ktv, 'ktv', 'r_ktv'),
                (AudioReverbType.metallic, 'metallic', 'r_metal'),
                (AudioReverbType.deep, 'deep', 'r_deep'),
                (AudioReverbType.loud, 'loud', 'r_loud'),
              ],
              current: state.audioReverbType.value,
              color: color,
              onSelected: audioEffectStore.setAudioReverbType,
            ),
            const SizedBox(height: 4),
            _EffectSectionTitle(vl('tuilivekit.voicelounge.audio.changer')),
            _EffectCardStrip<AudioChangerType>(
              options: const <(AudioChangerType, String, String)>[
                (AudioChangerType.none, 'original', 'v_none'),
                (AudioChangerType.child, 'child', 'v_kid'),
                (AudioChangerType.littleGirl, 'girl', 'v_loli'),
                (AudioChangerType.man, 'man', 'v_uncle'),
                (AudioChangerType.ethereal, 'ethereal', 'v_ethereal'),
              ],
              current: state.audioChangerType.value,
              color: color,
              onSelected: audioEffectStore.setAudioChangerType,
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.label, required this.value, required this.color, required this.onChanged});

  final String label;
  final int value;
  final Color color;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: Stack(children: <Widget>[
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SizedBox(height: 1, child: ColoredBox(color: Color(0x14FFFFFF))),
          ),
          LayoutBuilder(
            builder: (context, constraints) => Row(children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14.5),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 30,
                child: Text(
                  '$value',
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: Color(0xB8FFFFFF), fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: (constraints.maxWidth * 0.55).clamp(0, 180).toDouble(),
                child: VoiceLoungeVolumeSlider(value: value, color: color, thumbRadius: 9, onChanged: onChanged),
              ),
            ]),
          ),
        ]),
      );
}

class _EffectSectionTitle extends StatelessWidget {
  const _EffectSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 22,
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 18, right: 16, bottom: 5),
            child: Text(text, style: const TextStyle(color: Color(0x73FFFFFF), fontSize: 13)),
          ),
        ),
      );
}

class _EffectCardStrip<T extends Object> extends StatelessWidget {
  const _EffectCardStrip({required this.options, required this.current, required this.color, required this.onSelected});

  final List<(T, String, String)> options;
  final T current;
  final Color color;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 3, 16, 0),
          itemCount: options.length,
          separatorBuilder: (context, index) => const SizedBox(width: 7),
          itemBuilder: (context, index) {
            final (T, String, String) option = options[index];
            final bool selected = current == option.$1;
            final String title = vl('tuilivekit.voicelounge.audio.effect_${option.$2}');
            return Semantics(
              button: true,
              selected: selected,
              label: title,
              excludeSemantics: true,
              child: GestureDetector(
                key: ValueKey<String>('voice_lounge_effect_${option.$3}'),
                onTap: () => onSelected(option.$1),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 56,
                    height: 56,
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: selected ? color : const Color(0x14FFFFFF), width: selected ? 2 : 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: selected ? <BoxShadow>[BoxShadow(color: color.withAlpha(140), blurRadius: 7)] : null,
                    ),
                    child: Stack(fit: StackFit.expand, children: <Widget>[
                      Image.asset('assets/livekit_voicefx_${option.$3}.jpg',
                          package: 'tencent_live_uikit', fit: BoxFit.cover),
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 26,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: <double>[0, 0.45, 1],
                              colors: <Color>[Color(0x00000000), Color(0x8C000000), Color(0xE0000000)],
                            ),
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            key: ValueKey<String>('voice_lounge_effect_check_${option.$3}'),
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                            child: Image.asset('assets/livekit_voicelounge_check_badge.png',
                                package: 'tencent_live_uikit', width: 12, height: 12),
                          ),
                        ),
                      Positioned(
                        left: 2,
                        right: 2,
                        bottom: 4,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600, height: 1.1),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
