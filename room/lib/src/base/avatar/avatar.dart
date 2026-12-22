import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

class RoomKitAvatar extends StatelessWidget {
  const RoomKitAvatar({super.key, this.src, this.alt = '', this.size = 32.0})
    : assert(
        size > 0 && size < double.infinity,
        'RoomKitAvatar.size must be finite and greater than zero.',
      );

  final String? src;
  final String alt;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final effectiveSize = size > 0 && size.isFinite ? size : 32.0;
    final label = alt.trim();
    final source = src?.trim();
    final fontSize = math.max(10.0, (effectiveSize * 0.375).roundToDouble());

    Widget avatar = SizedBox.square(
      dimension: effectiveSize,
      child: ClipOval(
        child: ColoredBox(
          color: tokens.colors.accent,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Text(
                  _initialFor(label),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: tokens.colors.foregroundOnAccent,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    height: 1,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              if (source != null && source.isNotEmpty)
                Image.network(
                  source,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded || frame != null) {
                          return child;
                        }
                        return const SizedBox.shrink();
                      },
                  errorBuilder: (context, error, stackTrace) {
                    return const SizedBox.shrink();
                  },
                ),
            ],
          ),
        ),
      ),
    );

    avatar = ExcludeSemantics(child: avatar);
    if (label.isEmpty) {
      return avatar;
    }

    return Semantics(label: label, image: true, child: avatar);
  }

  static String _initialFor(String label) {
    if (label.isEmpty) {
      return '';
    }
    return String.fromCharCodes([label.runes.first]).toUpperCase();
  }
}
