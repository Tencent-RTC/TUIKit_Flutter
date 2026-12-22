import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

class RoomKitSlider extends StatefulWidget {
  const RoomKitSlider({
    super.key,
    this.value = 0,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.disabled = false,
    this.onInput,
    this.onChanged,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min <= max);

  final double value;
  final double min;
  final double max;

  final double step;

  final bool disabled;

  final ValueChanged<double>? onInput;

  final ValueChanged<double>? onChanged;

  final String? semanticsLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<RoomKitSlider> createState() => _RoomKitSliderState();
}

class _RoomKitSliderState extends State<RoomKitSlider> {
  bool _isDragging = false;

  double _snap(double raw) {
    final step = widget.step > 0 ? widget.step : 1.0;
    final clamped = raw.clamp(widget.min, widget.max);
    final steps = ((clamped - widget.min) / step).round();
    return (widget.min + steps * step).clamp(widget.min, widget.max);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final isEnabled = !widget.disabled && widget.onInput != null;
    final value = _snap(widget.value);

    return Opacity(
      opacity: widget.disabled ? tokens.disabledOpacity : 1,
      child: SizedBox(
        height: 20.0,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            year2023: true,
            padding: const EdgeInsets.symmetric(horizontal: 16.0 / 2),
            trackHeight: 4.0,
            trackShape: const _RoomKitSliderTrack(),
            activeTrackColor: colors.accent,
            inactiveTrackColor: colors.backgroundSurfaceSecondary,
            disabledActiveTrackColor: colors.accent,
            disabledInactiveTrackColor: colors.backgroundSurfaceSecondary,
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
            thumbShape: _RoomKitSliderThumb(
              size: 16.0,
              borderWidth: 2.0,
              pressScale: 1.1,
              fill: colors.backgroundRaised,
              border: colors.accent,
            ),
            overlayShape: RoundSliderOverlayShape(
              overlayRadius: 16.0 / 2 + 4.0,
            ),
            overlayColor: colors.focusRing,
          ),
          child: Slider(
            value: value,
            min: widget.min,
            max: widget.max,
            label: widget.semanticsLabel,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            mouseCursor: !isEnabled
                ? SystemMouseCursors.forbidden
                : _isDragging
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            onChanged: isEnabled
                ? (next) {
                    final snapped = _snap(next);
                    if (snapped != value) {
                      widget.onInput!(snapped);
                    }
                  }
                : null,
            onChangeStart: (_) => setState(() => _isDragging = true),
            onChangeEnd: (next) {
              setState(() => _isDragging = false);
              widget.onChanged?.call(_snap(next));
            },
          ),
        ),
      ),
    );
  }
}

class _RoomKitSliderTrack extends RoundedRectSliderTrackShape {
  const _RoomKitSliderTrack();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );
  }
}

class _RoomKitSliderThumb extends SliderComponentShape {
  const _RoomKitSliderThumb({
    required this.size,
    required this.borderWidth,
    required this.pressScale,
    required this.fill,
    required this.border,
  });

  final double size;
  final double borderWidth;
  final double pressScale;
  final Color fill;
  final Color border;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.square(size);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final scale = 1 + (pressScale - 1) * activationAnimation.value;
    final radius = size / 2 * scale;

    canvas.drawCircle(
      center.translate(0, 2),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius - borderWidth / 2,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }
}
