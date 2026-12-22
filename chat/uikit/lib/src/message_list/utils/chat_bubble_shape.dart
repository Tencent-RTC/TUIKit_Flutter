import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Rounded chat bubble with a small speech tail pointing at the sender's
/// avatar (spec 02-01: 4pt corners, a 5.7 × 11 tail 12.5pt below the top).
///
/// The tail is painted outside [rect] so it sits in the gap between the bubble
/// and the avatar without changing the bubble's layout size. [tailAtEnd] is
/// resolved against the ambient [TextDirection], so the tail follows RTL.
class ChatBubbleShape extends ShapeBorder {
  final double radius;
  final bool tailAtEnd;

  /// How far the tail tip reaches past the bubble edge. Zero hides the tail.
  final double tailWidth;
  final double tailHeight;
  final double tailTop;

  const ChatBubbleShape({
    required this.radius,
    required this.tailAtEnd,
    this.tailWidth = 5.0,
    this.tailHeight = 11.0,
    this.tailTop = 12.5,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final body = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    if (tailWidth <= 0 || rect.height < tailHeight) return body;

    // Short bubbles centre the tail instead of letting it hang off the bottom.
    final top = rect.top + math.min(tailTop, (rect.height - tailHeight) / 2);
    final mid = top + tailHeight / 2;
    final bottom = top + tailHeight;
    final onRight = tailAtEnd != (textDirection == TextDirection.rtl);
    // Overlap the body by 1pt so anti-aliasing never shows a seam.
    final base = onRight ? rect.right - 1 : rect.left + 1;
    final tip = onRight ? rect.right + tailWidth : rect.left - tailWidth;
    final shoulder = onRight ? tip - 1.2 : tip + 1.2;

    final tail = Path()
      ..moveTo(base, top)
      ..lineTo(shoulder, mid - 1.2)
      ..quadraticBezierTo(tip, mid, shoulder, mid + 1.2)
      ..lineTo(base, bottom)
      ..close();
    return Path.combine(PathOperation.union, body, tail);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => ChatBubbleShape(
        radius: radius * t,
        tailAtEnd: tailAtEnd,
        tailWidth: tailWidth * t,
        tailHeight: tailHeight * t,
        tailTop: tailTop * t,
      );

  @override
  bool operator ==(Object other) =>
      other is ChatBubbleShape &&
      other.radius == radius &&
      other.tailAtEnd == tailAtEnd &&
      other.tailWidth == tailWidth &&
      other.tailHeight == tailHeight &&
      other.tailTop == tailTop;

  @override
  int get hashCode => Object.hash(radius, tailAtEnd, tailWidth, tailHeight, tailTop);
}
