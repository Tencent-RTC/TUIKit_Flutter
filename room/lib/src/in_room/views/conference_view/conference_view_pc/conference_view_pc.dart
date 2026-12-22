import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/overflow_toolbar/overflow_toolbar.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_side_panel/room_side_panel.dart';
import 'package:tencent_conference_uikit/src/in_room/features/chat/chat_button/chat_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/chat/room_chat_pc/room_chat_pc.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/camera_button/camera_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/mic_button/mic_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_button/participant_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_list.dart';
import 'package:tencent_conference_uikit/src/in_room/features/recording/cloud_recording_button/cloud_recording_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/recording/cloud_recording_status/cloud_recording_status.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/current_room_info/current_room_info.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/local_network_info/local_network_info.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/layout_button/layout_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_pc/screen_share_button_pc.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/language_button/language_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/setting_button/setting_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/settings_dialog_pc.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/theme_button/theme_button.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/room_events.dart';

import 'side_panel_slot.dart';

enum _SidePanelPage { participants, chat }

class ConferenceViewPC extends StatefulWidget {
  const ConferenceViewPC({
    super.key,
    this.onExited,
    this.microphoneOn,
    this.cameraOn,
  });

  final ValueChanged<RoomExitKind>? onExited;
  final bool? microphoneOn;
  final bool? cameraOn;

  @override
  State<ConferenceViewPC> createState() => _ConferenceViewPCState();
}

class _ConferenceViewPCState extends State<ConferenceViewPC>
    with DeviceFaultPage<ConferenceViewPC> {
  final _device = DeviceStore.shared.state;
  final _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  bool _settingsOpen = false;
  SettingsTab _settingsTab = SettingsTab.audio;
  RoomLayoutTemplate _layout = RoomLayoutTemplate.grid;

  RoomLayoutTemplate? _layoutBeforeShare;
  final List<_SidePanelPage> _openedPanels = [];
  _SidePanelPage? _activePanel;
  late final ValueListenable<RoomParticipant?> _screenParticipant;
  late bool _hadScreenParticipant;
  late final ValueListenable<bool> _canRecord = CloudRecordingButton.canRecord(
    RoomStore.shared.state.currentRoom.value?.roomID ?? '',
  );

  @override
  void initState() {
    super.initState();
    RoomKitConfig.applyDefaultMirror();
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    _screenParticipant = RoomParticipantStore.create(
      roomID,
    ).state.participantWithScreen;
    _hadScreenParticipant = _screenParticipant.value != null;
    if (_hadScreenParticipant) {
      _layoutBeforeShare = _layout;
      _layout = RoomLayoutTemplate.sidebar;
    }
    _screenParticipant.addListener(_onScreenParticipantChanged);
    _device.microphoneLastError.addListener(_onMicrophoneError);
    _device.cameraLastError.addListener(_onCameraError);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_applyDevices());
      }
    });
  }

  @override
  void dispose() {
    _device.microphoneLastError.removeListener(_onMicrophoneError);
    _device.cameraLastError.removeListener(_onCameraError);
    _screenParticipant.removeListener(_onScreenParticipantChanged);
    super.dispose();
  }

  bool get _isCurrentRoom =>
      mounted &&
      _roomID.isNotEmpty &&
      RoomStore.shared.state.currentRoom.value?.roomID == _roomID;

  bool _isDeviceBlocked(DeviceFaultTarget target) {
    final room = RoomStore.shared.state.currentRoom.value;
    final role = RoomParticipantStore.create(
      _roomID,
    ).state.localParticipant.value?.role;
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    return room != null &&
        selfID != room.roomOwner.userID &&
        role != ParticipantRole.owner &&
        role != ParticipantRole.admin &&
        (target == DeviceFaultTarget.camera
            ? room.isAllCameraDisabled
            : room.isAllMicrophoneDisabled);
  }

  Future<void> _applyDevices() async {
    if (!_isCurrentRoom) {
      return;
    }
    final participant = RoomParticipantStore.create(_roomID);
    if (widget.microphoneOn != null) {
      if (widget.microphoneOn! &&
          !_isDeviceBlocked(DeviceFaultTarget.microphone)) {
        await _openDevice(DeviceFaultTarget.microphone);
      } else {
        participant.muteMicrophone();
        DeviceStore.shared.closeLocalMicrophone();
      }
    }
    if (!_isCurrentRoom) {
      return;
    }
    if (widget.cameraOn != null) {
      if (widget.cameraOn! && !_isDeviceBlocked(DeviceFaultTarget.camera)) {
        await _openDevice(DeviceFaultTarget.camera);
      } else {
        DeviceStore.shared.closeLocalCamera();
      }
    }
  }

  Future<void> _openDevice(DeviceFaultTarget target) async {
    if (!_isCurrentRoom) {
      return;
    }
    final isCamera = target == DeviceFaultTarget.camera;
    if (_isDeviceBlocked(target)) {
      final l10n = AppLocalizations.of(context);
      RoomKitToast.show(
        context,
        message: isCamera
            ? l10n.deviceAllCamDisabled
            : l10n.deviceAllMicDisabled,
        type: RoomKitToastType.warning,
      );
      return;
    }
    final opened = isCamera
        ? await DeviceStore.shared.openLocalCamera(_device.isFrontCamera.value)
        : await DeviceStore.shared.openLocalMicrophone();
    if (!mounted || !_isCurrentRoom) {
      return;
    }
    if (!opened.isSuccess) {
      DeviceFault.handleOpenFailure(
        context,
        opened,
        retry: () => _openDevice(target),
      );
    } else if (!isCamera) {
      final unmuted = await RoomParticipantStore.create(
        _roomID,
      ).unmuteMicrophone();
      if (mounted && _isCurrentRoom && !unmuted.isSuccess) {
        RoomError.showToast(context, unmuted);
      }
    }
  }

  void _onMicrophoneError() => DeviceFault.handleDeviceError(
    context,
    DeviceFaultTarget.microphone,
    _device.microphoneLastError.value,
    retry: () => _openDevice(DeviceFaultTarget.microphone),
  );

  void _onCameraError() => DeviceFault.handleDeviceError(
    context,
    DeviceFaultTarget.camera,
    _device.cameraLastError.value,
    retry: () => _openDevice(DeviceFaultTarget.camera),
  );

  void _onScreenParticipantChanged() {
    final hasScreenParticipant = _screenParticipant.value != null;
    if (hasScreenParticipant == _hadScreenParticipant) {
      return;
    }
    _hadScreenParticipant = hasScreenParticipant;
    if (hasScreenParticipant) {
      if (_layout == RoomLayoutTemplate.grid) {
        setState(() {
          _layoutBeforeShare = _layout;
          _layout = RoomLayoutTemplate.sidebar;
        });
      }
      return;
    }
    final layoutBeforeShare = _layoutBeforeShare;
    _layoutBeforeShare = null;
    if (layoutBeforeShare != null) {
      setState(() => _layout = layoutBeforeShare);
    }
  }

  void _changeLayout(RoomLayoutTemplate layout) {
    if (layout == _layout) {
      return;
    }
    setState(() {
      _layout = layout;
      _layoutBeforeShare = null;
    });
  }

  void _openSettings(SettingsTab tab) {
    setState(() {
      _settingsTab = tab;
      _settingsOpen = true;
    });
  }

  void _togglePanel(_SidePanelPage panel) {
    if (_activePanel == panel) {
      _closePanel(panel);
      return;
    }
    setState(() {
      if (!_openedPanels.contains(panel)) {
        _openedPanels.add(panel);
      }
      _activePanel = panel;
    });
  }

  void _selectPanel(String id) {
    final panel = _SidePanelPage.values.where((item) => item.name == id).first;
    if (!_openedPanels.contains(panel) || panel == _activePanel) {
      return;
    }
    setState(() => _activePanel = panel);
  }

  void _closePanelById(String id) {
    final panel = _SidePanelPage.values.where((item) => item.name == id).first;
    _closePanel(panel);
  }

  void _closePanel(_SidePanelPage panel) {
    if (!_openedPanels.contains(panel)) {
      return;
    }
    setState(() {
      _openedPanels.remove(panel);
      if (_activePanel == panel) {
        _activePanel = _openedPanels.isEmpty ? null : _openedPanels.last;
      }
    });
  }

  void _closeAllPanels() {
    if (_openedPanels.isEmpty) {
      return;
    }
    setState(() {
      _openedPanels.clear();
      _activePanel = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final skin = tokens.skin;
    final l10n = AppLocalizations.of(context);

    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(layout: _layout, onLayoutChanged: _changeLayout),
        Expanded(
          child: Padding(
            padding: skin.bodyPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: skin.stagePadding,
                    decoration: BoxDecoration(
                      color: skin.stageBackground,
                      borderRadius: BorderRadius.circular(skin.stageRadius),
                      border: Border.fromBorderSide(skin.stageBorder),
                      boxShadow: skin.stageShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: skin.stageInnerGap,
                      children: [
                        Expanded(
                          child: RoomKitToastStage(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                RoomView(layout: _layout),
                                const RoomEvents(),
                              ],
                            ),
                          ),
                        ),
                        _Toolbar(
                          canRecord: _canRecord,
                          participantsPanelOpen: _openedPanels.contains(
                            _SidePanelPage.participants,
                          ),
                          chatPanelOpen: _openedPanels.contains(
                            _SidePanelPage.chat,
                          ),
                          isChatActive: _activePanel == _SidePanelPage.chat,
                          onTogglePanel: _togglePanel,
                          onOpenSetting: _openSettings,
                          onExited: widget.onExited,
                        ),
                      ],
                    ),
                  ),
                ),
                ValueListenableBuilder<RoomInfo?>(
                  valueListenable: RoomStore.shared.state.currentRoom,
                  builder: (context, room, _) {
                    final participantCount = room?.participantCount ?? 0;
                    return SidePanelSlot(
                      open: _openedPanels.isNotEmpty,
                      child: RoomSidePanel(
                        tabs: [
                          RoomSidePanelTab(
                            id: _SidePanelPage.chat.name,
                            label: l10n.roomChatPanel,
                            icon: RoomKitIconName.chat,
                            content: RoomChatPC(
                              isActive: _activePanel == _SidePanelPage.chat,
                            ),
                          ),
                          RoomSidePanelTab(
                            id: _SidePanelPage.participants.name,
                            label: l10n.participantsPanelCount(
                              participantCount > 99
                                  ? '99+'
                                  : '$participantCount',
                            ),
                            icon: RoomKitIconName.members,
                            content: const ParticipantList(),
                          ),
                        ],
                        openedIds: [
                          for (final panel in _openedPanels) panel.name,
                        ],
                        activeId: _activePanel?.name,
                        onSelect: _selectPanel,
                        onClose: _closePanelById,
                        onCloseAll: _closeAllPanels,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Material(
      type: MaterialType.transparency,
      child: ColoredBox(
        color: skin.meetingBackground,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: skin.meetingBackgroundGradient,
                ),
                child: tokens.reduceMotion
                    ? page
                    : TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 500),
                        curve: const Cubic(0.16, 1, 0.3, 1),
                        builder: (context, t, child) => Opacity(
                          opacity: t.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: 0.98 + 0.02 * t,
                            child: child,
                          ),
                        ),
                        child: page,
                      ),
              ),
            ),
            SettingsDialogPC(
              open: _settingsOpen,
              activeTab: _settingsTab,
              onSelect: (tab) => setState(() => _settingsTab = tab),
              onClose: () => setState(() => _settingsOpen = false),
            ),
            deviceFaultOverlay,
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.layout, required this.onLayoutChanged});

  final RoomLayoutTemplate layout;
  final ValueChanged<RoomLayoutTemplate> onLayoutChanged;

  @override
  Widget build(BuildContext context) {
    final skin = RoomKitTheme.of(context).skin;

    return Container(
      height: skin.topbarHeight,
      padding: skin.topbarPadding,
      decoration: BoxDecoration(
        color: skin.topbarBackground,
        border: Border(bottom: skin.topbarBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: skin.topbarLeftGap,
              children: const [
                Flexible(child: CurrentRoomInfo()),
                LocalNetworkInfo(),
                CloudRecordingStatus(),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: skin.topbarRightGap,
            children: [
              LayoutButton(layoutTemplate: layout, onChanged: onLayoutChanged),
              const LanguageButton(compact: true),
              const ThemeButton(compact: true),
              const _UserChip(),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserChip extends StatefulWidget {
  const _UserChip();

  @override
  State<_UserChip> createState() => _UserChipState();
}

class _UserChipState extends State<_UserChip> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final skin = tokens.skin;

    return ListenableBuilder(
      listenable: LoginStore.shared,
      builder: (context, _) {
        final user = LoginStore.shared.loginState.loginUserInfo;
        final nickname = user?.nickname ?? '';
        final name = nickname.isNotEmpty ? nickname : (user?.userID ?? '');

        return MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.ease,
            height: skin.topbarItemHeight,
            constraints: const BoxConstraints(maxWidth: 220),
            padding: const EdgeInsets.fromLTRB(2, 0, 8, 0),
            decoration: BoxDecoration(
              color: _isHovered && tokens.supportsHover
                  ? skin.topbarItemHover
                  : skin.topbarItemHover.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(skin.controlRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                RoomKitAvatar(src: user?.avatarURL, alt: name, size: 22),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: tokens.fontSizes.small,
                      fontWeight: FontWeight.w500,
                      color: tokens.colors.foregroundPrimary,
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

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.canRecord,
    required this.participantsPanelOpen,
    required this.chatPanelOpen,
    required this.isChatActive,
    required this.onTogglePanel,
    required this.onOpenSetting,
    required this.onExited,
  });

  final ValueListenable<bool> canRecord;
  final bool participantsPanelOpen;
  final bool chatPanelOpen;
  final bool isChatActive;
  final ValueChanged<_SidePanelPage> onTogglePanel;
  final ValueChanged<SettingsTab> onOpenSetting;
  final ValueChanged<RoomExitKind>? onExited;

  @override
  Widget build(BuildContext context) {
    final skin = RoomKitTheme.of(context).skin;

    return Container(
      height: skin.toolbarHeight,
      padding: skin.toolbarPadding,
      decoration: BoxDecoration(
        color: skin.toolbarBackground,
        border: Border(top: skin.toolbarBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: skin.toolbarGap,
        children: [
          const MicButton(),
          CameraButton(onOpenSetting: onOpenSetting),
          Flexible(
            child: ValueListenableBuilder<bool>(
              valueListenable: canRecord,
              builder: (context, canRecord, _) => OverflowToolbar(
                children: [
                  ParticipantButton(
                    active: participantsPanelOpen,
                    onPressed: () => onTogglePanel(_SidePanelPage.participants),
                  ),
                  ChatButton(
                    active: chatPanelOpen,
                    isChatActive: isChatActive,
                    onPressed: () => onTogglePanel(_SidePanelPage.chat),
                  ),
                  const ScreenShareButtonPC(),
                  if (canRecord) const CloudRecordingButton(),
                  SettingButton(
                    onPressed: () => onOpenSetting(SettingsTab.audio),
                  ),
                ],
              ),
            ),
          ),
          LeaveRoomButton(onExited: onExited),
        ],
      ),
    );
  }
}
