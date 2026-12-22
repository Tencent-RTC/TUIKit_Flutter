import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';

class TextMessage extends StatelessWidget {
  const TextMessage({super.key, required this.text, required this.isSelf});

  final String text;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final radius = Radius.circular(tokens.radii.control);
    final tip = Radius.circular(math.min(4, tokens.radii.control));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelf
            ? tokens.colors.bubbleSelfBackground
            : tokens.colors.bubbleOtherBackground,
        borderRadius: BorderRadius.only(
          topLeft: isSelf ? radius : tip,
          topRight: isSelf ? tip : radius,
          bottomLeft: radius,
          bottomRight: radius,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: tokens.fontSizes.medium,
          height: 1.5,
          color: isSelf
              ? tokens.colors.bubbleSelfForeground
              : tokens.colors.bubbleOtherForeground,
        ),
      ),
    );
  }
}
