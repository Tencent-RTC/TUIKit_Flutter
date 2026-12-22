import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitButtonVariant {
  primary,

  secondary,

  ghost,

  danger,

  subtle,

  primarySoft,
}

enum RoomKitButtonSize { sm, md }

class RoomKitButton extends StatefulWidget {
  const RoomKitButton({
    super.key,
    this.variant = RoomKitButtonVariant.secondary,
    this.size = RoomKitButtonSize.md,
    this.pill = false,
    this.icon,
    this.child,
    this.disabled = false,
    this.loading = false,
    this.onPressed,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(
         child != null || icon != null,
         'RoomKitButton requires a child or icon.',
       ),
       assert(
         icon == null ||
             child != null ||
             (semanticsLabel != null && semanticsLabel != ''),
         'Icon-only RoomKitButton requires a semanticsLabel.',
       );

  final RoomKitButtonVariant variant;
  final RoomKitButtonSize size;

  final bool pill;

  final RoomKitIconName? icon;
  final Widget? child;
  final bool disabled;
  final bool loading;
  final VoidCallback? onPressed;
  final String? semanticsLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<RoomKitButton> createState() => _RoomKitButtonState();
}

class _RoomKitButtonState extends State<RoomKitButton> {
  bool _isHovered = false;
  bool _isFocused = false;
  bool _isPressed = false;

  bool get _isLoading => widget.loading && !widget.disabled;

  bool get _isEnabled =>
      !widget.disabled && !widget.loading && widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_handleHighlightModeChanged);
  }

  @override
  void didUpdateWidget(RoomKitButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isEnabled) {
      _isPressed = false;
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(
      _handleHighlightModeChanged,
    );
    super.dispose();
  }

  void _handleHighlightModeChanged(FocusHighlightMode mode) {
    if (_isFocused) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final isIconOnly = widget.icon != null && widget.child == null;
    final isMobilePrimary =
        tokens.isMobile &&
        widget.variant == RoomKitButtonVariant.primary &&
        !isIconOnly;
    final height = isIconOnly
        ? 32.0
        : isMobilePrimary
        ? 42.0
        : widget.size == RoomKitButtonSize.sm
        ? 32.0
        : 44.0;
    final horizontalPadding = isIconOnly
        ? 0.0
        : isMobilePrimary
        ? 18.0
        : widget.size == RoomKitButtonSize.sm
        ? 12.0
        : 20.0;
    final iconSize = isIconOnly ? 15.0 : 16.0;
    final isActive =
        _isEnabled && (_isPressed || (_isHovered && tokens.supportsHover));
    final visual = _resolveVisual(
      tokens.colors,
      isIconOnly: isIconOnly,
      isActive: isActive,
    );
    final textStyle = TextStyle(
      fontSize: widget.size == RoomKitButtonSize.sm
          ? tokens.fontSizes.small
          : tokens.fontSizes.medium,
      fontWeight: FontWeight.w600,
      height: 1,
      color: visual.foreground,
      decoration: TextDecoration.none,
    );
    final transitionDuration = isIconOnly
        ? Duration(milliseconds: 200)
        : Duration(milliseconds: 150);
    final transitionCurve = isIconOnly ? Cubic(0.16, 1, 0.3, 1) : Curves.ease;

    final leading = _isLoading
        ? _RoomKitButtonSpinner(
            size: isIconOnly ? 15.0 : 14.0,
            color: visual.foreground,
            reduceMotion: tokens.reduceMotion,
          )
        : widget.icon == null
        ? null
        : RoomKitIcon(name: widget.icon!);

    final content = IconTheme(
      data: IconThemeData(size: iconSize, color: visual.foreground),
      child: DefaultTextStyle.merge(
        style: textStyle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ?leading,
            if (leading != null && widget.child != null)
              const SizedBox(width: 8.0),
            ?widget.child,
          ],
        ),
      ),
    );

    final radius = widget.pill ? tokens.radii.pill : tokens.radii.control;
    final borderRadius = BorderRadius.circular(radius);
    Widget button = AnimatedContainer(
      duration: transitionDuration,
      curve: transitionCurve,
      width: isIconOnly ? 32.0 : null,
      height: height,
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: borderRadius,
        border: visual.border == null
            ? null
            : Border.all(color: visual.border!),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isEnabled ? widget.onPressed : null,
          onHover: (value) {
            if (_isHovered != value) {
              setState(() => _isHovered = value);
            }
          },
          onFocusChange: (value) {
            if (_isFocused != value) {
              setState(() => _isFocused = value);
            }
          },
          onHighlightChanged: (value) {
            if (_isPressed != value) {
              setState(() => _isPressed = value);
            }
          },
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          canRequestFocus: _isEnabled,
          borderRadius: borderRadius,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          mouseCursor: _isEnabled
              ? SystemMouseCursors.click
              : _isLoading
              ? SystemMouseCursors.progress
              : SystemMouseCursors.forbidden,
          excludeFromSemantics: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(widthFactor: 1, child: content),
          ),
        ),
      ),
    );

    const focusRingInset = 2.0 + 2.0;
    final isFocusVisible =
        _isEnabled &&
        _isFocused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    button = Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        button,
        if (isFocusVisible)
          Positioned.fill(
            left: -focusRingInset,
            top: -focusRingInset,
            right: -focusRingInset,
            bottom: -focusRingInset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius + focusRingInset),
                  border: Border.all(color: visual.focusRing, width: 2.0),
                ),
              ),
            ),
          ),
      ],
    );

    button = AnimatedScale(
      scale: isMobilePrimary && _isEnabled && _isPressed ? 0.97 : 1,
      duration: transitionDuration,
      curve: transitionCurve,
      child: button,
    );

    if (!_isEnabled && !_isLoading) {
      button = Opacity(opacity: tokens.disabledOpacity, child: button);
    }

    final semanticsLabel = widget.semanticsLabel?.trim();
    return Semantics(
      container: true,
      button: true,
      enabled: _isEnabled,
      label: semanticsLabel == null || semanticsLabel.isEmpty
          ? null
          : semanticsLabel,
      liveRegion: _isLoading,
      onTap: _isEnabled ? widget.onPressed : null,
      excludeSemantics: semanticsLabel != null && semanticsLabel.isNotEmpty,
      child: button,
    );
  }

  _ButtonVisual _resolveVisual(
    RoomKitColorTokens colors, {
    required bool isIconOnly,
    required bool isActive,
  }) {
    if (isIconOnly && widget.variant == RoomKitButtonVariant.secondary) {
      return _ButtonVisual(
        background: isActive
            ? colors.backgroundHover
            : colors.backgroundSurface,
        foreground: isActive
            ? colors.foregroundPrimary
            : colors.foregroundSecondary,
        border: colors.border,
        focusRing: colors.focusRing,
      );
    }

    return switch (widget.variant) {
      RoomKitButtonVariant.primary => _ButtonVisual(
        background: isActive ? colors.accentHover : colors.accent,
        foreground: colors.foregroundOnAccent,
        border: isActive ? colors.accentHover : colors.accent,
        focusRing: colors.focusRing,
      ),
      RoomKitButtonVariant.secondary => _ButtonVisual(
        background: isActive
            ? colors.backgroundHoverStrong
            : colors.backgroundSurface,
        foreground: colors.foregroundPrimary,
        border: colors.border,
        focusRing: colors.focusRing,
      ),
      RoomKitButtonVariant.ghost => _ButtonVisual(
        background: isActive
            ? colors.backgroundHoverStrong
            : colors.backgroundHover,
        foreground: colors.foregroundPrimary,
        focusRing: colors.focusRing,
      ),
      RoomKitButtonVariant.danger => _ButtonVisual(
        background: isActive ? colors.dangerHover : colors.danger,
        foreground: colors.foregroundOnDanger,
        border: isActive ? colors.dangerHover : colors.danger,
        focusRing: colors.focusRingDanger,
      ),
      RoomKitButtonVariant.subtle => _ButtonVisual(
        background: isActive
            ? colors.backgroundHoverStrong
            : colors.backgroundHoverStrong.withValues(alpha: 0),
        foreground: isActive
            ? colors.foregroundPrimary
            : colors.foregroundSecondary,
        focusRing: colors.focusRing,
      ),
      RoomKitButtonVariant.primarySoft => _ButtonVisual(
        background: isActive ? colors.accentSoftStrong : colors.accentSoft,
        foreground: colors.accent,
        border: colors.accentBorder,
        focusRing: colors.focusRing,
      ),
    };
  }
}

class _ButtonVisual {
  const _ButtonVisual({
    required this.background,
    required this.foreground,
    required this.focusRing,
    this.border,
  });

  final Color background;
  final Color foreground;
  final Color? border;
  final Color focusRing;
}

class _RoomKitButtonSpinner extends StatefulWidget {
  const _RoomKitButtonSpinner({
    required this.size,
    required this.color,
    required this.reduceMotion,
  });

  final double size;
  final Color color;

  final bool reduceMotion;

  @override
  State<_RoomKitButtonSpinner> createState() => _RoomKitButtonSpinnerState();
}

class _RoomKitButtonSpinnerState extends State<_RoomKitButtonSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late final Animation<double> _pulse = Tween<double>(
    begin: 1,
    end: 0.35,
  ).chain(CurveTween(curve: Curves.easeInOut)).animate(_controller);

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(_RoomKitButtonSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reduceMotion != widget.reduceMotion) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    _controller.reset();
    if (widget.reduceMotion) {
      _controller
        ..duration = Duration(milliseconds: 600)
        ..repeat(reverse: true);
    } else {
      _controller
        ..duration = Duration(milliseconds: 800)
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spinner = CustomPaint(
      size: Size.square(widget.size),
      painter: _ButtonSpinnerPainter(color: widget.color),
    );

    return ExcludeSemantics(
      child: widget.reduceMotion
          ? FadeTransition(opacity: _pulse, child: spinner)
          : RotationTransition(turns: _controller, child: spinner),
    );
  }
}

class _ButtonSpinnerPainter extends CustomPainter {
  const _ButtonSpinnerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 3 / 4,
      math.pi / 2,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(_ButtonSpinnerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
