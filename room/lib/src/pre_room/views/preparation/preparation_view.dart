import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/join_card.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/local_preview.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/preparation/preconference_top_bar.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/schedule_view/schedule_view.dart';

enum _LayoutTier { regular, narrow }

class PreparationView extends StatefulWidget {
  const PreparationView({
    super.key,
    required this.busy,
    required this.microphoneOn,
    required this.cameraOn,
    required this.previewTestsActive,
    required this.onMicrophoneChanged,
    required this.onCameraChanged,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
    required this.onLogout,
  });

  final bool busy;
  final bool microphoneOn;
  final bool cameraOn;
  final bool previewTestsActive;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onCameraChanged;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;
  final VoidCallback onLogout;

  @override
  State<PreparationView> createState() => _PreparationViewState();
}

class _PreparationViewState extends State<PreparationView>
    with DeviceFaultPage<PreparationView> {
  bool _settingsOpen = false;
  bool _mainPreviewReady = true;
  SettingsTab _settingsTab = SettingsTab.audio;
  final _device = DeviceStore.shared.state;

  @override
  void initState() {
    super.initState();
    _device.microphoneLastError.addListener(_onMicrophoneError);
    _device.cameraLastError.addListener(_onCameraError);
  }

  @override
  void dispose() {
    _device.microphoneLastError.removeListener(_onMicrophoneError);
    _device.cameraLastError.removeListener(_onCameraError);
    super.dispose();
  }

  void _onMicrophoneError() => _onDeviceError(
    DeviceFaultTarget.microphone,
    _device.microphoneLastError.value,
  );

  void _onCameraError() =>
      _onDeviceError(DeviceFaultTarget.camera, _device.cameraLastError.value);

  void _onDeviceError(DeviceFaultTarget target, DeviceError error) {
    if (!mounted || widget.busy || error == DeviceError.noError) {
      return;
    }
    _setPreviewDevice(target, false);
    DeviceFault.handleDeviceError(
      context,
      target,
      error,
      retry: () async {
        if (mounted) {
          _setPreviewDevice(target, true);
        }
      },
    );
  }

  void _setPreviewDevice(DeviceFaultTarget target, bool on) {
    if (on && DeviceFault.showNoDeviceIfMissing(context, target)) {
      return;
    }
    if (target == DeviceFaultTarget.camera) {
      widget.onCameraChanged(on);
    } else {
      widget.onMicrophoneChanged(on);
    }
  }

  void _openSettings(SettingsTab tab) {
    setState(() {
      _settingsTab = tab;
      _mainPreviewReady = false;
      _settingsOpen = true;
    });
  }

  void _closeSettings() {
    setState(() => _settingsOpen = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_settingsOpen) {
        setState(() => _mainPreviewReady = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final tier = width > 900 ? _LayoutTier.regular : _LayoutTier.narrow;

    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: tokens.colors.foregroundPrimary,
          decoration: TextDecoration.none,
        ),
        child: ColoredBox(
          color: tokens.isLight
              ? const Color(0xFFF5F4F5)
              : const Color(0xFF0A0A0A),
          child: Stack(
            children: [
              ListenableBuilder(
                listenable: LoginStore.shared,
                builder: (context, _) {
                  final user = LoginStore.shared.loginState.loginUserInfo;
                  final nickname = user?.nickname?.trim() ?? '';
                  final userName = nickname.isNotEmpty
                      ? nickname
                      : user?.userID ?? '';
                  return Column(
                    children: [
                      PreconferenceTopBar(
                        userName: userName,
                        avatarURL: user?.avatarURL,
                        onLogout: widget.onLogout,
                      ),
                      Expanded(
                        child: _MainArea(
                          tier: tier,
                          userName: userName,
                          avatarURL: user?.avatarURL,
                          busy: widget.busy,
                          microphoneOn: widget.microphoneOn,
                          cameraOn: widget.cameraOn,
                          previewTestsActive:
                              widget.previewTestsActive &&
                              !_settingsOpen &&
                              _mainPreviewReady,
                          onMicrophoneChanged: (on) => _setPreviewDevice(
                            DeviceFaultTarget.microphone,
                            on,
                          ),
                          onCameraChanged: (on) =>
                              _setPreviewDevice(DeviceFaultTarget.camera, on),
                          onCreate: widget.onCreate,
                          onSchedule: widget.onSchedule,
                          onJoin: widget.onJoin,
                          onOpenSetting: _openSettings,
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (widget.busy) const Positioned.fill(child: _JoinLoading()),
              SettingsDialogPC(
                open: _settingsOpen,
                activeTab: _settingsTab,
                onSelect: (tab) => setState(() => _settingsTab = tab),
                onClose: _closeSettings,
              ),
              deviceFaultOverlay,
            ],
          ),
        ),
      ),
    );
  }
}

class _MainArea extends StatelessWidget {
  const _MainArea({
    required this.tier,
    required this.userName,
    required this.avatarURL,
    required this.busy,
    required this.microphoneOn,
    required this.cameraOn,
    required this.previewTestsActive,
    required this.onMicrophoneChanged,
    required this.onCameraChanged,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
    required this.onOpenSetting,
  });

  final _LayoutTier tier;
  final String userName;
  final String? avatarURL;
  final bool busy;
  final bool microphoneOn;
  final bool cameraOn;
  final bool previewTestsActive;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onCameraChanged;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;
  final ValueChanged<SettingsTab> onOpenSetting;

  @override
  Widget build(BuildContext context) {
    final preview = LocalPreView(
      userName: userName,
      avatarURL: avatarURL,
      fillHeight: tier == _LayoutTier.regular,
      microphoneOn: microphoneOn,
      cameraOn: cameraOn,
      previewTestsActive: previewTestsActive,
      onMicrophoneChanged: onMicrophoneChanged,
      onCameraChanged: onCameraChanged,
      onOpenSetting: onOpenSetting,
    );
    final joinSide = _JoinSide(
      busy: busy,
      fillHeight: tier == _LayoutTier.regular,
      onCreate: onCreate,
      onSchedule: onSchedule,
      onJoin: onJoin,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (tier == _LayoutTier.narrow) {
          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 24,
                children: [preview, joinSide],
              ),
            ),
          );
        }

        final fullWidth = math.max(0.0, constraints.maxWidth - 48);
        final fullHeight = math.max(0.0, constraints.maxHeight - 48);
        final wideWidth = fullWidth * 0.75;
        final gridWidth = wideWidth > 1102
            ? wideWidth
            : math.min(fullWidth, 1102.0);
        final gridHeight = math.max(fullHeight * 0.95, 560.0);
        final columns = _gridColumns(gridWidth - 24);
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: fullHeight),
              child: Center(
                child: SizedBox(
                  width: gridWidth,
                  height: gridHeight,
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    maxWidth: double.infinity,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [
                        SizedBox(width: columns.left, child: preview),
                        SizedBox(width: columns.right, child: joinSide),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static ({double left, double right}) _gridColumns(double available) {
    const leftFr = 1.0;
    const rightFr = 0.9;
    const rightMin = 320.0;
    final right = math.max(rightMin, available * rightFr / (leftFr + rightFr));
    return (left: math.max(0.0, available - right), right: right);
  }
}

class _JoinSide extends StatelessWidget {
  const _JoinSide({
    required this.busy,
    required this.fillHeight,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
  });

  final bool busy;
  final bool fillHeight;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    final joinCard = JoinCard(
      busy: busy,
      onCreate: onCreate,
      onSchedule: onSchedule,
      onJoin: onJoin,
    );
    if (!fillHeight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          joinCard,
          SizedBox(height: 400, child: ScheduleView(onJoin: onJoin)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        joinCard,
        Expanded(child: ScheduleView(onJoin: onJoin)),
      ],
    );
  }
}

class _JoinLoading extends StatelessWidget {
  const _JoinLoading();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return AbsorbPointer(
      child: ColoredBox(
        color: tokens.colors.backgroundOverlay,
        child: Center(
          child: RoomKitLoading(
            variant: RoomKitLoadingVariant.card,
            tip: AppLocalizations.of(context).roomEntryJoining,
          ),
        ),
      ),
    );
  }
}
