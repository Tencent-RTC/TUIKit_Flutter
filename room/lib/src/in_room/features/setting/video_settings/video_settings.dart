import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class VideoSettings extends StatelessWidget {
  const VideoSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CameraSettingsPreview(),
        _SettingsRow(
          title: l10n.settingsCamera,
          control: const _CameraSelect(),
        ),
        _SettingsRow(
          title: l10n.settingsResolution,
          description: l10n.settingsResolutionDesc,
          control: const _QualitySelect(),
        ),
        _SettingsRow(
          title: l10n.settingsMirror,
          description: l10n.settingsMirrorDesc,
          control: const Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _MirrorControl(),
          ),
        ),
      ],
    );
  }
}

class CameraSettingsPreview extends StatefulWidget {
  const CameraSettingsPreview({super.key});

  @override
  State<CameraSettingsPreview> createState() => _CameraPreviewState();
}

class _CameraPreviewState extends State<CameraSettingsPreview> {
  bool _isLoading = true;
  bool _isPreviewing = false;
  bool _testRequested = false;
  int _previewGeneration = 0;

  Future<void> _startPreview(int viewPointer) async {
    final generation = ++_previewGeneration;
    _testRequested = true;
    final result = await DeviceStore.shared.startCameraTest(viewPointer);
    if (!mounted || generation != _previewGeneration) {
      return;
    }
    setState(() {
      _isLoading = false;
      _isPreviewing = result.isSuccess;
    });
    if (!result.isSuccess) {
      _stopPreview();
    }
  }

  void _stopPreview() {
    _previewGeneration += 1;
    if (_testRequested) {
      DeviceStore.shared.stopCameraTest();
      _testRequested = false;
    }
  }

  @override
  void dispose() {
    _stopPreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
          child: ColoredBox(
            color: tokens.skin.videoBackground,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraView(
                  onViewCreated: (pointer) => unawaited(_startPreview(pointer)),
                  onViewDisposed: (_) => _stopPreview(),
                ),
                if (_isLoading)
                  const Center(child: RoomKitLoading(size: 24))
                else if (!_isPreviewing)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        AppLocalizations.of(
                          context,
                        ).settingsCameraPreviewUnavailable,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.medium,
                          fontWeight: FontWeight.w600,
                          color: tokens.colors.foregroundOnAccent,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.title,
    this.description,
    required this.control,
  });

  final String title;
  final String? description;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: tokens.fontSizes.medium,
                      color: tokens.colors.foregroundPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  if (description case final description?)
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.small,
                        height: 1.4,
                        color: tokens.colors.foregroundTertiary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 120, maxWidth: 240),
                child: SizedBox(width: double.infinity, child: control),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraSelect extends StatelessWidget {
  const _CameraSelect();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final device = DeviceStore.shared.state;
    return ListenableBuilder(
      listenable: Listenable.merge([device.cameraList, device.currentCamera]),
      builder: (context, _) {
        final cameras = device.cameraList.value;
        final currentID = device.currentCamera.value.deviceId;
        final selectedID = cameras.any((item) => item.deviceId == currentID)
            ? currentID
            : null;
        return RoomKitSelect(
          size: RoomKitSelectSize.sm,
          value: selectedID,
          placeholder: l10n.settingsCamera,
          disabled: cameras.isEmpty,
          options: [
            for (final camera in cameras)
              RoomKitSelectOption(
                value: camera.deviceId,
                label: camera.deviceName,
              ),
          ],
          onChanged: (cameraID) {
            for (final camera in cameras) {
              if (camera.deviceId == cameraID) {
                DeviceStore.shared.setCurrentCamera(camera);
                return;
              }
            }
          },
        );
      },
    );
  }
}

class _QualitySelect extends StatelessWidget {
  const _QualitySelect();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quality = DeviceStore.shared.state.localVideoQuality;
    final options = [
      (value: VideoQuality.quality1080P, label: l10n.settingsQuality1080P),
      (value: VideoQuality.quality720P, label: l10n.settingsQuality720P),
      (value: VideoQuality.quality540P, label: l10n.settingsQuality540P),
      (value: VideoQuality.quality360P, label: l10n.settingsQuality360P),
    ];
    return ValueListenableBuilder<VideoQuality>(
      valueListenable: quality,
      builder: (context, current, _) {
        return RoomKitSelect(
          size: RoomKitSelectSize.sm,
          value: current.name,
          options: [
            for (final option in options)
              RoomKitSelectOption(
                value: option.value.name,
                label: option.label,
              ),
          ],
          onChanged: (value) {
            for (final option in options) {
              if (option.value.name == value) {
                DeviceStore.shared.updateVideoQuality(
                  option.value,
                  orientation: VideoOrientation.landscape,
                );
                return;
              }
            }
          },
        );
      },
    );
  }
}

class _MirrorControl extends StatelessWidget {
  const _MirrorControl();

  @override
  Widget build(BuildContext context) {
    final device = DeviceStore.shared.state;
    return ListenableBuilder(
      listenable: Listenable.merge([
        device.localMirrorType,
        device.isFrontCamera,
      ]),
      builder: (context, _) {
        final mirrored = switch (device.localMirrorType.value) {
          MirrorType.enable => true,
          MirrorType.disable => false,
          MirrorType.auto =>
            RoomKitTheme.of(context).isMobile && device.isFrontCamera.value,
        };
        return RoomKitSwitch(
          checked: mirrored,
          semanticsLabel: AppLocalizations.of(context).settingsMirror,
          onChanged: (value) => DeviceStore.shared.switchMirror(
            value ? MirrorType.enable : MirrorType.disable,
          ),
        );
      },
    );
  }
}
