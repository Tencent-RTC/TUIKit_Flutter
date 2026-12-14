import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/voice_lounge_settings.dart';
import 'package:tencent_live_uikit/src/common/live_kit_resources.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/theme/voice_lounge_theme.dart';

void main() {
  test('defaults match Native VoiceLoungeConfig', () {
    final VoiceLoungeConfig config = VoiceLoungeConfig();
    expect(config.roomName, isEmpty);
    expect(config.seatLayout, VoiceLoungeSeatLayout.oneV8);
    expect(config.skin, VoiceLoungeSkin.blue);
    expect(config.background, VoiceLoungeBackground.moonlit);
    expect(config.isTranscriberEnabled, isFalse);
    expect(config.transcriberShowOriginal, isFalse);
    expect(config.transcriberScale, VoiceLoungeTranscriberScale.standard);
    expect(config.topic, VoiceLoungeConfig.defaultTopic());
  });

  test('metaData uses Native vl_ keys and layout/seat values', () {
    final VoiceLoungeConfig config = VoiceLoungeConfig().copyWith(
      seatLayout: VoiceLoungeSeatLayout.twoV8,
      skin: VoiceLoungeSkin.gold,
      background: VoiceLoungeBackground.party,
      topic: 'hello',
      isTranscriberEnabled: true,
    );
    expect(config.metaData, <String, String>{
      'vl_layout': 'twoV8',
      'vl_bg': 'party',
      'vl_skin': 'gold',
      'vl_topic': 'hello',
      'vl_caption': '1',
    });
    expect(voiceLoungeMetaPaused, 'vl_paused');
    expect(VoiceLoungeConfig.hasMeta(config.metaData), isTrue);
    expect(VoiceLoungeConfig.hasMeta(<String, String>{}), isFalse);
  });

  test('applyingMeta falls back to defaults for missing keys', () {
    final VoiceLoungeConfig applied = VoiceLoungeConfig()
        .copyWith(topic: 'custom', isTranscriberEnabled: true)
        .applyingMeta(<String, String>{'vl_skin': 'red'});
    expect(applied.skin, VoiceLoungeSkin.red);
    expect(applied.seatLayout, VoiceLoungeSeatLayout.oneV8);
    expect(applied.background, VoiceLoungeBackground.moonlit);
    expect(applied.topic, VoiceLoungeConfig.defaultTopic());
    expect(applied.isTranscriberEnabled, isFalse);
  });

  test('applyingMeta can keep local transcriber setting', () {
    final VoiceLoungeConfig applied = VoiceLoungeConfig()
        .copyWith(isTranscriberEnabled: true)
        .applyingMeta(<String, String>{'vl_caption': '0'},
            includeTranscriber: false);
    expect(applied.isTranscriberEnabled, isTrue);
  });

  test('seat layout raw values and seat counts match Native templates', () {
    expect(VoiceLoungeSeatLayout.oneV8.rawValue, 'oneV8');
    expect(VoiceLoungeSeatLayout.oneV8x.rawValue, 'oneV8x');
    expect(VoiceLoungeSeatLayout.twoV8.rawValue, 'twoV8');
    expect(VoiceLoungeSeatLayout.duo.rawValue, 'duo');
    expect(VoiceLoungeSeatLayout.oneV8.seatCount, 9);
    expect(VoiceLoungeSeatLayout.oneV8x.seatCount, 9);
    expect(VoiceLoungeSeatLayout.twoV8.seatCount, 10);
    expect(VoiceLoungeSeatLayout.duo.seatCount, 2);
    expect(VoiceLoungeSeatLayout.twoV8.hasCohost, isTrue);
    expect(VoiceLoungeSeatLayout.oneV8.hasCohost, isFalse);
    expect(
        VoiceLoungeSeatLayout.fromRawValue('duo'), VoiceLoungeSeatLayout.duo);
    expect(VoiceLoungeSeatLayout.fromRawValue('unknown'), isNull);
  });

  test('default room name uses host name with fallback', () {
    expect(VoiceLoungeConfig.defaultRoomName('  '),
        vl('tuilivekit.voicelounge.prepare.room_name_fallback'));
    expect(
      VoiceLoungeConfig.defaultRoomName('Alice'),
      vlFormat(
          'tuilivekit.voicelounge.prepare.room_name_voice', <String>['Alice']),
    );
  });

  test('skin colors and backgrounds have entries for every value', () {
    for (final VoiceLoungeSkin skin in VoiceLoungeSkin.values) {
      expect(VoiceLoungeTheme(skin).backgroundGradient.colors.length, 3);
    }
    for (final VoiceLoungeBackground background
        in VoiceLoungeBackground.values) {
      expect(VoiceLoungeBackgroundStyle(background).gradientColors.length, 3);
    }
  });

  test('vlFormat substitutes indexed placeholders', () {
    expect(
      vlFormat('tuilivekit.voicelounge.seat.meta', <String>['3', 'Bob']),
      contains('3'),
    );
    expect(
      vlFormat('tuilivekit.voicelounge.seat.meta', <String>['3', 'Bob']),
      contains('Bob'),
    );
  });

  test('seat labels match Android and language tables keep identical keys', () {
    final String source =
        File('lib/src/common/live_kit_resources.dart').readAsStringSync();
    final Map<String, String> tables = <String, String>{
      for (final RegExpMatch match in RegExp(
              r'^const Map<String, String> (\w+) = <String, String>\{(.*?)\n\};',
              dotAll: true,
              multiLine: true)
          .allMatches(source))
        match.group(1)!: match.group(2)!,
    };
    final Map<String, Map<String, String>> expected =
        <String, Map<String, String>>{
      '_voiceLoungeZhHans': <String, String>{
        'tuilivekit.voicelounge.prepare.seat_label': '{0}号麦',
        'tuilivekit.voicelounge.prepare.seat_host': '房主',
        'tuilivekit.voicelounge.prepare.seat_cohost': '主咖',
        'tuilivekit.voicelounge.layout.cohost': '主咖',
        'tuilivekit.voicelounge.seat.invite': '邀请',
        'tuilivekit.voicelounge.seat.join': '加入',
        'tuilivekit.voicelounge.living.sound_settings': '声音设置',
        'tuilivekit.voicelounge.living.interaction_features': '互动功能',
        'tuilivekit.voicelounge.living.audio_setting': '音效设置',
      },
      '_voiceLoungeEn': <String, String>{
        'tuilivekit.voicelounge.prepare.seat_label': 'Seat {0}',
        'tuilivekit.voicelounge.prepare.seat_host': 'Host',
        'tuilivekit.voicelounge.prepare.seat_cohost': 'Co-host',
        'tuilivekit.voicelounge.layout.cohost': 'Co-host',
        'tuilivekit.voicelounge.seat.invite': 'Invite',
        'tuilivekit.voicelounge.seat.join': 'Join',
        'tuilivekit.voicelounge.living.sound_settings': 'Sound Settings',
        'tuilivekit.voicelounge.living.interaction_features':
            'Interactive Features',
        'tuilivekit.voicelounge.living.audio_setting': 'Audio Effects',
      },
    };
    expect(tables.keys, unorderedEquals(expected.keys));
    final Map<String, Set<String>> keys = <String, Set<String>>{};
    final RegExp keyPattern = RegExp(r"^\s*'([^']+)':", multiLine: true);
    for (final entry in expected.entries) {
      final String table = tables[entry.key]!;
      keys[entry.key] =
          keyPattern.allMatches(table).map((match) => match.group(1)!).toSet();
      for (final label in entry.value.entries) {
        expect(table, contains("'${label.key}': '${label.value}'"),
            reason: '${entry.key}: ${label.key}');
      }
    }
    expect(keys['_voiceLoungeZhHans'], keys['_voiceLoungeEn']);
  });
}
