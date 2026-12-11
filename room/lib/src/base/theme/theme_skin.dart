part of 'roomkit_theme.dart';

const Color _meetingWellBase = Color(0xFFF8F7F9);

const Color _transparent = Color(0x00000000);

final class _EllipseGradientTransform extends GradientTransform {
  const _EllipseGradientTransform({
    required this.center,
    required this.widthFactor,
    required this.heightFactor,
  });

  final Alignment center;
  final double widthFactor;
  final double heightFactor;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    final base = bounds.shortestSide / 2;
    if (base <= 0) {
      return null;
    }
    final origin = center.withinRect(bounds);
    return Matrix4.translationValues(origin.dx, origin.dy, 0)
      ..scaleByDouble(
        bounds.width * widthFactor / base,
        bounds.height * heightFactor / base,
        1,
        1,
      )
      ..translateByDouble(-origin.dx, -origin.dy, 0, 1);
  }

  @override
  bool operator ==(Object other) =>
      other is _EllipseGradientTransform &&
      other.center == center &&
      other.widthFactor == widthFactor &&
      other.heightFactor == heightFactor;

  @override
  int get hashCode => Object.hash(center, widthFactor, heightFactor);
}

const RoomKitRadiusTokens _meetingRadii = (
  control: 4,
  panel: 2,
  small: 4,
  large: 2,
  extraLarge: 2,
  tile: 0,
  pill: 4,
);

typedef RoomKitChatInputSkin = ({
  double minHeight,
  double maxHeight,
  EdgeInsets padding,
  Color background,
  double radius,
});

final class RoomKitSkinTokens {
  RoomKitSkinTokens._(this._tokens);

  final RoomKitTokens _tokens;

  bool get _isMeeting => _tokens._isMeeting;
  bool get _isLight => _tokens.isLight;
  RoomKitColorTokens get _colors => _tokens.colors;

  late final Color _meetingWell = _isLight
      ? _mix(_colors.accent, 0.016, _meetingWellBase)
      : _mix(_colors.accent, 0.04, _colors.backgroundCanvas);

  late final double controlRadius = _isMeeting ? 4 : 10;

  late final double panelRadius = _isMeeting ? 2 : 14;

  late final double pillRadius = _isMeeting ? 4 : 999;

  late final Color videoBackground = _isMeeting
      ? _meetingWell
      : _mix(_colors.accent, 0.02, _colors.backgroundCamera);

  late final Color toolWell = _isMeeting
      ? _meetingWell
      : (_isLight ? _colors.backgroundHoverStrong : _colors.backgroundHover);

  late final Color preMediaBackground = !_isMeeting && _isLight
      ? const Color.fromRGBO(70, 100, 150, 0.04)
      : const Color.fromRGBO(140, 170, 230, 0.035);

  late final Color preMediaHover = !_isMeeting && _isLight
      ? const Color.fromRGBO(70, 100, 150, 0.075)
      : const Color.fromRGBO(140, 170, 230, 0.07);

  late final RoomKitChatInputSkin? chatInput = !_isMeeting
      ? null
      : _tokens.isMobile
      ? (
          minHeight: 34,
          maxHeight: 96,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          background: _colors.backgroundHover,
          radius: controlRadius,
        )
      : (
          minHeight: 124,
          maxHeight: 220,
          padding: const EdgeInsets.symmetric(vertical: 6),
          background: const Color(0x00000000),
          radius: 0,
        );

  late final Color meetingBackground = !_isMeeting && _isLight
      ? const Color(0xFFF4F5F5)
      : _colors.backgroundCanvas;

  late final Gradient? meetingBackgroundGradient = !_isMeeting && _isLight
      ? RadialGradient(
          center: const Alignment(0, -1.2),
          radius: 0.5,
          colors: [
            _alpha(_colors.backgroundSurface, 0.7),
            _alpha(_colors.backgroundSurface, 0),
          ],
          stops: const [0, 0.55],
          transform: const _EllipseGradientTransform(
            center: Alignment(0, -1.2),
            widthFactor: 1.2,
            heightFactor: 0.8,
          ),
        )
      : null;

  late final double topbarHeight = _isMeeting ? 48 : 36;
  late final EdgeInsets topbarPadding = EdgeInsets.symmetric(
    horizontal: _isMeeting ? 12 : 16,
  );
  late final Color topbarBackground = !_isMeeting
      ? _transparent
      : (_isLight ? _Palette.white : _colors.backgroundCanvas);
  late final BorderSide topbarBorder = _isMeeting
      ? BorderSide(color: _alpha(_colors.foregroundPrimary, 0.16))
      : BorderSide.none;
  late final double topbarLeftGap = _isMeeting ? 2 : 12;
  late final double topbarRightGap = _isMeeting ? 2 : 8;

  late final double topbarItemHeight = _isMeeting ? 32 : 24;
  late final double topbarItemRadius = _isMeeting ? 2 : 8;
  late final Color topbarItemHover = !_isMeeting
      ? _colors.backgroundHover
      : _isLight
      ? _mix(_colors.foregroundPrimary, 0.08, _Palette.white)
      : _alpha(_colors.foregroundPrimary, 0.10);

  late final EdgeInsets bodyPadding = _isMeeting
      ? EdgeInsets.zero
      : const EdgeInsets.fromLTRB(12, 0, 12, 12);
  late final double bodyGap = _isMeeting ? 0 : 10;

  late final double sidebarWidth = 340;
  late final Color sidebarBackground = _colors.backgroundSurface;
  late final Border sidebarBorder = _isMeeting
      ? Border(left: BorderSide(color: _colors.border))
      : Border(
          top: BorderSide(
            color: _isLight ? _alpha(_Palette.pureBlack, 0.06) : _colors.border,
          ),
          right: BorderSide(
            color: _isLight ? _alpha(_Palette.pureBlack, 0.06) : _colors.border,
          ),
          bottom: BorderSide(
            color: _isLight ? _alpha(_Palette.pureBlack, 0.06) : _colors.border,
          ),
        );
  late final double sidebarRadius = _isMeeting ? 0 : 14;
  late final List<BoxShadow> sidebarShadow = !_isMeeting && _isLight
      ? <BoxShadow>[
          BoxShadow(
            color: _alpha(_Palette.pureBlack, 0.04),
            offset: const Offset(0, 1),
            blurRadius: _cssBlur(2),
          ),
        ]
      : const <BoxShadow>[];

  late final Color stageBackground = !_isMeeting
      ? _colors.backgroundSurface
      : (_isLight ? _Palette.white : _colors.backgroundCanvas);
  late final EdgeInsets stagePadding = _isMeeting
      ? const EdgeInsets.symmetric(horizontal: 4)
      : const EdgeInsets.all(10);
  late final double stageRadius = _isMeeting ? 0 : 14;
  late final BorderSide stageBorder = _isMeeting
      ? BorderSide.none
      : BorderSide(
          color: _isLight ? _alpha(_Palette.pureBlack, 0.06) : _colors.border,
        );
  late final List<BoxShadow> stageShadow = !_isMeeting && _isLight
      ? <BoxShadow>[
          BoxShadow(
            color: _alpha(_Palette.pureBlack, 0.04),
            offset: const Offset(0, 1),
            blurRadius: _cssBlur(2),
          ),
        ]
      : const <BoxShadow>[];

  late final double stageInnerGap = 20;

  late final double toolbarHeight = _isMeeting ? 84 : 56;
  late final EdgeInsets toolbarPadding = _isMeeting
      ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
      : const EdgeInsets.symmetric(horizontal: 12);
  late final double toolbarGap = _tokens.isMobile ? 12 : (_isMeeting ? 8 : 10);

  late final double toolbarClusterGap = toolbarGap;
  late final Color toolbarBackground = !_isMeeting
      ? _transparent
      : (_isLight ? _Palette.white : _colors.backgroundCanvas);

  late final BorderSide toolbarBorder = _isMeeting
      ? BorderSide(color: _alpha(_colors.foregroundPrimary, 0.16))
      : BorderSide.none;

  late final double toolButtonMinWidth = _isMeeting ? 68 : 40;

  late final double? toolButtonHeight = _isMeeting ? null : 40;

  late final EdgeInsets toolButtonPadding = _isMeeting
      ? const EdgeInsets.fromLTRB(12, 8, 10, 8)
      : const EdgeInsets.fromLTRB(8, 6, 4, 6);
  late final double toolButtonRadius = _isMeeting ? 6 : 10;
  late final Color toolButtonBackground = _isMeeting
      ? _transparent
      : _isLight
      ? _mix(_colors.accent, 0.016, _meetingWellBase)
      : _colors.backgroundHover;
  late final Color toolButtonHoverBackground = _isMeeting
      ? toolWell
      : _colors.backgroundHoverStrong;

  late final Color leaveBackground = _isMeeting ? _transparent : _colors.danger;
  late final Color leaveForeground = _isMeeting
      ? _colors.danger
      : _Palette.white;
  late final Color leaveHoverBackground = _isMeeting
      ? _transparent
      : _colors.dangerHover;
  late final Color leaveHoverForeground = _isMeeting
      ? _mix(_colors.danger, 0.72, _Palette.pureBlack)
      : _colors.foregroundOnDanger;

  late final double leaveMinWidth = _tokens.isMobile ? 54 : 68;

  late final double? leaveHeight = _tokens.isMobile
      ? 28
      : (_isMeeting ? null : 44);
  late final EdgeInsets leavePadding = _tokens.isMobile
      ? const EdgeInsets.symmetric(horizontal: 14)
      : _isMeeting
      ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
      : const EdgeInsets.symmetric(horizontal: 22);
  late final double leaveRadius = _isMeeting ? 6 : 999;
  late final List<BoxShadow> leaveShadow = _isMeeting || _tokens.isMobile
      ? const <BoxShadow>[]
      : <BoxShadow>[
          BoxShadow(
            color: _alpha(_colors.danger, 0.35),
            offset: const Offset(0, 4),
            blurRadius: _cssBlur(14),
          ),
        ];

  late final Color callIdleBackground = _isMeeting
      ? _colors.dangerSoft
      : _colors.success;
  late final Color callIdleForeground = _isMeeting
      ? _colors.danger
      : _Palette.white;

  List<BoxShadow> get speakingShadow => <BoxShadow>[
    BoxShadow(
      color: _alpha(_colors.success, _isMeeting ? 0.32 : 0.28),
      spreadRadius: 2,
    ),
    BoxShadow(
      color: _alpha(_colors.success, _isMeeting ? 0.28 : 0.18),
      blurRadius: _cssBlur(_isMeeting ? 8 : 14),
    ),
  ];

  late final RoomKitRadiusTokens? _radiiOverride = _isMeeting
      ? _meetingRadii
      : null;

  late final double? _tileGapOverride = _isMeeting ? 4 : null;

  late final Color? _bubbleBackgroundOverride = _isMeeting
      ? _meetingWell
      : null;

  late final Color? _bubbleForegroundOverride = _isMeeting
      ? _colors.foregroundPrimary
      : null;
}
