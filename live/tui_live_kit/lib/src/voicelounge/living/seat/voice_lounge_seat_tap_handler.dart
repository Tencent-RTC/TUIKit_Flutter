library;

import '../confirm/voice_lounge_confirmation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import 'voice_lounge_seat_store.dart';
import 'voice_lounge_seat_user_panel.dart';
import 'voice_lounge_seat_invite_panel.dart';

class VoiceLoungeSeatTapHandler {
  VoiceLoungeSeatTapHandler({required this.store, this.onSendGift});

  final VoiceLoungeSeatStore store;
  final void Function(String userID, String nickname)? onSendGift;
  bool _busy = false;

  Future<void> handleTap(BuildContext context, int index) async {
    if (_busy || !context.mounted || !store.canInteract) return;
    final VoiceLoungeSeat? seat = store.seatAt(index);
    if (seat == null) return;
    final VoiceLoungeSession session = store.session;
    if (session.isHost && index == 0) return;
    _busy = true;
    try {
      if (session.isHost) {
        if (seat.state == VoiceLoungeSeatState.empty || seat.state == VoiceLoungeSeatState.locked) {
          await showVoiceLoungeSheet<void>(
              context: context, builder: (_) => VoiceLoungeSeatInvitePanel(seat: seat.sdkSeat, store: store));
        } else if (seat.userID.isNotEmpty) {
          await showVoiceLoungeSheet<void>(
              context: context, builder: (_) => VoiceLoungeSeatUserPanel(store: store, userID: seat.userID));
        }
        return;
      }
      switch (seat.state) {
        case VoiceLoungeSeatState.occupied:
          if (seat.userID == session.selfUserID) {
            session.promptLeaveSeat();
          } else if (seat.userID.isNotEmpty) {
            onSendGift?.call(seat.userID, seat.name);
          }
        case VoiceLoungeSeatState.locked:
          session.showToast(vl('tuilivekit.voicelounge.seat.locked'));
        case VoiceLoungeSeatState.empty:
          if (store.isGuestOnSeat) {
            session.showToast(vl('tuilivekit.voicelounge.seat.already_on_seat'));
          } else if (session.pendingHostInvitation != null) {
            session.promptPendingInvitation();
          } else if (session.isApplyingForSeat) {
            await session.switchSeatApplication(index);
          } else {
            await session.applyForSeat(index);
          }
      }
    } on Exception {
      if (context.mounted && store.canInteract) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      _busy = false;
    }
  }
}
