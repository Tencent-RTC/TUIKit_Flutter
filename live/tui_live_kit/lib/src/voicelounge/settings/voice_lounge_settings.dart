library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/live_kit_resources.dart';
import '../voice_lounge_session.dart';

const String voiceLoungeMetaLayout = 'vl_layout';
const String voiceLoungeMetaBackground = 'vl_bg';
const String voiceLoungeMetaSkin = 'vl_skin';
const String voiceLoungeMetaTopic = 'vl_topic';
const String voiceLoungeMetaTranscriber = 'vl_caption';
const String voiceLoungeMetaPaused = 'vl_paused';

const List<String> voiceLoungeMetaKeys = <String>[
  voiceLoungeMetaLayout,
  voiceLoungeMetaBackground,
  voiceLoungeMetaSkin,
  voiceLoungeMetaTopic,
  voiceLoungeMetaTranscriber,
];

enum VoiceLoungeSeatLayout {
  oneV8('oneV8', 8),
  oneV8x('oneV8x', 8),
  twoV8('twoV8', 9),
  duo('duo', 1);

  const VoiceLoungeSeatLayout(this.rawValue, this.guestSeatCount);

  final String rawValue;
  final int guestSeatCount;

  int get seatCount => guestSeatCount + 1;

  bool get hasCohost => this == VoiceLoungeSeatLayout.twoV8;

  String get displayName => vl('tuilivekit.voicelounge.layout.$rawValue');

  static VoiceLoungeSeatLayout? fromRawValue(String? value) {
    if (value == null) {
      return null;
    }
    for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) {
      if (layout.rawValue == value) {
        return layout;
      }
    }
    return null;
  }
}

enum VoiceLoungeSkin {
  blue('blue'),
  red('red'),
  green('green'),
  purple('purple'),
  gold('gold');

  const VoiceLoungeSkin(this.id);

  final String id;

  String get displayName => vl('tuilivekit.voicelounge.skin.$id');

  static VoiceLoungeSkin? fromId(String? id) {
    if (id == null) {
      return null;
    }
    for (final VoiceLoungeSkin skin in VoiceLoungeSkin.values) {
      if (skin.id == id) {
        return skin;
      }
    }
    return null;
  }
}

enum VoiceLoungeBackground {
  sakura('sakura'),
  cyberpunk('cyberpunk'),
  aurora('aurora'),
  moonlit('moonlit'),
  mountain('mountain'),
  sea('sea'),
  space('space'),
  travel('travel'),
  party('party');

  const VoiceLoungeBackground(this.id);

  final String id;

  String get displayName => vl('tuilivekit.voicelounge.bg.$id');

  static VoiceLoungeBackground? fromId(String? id) {
    if (id == null) {
      return null;
    }
    for (final VoiceLoungeBackground item in VoiceLoungeBackground.values) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}

enum VoiceLoungeTranscriberScale {
  small(11),
  standard(13),
  large(18);

  const VoiceLoungeTranscriberScale(this.fontSize);

  final double fontSize;

  String get displayName => vl('tuilivekit.voicelounge.caption.font_$name');

  static VoiceLoungeTranscriberScale? fromName(String? value) {
    if (value == null) {
      return null;
    }
    for (final VoiceLoungeTranscriberScale item
        in VoiceLoungeTranscriberScale.values) {
      if (item.name == value) {
        return item;
      }
    }
    return null;
  }
}

class VoiceLoungeConfig {
  VoiceLoungeConfig({
    String? roomName,
    String? coverURL,
    String? topic,
    this.seatLayout = VoiceLoungeSeatLayout.oneV8,
    this.skin = VoiceLoungeSkin.blue,
    this.background = VoiceLoungeBackground.moonlit,
    this.isTranscriberEnabled = false,
    this.transcriberShowOriginal = false,
    this.transcriberScale = VoiceLoungeTranscriberScale.standard,
    this.transcriberLanguage = TranslationLanguage.english,
  })  : roomName = roomName ?? '',
        coverURL = coverURL ?? LiveKitResources.defaultCoverURL,
        topic = topic ?? defaultTopic();

  final String roomName;
  final String coverURL;
  final String topic;
  final VoiceLoungeSeatLayout seatLayout;
  final VoiceLoungeSkin skin;
  final VoiceLoungeBackground background;
  final bool isTranscriberEnabled;
  final bool transcriberShowOriginal;
  final VoiceLoungeTranscriberScale transcriberScale;
  final TranslationLanguage transcriberLanguage;

  static String defaultTopic() => vl('tuilivekit.voicelounge.topic.default');

  static String defaultRoomName(String hostName) {
    final String trimmed = hostName.trim();
    if (trimmed.isEmpty) {
      return vl('tuilivekit.voicelounge.prepare.room_name_fallback');
    }
    return vlFormat(
        'tuilivekit.voicelounge.prepare.room_name_voice', <String>[trimmed]);
  }

  String displayRoomName(String hostName) =>
      roomName.isEmpty ? defaultRoomName(hostName) : roomName;

  Map<String, String> get metaData => <String, String>{
        voiceLoungeMetaLayout: seatLayout.rawValue,
        voiceLoungeMetaBackground: background.id,
        voiceLoungeMetaSkin: skin.id,
        voiceLoungeMetaTopic: topic,
        voiceLoungeMetaTranscriber: isTranscriberEnabled ? '1' : '0',
      };

  VoiceLoungeConfig applyingMeta(Map<String, String> meta,
      {bool includeTranscriber = true}) {
    final VoiceLoungeConfig defaults = VoiceLoungeConfig();
    return copyWith(
      seatLayout:
          VoiceLoungeSeatLayout.fromRawValue(meta[voiceLoungeMetaLayout]) ??
              defaults.seatLayout,
      background:
          VoiceLoungeBackground.fromId(meta[voiceLoungeMetaBackground]) ??
              defaults.background,
      skin: VoiceLoungeSkin.fromId(meta[voiceLoungeMetaSkin]) ?? defaults.skin,
      topic: meta[voiceLoungeMetaTopic] ?? defaults.topic,
      isTranscriberEnabled: includeTranscriber
          ? (meta[voiceLoungeMetaTranscriber] == '1')
          : isTranscriberEnabled,
    );
  }

  static bool hasMeta(Map<String, String> meta) =>
      voiceLoungeMetaKeys.any((String key) => meta.containsKey(key));

  VoiceLoungeConfig copyWith({
    String? roomName,
    String? coverURL,
    String? topic,
    VoiceLoungeSeatLayout? seatLayout,
    VoiceLoungeSkin? skin,
    VoiceLoungeBackground? background,
    bool? isTranscriberEnabled,
    bool? transcriberShowOriginal,
    VoiceLoungeTranscriberScale? transcriberScale,
    TranslationLanguage? transcriberLanguage,
  }) {
    return VoiceLoungeConfig(
      roomName: roomName ?? this.roomName,
      coverURL: coverURL ?? this.coverURL,
      topic: topic ?? this.topic,
      seatLayout: seatLayout ?? this.seatLayout,
      skin: skin ?? this.skin,
      background: background ?? this.background,
      isTranscriberEnabled: isTranscriberEnabled ?? this.isTranscriberEnabled,
      transcriberShowOriginal:
          transcriberShowOriginal ?? this.transcriberShowOriginal,
      transcriberScale: transcriberScale ?? this.transcriberScale,
      transcriberLanguage: transcriberLanguage ?? this.transcriberLanguage,
    );
  }
}

class VoiceLoungeTranscriberDefaults {
  const VoiceLoungeTranscriberDefaults({
    required this.isEnabled,
    required this.showOriginal,
    required this.scale,
    required this.language,
  });

  final bool isEnabled;
  final bool showOriginal;
  final VoiceLoungeTranscriberScale scale;
  final TranslationLanguage language;
}

class VoiceLoungePreferences {
  static const String _prefix = 'TUILiveKit.voiceLounge';
  static const String _preferencesName = 'tuilivekit_voicelounge';

  static String? _userKey([VoiceLoungeIdentity? identity]) {
    final VoiceLoungeIdentity resolved = identity ?? SdkVoiceLoungeIdentity();
    final String userID = resolved.selfUserID;
    if (userID.isEmpty) {
      return null;
    }
    return '$_preferencesName.$_prefix.v1.${resolved.sdkAppID}.$userID';
  }

  static Future<SharedPreferences> _preferences() =>
      SharedPreferences.getInstance();

  static Future<VoiceLoungeSeatLayout?> loadDefaultLayout([
    VoiceLoungeIdentity? identity,
  ]) async {
    final String? key = _userKey(identity);
    if (key == null) {
      return null;
    }
    final SharedPreferences preferences = await _preferences();
    return VoiceLoungeSeatLayout.fromRawValue(
        preferences.getString('$key.defaultLayout.voice'));
  }

  static Future<void> saveDefaultLayout(
    VoiceLoungeSeatLayout? layout, [
    VoiceLoungeIdentity? identity,
  ]) async {
    final String? key = _userKey(identity);
    if (key == null) {
      return;
    }
    final SharedPreferences preferences = await _preferences();
    final String prefKey = '$key.defaultLayout.voice';
    if (layout == null) {
      await preferences.remove(prefKey);
      return;
    }
    await preferences.setString(prefKey, layout.rawValue);
  }

  static Future<VoiceLoungeTranscriberDefaults?> loadTranscriberDefaults([
    VoiceLoungeIdentity? identity,
  ]) async {
    final String? key = _userKey(identity);
    if (key == null) {
      return null;
    }
    final SharedPreferences preferences = await _preferences();
    final String prefKey = '$key.transcriber';
    if (!preferences.containsKey('$prefKey.enabled')) {
      return null;
    }
    return VoiceLoungeTranscriberDefaults(
      isEnabled: preferences.getBool('$prefKey.enabled') ?? false,
      showOriginal: preferences.getBool('$prefKey.original') ?? false,
      scale: VoiceLoungeTranscriberScale.fromName(
              preferences.getString('$prefKey.scale')) ??
          VoiceLoungeTranscriberScale.standard,
      language: _languageFromName(preferences.getString('$prefKey.lang')),
    );
  }

  static Future<void> saveTranscriberDefaults(
    VoiceLoungeTranscriberDefaults defaults, [
    VoiceLoungeIdentity? identity,
  ]) async {
    final String? key = _userKey(identity);
    if (key == null) {
      return;
    }
    final SharedPreferences preferences = await _preferences();
    final String prefKey = '$key.transcriber';
    await preferences.setBool('$prefKey.enabled', defaults.isEnabled);
    await preferences.setBool('$prefKey.original', defaults.showOriginal);
    await preferences.setString('$prefKey.scale', defaults.scale.name);
    await preferences.setString('$prefKey.lang', defaults.language.name);
  }

  static Future<void> clearTranscriberDefaults([
    VoiceLoungeIdentity? identity,
  ]) async {
    final String? key = _userKey(identity);
    if (key == null) {
      return;
    }
    final SharedPreferences preferences = await _preferences();
    for (final String suffix in <String>[
      'enabled',
      'original',
      'scale',
      'lang'
    ]) {
      await preferences.remove('$key.transcriber.$suffix');
    }
  }

  static TranslationLanguage _languageFromName(String? name) {
    if (name == null) {
      return TranslationLanguage.english;
    }
    for (final TranslationLanguage language in TranslationLanguage.values) {
      if (language.name == name) {
        return language;
      }
    }
    return TranslationLanguage.english;
  }
}
