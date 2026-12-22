part of 'roomkit_theme.dart';

const double _disabledOpacity = 0.45;

typedef RoomKitRadiusTokens = ({
  double control,
  double panel,
  double small,
  double large,
  double extraLarge,
  double tile,
  double pill,
});

typedef RoomKitElevationTokens = ({
  List<BoxShadow> medium,
  List<BoxShadow> large,
  List<BoxShadow> toggleKnob,
  List<BoxShadow> toggleKnobSmall,
});

typedef _ThemeValues = ({
  bool isLight,
  Color backgroundCanvas,
  Color backgroundSurface,
  Color backgroundSurfaceSecondary,
  Color backgroundInset,
  Color backgroundRaised,
  Color backgroundAvatar,
  Color backgroundCamera,
  Color backgroundInverse,
  Color backgroundGlass,
  Color backgroundOverlay,
  Color backgroundPopover,
  Color backgroundPopoverSolid,
  Color foregroundPrimary,
  Color foregroundSecondary,
  Color foregroundTertiary,
  Color foregroundIcon,
  Color foregroundAvatar,
});

typedef _AccentValues = ({Color accent, Color foregroundOnAccent});

abstract final class _Palette {
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF0D0D0D);
  static const pureBlack = Color(0xFF000000);
  static const blue500 = Color(0xFF0071E3);
  static const green400 = Color(0xFF34C759);
  static const green500 = Color(0xFF30B350);
  static const green200 = Color(0xFFB8E6C8);
  static const red500 = Color(0xFFFF453A);
  static const red400 = Color(0xFFFF3B30);
  static const orange500 = Color(0xFFFF9F0A);
  static const orange600 = Color(0xFFFF7A00);
  static const purple400 = Color(0xFFBA68C8);
  static const violet500 = Color(0xFF7C4DFF);
}

const Map<RoomKitThemeMode, _ThemeValues> _themeValues = {
  RoomKitThemeMode.light: (
    isLight: true,
    backgroundCanvas: Color(0xFFF5F4F5),
    backgroundSurface: Color(0xFFFFFFFF),
    backgroundSurfaceSecondary: Color(0xFFEFEEEF),
    backgroundInset: Color(0xFFF2F1F2),
    backgroundRaised: Color(0xFFFFFFFF),
    backgroundAvatar: Color(0xFFB4B3B4),
    backgroundCamera: Color(0xFFE8E7E8),
    backgroundInverse: Color(0xFF1C1B1C),
    backgroundGlass: Color.fromRGBO(255, 255, 255, 0.82),
    backgroundOverlay: Color.fromRGBO(20, 19, 20, 0.32),
    backgroundPopover: Color.fromRGBO(255, 255, 255, 0.98),
    backgroundPopoverSolid: Color.fromRGBO(255, 255, 255, 0.99),
    foregroundPrimary: Color(0xFF1C1B1C),
    foregroundSecondary: Color(0xFF636263),
    foregroundTertiary: Color(0xFF8E8D8E),
    foregroundIcon: Color(0xFF3A393A),
    foregroundAvatar: Color(0xFFFFFFFF),
  ),
  RoomKitThemeMode.dark: (
    isLight: false,
    backgroundCanvas: Color(0xFF0A0A0A),
    backgroundSurface: Color(0xFF1C1C1C),
    backgroundSurfaceSecondary: Color(0xFF2A2A2A),
    backgroundInset: Color(0xFF050505),
    backgroundRaised: Color(0xFF333333),
    backgroundAvatar: Color(0xFF3A3A3A),
    backgroundCamera: Color(0xFF161616),
    backgroundInverse: Color(0xFF000000),
    backgroundGlass: Color.fromRGBO(28, 28, 28, 0.92),
    backgroundOverlay: Color.fromRGBO(0, 0, 0, 0.58),
    backgroundPopover: Color.fromRGBO(28, 28, 28, 0.97),
    backgroundPopoverSolid: Color.fromRGBO(28, 28, 28, 0.99),
    foregroundPrimary: Color(0xFFF2F2F2),
    foregroundSecondary: Color(0xFF9A9A9A),
    foregroundTertiary: Color(0xFF6E6E6E),
    foregroundIcon: Color(0xFFC6C6C6),
    foregroundAvatar: Color(0xFFF2F2F2),
  ),
};

const Map<RoomKitAccent, _AccentValues> _accentValues = {
  RoomKitAccent.blue: (
    accent: _Palette.blue500,
    foregroundOnAccent: _Palette.white,
  ),
  RoomKitAccent.green: (
    accent: _Palette.green500,
    foregroundOnAccent: _Palette.white,
  ),
  RoomKitAccent.orange: (
    accent: _Palette.orange600,
    foregroundOnAccent: _Palette.white,
  ),
  RoomKitAccent.violet: (
    accent: _Palette.violet500,
    foregroundOnAccent: _Palette.white,
  ),
};

const RoomKitRadiusTokens _defaultRadii = (
  control: 12,
  panel: 12,
  small: 8,
  large: 20,
  extraLarge: 28,
  tile: 18,
  pill: 999,
);

const double _defaultTileGap = 10;

enum RoomKitFontSize {
  extraSmall,
  small,
  medium,
  large,
  extraLarge,
  doubleExtraLarge,
}

final class RoomKitFontSizeTokens {
  const RoomKitFontSizeTokens._({
    required this.extraSmall,
    required this.small,
    required this.medium,
    required this.large,
    required this.extraLarge,
    required this.doubleExtraLarge,
  });

  final double extraSmall;
  final double small;
  final double medium;
  final double large;
  final double extraLarge;
  final double doubleExtraLarge;

  double of(RoomKitFontSize size) => switch (size) {
    RoomKitFontSize.extraSmall => extraSmall,
    RoomKitFontSize.small => small,
    RoomKitFontSize.medium => medium,
    RoomKitFontSize.large => large,
    RoomKitFontSize.extraLarge => extraLarge,
    RoomKitFontSize.doubleExtraLarge => doubleExtraLarge,
  };
}

const RoomKitFontSizeTokens _desktopFontSizes = RoomKitFontSizeTokens._(
  extraSmall: 10,
  small: 12,
  medium: 14,
  large: 16,
  extraLarge: 18,
  doubleExtraLarge: 22,
);

const RoomKitFontSizeTokens _mobileFontSizes = RoomKitFontSizeTokens._(
  extraSmall: 10,
  small: 11,
  medium: 13,
  large: 15,
  extraLarge: 17,
  doubleExtraLarge: 22,
);

Color _alpha(Color color, double opacity) => color.withValues(alpha: opacity);

Color _mix(Color foreground, double foregroundAmount, Color background) =>
    Color.lerp(background, foreground, foregroundAmount)!;

double _cssBlur(double cssBlur) {
  final sigma = cssBlur / 2;
  return sigma <= 0.5 ? 0 : (sigma - 0.5) / 0.57735;
}

RoomKitElevationTokens _elevation(bool isLight) => (
  medium: <BoxShadow>[
    BoxShadow(
      color: _alpha(_Palette.pureBlack, isLight ? 0.08 : 0.40),
      offset: const Offset(0, 4),
      blurRadius: _cssBlur(12),
    ),
  ],
  large: <BoxShadow>[
    BoxShadow(
      color: _alpha(_Palette.pureBlack, isLight ? 0.12 : 0.55),
      offset: const Offset(0, 8),
      blurRadius: _cssBlur(24),
    ),
  ],
  toggleKnob: <BoxShadow>[
    BoxShadow(
      color: _alpha(_Palette.pureBlack, 0.22),
      offset: const Offset(0, 1),
      blurRadius: _cssBlur(3),
    ),
  ],
  toggleKnobSmall: <BoxShadow>[
    BoxShadow(
      color: _alpha(_Palette.pureBlack, 0.25),
      offset: const Offset(0, 1),
      blurRadius: _cssBlur(2),
    ),
  ],
);

final class RoomKitColorTokens {
  RoomKitColorTokens._(this._tokens);

  final RoomKitTokens _tokens;

  _ThemeValues get _theme => _tokens._theme;
  _AccentValues get _accent => _tokens._accent;
  bool get _isLight => _theme.isLight;

  late final Color backgroundCanvas = _theme.backgroundCanvas;
  late final Color backgroundSurface = _theme.backgroundSurface;
  late final Color backgroundSurfaceSecondary =
      _theme.backgroundSurfaceSecondary;
  late final Color backgroundInset = _theme.backgroundInset;
  late final Color backgroundRaised = _theme.backgroundRaised;
  late final Color backgroundAvatar = _theme.backgroundAvatar;
  late final Color backgroundCamera = _theme.backgroundCamera;
  late final Color backgroundInverse = _theme.backgroundInverse;
  late final Color backgroundGlass = _theme.backgroundGlass;
  late final Color backgroundOverlay = _theme.backgroundOverlay;
  late final Color backgroundPopover = _theme.backgroundPopover;
  late final Color backgroundPopoverSolid = _theme.backgroundPopoverSolid;
  late final Color backgroundHover = _alpha(foregroundPrimary, 0.06);
  late final Color backgroundHoverStrong = _alpha(foregroundPrimary, 0.10);
  late final Color backgroundPressed = _alpha(foregroundPrimary, 0.12);

  late final Color foregroundPrimary = _theme.foregroundPrimary;
  late final Color foregroundSecondary = _theme.foregroundSecondary;
  late final Color foregroundTertiary = _theme.foregroundTertiary;
  late final Color foregroundIcon = _theme.foregroundIcon;
  late final Color foregroundAvatar = _theme.foregroundAvatar;
  late final Color foregroundOnAccent = _accent.foregroundOnAccent;
  late final Color foregroundOnDanger = _Palette.white;

  late final Color foregroundOnMedia = _Palette.white;
  late final Color foregroundOnMediaMuted = _alpha(_Palette.white, 0.78);
  late final Color backgroundOnMedia = _alpha(_Palette.pureBlack, 0.45);
  late final Color backgroundOnMediaStrong = _alpha(_Palette.pureBlack, 0.62);
  late final Color backgroundHoverOnMedia = _alpha(_Palette.white, 0.16);
  late final Color backgroundPressedOnMedia = _alpha(_Palette.white, 0.24);

  late final Color border = _alpha(foregroundPrimary, _isLight ? 0.09 : 0.12);
  late final Color borderSubtle = _alpha(
    foregroundPrimary,
    _isLight ? 0.06 : 0.08,
  );
  late final Color borderStrong = _alpha(
    foregroundPrimary,
    _isLight ? 0.14 : 0.18,
  );
  late final Color borderOnMedia = _alpha(_Palette.white, 0.12);

  late final Color accent = _accent.accent;
  late final Color accentSoft = _alpha(accent, 0.14);
  late final Color accentSoftStrong = _alpha(accent, 0.22);
  late final Color accentBorder = _alpha(accent, 0.28);
  late final Color accentFill = _alpha(accent, 0.90);
  late final Color accentHover = _mix(accent, 0.94, _Palette.black);

  late final Color danger = _Palette.red500;
  late final Color dangerStrong = _Palette.red400;
  late final Color dangerHover = _mix(danger, 0.94, _Palette.black);
  late final Color dangerSoft = _alpha(danger, 0.14);
  late final Color dangerSoftStrong = _alpha(danger, 0.22);
  late final Color warning = _Palette.orange500;
  late final Color success = _Palette.green400;
  late final Color successForeground = _Palette.green200;

  late final Color roleAuth = _Palette.purple400;
  late final Color roleAuthSoft = _alpha(_Palette.purple400, 0.18);
  late final Color roleOwnerSoft = _mix(accent, 0.20, backgroundSurface);
  late final Color roleOwnerSoftForeground = _isLight
      ? _mix(accent, 0.78, _Palette.pureBlack)
      : _mix(accent, 0.70, _Palette.white);
  late final Color roleAdminSoft = _mix(warning, 0.20, backgroundSurface);
  late final Color roleAdminSoftForeground = _isLight
      ? _mix(warning, 0.58, _Palette.pureBlack)
      : warning;

  late final Color tileChipBackground = const Color.fromRGBO(
    112,
    112,
    116,
    0.62,
  );
  late final Color tileChipBackgroundHover = const Color.fromRGBO(
    132,
    132,
    136,
    0.78,
  );

  late final Color focusRing = _alpha(accent, 0.55);
  late final Color focusRingDanger = _alpha(danger, 0.55);

  late final Color toggleOff = _isLight
      ? const Color(0xFFE5E5EA)
      : const Color(0xFF9A9AA0);

  late final Color toggleOffHover = _isLight
      ? const Color(0xFFD8D8DC)
      : const Color(0xFF9A9AA0);

  late final Color toggleOn = accent;
  late final Color controlKnob = _Palette.white;
  late final Color scrollbarThumb = _alpha(foregroundPrimary, 0.22);
  late final Color iconSlash = _isLight ? const Color(0xFFE0362B) : danger;

  late final Color bubbleSelfBackground =
      _tokens.skin._bubbleBackgroundOverride ??
      (_isLight ? _mix(accent, 0.12, backgroundSurface) : accent);
  late final Color bubbleSelfForeground =
      _tokens.skin._bubbleForegroundOverride ??
      (_isLight ? foregroundPrimary : foregroundOnAccent);
  late final Color bubbleOtherBackground =
      _tokens.skin._bubbleBackgroundOverride ??
      (_isLight
          ? _mix(foregroundPrimary, 0.04, backgroundSurface)
          : backgroundHoverStrong);
  late final Color bubbleOtherForeground = foregroundPrimary;

  late final Color agendaEmptyGround = _isLight
      ? _mix(accent, 0.12, backgroundSurface)
      : _mix(foregroundPrimary, 0.18, backgroundSurface);
  late final Color agendaEmptyBack = _isLight
      ? _mix(accent, 0.16, backgroundSurface)
      : backgroundSurfaceSecondary;
  late final Color agendaEmptyFace = _isLight
      ? backgroundSurface
      : backgroundRaised;
  late final Color agendaEmptyDot = _isLight
      ? backgroundSurface
      : foregroundOnAccent;
  late final Color agendaEmptyLineAccent = _mix(
    accent,
    _isLight ? 0.22 : 0.46,
    agendaEmptyFace,
  );
  late final Color agendaEmptyLine = _mix(
    foregroundPrimary,
    _isLight ? 0.08 : 0.28,
    agendaEmptyFace,
  );
  late final Color agendaEmptyLineLast = _isLight
      ? _mix(foregroundPrimary, 0.06, agendaEmptyFace)
      : _mix(foregroundOnAccent, 0.68, agendaEmptyFace);

  late final Color lockFill = _isLight
      ? const Color.fromRGBO(118, 124, 134, 0.08)
      : const Color.fromRGBO(160, 166, 176, 0.10);
  late final Color lockBorder = _isLight
      ? const Color.fromRGBO(118, 124, 134, 0.42)
      : const Color.fromRGBO(160, 166, 176, 0.40);
  late final Color lockChip = _isLight
      ? const Color.fromRGBO(118, 124, 134, 0.14)
      : const Color.fromRGBO(160, 166, 176, 0.16);
  late final Color lockBadgeBackground = _isLight
      ? const Color.fromRGBO(118, 124, 134, 0.18)
      : const Color.fromRGBO(160, 166, 176, 0.20);
  late final Color lockBadgeBorder = _isLight
      ? const Color.fromRGBO(118, 124, 134, 0.30)
      : const Color.fromRGBO(160, 166, 176, 0.30);
  late final Color lockTitle = _isLight
      ? const Color(0xFF72777F)
      : const Color(0xFFA8ADB5);
  late final Color lockSubtitle = _isLight
      ? const Color(0xFF979CA4)
      : const Color(0xFF848A93);
}
