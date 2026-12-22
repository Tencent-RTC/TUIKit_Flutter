import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/audio_device_menu/audio_device_menu.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_badge.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/mic_button/mic_level_icon.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/video_device_menu/video_device_menu.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';

class PreviewDeviceControls extends StatelessWidget {
  const PreviewDeviceControls({
    super.key,
    required this.microphoneOn,
    required this.cameraOn,
    required this.testsActive,
    required this.onMicrophoneChanged,
    required this.onCameraChanged,
    required this.onOpenSetting,
  });

  final bool microphoneOn;
  final bool cameraOn;
  final bool testsActive;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onCameraChanged;
  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 12,
      children: [
        _PreviewMicButton(
          isOn: microphoneOn,
          testActive: testsActive,
          onChanged: onMicrophoneChanged,
        ),
        _PreviewCameraButton(
          isOn: cameraOn,
          onChanged: onCameraChanged,
          onOpenSetting: onOpenSetting,
        ),
      ],
    );
  }
}

class _PreviewMicButton extends StatefulWidget {
  const _PreviewMicButton({
    required this.isOn,
    required this.testActive,
    required this.onChanged,
  });

  final bool isOn;
  final bool testActive;
  final ValueChanged<bool> onChanged;

  @override
  State<_PreviewMicButton> createState() => _PreviewMicButtonState();
}

class _PreviewMicButtonState extends State<_PreviewMicButton> {
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    _syncTest();
  }

  @override
  void didUpdateWidget(_PreviewMicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTest();
  }

  void _syncTest() {
    final shouldTest = widget.isOn && widget.testActive;
    if (shouldTest == _isTesting) {
      return;
    }
    _isTesting = shouldTest;
    if (shouldTest) {
      DeviceStore.shared.startMicrophoneTest(200);
    } else {
      DeviceStore.shared.stopMicrophoneTest();
    }
  }

  @override
  void dispose() {
    if (_isTesting) {
      DeviceStore.shared.stopMicrophoneTest();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _PreviewDevicePill(
      icon: DeviceFaultBadge(
        target: DeviceFaultTarget.microphone,
        child: widget.isOn
            ? const MicLevelIcon()
            : const RoomKitIcon(name: RoomKitIconName.micOff),
      ),
      label: widget.isOn ? l10n.deviceMicClose : l10n.deviceMicOpen,
      menuLabel: l10n.micSettings,
      menu: (_) => const [AudioDeviceMenu()],
      onPressed: () => widget.onChanged(!widget.isOn),
    );
  }
}

class _PreviewCameraButton extends StatelessWidget {
  const _PreviewCameraButton({
    required this.isOn,
    required this.onChanged,
    required this.onOpenSetting,
  });

  final bool isOn;
  final ValueChanged<bool> onChanged;
  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _PreviewDevicePill(
      icon: DeviceFaultBadge(
        target: DeviceFaultTarget.camera,
        child: RoomKitIcon(
          name: isOn ? RoomKitIconName.cam : RoomKitIconName.camOff,
        ),
      ),
      label: isOn ? l10n.deviceCamClose : l10n.deviceCamOpen,
      menuLabel: l10n.cameraSettings,
      menu: (close) => [
        VideoDeviceMenu(
          onOpenSetting: (_) {
            close();
            onOpenSetting(SettingsTab.videoEffect);
          },
        ),
      ],
      onPressed: () => onChanged(!isOn),
    );
  }
}

class _PreviewDevicePill extends StatefulWidget {
  const _PreviewDevicePill({
    required this.icon,
    required this.label,
    required this.menuLabel,
    required this.menu,
    required this.onPressed,
  });

  final Widget icon;
  final String label;
  final String menuLabel;
  final List<Widget> Function(VoidCallback close) menu;
  final VoidCallback onPressed;

  @override
  State<_PreviewDevicePill> createState() => _PreviewDevicePillState();
}

class _PreviewDevicePillState extends State<_PreviewDevicePill> {
  bool _isHovered = false;
  bool _isMenuOpen = false;

  void _setMenuOpen(bool value) => setState(() => _isMenuOpen = value);

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final divider = colors.borderStrong;
    final isHovered = _isHovered && tokens.supportsHover;

    return RoomKitPopover(
      open: _isMenuOpen,
      onClose: () => _setMenuOpen(false),
      content: widget.menu(() => _setMenuOpen(false)),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.ease,
          height: 52,
          padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
          decoration: BoxDecoration(
            color: isHovered
                ? tokens.skin.preMediaHover
                : tokens.skin.preMediaBackground,
            borderRadius: BorderRadius.circular(tokens.skin.pillRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoomKitTooltip(
                content: _isMenuOpen ? '' : widget.label,
                size: RoomKitTooltipSize.sm,
                placement: RoomKitTooltipPlacement.top,
                child: Semantics(
                  container: true,
                  child: RoomKitPressable(
                    excludeSemantics: false,
                    onPressed: widget.onPressed,
                    semanticsLabel: widget.label,
                    builder: (context, _, _) => SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: IconTheme.merge(
                          data: IconThemeData(
                            size: 20,
                            color: colors.foregroundPrimary,
                          ),
                          child: widget.icon,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 1,
                height: 22,
                child: ColoredBox(
                  color: divider.withValues(alpha: divider.a * 0.5),
                ),
              ),
              Semantics(
                container: true,
                expanded: _isMenuOpen,
                child: RoomKitPressable(
                  excludeSemantics: false,
                  onPressed: () => _setMenuOpen(!_isMenuOpen),
                  semanticsLabel: widget.menuLabel,
                  builder: (context, isCaretHovered, _) => SizedBox(
                    width: 32,
                    height: 44,
                    child: Center(
                      child: RotatedBox(
                        quarterTurns: _isMenuOpen ? 0 : 2,
                        child: RoomKitIcon(
                          name: RoomKitIconName.collapse,
                          size: 9,
                          color: isCaretHovered
                              ? colors.foregroundPrimary
                              : colors.foregroundTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
