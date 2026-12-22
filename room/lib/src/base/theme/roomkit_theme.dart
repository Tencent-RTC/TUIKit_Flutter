library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/i18n/roomkit_locale.dart';

part 'theme_skin.dart';
part 'theme_tokens.dart';

enum RoomKitThemeMode { light, dark, system }

enum RoomKitAccent { blue, green, orange, violet }

enum RoomKitProduct { room, meeting }

enum RoomKitFormFactor { desktop, mobile }

const Map<RoomKitFormFactor, bool> _supportsHoverByForm = {
  RoomKitFormFactor.desktop: true,
  RoomKitFormFactor.mobile: false,
};

final class RoomKitTokens {
  RoomKitTokens({
    required RoomKitThemeMode themeMode,
    required RoomKitAccent accent,
    required this.product,
    required RoomKitFormFactor formFactor,
    required this.reduceMotion,
    required this.fontFamily,
  }) : _theme = _themeValues[themeMode]!,
       _accent = _accentValues[accent]!,
       isMobile = formFactor == RoomKitFormFactor.mobile,
       supportsHover = _supportsHoverByForm[formFactor]!;

  final _ThemeValues _theme;
  final _AccentValues _accent;

  final RoomKitProduct product;

  final bool isMobile;

  final bool supportsHover;

  final bool reduceMotion;

  final String? fontFamily;

  bool get isLight => _theme.isLight;

  bool get _isMeeting => product == RoomKitProduct.meeting;

  double get disabledOpacity => _disabledOpacity;

  late final RoomKitColorTokens colors = RoomKitColorTokens._(this);

  late final RoomKitSkinTokens skin = RoomKitSkinTokens._(this);

  late final RoomKitRadiusTokens radii = skin._radiiOverride ?? _defaultRadii;

  late final double tileGap = skin._tileGapOverride ?? _defaultTileGap;

  late final RoomKitFontSizeTokens fontSizes = isMobile
      ? _mobileFontSizes
      : _desktopFontSizes;

  late final RoomKitElevationTokens elevation = _elevation(isLight);
}

abstract final class RoomKitTheme {
  static RoomKitThemeMode _themeMode = RoomKitThemeMode.light;
  static RoomKitAccent _accent = RoomKitAccent.blue;
  static RoomKitProduct _product = RoomKitProduct.room;
  static RoomKitFormFactor _formFactor = _defaultFormFactor();
  static String? _fontFamily;

  static bool? _reduceMotionOverride;

  static final ValueNotifier<RoomKitTokens> _tokens = ValueNotifier(_resolve());

  static RoomKitFormFactor _defaultFormFactor() {
    return !kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS)
        ? RoomKitFormFactor.mobile
        : RoomKitFormFactor.desktop;
  }

  static RoomKitThemeMode get themeMode => _resolveMode(_themeMode);
  static RoomKitAccent get accent => _accent;
  static RoomKitProduct get product => _product;
  static RoomKitFormFactor get formFactor => _formFactor;

  static RoomKitTokens get tokens => _tokens.value;

  static ValueListenable<RoomKitTokens> get listenable => _tokens;

  static void update({
    RoomKitThemeMode? themeMode,
    RoomKitAccent? accent,
    RoomKitProduct? product,
    RoomKitFormFactor? formFactor,
    bool? reduceMotion,
    String? fontFamily,
  }) {
    final hasChange =
        (themeMode != null && themeMode != _themeMode) ||
        (accent != null && accent != _accent) ||
        (product != null && product != _product) ||
        (formFactor != null && formFactor != _formFactor) ||
        (reduceMotion != null && reduceMotion != _reduceMotionOverride) ||
        (fontFamily != null && fontFamily != _fontFamily);
    if (!hasChange) {
      return;
    }

    _themeMode = themeMode ?? _themeMode;
    _accent = accent ?? _accent;
    _product = product ?? _product;
    _formFactor = formFactor ?? _formFactor;
    _reduceMotionOverride = reduceMotion ?? _reduceMotionOverride;
    _fontFamily = fontFamily ?? _fontFamily;
    _tokens.value = _resolve();
  }

  @visibleForTesting
  static void reset() {
    _themeMode = RoomKitThemeMode.light;
    _accent = RoomKitAccent.blue;
    _product = RoomKitProduct.room;
    _formFactor = _defaultFormFactor();
    _reduceMotionOverride = null;
    _fontFamily = null;
    _tokens.value = _resolve();
  }

  static bool hasBinding(BuildContext context) {
    return context.getInheritedWidgetOfExactType<_RoomKitThemeScope>() != null;
  }

  static RoomKitTokens of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_RoomKitThemeScope>();
    assert(
      scope != null,
      'RoomKitTheme.of requires a RoomKitThemeBinding ancestor.',
    );
    return scope?.tokens ?? _tokens.value;
  }

  static void _refresh() {
    final next = _resolve();
    final isBrightnessStale =
        _themeMode == RoomKitThemeMode.system &&
        next.isLight != _tokens.value.isLight;
    if (isBrightnessStale || next.reduceMotion != _tokens.value.reduceMotion) {
      _tokens.value = next;
    }
  }

  static RoomKitTokens _resolve() {
    return RoomKitTokens(
      themeMode: _resolveMode(_themeMode),
      accent: _accent,
      product: _product,
      formFactor: _formFactor,
      reduceMotion:
          _reduceMotionOverride ??
          PlatformDispatcher.instance.accessibilityFeatures.disableAnimations,
      fontFamily: _fontFamily,
    );
  }

  static RoomKitThemeMode _resolveMode(RoomKitThemeMode mode) {
    if (mode != RoomKitThemeMode.system) {
      return mode;
    }
    final isDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    return isDark ? RoomKitThemeMode.dark : RoomKitThemeMode.light;
  }
}

class RoomKitThemeBinding extends StatefulWidget {
  const RoomKitThemeBinding({super.key, required this.child});

  final Widget child;

  @override
  State<RoomKitThemeBinding> createState() => _RoomKitThemeBindingState();
}

class _RoomKitThemeBindingState extends State<RoomKitThemeBinding>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() {
    RoomKitTheme._refresh();
  }

  @override
  void didChangePlatformBrightness() {
    RoomKitTheme._refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (RoomKitTheme.hasBinding(context)) {
      return widget.child;
    }

    final needsLocalizations =
        Localizations.of<AppLocalizations>(context, AppLocalizations) == null;

    Widget buildThemed(BuildContext context) {
      return ValueListenableBuilder<RoomKitTokens>(
        valueListenable: RoomKitTheme._tokens,
        child: widget.child,
        builder: (context, tokens, child) {
          return _withBaseTextStyle(
            context,
            tokens,
            ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                scrollbars: false,
                overscroll: false,
                physics: const ClampingScrollPhysics(),
              ),
              child: IconTheme.merge(
                data: IconThemeData(color: tokens.colors.foregroundPrimary),
                child: _RoomKitThemeScope(tokens: tokens, child: child!),
              ),
            ),
          );
        },
      );
    }

    if (!needsLocalizations) {
      return buildThemed(context);
    }

    return ValueListenableBuilder<RoomKitLanguage>(
      valueListenable: RoomKitLocale.listenable,
      child: Builder(builder: buildThemed),
      builder: (context, language, localizedChild) {
        return Localizations.override(
          context: context,
          locale: language.locale,
          delegates: AppLocalizations.localizationsDelegates,
          child: localizedChild,
        );
      },
    );
  }

  static const List<String> _windowsFontFallback = ['Microsoft YaHei'];

  Widget _withBaseTextStyle(
    BuildContext context,
    RoomKitTokens tokens,
    Widget child,
  ) {
    final theme = Theme.of(context);
    final fallback = defaultTargetPlatform == TargetPlatform.windows
        ? _windowsFontFallback
        : null;
    final body = theme.textTheme.bodyMedium!;
    final baseStyle = TextStyle(
      inherit: false,
      color: body.color,
      fontFamily: tokens.fontFamily ?? body.fontFamily,
      fontFamilyFallback: fallback ?? body.fontFamilyFallback,
      fontSize: body.fontSize,
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.normal,
      letterSpacing: 0,
      textBaseline: body.textBaseline,
      decoration: TextDecoration.none,
    );
    final textTheme = theme.textTheme.apply(
      fontFamily: tokens.fontFamily,
      fontFamilyFallback: fallback,
    );
    return Theme(
      data: theme.copyWith(
        textTheme: textTheme.copyWith(bodyMedium: baseStyle),
        primaryTextTheme: theme.primaryTextTheme.apply(
          fontFamily: tokens.fontFamily,
          fontFamilyFallback: fallback,
        ),
      ),
      child: DefaultTextStyle(style: baseStyle, child: child),
    );
  }
}

class _RoomKitThemeScope extends InheritedTheme {
  const _RoomKitThemeScope({required this.tokens, required super.child});

  final RoomKitTokens tokens;

  @override
  bool updateShouldNotify(_RoomKitThemeScope oldWidget) =>
      tokens != oldWidget.tokens;

  @override
  Widget wrap(BuildContext context, Widget child) {
    return RoomKitThemeBinding(child: child);
  }
}
