library;

import '../../living/confirm/voice_lounge_confirmation.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../voice_lounge_settings.dart';
import '../theme/voice_lounge_theme.dart';
import '../../voice_lounge_session.dart';
import '../../../common/live_kit_resources.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeAITranscriberPanel extends StatefulWidget {
  const VoiceLoungeAITranscriberPanel({super.key});

  @override
  State<VoiceLoungeAITranscriberPanel> createState() =>
      _VoiceLoungeAITranscriberPanelState();
}

class _VoiceLoungeAITranscriberPanelState
    extends State<VoiceLoungeAITranscriberPanel> {
  bool _saveAsDefault = false;
  bool _didLoadDefaults = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadDefaults) {
      return;
    }
    _didLoadDefaults = true;
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    _saveAsDefault = session.stage == VoiceLoungeStage.prepare;
    unawaited(_loadDefaults(session));
  }

  Future<void> _loadDefaults(VoiceLoungeSession session) async {
    final VoiceLoungeTranscriberDefaults? defaults =
        await VoiceLoungePreferences.loadTranscriberDefaults(session.identity);
    if (defaults != null && mounted) {
      setState(() => _saveAsDefault = true);
    }
  }

  void _update(VoiceLoungeSession session, VoiceLoungeConfig config) {
    session.updateConfig(config);
    unawaited(_persist(session));
  }

  Future<void> _persist(VoiceLoungeSession session) async {
    if (!_saveAsDefault) {
      await VoiceLoungePreferences.clearTranscriberDefaults(session.identity);
      return;
    }
    final VoiceLoungeConfig config = session.config;
    await VoiceLoungePreferences.saveTranscriberDefaults(
      VoiceLoungeTranscriberDefaults(
        isEnabled: config.isTranscriberEnabled,
        showOriginal: config.transcriberShowOriginal,
        scale: config.transcriberScale,
        language: config.transcriberLanguage,
      ),
      session.identity,
    );
  }

  void _openLanguages(VoiceLoungeSession session) {
    unawaited(showVoiceLoungeSheet<void>(
        context: context,
        builder: (context) => _CaptionLanguagePanel(
            onSelect: (language) => _update(session,
                session.config.copyWith(transcriberLanguage: language)))));
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeConfig config = session.config;
    final Color accent = VoiceLoungeTheme(config.skin).mid;
    final double alpha = config.isTranscriberEnabled ? 1 : 0.4;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          SizedBox(
              height: 66,
              child: VoiceLoungeSheetHeader(
                  title: vl('tuilivekit.voicelounge.caption.title'))),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
                color: VoiceLoungeTheme.card,
                borderRadius: BorderRadius.circular(16)),
            child: Column(children: <Widget>[
              _CaptionSwitchRow(
                title: vl('tuilivekit.voicelounge.caption.title'),
                subtitle: vl('tuilivekit.voicelounge.caption.subtitle'),
                controlKey: 'voice_lounge_caption_enabled',
                value: config.isTranscriberEnabled,
                color: accent,
                onChanged: (value) => _update(
                    session, config.copyWith(isTranscriberEnabled: value)),
              ),
              _CaptionSwitchRow(
                title: vl('tuilivekit.voicelounge.caption.show_source'),
                subtitle:
                    vl('tuilivekit.voicelounge.caption.show_source_subtitle'),
                controlKey: 'voice_lounge_caption_original',
                value: config.transcriberShowOriginal,
                color: accent,
                alpha: alpha,
                onChanged: (value) => _update(
                    session, config.copyWith(transcriberShowOriginal: value)),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(children: <Widget>[
                  Expanded(
                      child: Opacity(
                          opacity: alpha,
                          child: Text(
                              vl('tuilivekit.voicelounge.caption.font_scale'),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13)))),
                  const SizedBox(width: 8),
                  Container(
                    width: 164,
                    height: 32,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                        color: const Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(8)),
                    child: Row(children: <Widget>[
                      for (final VoiceLoungeTranscriberScale scale
                          in VoiceLoungeTranscriberScale.values)
                        Expanded(
                            child: GestureDetector(
                          key: ValueKey<String>(
                              'voice_lounge_caption_scale_${scale.name}'),
                          onTap: () => _update(session,
                              config.copyWith(transcriberScale: scale)),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                color: scale == config.transcriberScale
                                    ? accent
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6)),
                            child: Text(scale.displayName,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 10)),
                          ),
                        )),
                    ]),
                  ),
                ]),
              ),
              GestureDetector(
                key: const ValueKey<String>('voice_lounge_caption_language'),
                onTap: () => _openLanguages(session),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Opacity(
                    opacity: alpha,
                    child: Row(children: <Widget>[
                      Expanded(
                          child: Text(
                              vl(
                                  'tuilivekit.voicelounge.caption.target_language'),
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13))),
                      Text(vl('tuilivekit.voicelounge.caption.language_${config.transcriberLanguage.name}'),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right,
                          size: 16, color: Colors.white70),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: VoiceLoungeDefaultCheck(
              key: const ValueKey<String>('voice_lounge_caption_default'),
              value: _saveAsDefault,
              color: accent,
              label: vl('tuilivekit.voicelounge.caption.default_hint'),
              onChanged: (value) {
                setState(() => _saveAsDefault = value);
                unawaited(_persist(session));
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _CaptionSwitchRow extends StatelessWidget {
  const _CaptionSwitchRow(
      {required this.title,
      required this.subtitle,
      required this.controlKey,
      required this.value,
      required this.color,
      required this.onChanged,
      this.alpha = 1});

  final String title;
  final String subtitle;
  final String controlKey;
  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;
  final double alpha;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: <Widget>[
          Expanded(
              child: Opacity(
            opacity: alpha,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: const TextStyle(
                          color: Color(0x8CFFFFFF), fontSize: 10)),
                ]),
          )),
          const SizedBox(width: 10),
          VoiceLoungeSwitch(
              key: ValueKey<String>(controlKey),
              value: value,
              color: color,
              onChanged: onChanged),
        ]),
      );
}

class _CaptionLanguagePanel extends StatelessWidget {
  const _CaptionLanguagePanel({required this.onSelect});

  final ValueChanged<TranslationLanguage> onSelect;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    const List<TranslationLanguage> common = <TranslationLanguage>[
      TranslationLanguage.english,
      TranslationLanguage.chinese,
      TranslationLanguage.japanese,
      TranslationLanguage.korean,
      TranslationLanguage.spanish,
      TranslationLanguage.french,
      TranslationLanguage.german,
      TranslationLanguage.russian,
    ];
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 480,
        child: Column(children: <Widget>[
          VoiceLoungeSheetHeader(
              title: vl('tuilivekit.voicelounge.caption.target_language')),
          Expanded(
              child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: <Widget>[
              for (final (String, List<TranslationLanguage>) group
                  in <(String, List<TranslationLanguage>)>[
                ('common', common),
                (
                  'other',
                  TranslationLanguage.values
                      .where((value) => !common.contains(value))
                      .toList()
                ),
              ]) ...<Widget>[
                Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 6),
                    child: Text(
                        vl(
                            'tuilivekit.voicelounge.caption.languages_${group.$1}'),
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12))),
                for (final TranslationLanguage language in group.$2)
                  GestureDetector(
                    key: ValueKey<String>(
                        'voice_lounge_language_${language.name}'),
                    onTap: () {
                      onSelect(language);
                      Navigator.of(context).pop();
                    },
                    child: Container(
                      height: 44,
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                          color: VoiceLoungeTheme.card,
                          borderRadius: BorderRadius.circular(8)),
                      child: Row(children: <Widget>[
                        Expanded(
                            child: Text(
                                vl(
                                    'tuilivekit.voicelounge.caption.language_${language.name}'),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13))),
                        if (language == session.config.transcriberLanguage)
                          Icon(Icons.check,
                              color: VoiceLoungeTheme(session.config.skin).mid,
                              size: 16),
                      ]),
                    ),
                  ),
              ],
            ],
          )),
        ]),
      ),
    );
  }
}
