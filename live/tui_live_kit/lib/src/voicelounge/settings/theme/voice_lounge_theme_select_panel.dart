library;

import 'package:flutter/material.dart';

import 'voice_lounge_background_view.dart';
import '../voice_lounge_settings.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import 'voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeThemeSelectPanel extends StatelessWidget {
  const VoiceLoungeThemeSelectPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final Color accent = VoiceLoungeTheme(session.config.skin).mid;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            VoiceLoungeSheetHeader(
                title: vl('tuilivekit.voicelounge.theme.title')),
            Text(vl('tuilivekit.voicelounge.theme.section_skin'),
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            Row(children: <Widget>[
              for (final VoiceLoungeSkin skin in VoiceLoungeSkin.values)
                Expanded(
                  child: GestureDetector(
                    key: ValueKey<String>('voice_lounge_skin_${skin.id}'),
                    onTap: () => session
                        .updateConfig(session.config.copyWith(skin: skin)),
                    child: Column(children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: VoiceLoungeTheme(skin).backgroundGradient,
                          border: Border.all(
                            color: skin == session.config.skin
                                ? accent
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(skin.displayName,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 24),
            Text(vl('tuilivekit.voicelounge.theme.section_background'),
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            SizedBox(
              height: 168,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: VoiceLoungeBackground.values.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final VoiceLoungeBackground item =
                      VoiceLoungeBackground.values[index];
                  final bool selected = item == session.config.background;
                  return GestureDetector(
                    key: ValueKey<String>('voice_lounge_background_${item.id}'),
                    onTap: () => session.updateConfig(
                        session.config.copyWith(background: item)),
                    child: Column(children: <Widget>[
                      Container(
                        width: 81,
                        height: 144,
                        foregroundDecoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: selected ? accent : Colors.transparent,
                              width: 2),
                        ),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10)),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                            VoiceLoungeBackgroundAssets(item).preview,
                            package: 'tencent_live_uikit',
                            fit: BoxFit.cover),
                      ),
                      const SizedBox(height: 8),
                      Text(item.displayName,
                          style: TextStyle(
                              color: selected ? accent : Colors.white70,
                              fontSize: 11)),
                    ]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
