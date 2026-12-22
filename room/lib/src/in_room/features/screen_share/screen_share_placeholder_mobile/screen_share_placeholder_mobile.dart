import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class ScreenSharePlaceholderMobile extends StatelessWidget {
  const ScreenSharePlaceholderMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DeviceStatus>(
      valueListenable: ScreenShareStore.shared.state.screenStatus,
      builder: (context, screenStatus, _) => screenStatus == DeviceStatus.on
          ? const _SharingPhonePlaceholder()
          : const SizedBox.shrink(),
    );
  }
}

class _SharingPhonePlaceholder extends StatelessWidget {
  const _SharingPhonePlaceholder();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final isLight = tokens.isLight;

    return ColoredBox(
      color: isLight
          ? Color.lerp(
              colors.backgroundSurface,
              colors.foregroundPrimary,
              0.05,
            )!
          : const Color(0xFF000000),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(40, 24, 40, 36),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoomKitIcon(
                name: RoomKitIconName.share,
                size: 48,
                color: colors.accent,
              ),
              const SizedBox(height: 14),
              Text(
                l10n.screenShareSharingPhone,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large + 1,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                  color: isLight
                      ? colors.foregroundPrimary
                      : const Color(0xFFFFFFFF),
                ),
              ),
              const SizedBox(height: 8),
              _LiveLabel(label: l10n.screenShareLive),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 248),
                child: Text(
                  l10n.screenShareSharingPhoneHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.small + 1,
                    height: 1.6,
                    color: isLight
                        ? colors.foregroundSecondary
                        : const Color(0x8CFFFFFF),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 128),
                child: RoomKitButton(
                  variant: RoomKitButtonVariant.danger,
                  onPressed: ScreenShareStore.shared.stopScreenShare,
                  child: Text(l10n.screenShareStop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveLabel extends StatefulWidget {
  const _LiveLabel({required this.label});

  final String label;

  @override
  State<_LiveLabel> createState() => _LiveLabelState();
}

class _LiveLabelState extends State<_LiveLabel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (RoomKitTheme.of(context).reduceMotion) {
      _blink.reset();
    } else if (!_blink.isAnimating) {
      _blink.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final danger = tokens.colors.danger;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        FadeTransition(
          opacity: _blink.drive(
            Tween(
              begin: 1.0,
              end: 0.35,
            ).chain(CurveTween(curve: Curves.easeInOut)),
          ),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: danger, shape: BoxShape.circle),
          ),
        ),
        Text(
          widget.label,
          style: TextStyle(fontSize: tokens.fontSizes.small + 1, color: danger),
        ),
      ],
    );
  }
}
