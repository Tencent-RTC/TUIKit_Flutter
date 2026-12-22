import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitLoadingVariant { standard, inline, card }

class RoomKitLoading extends StatelessWidget {
  const RoomKitLoading({
    super.key,
    this.variant = RoomKitLoadingVariant.standard,
    this.tip = '',
    this.size,
    this.icon,
  }) : assert(
         size == null || (size > 0 && size < double.infinity),
         'RoomKitLoading.size must be finite and greater than zero.',
       );

  final RoomKitLoadingVariant variant;

  final String tip;

  final double? size;

  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final requestedSize = size;
    final indicatorSize =
        requestedSize != null && requestedSize > 0 && requestedSize.isFinite
        ? requestedSize
        : switch (variant) {
            RoomKitLoadingVariant.standard => 44.0,
            RoomKitLoadingVariant.inline => 14.0,
            RoomKitLoadingVariant.card => 48.0,
          };
    final iconColor = variant == RoomKitLoadingVariant.inline
        ? colors.foregroundTertiary
        : colors.accent;

    final indicator = _RoomKitLoadingSpinner(
      size: indicatorSize,
      period: switch (variant) {
        RoomKitLoadingVariant.standard => Duration(milliseconds: 750),
        RoomKitLoadingVariant.inline => Duration(milliseconds: 800),
        RoomKitLoadingVariant.card => Duration(milliseconds: 1100),
      },
      child: icon == null
          ? CustomPaint(
              painter: _LoadingRingPainter(
                trackColor: variant == RoomKitLoadingVariant.card
                    ? colors.accent.withValues(alpha: 0.15)
                    : colors.border,
                headColor: colors.accent,
                strokeWidth: switch (variant) {
                  RoomKitLoadingVariant.standard => 3.0,
                  RoomKitLoadingVariant.inline => 2.0,
                  RoomKitLoadingVariant.card => 4.0,
                },
              ),
            )
          : IconTheme(
              data: IconThemeData(size: indicatorSize, color: iconColor),
              child: Center(child: icon),
            ),
    );

    final fontSizes = tokens.fontSizes;
    final tipText = tip.isEmpty
        ? null
        : Text(
            tip,
            textAlign: variant == RoomKitLoadingVariant.inline
                ? TextAlign.start
                : TextAlign.center,
            style: switch (variant) {
              RoomKitLoadingVariant.standard => TextStyle(
                color: colors.foregroundSecondary,
                fontSize: fontSizes.medium,
                fontWeight: FontWeight.w500,
                letterSpacing: fontSizes.medium * 0.01,
                height: 1.4,
                decoration: TextDecoration.none,
              ),
              RoomKitLoadingVariant.inline => TextStyle(
                color: colors.foregroundTertiary,
                fontSize: fontSizes.medium,
                fontWeight: FontWeight.w400,
                height: 1.4,
                decoration: TextDecoration.none,
              ),
              RoomKitLoadingVariant.card => TextStyle(
                color: colors.foregroundPrimary,
                fontSize: fontSizes.large,
                fontWeight: FontWeight.w600,
                letterSpacing: fontSizes.large * -0.01,
                height: 1.4,
                decoration: TextDecoration.none,
              ),
            },
          );

    final Widget content = switch (variant) {
      RoomKitLoadingVariant.standard => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 20.0,
        children: [indicator, ?tipText],
      ),
      RoomKitLoadingVariant.inline => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8.0,
        children: [
          indicator,
          if (tipText != null) Flexible(child: tipText),
        ],
      ),
      RoomKitLoadingVariant.card => Container(
        constraints: const BoxConstraints(minWidth: 200.0, maxWidth: 360.0),
        padding: EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        decoration: BoxDecoration(
          color: colors.backgroundSurface,
          borderRadius: BorderRadius.circular(tokens.radii.panel),
          border: Border.all(color: colors.border),
          boxShadow: tokens.elevation.large,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16.0,
          children: [indicator, ?tipText],
        ),
      ),
    };

    return Semantics(container: true, liveRegion: true, child: content);
  }
}

class _RoomKitLoadingSpinner extends StatefulWidget {
  const _RoomKitLoadingSpinner({
    required this.size,
    required this.period,
    required this.child,
  });

  final double size;
  final Duration period;
  final Widget child;

  @override
  State<_RoomKitLoadingSpinner> createState() => _RoomKitLoadingSpinnerState();
}

class _RoomKitLoadingSpinnerState extends State<_RoomKitLoadingSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat();

  @override
  void didUpdateWidget(_RoomKitLoadingSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller
        ..duration = widget.period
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
    final spinner = SizedBox.square(
      dimension: widget.size,
      child: widget.child,
    );

    return ExcludeSemantics(
      child: RotationTransition(turns: _controller, child: spinner),
    );
  }
}

class _LoadingRingPainter extends CustomPainter {
  const _LoadingRingPainter({
    required this.trackColor,
    required this.headColor,
    required this.strokeWidth,
  });

  final Color trackColor;
  final Color headColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final headPaint = Paint()
      ..color = headColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi * 3 / 4,
      math.pi / 2,
      false,
      headPaint,
    );
  }

  @override
  bool shouldRepaint(_LoadingRingPainter oldDelegate) {
    return oldDelegate.trackColor != trackColor ||
        oldDelegate.headColor != headColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
