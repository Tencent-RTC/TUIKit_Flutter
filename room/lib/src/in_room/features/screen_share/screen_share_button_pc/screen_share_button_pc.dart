import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

import 'share_controller.dart';
import 'share_data_entry_snapshot.dart';
import 'share_picker_dialog.dart';
import 'share_picker_models.dart';
import 'share_picker_source.dart';

class ScreenShareButtonPC extends StatefulWidget {
  const ScreenShareButtonPC({super.key});

  @override
  State<ScreenShareButtonPC> createState() => _ScreenShareButtonPCState();
}

class _ScreenShareButtonPCState extends State<ScreenShareButtonPC> {
  final String _roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
  late final RoomParticipantStore _participantStore =
      RoomParticipantStore.create(_roomID);

  bool _isOpening = false;

  bool get _isShareDisabled {
    if (ShareController.instance.isSharing) {
      return false;
    }
    final isOwnerOnly =
        RoomStore.shared.state.currentRoom.value?.isAllScreenShareDisabled ??
        false;
    final role = _participantStore.state.localParticipant.value?.role;
    return isOwnerOnly && role == ParticipantRole.generalUser;
  }

  bool _otherIsSharing() {
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    if (roomID.isEmpty) {
      return false;
    }
    final sharer = RoomParticipantStore.create(
      roomID,
    ).state.participantWithScreen.value;
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    return sharer != null && sharer.userID != selfID;
  }

  void _blockRemote() {
    RoomKitToast.show(
      context,
      message: AppLocalizations.of(context).screenShareFailureRemoteSharing,
      showIcon: false,
    );
  }

  Future<void> _confirmStop() async {
    final l10n = AppLocalizations.of(context);
    final ok = await RoomKitDialog.show<bool>(
      context,
      title: l10n.screenShareStopTitle,
      body: Text(l10n.screenShareStopMessage),
      confirmText: l10n.screenShareStopConfirm,
      confirmVariant: RoomKitButtonVariant.danger,
      closable: false,
      onConfirm: () => true,
    );
    if (ok == true) {
      await ShareController.instance.stop();
    }
  }

  void _onButton() {
    if (_isShareDisabled) {
      RoomKitToast.show(
        context,
        message: AppLocalizations.of(context).screenShareFailureOwnerAdminOnly,
        type: RoomKitToastType.warning,
      );
      return;
    }
    if (ShareController.instance.isSharing) {
      unawaited(_confirmStop());
      return;
    }
    if (_otherIsSharing()) {
      _blockRemote();
      return;
    }
    unawaited(_openPicker());
  }

  Future<void> _openPicker() async {
    if (_isOpening || _isShareDisabled) {
      return;
    }
    if (_otherIsSharing()) {
      _blockRemote();
      return;
    }
    _isOpening = true;
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    try {
      if (!await RoomKitConfig.canStartShare()) {
        return;
      }
      if (!mounted || _otherIsSharing()) {
        return;
      }
      final data = await SharePickerSource.load(AppLocalizations.of(context));
      if (!mounted) {
        return;
      }
      final result = await SharePickerDialog.show(
        context,
        sources: data.sources,
        apps: data.apps,
        windows: data.windows,
      );
      if (!mounted || result == null) {
        return;
      }
      final source = _sourceOf(result.item);
      if (source == null) {
        return;
      }
      final currentRoomID =
          RoomStore.shared.state.currentRoom.value?.roomID ?? '';
      if (roomID.isEmpty || currentRoomID != roomID) {
        return;
      }
      await ShareController.instance.start(source: source);
    } finally {
      _isOpening = false;
    }
  }

  ShareDataEntrySnapshot? _sourceOf(SharePickerItem item) {
    final parts = item.id.split('-');
    if (parts.length != 2) {
      return null;
    }
    final sourceId = parts.sublist(1).join('-');
    final type = switch (parts[0]) {
      'screen' => ShareSourceTypeFlutter.screen,
      'window' => ShareSourceTypeFlutter.window,
      _ => null,
    };
    if (sourceId.isEmpty || type == null) {
      return null;
    }
    return ShareDataEntrySnapshot(
      sourceId: sourceId,
      type: type,
      sourceName: item.label,
      thumbnailPng: null,
      width: 0,
      height: 0,
      isMainScreen: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).screenShareShare;

    return ListenableBuilder(
      listenable: Listenable.merge([
        ShareController.instance,
        RoomStore.shared.state.currentRoom,
        _participantStore.state.localParticipant,
      ]),
      builder: (context, _) {
        return Opacity(
          opacity: _isShareDisabled
              ? RoomKitTheme.of(context).disabledOpacity
              : 1,
          child: ToolbarButton(
            icon: const RoomKitIcon(name: RoomKitIconName.share),
            label: label,
            active: ShareController.instance.isSharing,
            onPressed: _onButton,
          ),
        );
      },
    );
  }
}
