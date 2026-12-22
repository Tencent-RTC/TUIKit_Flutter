import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

import 'schedule_time.dart';

class ScheduleCancelDialog extends StatefulWidget {
  const ScheduleCancelDialog({super.key, required this.room});

  final RoomInfo room;

  static Future<bool> show(
    BuildContext context, {
    required RoomInfo room,
  }) async {
    if (!room.canManageCurrentSchedule) return false;
    final cancelled = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (_, _, _) =>
          RoomKitThemeBinding(child: ScheduleCancelDialog(room: room)),
    );
    return cancelled ?? false;
  }

  @override
  State<ScheduleCancelDialog> createState() => _ScheduleCancelDialogState();
}

class _ScheduleCancelDialogState extends State<ScheduleCancelDialog> {
  final _account = scheduleAccount;
  bool _submitting = false;
  bool get _sameAccount => _account != null && _account == scheduleAccount;

  void _close([bool cancelled = false]) {
    final route = ModalRoute.of(context);
    if ((!_submitting || cancelled) && route != null && route.isCurrent) {
      Navigator.of(context).pop(cancelled);
    }
  }

  Future<void> _cancel() async {
    if (_submitting) return;
    if (!_sameAccount || !widget.room.canManageCurrentSchedule) {
      _close();
      return;
    }
    setState(() => _submitting = true);
    final l10n = AppLocalizations.of(context);
    try {
      final result = await RoomStore.shared.cancelScheduledRoom(
        widget.room.roomID,
      );
      if (!mounted || !_sameAccount) return;
      if (!result.isSuccess) {
        RoomKitToast.show(
          context,
          message:
              RoomError.messageOf(l10n, result.errorCode) ??
              l10n.roomErrorFailureDefault,
          type: RoomKitToastType.error,
        );
        return;
      }
      RoomKitToast.show(
        context,
        message: RoomKitTheme.of(context).isMobile
            ? l10n.scheduleMeetingCancelled
            : l10n.scheduleCancelled,
        type: RoomKitToastType.success,
      );
      _close(true);
    } on Exception {
      if (mounted && _sameAccount) {
        RoomKitToast.show(
          context,
          message: l10n.roomErrorFailureDefault,
          type: RoomKitToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_submitting,
      child: RoomKitDialog(
        open: true,
        title: l10n.scheduleCancelRoom,
        width: 380,
        closable: false,
        closeOnBackdrop: false,
        closeOnEscape: !_submitting,
        confirmText: l10n.scheduleCancelConfirm,
        cancelText: l10n.scheduleCancelThink,
        confirmLoading: _submitting,
        confirmDisabled: _submitting,
        cancelDisabled: _submitting,
        onConfirm: _cancel,
        onClose: () => _close(false),
        body: Text(
          l10n.scheduleCancelRoomDesc,
          style: TextStyle(
            fontSize: tokens.fontSizes.medium,
            height: 1.5,
            color: tokens.colors.foregroundSecondary,
          ),
        ),
      ),
    );
  }
}
