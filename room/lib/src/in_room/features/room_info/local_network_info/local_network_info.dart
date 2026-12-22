import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/top_bar_button/top_bar_button.dart';

class LocalNetworkInfo extends StatelessWidget {
  const LocalNetworkInfo({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<NetworkInfo>(
      valueListenable: DeviceStore.shared.state.networkInfo,
      builder: (context, info, _) {
        final level = _NetworkLevel.fromQuality(info.quality);
        final levelName = level.label(l10n);

        return TopBarButton(
          semanticsLabel: levelName,
          tooltip: levelName,
          dropdown: (close) => [
            _NetworkCard(title: levelName, info: info, onClose: close),
          ],
          child: _SignalBars(level: level),
        );
      },
    );
  }
}

enum _NetworkLevel {
  good(litBars: 3),
  fair(litBars: 2),
  weak(litBars: 1),
  disconnected(litBars: 0);

  const _NetworkLevel({required this.litBars});

  final int litBars;

  static _NetworkLevel fromQuality(NetworkQuality quality) => switch (quality) {
    NetworkQuality.unknown ||
    NetworkQuality.excellent ||
    NetworkQuality.good => good,
    NetworkQuality.poor => fair,
    NetworkQuality.bad || NetworkQuality.veryBad => weak,
    NetworkQuality.down => disconnected,
  };

  String label(AppLocalizations l10n) => switch (this) {
    good => l10n.networkGood,
    fair => l10n.networkFair,
    weak => l10n.networkWeak,
    disconnected => l10n.networkDisconnected,
  };
}

class _SignalBars extends StatelessWidget {
  const _SignalBars({required this.level});

  final _NetworkLevel level;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final color = switch (level) {
      _NetworkLevel.good => colors.success,
      _NetworkLevel.fair => colors.warning,
      _NetworkLevel.weak || _NetworkLevel.disconnected => colors.danger,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 2,
      children: [
        for (final (index, height) in const [4.0, 8.0, 12.0].indexed)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            curve: Curves.ease,
            opacity: level == _NetworkLevel.disconnected
                ? 0.18
                : index < level.litBars
                ? 1
                : 0.28,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.ease,
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
      ],
    );
  }
}

enum _MetricTone {
  normal,
  warn,
  bad;

  static _MetricTone ofLatency(int milliseconds) => milliseconds >= 200
      ? bad
      : milliseconds >= 100
      ? warn
      : normal;

  static _MetricTone ofLoss(int percent) => percent >= 8
      ? bad
      : percent >= 2
      ? warn
      : normal;
}

enum _LossDirection { upload, download }

class _NetworkCard extends StatelessWidget {
  const _NetworkCard({
    required this.title,
    required this.info,
    required this.onClose,
  });

  final String title;
  final NetworkInfo info;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isMobile = RoomKitTheme.of(context).isMobile;

    return Container(
      width: isMobile ? null : 204,
      padding: isMobile ? const EdgeInsets.fromLTRB(16, 4, 16, 20) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(title: title, onClose: onClose),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Expanded(
                  child: _MetricTile(
                    label: l10n.networkLatency,
                    value: info.delay,
                    unit: 'ms',
                    tone: _MetricTone.ofLatency(info.delay),
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: l10n.networkPacketLoss,
                    direction: _LossDirection.upload,
                    value: info.upLoss,
                    unit: '%',
                    tone: _MetricTone.ofLoss(info.upLoss),
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: l10n.networkPacketLoss,
                    direction: _LossDirection.download,
                    value: info.downLoss,
                    unit: '%',
                    tone: _MetricTone.ofLoss(info.downLoss),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final fontSize = tokens.isMobile
        ? tokens.fontSizes.large
        : tokens.fontSizes.small;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              height: tokens.isMobile ? null : 18 / fontSize,
              color: tokens.colors.foregroundPrimary,
            ),
          ),
        ),
        if (!tokens.isMobile) _CloseButton(onPressed: onClose),
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.small;

    return RoomKitPressable(
      semanticsLabel: AppLocalizations.of(context).roomCommonClose,
      onPressed: onPressed,
      builder: (context, isHovered, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.ease,
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isHovered
              ? colors.backgroundHoverStrong
              : colors.backgroundHoverStrong.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: RoomKitIcon(
          name: RoomKitIconName.close,
          size: 12,
          color: isHovered
              ? colors.foregroundPrimary
              : colors.foregroundTertiary,
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.tone,
    this.direction,
  });

  final String label;
  final int value;
  final String unit;
  final _MetricTone tone;

  final _LossDirection? direction;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final small = tokens.fontSizes.small;
    final extraSmall = tokens.fontSizes.extraSmall;
    final direction = this.direction;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Color.lerp(
          colors.backgroundPopoverSolid,
          colors.foregroundPrimary,
          tokens.isLight ? 0.10 : 0.05,
        ),
        borderRadius: BorderRadius.circular(tokens.radii.small),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 1,
        children: [
          Row(
            spacing: 2,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: extraSmall,
                    color: colors.foregroundTertiary,
                  ),
                ),
              ),
              if (direction != null)
                Opacity(
                  opacity: 0.72,
                  child: CustomPaint(
                    size: const Size.square(8),
                    painter: _DirectionArrowPainter(
                      direction: direction,
                      color: colors.foregroundTertiary,
                    ),
                  ),
                ),
            ],
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$value',
                  style: TextStyle(
                    fontSize: small,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: switch (tone) {
                      _MetricTone.normal => colors.foregroundPrimary,
                      _MetricTone.warn => colors.warning,
                      _MetricTone.bad => colors.danger,
                    },
                  ),
                ),
                const WidgetSpan(child: SizedBox(width: 4)),
                TextSpan(
                  text: unit,
                  style: TextStyle(
                    fontSize: extraSmall,
                    fontWeight: FontWeight.w500,
                    color: colors.foregroundSecondary,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ],
      ),
    );
  }
}

class _DirectionArrowPainter extends CustomPainter {
  const _DirectionArrowPainter({required this.direction, required this.color});

  final _LossDirection direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 8);
    final path = switch (direction) {
      _LossDirection.upload =>
        Path()
          ..moveTo(4, 1.5)
          ..lineTo(6.5, 5)
          ..lineTo(1.5, 5),
      _LossDirection.download =>
        Path()
          ..moveTo(4, 6.5)
          ..lineTo(1.5, 3)
          ..lineTo(6.5, 3),
    };
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DirectionArrowPainter oldDelegate) =>
      oldDelegate.direction != direction || oldDelegate.color != color;
}
