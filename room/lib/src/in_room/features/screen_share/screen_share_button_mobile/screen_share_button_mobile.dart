import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_ios_launcher/screen_share_ios_launcher.dart';

class ScreenShareButtonMobile extends StatelessWidget {
  const ScreenShareButtonMobile({super.key});

  void _requestStart(BuildContext context) {
    unawaited(_startFlow(context));
  }

  Future<void> _startFlow(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final room = RoomStore.shared.state.currentRoom.value;
    final participantState = RoomParticipantStore.create(
      room?.roomID ?? '',
    ).state;
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    final sharer = participantState.participantWithScreen.value;
    final isOtherSharing = sharer != null && sharer.userID != selfID;
    final selfRole = participantState.localParticipant.value?.role;
    final isOwnerOrAdmin =
        selfRole == ParticipantRole.owner || selfRole == ParticipantRole.admin;
    final isShareDisabledForSelf =
        room?.isAllScreenShareDisabled == true && !isOwnerOrAdmin;

    if (isShareDisabledForSelf || isOtherSharing) {
      RoomKitToast.show(
        context,
        message: isShareDisabledForSelf
            ? l10n.screenShareFailureOwnerAdminOnly
            : l10n.screenShareFailureRemoteSharing,
        showIcon: false,
      );
      return;
    }
    if (!await RoomKitConfig.canStartShare()) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    unawaited(
      _confirm(
        context,
        title: l10n.screenShareSafetyTitle,
        message: l10n.screenShareSafetyMessage,
        confirmText: l10n.screenShareContinue,
        confirmVariant: RoomKitButtonVariant.primary,
        onConfirmed: () => unawaited(_startShare(room?.roomID ?? '')),
      ),
    );
  }

  Future<void> _startShare(String roomID) async {
    final currentRoomID =
        RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    if (roomID.isEmpty || currentRoomID != roomID) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await ScreenShareIOSLauncher.start();
    } else {
      ScreenShareStore.shared.startScreenShare();
    }
  }

  void _requestStop(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      _confirm(
        context,
        title: l10n.screenShareStopTitle,
        message: l10n.screenShareStopMessage,
        confirmText: l10n.screenShareStopConfirm,
        confirmVariant: RoomKitButtonVariant.danger,
        onConfirmed: ScreenShareStore.shared.stopScreenShare,
      ),
    );
  }

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmText,
    required RoomKitButtonVariant confirmVariant,
    required VoidCallback onConfirmed,
  }) async {
    final isConfirmed = await RoomKitDialog.show<bool>(
      context,
      title: title,
      width: 300,
      body: Text(message),
      confirmText: confirmText,
      cancelText: AppLocalizations.of(context).roomCommonCancel,
      confirmVariant: confirmVariant,
      closable: false,
      onConfirm: () => true,
    );
    if (isConfirmed == true) {
      onConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = RoomKitTheme.of(context).colors;

    return ValueListenableBuilder<DeviceStatus>(
      valueListenable: ScreenShareStore.shared.state.screenStatus,
      builder: (context, screenStatus, _) {
        final isSharing = screenStatus == DeviceStatus.on;
        return ToolbarButton(
          icon: RoomKitIcon(
            name: RoomKitIconName.share,
            color: isSharing ? colors.danger : null,
          ),
          label: isSharing
              ? l10n.screenShareStop
              : l10n.roomNotificationsScreenShare,
          onPressed: () =>
              isSharing ? _requestStop(context) : _requestStart(context),
        );
      },
    );
  }
}
