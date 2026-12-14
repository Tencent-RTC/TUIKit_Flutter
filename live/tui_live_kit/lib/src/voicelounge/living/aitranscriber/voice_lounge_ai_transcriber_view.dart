library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../settings/voice_lounge_settings.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';

class VoiceLoungeCaptionView extends StatelessWidget {
  const VoiceLoungeCaptionView({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeConfig config = session.config;
    if (!config.isTranscriberEnabled) {
      return const SizedBox.shrink();
    }
    final AITranscriberStore? transcriber = session.stores?.transcriber;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.all(10),
        decoration: const BoxDecoration(
          color: VoiceLoungeTheme.transcriberCard,
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: transcriber == null
            ? Text(
                vl('tuilivekit.voicelounge.caption.waiting'),
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: config.transcriberScale.fontSize,
                ),
              )
            : ValueListenableBuilder<List<TranscriberMessage>>(
                valueListenable:
                    transcriber.transcriberState.realtimeMessageList,
                builder: (BuildContext context,
                    List<TranscriberMessage> messages, Widget? child) {
                  if (messages.isEmpty) {
                    return Text(
                      vl('tuilivekit.voicelounge.caption.waiting'),
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: config.transcriberScale.fontSize,
                      ),
                    );
                  }
                  final TranscriberMessage message = messages.last;
                  final String translation =
                      message.translationTexts[config.transcriberLanguage] ??
                          '';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        message.speakerUserName,
                        style: TextStyle(
                          color: VoiceLoungeTheme.brandCyan,
                          fontSize: config.transcriberScale.fontSize - 1,
                        ),
                      ),
                      if (translation.isNotEmpty)
                        Text(
                          translation,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: config.transcriberScale.fontSize,
                          ),
                        ),
                      if (config.transcriberShowOriginal &&
                          message.sourceText.isNotEmpty)
                        Text(
                          message.sourceText,
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: config.transcriberScale.fontSize - 2,
                          ),
                        ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
