import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitBadgeVariant { danger, info, success }

class RoomKitBadge extends StatelessWidget {
  const RoomKitBadge({
    super.key,
    this.value,
    this.max = 99,
    this.dot = false,
    this.badgeHidden = false,
    this.variant = RoomKitBadgeVariant.danger,
    this.child,
  });

  final String? value;

  final int max;

  final bool dot;

  final bool badgeHidden;

  final RoomKitBadgeVariant variant;

  final Widget? child;

  String get _text {
    final raw = value;
    if (raw == null || raw.isEmpty) {
      return '';
    }
    final parsed = double.tryParse(raw);
    return parsed != null && parsed > max ? '$max+' : raw;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final host = child;
    final text = _text;

    if (badgeHidden || (!dot && text.isEmpty)) {
      return host ?? const SizedBox.shrink();
    }

    final marker = ExcludeSemantics(
      child: IgnorePointer(
        child: dot
            ? _buildDot(context, tokens, hasHost: host != null)
            : _buildCount(context, tokens, text),
      ),
    );

    if (host == null) {
      return marker;
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        host,
        Positioned(
          top: 0,
          right: 0,
          child: FractionalTranslation(
            translation: Offset(0.5, -0.5),
            child: marker,
          ),
        ),
      ],
    );
  }

  Widget _buildDot(
    BuildContext context,
    RoomKitTokens tokens, {
    required bool hasHost,
  }) {
    final colors = tokens.colors;
    final fill = switch (variant) {
      RoomKitBadgeVariant.danger => colors.danger,
      RoomKitBadgeVariant.info => colors.accent,
      RoomKitBadgeVariant.success => colors.successForeground,
    };
    final borderWidth = hasHost ? 2.0 : 0.0;
    final size = 8.0 + borderWidth * 2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: hasHost
            ? Border.all(color: colors.backgroundSurface, width: borderWidth)
            : null,
        boxShadow: variant == RoomKitBadgeVariant.success
            ? [
                BoxShadow(
                  color: colors.success.withValues(alpha: 0.2),
                  spreadRadius: 3.0,
                ),
              ]
            : null,
      ),
    );
  }

  Widget _buildCount(BuildContext context, RoomKitTokens tokens, String text) {
    final colors = tokens.colors;
    final isLight = tokens.isLight;
    final isMobile = tokens.isMobile;
    final (fill, label) = switch (variant) {
      RoomKitBadgeVariant.danger => (colors.danger, colors.foregroundOnAccent),
      RoomKitBadgeVariant.info => (
        colors.accentSoft,
        isLight ? colors.accent : colors.accentHover,
      ),
      RoomKitBadgeVariant.success => (
        colors.success,
        colors.foregroundOnAccent,
      ),
    };
    final fontSize = tokens.fontSizes.extraSmall;

    return Container(
      height: 16.0,
      constraints: BoxConstraints(minWidth: 16.0),
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 4.0 : 5.0),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(16.0 / 2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            color: label,
            fontSize: fontSize,
            fontWeight: isMobile ? FontWeight.w600 : FontWeight.w700,
            letterSpacing: fontSize * -0.02,
            height: 1,
            decoration: TextDecoration.none,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
