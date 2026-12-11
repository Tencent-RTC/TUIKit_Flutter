import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class AudioDeviceMenu extends StatelessWidget {
  const AudioDeviceMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final device = DeviceStore.shared.state;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupTitle(label: l10n.deviceMicrophone),
        _DeviceList(
          deviceList: device.microphoneList,
          currentDevice: device.currentMicrophone,
          onSelected: DeviceStore.shared.setCurrentMicrophone,
        ),
        const _Divider(),
        _GroupTitle(label: l10n.deviceSpeaker),
        _DeviceList(
          deviceList: device.speakerList,
          currentDevice: device.currentSpeaker,
          onSelected: DeviceStore.shared.setCurrentSpeaker,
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

class _DeviceList extends StatelessWidget {
  const _DeviceList({
    required this.deviceList,
    required this.currentDevice,
    required this.onSelected,
  });

  final ValueListenable<List<DeviceInfo>> deviceList;
  final ValueListenable<DeviceInfo> currentDevice;
  final ValueChanged<DeviceInfo> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([deviceList, currentDevice]),
      builder: (context, _) {
        final currentId = currentDevice.value.deviceId;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final device in deviceList.value)
              _DeviceRow(
                key: ValueKey(device.deviceId),
                name: device.deviceName,
                isCurrent: device.deviceId == currentId,
                onPressed: () => onSelected(device),
              ),
          ],
        );
      },
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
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

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.semanticsLabel,
    this.isSelected,
    required this.onPressed,
    required this.child,
  });

  final String semanticsLabel;
  final bool? isSelected;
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
      builder: (context, isHovered, _) => Container(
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
