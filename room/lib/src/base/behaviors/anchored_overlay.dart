import 'package:flutter/widgets.dart';

enum AnchoredOverlaySide { above, below }

enum AnchoredOverlayAlignment { start, center, end }

typedef AnchoredOverlayBuilder =
    Widget Function(BuildContext context, Rect anchorRect);

class AnchoredOverlay extends StatelessWidget {
  const AnchoredOverlay({
    super.key,
    required this.controller,
    required this.overlayBuilder,
    required this.child,
  });

  final OverlayPortalController controller;
  final AnchoredOverlayBuilder overlayBuilder;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: controller,
      overlayChildBuilder: (context, info) {
        return overlayBuilder(
          context,
          MatrixUtils.transformRect(
            info.childPaintTransform,
            Offset.zero & info.childSize,
          ),
        );
      },
      child: child,
    );
  }
}

class AnchoredOverlayLayout extends StatelessWidget {
  const AnchoredOverlayLayout({
    super.key,
    required this.anchorRect,
    required this.child,
    this.preferredSide = AnchoredOverlaySide.below,
    this.alignment = AnchoredOverlayAlignment.center,
    this.gap = 8,
    this.viewportMargin = 8,
    this.flip = true,
    this.maxWidth,
    this.maxHeight,
  });

  final Rect anchorRect;
  final Widget child;
  final AnchoredOverlaySide preferredSide;
  final AnchoredOverlayAlignment alignment;
  final double gap;
  final double viewportMargin;
  final bool flip;
  final double? maxWidth;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    return CustomSingleChildLayout(
      delegate: _AnchoredOverlayDelegate(
        anchorRect: anchorRect,
        preferredSide: preferredSide,
        alignment: alignment,
        gap: gap,
        viewportMargin: viewportMargin,
        flip: flip,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      ),
      child: child,
    );
  }
}

class _AnchoredOverlayDelegate extends SingleChildLayoutDelegate {
  const _AnchoredOverlayDelegate({
    required this.anchorRect,
    required this.preferredSide,
    required this.alignment,
    required this.gap,
    required this.viewportMargin,
    required this.flip,
    required this.maxWidth,
    required this.maxHeight,
  });

  final Rect anchorRect;
  final AnchoredOverlaySide preferredSide;
  final AnchoredOverlayAlignment alignment;
  final double gap;
  final double viewportMargin;
  final bool flip;
  final double? maxWidth;
  final double? maxHeight;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final availableWidth = (constraints.maxWidth - viewportMargin * 2).clamp(
      0.0,
      double.infinity,
    );
    final availableAbove = anchorRect.top - gap - viewportMargin;
    final availableBelow =
        constraints.maxHeight - anchorRect.bottom - gap - viewportMargin;
    final availableHeight = flip
        ? availableAbove > availableBelow
              ? availableAbove
              : availableBelow
        : preferredSide == AnchoredOverlaySide.above
        ? availableAbove
        : availableBelow;

    return BoxConstraints.loose(
      Size(
        maxWidth == null
            ? availableWidth
            : maxWidth!.clamp(0.0, availableWidth),
        maxHeight == null
            ? availableHeight.clamp(0.0, double.infinity)
            : maxHeight!.clamp(0.0, availableHeight),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final availableAbove = anchorRect.top - gap - viewportMargin;
    final availableBelow =
        size.height - anchorRect.bottom - gap - viewportMargin;
    var side = preferredSide;
    if (flip) {
      final preferredSpace = side == AnchoredOverlaySide.above
          ? availableAbove
          : availableBelow;
      final oppositeSpace = side == AnchoredOverlaySide.above
          ? availableBelow
          : availableAbove;
      if (preferredSpace < childSize.height && oppositeSpace > preferredSpace) {
        side = side == AnchoredOverlaySide.above
            ? AnchoredOverlaySide.below
            : AnchoredOverlaySide.above;
      }
    }

    final rawX = switch (alignment) {
      AnchoredOverlayAlignment.start => anchorRect.left,
      AnchoredOverlayAlignment.center =>
        anchorRect.center.dx - childSize.width / 2,
      AnchoredOverlayAlignment.end => anchorRect.right - childSize.width,
    };
    final x = rawX.clamp(
      viewportMargin,
      (size.width - childSize.width - viewportMargin).clamp(
        viewportMargin,
        double.infinity,
      ),
    );
    final rawY = side == AnchoredOverlaySide.above
        ? anchorRect.top - gap - childSize.height
        : anchorRect.bottom + gap;
    final y = rawY.clamp(
      viewportMargin,
      (size.height - childSize.height - viewportMargin).clamp(
        viewportMargin,
        double.infinity,
      ),
    );
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_AnchoredOverlayDelegate oldDelegate) {
    return anchorRect != oldDelegate.anchorRect ||
        preferredSide != oldDelegate.preferredSide ||
        alignment != oldDelegate.alignment ||
        gap != oldDelegate.gap ||
        viewportMargin != oldDelegate.viewportMargin ||
        flip != oldDelegate.flip ||
        maxWidth != oldDelegate.maxWidth ||
        maxHeight != oldDelegate.maxHeight;
  }
}
