import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class AudioSettings extends StatefulWidget {
  const AudioSettings({super.key});

  @override
  State<AudioSettings> createState() => _AudioSettingsState();
}

class _AudioSettingsState extends State<AudioSettings> {
  bool _isSpeakerTesting = false;

  @override
  void initState() {
    super.initState();
    DeviceStore.shared.startMicrophoneTest(200);
  }

  void _toggleSpeakerTest() {
    if (_isSpeakerTesting) {
      DeviceStore.shared.stopSpeakerTest();
    } else {
      DeviceStore.shared.startSpeakerTest(
        'https://web.sdk.qcloud.com/trtc/electron/download/resources/media/TestSpeaker.mp3',
      );
    }
    setState(() => _isSpeakerTesting = !_isSpeakerTesting);
  }

  @override
  void dispose() {
    DeviceStore.shared.stopMicrophoneTest();
    if (_isSpeakerTesting) {
      DeviceStore.shared.stopSpeakerTest();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final device = DeviceStore.shared.state;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupTitle(label: l10n.settingsAudioInput, first: true),
        _SettingsRow(
          title: l10n.settingsMicrophone,
          control: _DeviceSelect(
            devices: device.microphoneList,
            current: device.currentMicrophone,
            placeholder: l10n.settingsMicrophone,
            onSelected: DeviceStore.shared.setCurrentMicrophone,
          ),
        ),
        _SettingsRow(
          title: l10n.settingsMicLevel,
          control: const _MicrophoneLevel(),
        ),
        _GroupTitle(label: l10n.settingsAudioOutput),
        _SettingsRow(
          title: l10n.settingsSpeaker,
          control: _DeviceSelect(
            devices: device.speakerList,
            current: device.currentSpeaker,
            placeholder: l10n.settingsSpeaker,
            onSelected: DeviceStore.shared.setCurrentSpeaker,
          ),
        ),
        _SettingsRow(
          title: l10n.settingsSpeakerTest,
          control: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _SpeakerTestButton(
              playing: _isSpeakerTesting,
              onPressed: _toggleSpeakerTest,
            ),
          ),
        ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.label, this.first = false});

  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final fontSize = tokens.fontSizes.small;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, first ? 0 : 12, 0, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: fontSize * 0.06,
          color: tokens.colors.foregroundTertiary,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.control});

  final String title;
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
              child: Text(
                title,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  color: tokens.colors.foregroundPrimary,
                  decoration: TextDecoration.none,
                ),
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

class _DeviceSelect extends StatelessWidget {
  const _DeviceSelect({
    required this.devices,
    required this.current,
    required this.placeholder,
    required this.onSelected,
  });

  final ValueListenable<List<DeviceInfo>> devices;
  final ValueListenable<DeviceInfo> current;
  final String placeholder;
  final ValueChanged<DeviceInfo> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([devices, current]),
      builder: (context, _) {
        final items = devices.value;
        final currentID = current.value.deviceId;
        final selectedID = items.any((item) => item.deviceId == currentID)
            ? currentID
            : null;
        return RoomKitSelect(
          size: RoomKitSelectSize.sm,
          value: selectedID,
          placeholder: placeholder,
          disabled: items.isEmpty,
          options: [
            for (final item in items)
              RoomKitSelectOption(value: item.deviceId, label: item.deviceName),
          ],
          onChanged: (deviceID) {
            for (final item in items) {
              if (item.deviceId == deviceID) {
                onSelected(item);
                return;
              }
            }
          },
        );
      },
    );
  }
}

class _MicrophoneLevel extends StatelessWidget {
  const _MicrophoneLevel();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final level = DeviceStore.shared.state.microphoneInputLevel;
    return ValueListenableBuilder<int>(
      valueListenable: level,
      builder: (context, value, _) {
        final normalized = value.clamp(0, 100);
        final activeCount = (normalized / 100 * 30).round();
        return Semantics(
          label: AppLocalizations.of(context).settingsMicLevel,
          value: '$normalized%',
          excludeSemantics: true,
          child: SizedBox(
            height: 8,
            child: Row(
              spacing: 3,
              children: [
                for (var index = 0; index < 30; index++)
                  Expanded(
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: index < activeCount
                            ? tokens.colors.success
                            : tokens.colors.backgroundHoverStrong,
                        borderRadius: BorderRadius.circular(tokens.radii.pill),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SpeakerTestButton extends StatelessWidget {
  const _SpeakerTestButton({required this.playing, required this.onPressed});

  final bool playing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final label = playing
        ? l10n.settingsSpeakerTestStop
        : l10n.settingsSpeakerTestStart;
    final foreground = playing
        ? tokens.colors.foregroundOnAccent
        : tokens.colors.foregroundPrimary;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: l10n.settingsSpeakerTest,
      semanticsValue: label,
      builder: (context, isHovered, _) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.ease,
            height: 32,
            constraints: const BoxConstraints(minWidth: 56),
            padding: EdgeInsetsDirectional.only(
              start: playing ? 28 : 14,
              end: 14,
            ),
            decoration: BoxDecoration(
              color: playing
                  ? tokens.colors.accent
                  : isHovered
                  ? tokens.colors.borderStrong
                  : tokens.colors.border,
              borderRadius: BorderRadius.circular(tokens.radii.pill),
            ),
            child: Align(
              alignment: Alignment.center,
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          if (playing)
            PositionedDirectional(
              start: 10,
              child: _PlayingWave(color: foreground),
            ),
        ],
      ),
    );
  }
}

class _PlayingWave extends StatefulWidget {
  const _PlayingWave({required this.color});

  final Color color;

  @override
  State<_PlayingWave> createState() => _PlayingWaveState();
}

class _PlayingWaveState extends State<_PlayingWave>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final value = _controller.value;
        final half = value < 0.5 ? value * 2 : (1 - value) * 2;
        final shift = 1 - 2 * Curves.easeInOut.transform(half);
        return SizedBox(
          width: 13,
          height: 14,
          child: Stack(
            children: [
              for (final (index, offset) in [(0, 0.0), (1, shift), (2, -shift)])
                Positioned(
                  left: index * 5,
                  top: 1 + offset,
                  child: Container(
                    width: 3,
                    height: 12,
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
