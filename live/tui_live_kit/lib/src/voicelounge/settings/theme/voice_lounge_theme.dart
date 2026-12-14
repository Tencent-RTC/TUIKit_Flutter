library;

import 'package:flutter/widgets.dart';

import '../voice_lounge_settings.dart';

class VoiceLoungeTheme {
  const VoiceLoungeTheme(this.skin);

  final VoiceLoungeSkin skin;

  Color get deep {
    switch (skin) {
      case VoiceLoungeSkin.blue:
        return const Color(0xFF0052D9);
      case VoiceLoungeSkin.red:
        return const Color(0xFFC9162B);
      case VoiceLoungeSkin.green:
        return const Color(0xFF06A35A);
      case VoiceLoungeSkin.purple:
        return const Color(0xFF0052D9);
      case VoiceLoungeSkin.gold:
        return const Color(0xFFA66A00);
    }
  }

  Color get mid {
    switch (skin) {
      case VoiceLoungeSkin.blue:
        return const Color(0xFF4A9EFF);
      case VoiceLoungeSkin.red:
        return const Color(0xFFFF5B5B);
      case VoiceLoungeSkin.green:
        return const Color(0xFF3ED598);
      case VoiceLoungeSkin.purple:
        return const Color(0xFF7B4DFF);
      case VoiceLoungeSkin.gold:
        return const Color(0xFFF5C542);
    }
  }

  Color get light {
    switch (skin) {
      case VoiceLoungeSkin.blue:
        return const Color(0xFF7EE8FF);
      case VoiceLoungeSkin.red:
        return const Color(0xFFFFB199);
      case VoiceLoungeSkin.green:
        return const Color(0xFFA8F0C6);
      case VoiceLoungeSkin.purple:
        return const Color(0xFFFF5B7A);
      case VoiceLoungeSkin.gold:
        return const Color(0xFFFFE9A8);
    }
  }

  Color get textSoft => Color.lerp(mid, const Color(0xFFFFFFFF), 0.75)!;

  Color get textStrong => Color.lerp(mid, const Color(0xFFFFFFFF), 0.4)!;

  LinearGradient get backgroundGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[deep, mid, light],
        stops: const <double>[0.0, 0.55, 1.0],
      );

  static const Color overlayHair = Color(0x0FFFFFFF);
  static const Color overlaySoft = Color(0x14FFFFFF);
  static const Color overlayBase = Color(0x1AFFFFFF);
  static const Color overlayMarked = Color(0x24FFFFFF);
  static const Color card = Color(0x47000000);
  static const Color transcriberCard = Color(0x1FFFFFFF);
  static const Color brandCyan = Color(0xFF7DE8FF);
  static const Color brandBlue = Color(0xFF4A9EFF);
  static const Color nickname = Color(0xFF78D8FF);
  static const Color audienceGiftValue = Color(0xFFFEE29A);
  static const Color rose = Color(0xFFFF536F);
  static const Color statHighlight = Color(0xFF8ECFFF);
  static const Color prepareDeep = Color(0xFF3081CF);
  static const Color prepareMid = Color(0xFF7AA9D6);
  static const Color prepareLight = Color(0xFFB9CCDF);
  static const Color prepareIconBackground = Color(0x80141416);
  static const Color prepareIconBorder = Color(0x1AFFFFFF);
  static const Color emptySeatBackground = Color(0x24FFFFFF);
  static const Color emptySeatFocusBackground = Color(0x33FFFFFF);
  static const Color emptySeatBorder = Color(0x73FFFFFF);
  static const Color emptySeatIcon = Color(0xB3FFFFFF);
  static const Color dialogBackground = Color(0xFF181620);
  static const Color floatingBar = Color(0xEB141414);
  static const Color floatingBarIcon = Color(0xB3FFFFFF);

  static const List<Color> avatarPlaceholders = <Color>[
    Color(0xFF6B7DE6),
    Color(0xFFE6738C),
    Color(0xFF59BAA0),
    Color(0xFFC78CE6),
    Color(0xFFF2AD66),
  ];
}

class VoiceLoungeBackgroundStyle {
  const VoiceLoungeBackgroundStyle(this.background);

  final VoiceLoungeBackground background;

  List<Color> get gradientColors {
    switch (background) {
      case VoiceLoungeBackground.sakura:
        return const <Color>[
          Color(0xFF5B2A4A),
          Color(0xFFB2587B),
          Color(0xFFF0A9B8)
        ];
      case VoiceLoungeBackground.cyberpunk:
        return const <Color>[
          Color(0xFF131440),
          Color(0xFF5B2A9E),
          Color(0xFF00C2C7)
        ];
      case VoiceLoungeBackground.aurora:
        return const <Color>[
          Color(0xFF102347),
          Color(0xFF2B7A78),
          Color(0xFF7CE0B0)
        ];
      case VoiceLoungeBackground.moonlit:
        return const <Color>[
          Color(0xFF101B3B),
          Color(0xFF2E4576),
          Color(0xFF7B96C4)
        ];
      case VoiceLoungeBackground.mountain:
        return const <Color>[
          Color(0xFF22313D),
          Color(0xFF4E6B6B),
          Color(0xFFA8C4B5)
        ];
      case VoiceLoungeBackground.sea:
        return const <Color>[
          Color(0xFF243C68),
          Color(0xFFD0715F),
          Color(0xFFF3B77C)
        ];
      case VoiceLoungeBackground.space:
        return const <Color>[
          Color(0xFF0C1030),
          Color(0xFF3A2A72),
          Color(0xFF8B6CD9)
        ];
      case VoiceLoungeBackground.travel:
        return const <Color>[
          Color(0xFF25465E),
          Color(0xFF5C9EA0),
          Color(0xFFC4DCB4)
        ];
      case VoiceLoungeBackground.party:
        return const <Color>[
          Color(0xFF3B174F),
          Color(0xFF9B3D8F),
          Color(0xFFF5A25D)
        ];
    }
  }

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradientColors,
      );
}
