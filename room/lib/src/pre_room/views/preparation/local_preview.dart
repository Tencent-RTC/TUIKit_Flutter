import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/preview_device_controls.dart';

/// Local camera preview with the microphone and camera switches.
///
/// Covers the pre-room device check: the local preview, the microphone and
/// camera toggles, and the video settings entry. It reads `DeviceStore` and
/// starts the camera test itself, so show it only while the account is logged
/// in.
///
/// ```dart
/// LocalPreView(
///   userName: 'Alice',
///   onMicrophoneChanged: (on) {},
///   onCameraChanged: (on) {},
/// )
/// ```
class LocalPreView extends StatefulWidget {
  const LocalPreView({
    super.key,
    this.userName = '',
    this.avatarURL,
    this.fillHeight = false,
    this.microphoneOn = true,
    this.cameraOn = true,
    this.previewTestsActive = true,
    this.onMicrophoneChanged,
    this.onCameraChanged,
    this.onOpenSetting,
  });

  /// The display name shown when the camera is off.
  final String userName;

  /// The avatar URL shown when the camera is off.
  final String? avatarURL;

  /// Whether the preview fills the available height. Defaults to a fixed
  /// height card.
  final bool fillHeight;

  /// Whether the microphone starts enabled.
  final bool microphoneOn;

  /// Whether the camera starts enabled.
  final bool cameraOn;

  /// Whether the camera and microphone tests run. Turn it off while another
  /// view (for example the settings dialog) uses the devices.
  final bool previewTestsActive;

  /// Called when the user switches the microphone.
  final ValueChanged<bool>? onMicrophoneChanged;

  /// Called when the user switches the camera.
  final ValueChanged<bool>? onCameraChanged;

  /// Opens the settings dialog. When null, the widget shows its own dialog.
  final ValueChanged<SettingsTab>? onOpenSetting;

  @override
  State<LocalPreView> createState() => _LocalPreViewState();
}

class _LocalPreViewState extends State<LocalPreView> {
  late bool _microphoneOn = widget.microphoneOn;
  late bool _cameraOn = widget.cameraOn;
  bool _settingsOpen = false;
  bool _mainPreviewReady = true;

  @override
  void initState() {
    super.initState();
    RoomKitConfig.applyDefaultMirror();
  }

  @override
  void didUpdateWidget(LocalPreView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.microphoneOn != widget.microphoneOn) {
      _microphoneOn = widget.microphoneOn;
    }
    if (oldWidget.cameraOn != widget.cameraOn) {
      _cameraOn = widget.cameraOn;
    }
  }

  void _setMicrophone(bool on) {
    setState(() => _microphoneOn = on);
    widget.onMicrophoneChanged?.call(on);
  }

  void _setCamera(bool on) {
    setState(() => _cameraOn = on);
    widget.onCameraChanged?.call(on);
  }

  void _openSetting(SettingsTab tab) {
    final onOpenSetting = widget.onOpenSetting;
    if (onOpenSetting != null) {
      onOpenSetting(tab);
      return;
    }
    if (_settingsOpen) {
      return;
    }
    setState(() {
      _mainPreviewReady = false;
      _settingsOpen = true;
    });
    unawaited(_showSettingsDialog(tab));
  }

  Future<void> _showSettingsDialog(SettingsTab initialTab) async {
    var activeTab = initialTab;
    try {
      await showGeneralDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: Duration.zero,
        pageBuilder: (dialogContext, _, _) => StatefulBuilder(
          builder: (context, setDialogState) => RoomKitThemeBinding(
            child: SettingsDialogPC(
              open: true,
              activeTab: activeTab,
              onSelect: (tab) => setDialogState(() => activeTab = tab),
              onClose: () {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _settingsOpen = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_settingsOpen) {
            setState(() => _mainPreviewReady = true);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoomKitThemeBinding(
      child: Builder(builder: _buildPreview),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final previewTestsActive =
        widget.previewTestsActive && !_settingsOpen && _mainPreviewReady;
    final controls = Padding(
      padding: const EdgeInsets.all(4),
      child: PreviewDeviceControls(
        microphoneOn: _microphoneOn,
        cameraOn: _cameraOn,
        testsActive: previewTestsActive,
        onMicrophoneChanged: _setMicrophone,
        onCameraChanged: _setCamera,
        onOpenSetting: _openSetting,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.colors.backgroundSurface,
        borderRadius: BorderRadius.circular(
          tokens.product == RoomKitProduct.meeting
              ? 8
              : tokens.radii.extraLarge,
        ),
      ),
      child: widget.fillHeight
          ? LayoutBuilder(
              builder: (context, constraints) {
                final height = math.max(constraints.maxHeight, 356.0);
                return OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: height,
                  maxHeight: height,
                  child: Column(
                    spacing: 20,
                    children: [
                      Expanded(
                        child: _VideoPreview(
                          userName: widget.userName,
                          avatarURL: widget.avatarURL,
                          cameraOn: _cameraOn,
                          previewActive: previewTestsActive,
                          onOpenSetting: _openSetting,
                        ),
                      ),
                      controls,
                    ],
                  ),
                );
              },
            )
          : Column(
              spacing: 20,
              children: [
                SizedBox(
                  height: 280,
                  child: _VideoPreview(
                    userName: widget.userName,
                    avatarURL: widget.avatarURL,
                    cameraOn: _cameraOn,
                    previewActive: previewTestsActive,
                    onOpenSetting: _openSetting,
                  ),
                ),
                controls,
              ],
            ),
    );
  }
}

class _VideoPreview extends StatelessWidget {
  const _VideoPreview({
    required this.userName,
    required this.avatarURL,
    required this.cameraOn,
    required this.previewActive,
    required this.onOpenSetting,
  });

  final String userName;
  final String? avatarURL;
  final bool cameraOn;
  final bool previewActive;
  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cameraOn
            ? tokens.skin.videoBackground
            : tokens.colors.backgroundSurface,
        border: Border.all(color: tokens.colors.border),
        borderRadius: BorderRadius.circular(tokens.radii.large),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final nameMaxWidth = constraints.maxWidth.isFinite
              ? math.max(0.0, constraints.maxWidth * 0.5 - 28)
              : 0.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (cameraOn && previewActive)
                const _LocalCameraView()
              else
                Center(
                  child: _CameraOffPlaceholder(
                    userName: userName,
                    avatarURL: avatarURL,
                  ),
                ),
              PositionedDirectional(
                start: 14,
                bottom: 14,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: nameMaxWidth),
                  child: _NameTag(name: userName),
                ),
              ),
              PositionedDirectional(
                end: 14,
                bottom: 14,
                child: _EffectsButton(onOpenSetting: onOpenSetting),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LocalCameraView extends StatelessWidget {
  const _LocalCameraView();

  @override
  Widget build(BuildContext context) {
    return CameraView(
      onViewCreated: (viewPtr) => DeviceStore.shared.startCameraTest(viewPtr),
      onViewDisposed: (_) => DeviceStore.shared.stopCameraTest(),
    );
  }
}

class _CameraOffPlaceholder extends StatelessWidget {
  const _CameraOffPlaceholder({
    required this.userName,
    required this.avatarURL,
  });

  final String userName;
  final String? avatarURL;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 20,
      children: [
        SizedBox.square(
          dimension: 96,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _ring(colors, 28, 0.25),
              _ring(colors, 14, 0.5),
              RoomKitAvatar(src: avatarURL, alt: userName, size: 96),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                userName,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  fontWeight: FontWeight.w500,
                  letterSpacing: tokens.fontSizes.large * -0.005,
                  color: colors.foregroundPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: colors.backgroundHover,
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(tokens.radii.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Opacity(
                    opacity: 0.7,
                    child: RoomKitIcon(
                      name: RoomKitIconName.camOff,
                      size: 11,
                      color: colors.foregroundSecondary,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).preRoomCameraOff,
                    style: TextStyle(
                      fontSize: tokens.fontSizes.small,
                      fontWeight: FontWeight.w500,
                      color: colors.foregroundSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static Widget _ring(RoomKitColorTokens colors, double inset, double opacity) {
    return Positioned(
      left: -inset,
      top: -inset,
      right: -inset,
      bottom: -inset,
      child: Opacity(
        opacity: opacity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.border),
          ),
        ),
      ),
    );
  }
}

class _MediaPill extends StatelessWidget {
  const _MediaPill({
    required this.padding,
    required this.child,
    this.isHovered = false,
  });

  final EdgeInsets padding;
  final Widget child;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final radius = BorderRadius.circular(tokens.radii.pill);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isHovered
                ? tokens.colors.backgroundOnMediaStrong
                : const Color.fromRGBO(0, 0, 0, 0.55),
            borderRadius: radius,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _NameTag extends StatelessWidget {
  const _NameTag({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return _MediaPill(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Text(
        name,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: tokens.fontSizes.small,
          fontWeight: FontWeight.w500,
          color: tokens.colors.foregroundOnAccent,
        ),
      ),
    );
  }
}

class _EffectsButton extends StatelessWidget {
  const _EffectsButton({required this.onOpenSetting});

  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final label = AppLocalizations.of(context).settingsTabVideoEffect;
    return RoomKitPressable(
      excludeSemantics: false,
      onPressed: () => onOpenSetting(SettingsTab.videoEffect),
      semanticsLabel: label,
      builder: (context, isHovered, _) => _MediaPill(
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        isHovered: isHovered,
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              RoomKitIcon(
                name: RoomKitIconName.photo,
                size: 12,
                color: tokens.colors.foregroundOnAccent,
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w500,
                  color: tokens.colors.foregroundOnAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
