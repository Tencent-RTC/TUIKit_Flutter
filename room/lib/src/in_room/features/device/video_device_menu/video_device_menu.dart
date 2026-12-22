import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';

class VideoDeviceMenu extends StatelessWidget {
  const VideoDeviceMenu({super.key, required this.onOpenSetting});

  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupTitle(label: l10n.deviceCamera),
        const _CameraList(),
        const _Divider(),
        _GroupTitle(label: l10n.deviceResolution),
        const _QualityList(),
        const _Divider(),
        const _MirrorRow(),
        const _Divider(),
        _SettingsRow(
          label: l10n.settingsTabVideoEffect,
          onPressed: () => onOpenSetting(SettingsTab.videoEffect),
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final fontSize = tokens.fontSizes.small;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: fontSize * 0.06,
          color: tokens.colors.foregroundTertiary,
        ),
      ),
    );
  }
}

class _CameraList extends StatelessWidget {
  const _CameraList();

  @override
  Widget build(BuildContext context) {
    final device = DeviceStore.shared.state;

    return ListenableBuilder(
      listenable: Listenable.merge([device.cameraList, device.currentCamera]),
      builder: (context, _) {
        final currentId = device.currentCamera.value.deviceId;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final camera in device.cameraList.value)
              _CameraRow(
                key: ValueKey(camera.deviceId),
                name: camera.deviceName,
                isCurrent: camera.deviceId == currentId,
                onPressed: () => DeviceStore.shared.setCurrentCamera(camera),
              ),
          ],
        );
      },
    );
  }
}

class _CameraRow extends StatelessWidget {
  const _CameraRow({
    super.key,
    required this.name,
    required this.isCurrent,
    required this.onPressed,
  });

  final String name;
  final bool isCurrent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final foreground = isCurrent ? colors.accent : colors.foregroundPrimary;

    return _MenuRow(
      semanticsLabel: name,
      isSelected: isCurrent,
      onPressed: onPressed,
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                color: foreground,
              ),
            ),
          ),
          Opacity(
            opacity: isCurrent ? 1 : 0,
            child: RoomKitIcon(
              name: RoomKitIconName.checkSm,
              size: 14,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityList extends StatelessWidget {
  const _QualityList();

  @override
  Widget build(BuildContext context) {
    final device = DeviceStore.shared.state;
    final l10n = AppLocalizations.of(context);
    final options = [
      (quality: VideoQuality.quality1080P, label: l10n.settingsQuality1080P),
      (quality: VideoQuality.quality720P, label: l10n.settingsQuality720P),
      (quality: VideoQuality.quality540P, label: l10n.settingsQuality540P),
      (quality: VideoQuality.quality360P, label: l10n.settingsQuality360P),
    ];

    return ListenableBuilder(
      listenable: device.localVideoQuality,
      builder: (context, _) {
        final currentQuality = device.localVideoQuality.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in options)
              _QualityRow(
                key: ValueKey(option.quality),
                label: option.label,
                isCurrent: option.quality == currentQuality,
                onPressed: () => DeviceStore.shared.updateVideoQuality(
                  option.quality,
                  orientation: VideoOrientation.landscape,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QualityRow extends StatelessWidget {
  const _QualityRow({
    super.key,
    required this.label,
    required this.isCurrent,
    required this.onPressed,
  });

  final String label;
  final bool isCurrent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final foreground = isCurrent ? colors.accent : colors.foregroundPrimary;

    return _MenuRow(
      semanticsLabel: label,
      isSelected: isCurrent,
      onPressed: onPressed,
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                color: foreground,
              ),
            ),
          ),
          Opacity(
            opacity: isCurrent ? 1 : 0,
            child: RoomKitIcon(
              name: RoomKitIconName.checkSm,
              size: 14,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 5),
      color: RoomKitTheme.of(context).colors.border,
    );
  }
}

class _MirrorRow extends StatefulWidget {
  const _MirrorRow();

  @override
  State<_MirrorRow> createState() => _MirrorRowState();
}

class _MirrorRowState extends State<_MirrorRow> {
  final DeviceState _device = DeviceStore.shared.state;
  late final Listenable _mirrorSources = Listenable.merge([
    _device.localMirrorType,
    _device.isFrontCamera,
  ]);
  bool _isHovered = false;

  bool get _isMirrored => switch (_device.localMirrorType.value) {
    MirrorType.enable => true,
    MirrorType.disable => false,
    MirrorType.auto =>
      RoomKitTheme.of(context).isMobile && _device.isFrontCamera.value,
  };

  void _setMirrored(bool value) {
    DeviceStore.shared.switchMirror(
      value ? MirrorType.enable : MirrorType.disable,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final isHovered = _isHovered && tokens.supportsHover;

    return ListenableBuilder(
      listenable: _mirrorSources,
      builder: (context, _) {
        final isMirrored = _isMirrored;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _setMirrored(!isMirrored),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isHovered
                    ? tokens.colors.foregroundPrimary.withValues(
                        alpha: tokens.colors.foregroundPrimary.a * 0.05,
                      )
                    : null,
                borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(
                        l10n.deviceMirror,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.medium,
                          color: tokens.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  RoomKitSwitch(
                    checked: isMirrored,
                    size: RoomKitSwitchSize.sm,
                    semanticsLabel: l10n.deviceMirror,
                    onChanged: _setMirrored,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return _MenuRow(
      semanticsLabel: label,
      height: 40,
      animateHover: true,
      onPressed: onPressed,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          label,
          style: TextStyle(
            fontSize: tokens.fontSizes.medium,
            fontWeight: FontWeight.w400,
            color: tokens.colors.foregroundPrimary,
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.semanticsLabel,
    this.isSelected,
    this.height,
    this.animateHover = false,
    required this.onPressed,
    required this.child,
  });

  final String semanticsLabel;

  final bool? isSelected;

  final double? height;
  final bool animateHover;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final hoverColor = colors.foregroundPrimary.withValues(
      alpha: colors.foregroundPrimary.a * 0.05,
    );

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: semanticsLabel,
      selected: isSelected,
      inMutuallyExclusiveGroup: isSelected != null,
      builder: (context, isHovered, _) => AnimatedContainer(
        duration: animateHover
            ? const Duration(milliseconds: 150)
            : Duration.zero,
        curve: Curves.ease,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected == true
              ? colors.accentSoft
              : isHovered
              ? hoverColor
              : null,
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        ),
        child: child,
      ),
    );
  }
}
