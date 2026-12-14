library;

import 'voice_lounge_seat_store.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeSeatInvitePanel extends StatefulWidget {
  const VoiceLoungeSeatInvitePanel({super.key, required this.seat, this.store});

  final SeatInfo seat;
  final VoiceLoungeSeatStore? store;

  @override
  State<VoiceLoungeSeatInvitePanel> createState() => _VoiceLoungeSeatInvitePanelState();
}

class _VoiceLoungeSeatInvitePanelState extends State<VoiceLoungeSeatInvitePanel> {
  VoiceLoungeSession? _session;
  VoiceLoungeSeatStore? _store;
  bool _lockBusy = false;
  bool? _pendingLock;
  bool _dismissScheduled = false;
  final Set<String> _pendingUsers = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session != null) return;
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    _session = session;
    _store = widget.store ?? VoiceLoungeSeatStore(session: session);
    _store!.addListener(_onSeatChanged);
    unawaited(_refreshAudience(session));
  }

  Future<void> _refreshAudience(VoiceLoungeSession session) async {
    final LiveAudienceStore? audience = session.stores?.audience;
    if (audience == null || _store?.canInteract != true) return;
    try {
      final CompletionHandler result = await audience.fetchAudienceList();
      if (mounted && _store?.canInteract == true && identical(session.stores?.audience, audience)) {
        session.reportOperationResult(result);
      }
    } on Exception {
      if (mounted && _store?.canInteract == true) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    }
  }

  SeatInfo get _seat => _store?.seatAt(widget.seat.index)?.sdkSeat ?? widget.seat;

  bool get _canManage =>
      _store?.canInteract == true &&
      _session?.isHost == true &&
      widget.seat.index > 0 &&
      widget.seat.index < (_session?.config.seatLayout.seatCount ?? 0) &&
      _seat.userInfo.userID.isEmpty;

  void _onSeatChanged() {
    if (!mounted) return;
    if (_pendingLock == _seat.isLocked) _pendingLock = null;
    if (_canManage) return;
    if (_dismissScheduled) return;
    _dismissScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_canManage) {
        _dismissScheduled = false;
      } else if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  Future<void> _toggleLock(bool locked) async {
    final VoiceLoungeSession? session = _session;
    final LiveSeatStore? seatStore = session?.stores?.seat;
    if (_lockBusy || _pendingLock != null || !_canManage || session == null || seatStore == null) {
      return;
    }
    setState(() {
      _lockBusy = true;
      _pendingLock = locked;
    });
    try {
      final CompletionHandler result =
          locked ? await seatStore.lockSeat(widget.seat.index) : await seatStore.unlockSeat(widget.seat.index);
      if (!mounted || !_canManage || !identical(session.stores?.seat, seatStore)) {
        return;
      }
      session.reportOperationResult(result);
      if (!result.isSuccess || _seat.isLocked == locked) _pendingLock = null;
    } on Exception {
      if (mounted && _canManage) {
        _pendingLock = null;
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      if (mounted) setState(() => _lockBusy = false);
    }
  }

  Future<void> _invite(LiveUserInfo user) async {
    final VoiceLoungeSession? session = _session;
    final CoGuestState? state = session?.stores?.coGuest.coGuestState;
    if (!_canManage ||
        _seat.isLocked ||
        _pendingLock != null ||
        session == null ||
        state == null ||
        user.userID.isEmpty ||
        user.userID == session.selfUserID ||
        _store!.seatList.any((seat) => seat.userInfo.userID == user.userID) ||
        state.connected.value.any((item) => item.userID == user.userID) ||
        session.pendingCoGuestUsers.contains(user.userID) ||
        !_pendingUsers.add(user.userID)) {
      return;
    }
    setState(() {});
    try {
      final bool applicant = state.applicants.value.any((item) => item.userID == user.userID);
      final bool invited = state.invitees.value.any((item) => item.userID == user.userID);
      if (applicant) {
        final bool success = await session.acceptSeatApplication(user.userID);
        if (success && mounted && _store?.canInteract == true && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      } else if (invited) {
        await session.cancelSeatInvitation(user.userID);
      } else {
        await session.inviteToSeat(user, widget.seat.index);
      }
    } on Exception {
      if (mounted && _store?.canInteract == true) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      _pendingUsers.remove(user.userID);
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _store?.removeListener(_onSeatChanged);
    if (widget.store == null) _store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final stores = session.stores;
    if (stores == null || !session.isHost) return const SizedBox.shrink();
    final Color accent = VoiceLoungeTheme(session.config.skin).mid;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        _store!,
        stores.audience.liveAudienceState.audienceList,
      ]),
      builder: (context, child) {
        final bool locked = _pendingLock ?? _seat.isLocked;
        final Set<String> onSeat = stores.seat.liveSeatState.seatList.value
            .map((item) => item.userInfo.userID)
            .where((id) => id.isNotEmpty)
            .toSet()
          ..addAll(stores.coGuest.coGuestState.connected.value.map((user) => user.userID));
        final Set<String> seen = <String>{};
        final List<LiveUserInfo> candidates = stores.audience.liveAudienceState.audienceList.value
            .where((user) =>
                user.userID.isNotEmpty &&
                user.userID != session.selfUserID &&
                !onSeat.contains(user.userID) &&
                seen.add(user.userID))
            .toList();
        final String status = vl(locked ? 'tuilivekit.voicelounge.seat.locked' : 'tuilivekit.voicelounge.seat.empty');
        return SizedBox(
          height: locked ? 250 + MediaQuery.paddingOf(context).bottom : 520,
          child: SafeArea(
            top: false,
            child: Column(children: <Widget>[
              SizedBox(height: 66, child: VoiceLoungeSheetHeader(title: vl('tuilivekit.voicelounge.seat.sheet_title'))),
              _InviteCard(
                height: 88,
                child: Row(children: <Widget>[
                  Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(color: Color(0x1FFFFFFF), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: locked
                          ? Image.asset('assets/livekit_voicelounge_empty_seat_lock.png',
                              package: 'tencent_live_uikit', width: 52, height: 52, color: const Color(0xCCFFFFFF))
                          : Image.asset('assets/voice_livekit_coguest_seat_mic.png',
                              package: 'tencent_live_uikit', width: 26, height: 26, color: const Color(0xCCFFFFFF))),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(status,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 6),
                      Text(vlFormat('tuilivekit.voicelounge.seat.meta', <String>['${widget.seat.index}', status]),
                          style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 12),
              _InviteCard(
                height: 56,
                child: Row(children: <Widget>[
                  Expanded(
                      child: Text(vl('tuilivekit.voicelounge.seat.lock_toggle'),
                          style: const TextStyle(color: Colors.white70, fontSize: 14))),
                  VoiceLoungeSwitch(
                      key: const ValueKey<String>('voice_lounge_invite_lock'),
                      value: locked,
                      color: accent,
                      onChanged: _lockBusy || _pendingLock != null || !_canManage
                          ? null
                          : (value) => unawaited(_toggleLock(value))),
                ]),
              ),
              if (!locked) ...<Widget>[
                const SizedBox(height: 12),
                Expanded(
                    child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  decoration: BoxDecoration(
                      color: const Color(0x40000000),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x14FFFFFF))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                        child: Text(vlFormat('tuilivekit.voicelounge.seat.invitable', <String>['${candidates.length}']),
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500))),
                    const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0x1FFFFFFF)),
                    Expanded(
                        child: candidates.isEmpty
                            ? Center(
                                child: Text(vl('tuilivekit.voicelounge.coguest.invite_empty'),
                                    style: const TextStyle(color: Colors.white54, fontSize: 14)))
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 12),
                                itemCount: candidates.length,
                                itemBuilder: (context, index) {
                                  final LiveUserInfo user = candidates[index];
                                  final bool applicant = stores.coGuest.coGuestState.applicants.value
                                      .any((item) => item.userID == user.userID);
                                  final bool invited = stores.coGuest.coGuestState.invitees.value
                                      .any((item) => item.userID == user.userID);
                                  final bool busy = !_canManage ||
                                      _pendingLock != null ||
                                      _pendingUsers.contains(user.userID) ||
                                      session.pendingCoGuestUsers.contains(user.userID);
                                  return SizedBox(
                                    height: 64,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      child: Row(children: <Widget>[
                                        VoiceLoungeAvatar(url: user.avatarURL, name: user.userName, size: 40),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: Text(user.userName.isEmpty ? user.userID : user.userName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: Colors.white70, fontSize: 14))),
                                        const SizedBox(width: 12),
                                        Opacity(
                                          opacity: busy ? 0.5 : 1,
                                          child: GestureDetector(
                                            key: ValueKey<String>('voice_lounge_invite_${user.userID}'),
                                            onTap: busy ? null : () => unawaited(_invite(user)),
                                            child: Container(
                                              width: 76,
                                              height: 40,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                  color: invited && !applicant
                                                      ? const Color(0x1FFFFFFF)
                                                      : accent.withAlpha(89),
                                                  borderRadius: BorderRadius.circular(10),
                                                  border: Border.all(
                                                      color: invited && !applicant ? Colors.white24 : accent)),
                                              child: Text(
                                                  vl(applicant
                                                      ? 'tuilivekit.voicelounge.coguest.connect'
                                                      : invited
                                                          ? 'tuilivekit.voicelounge.coguest.cancel_invite'
                                                          : 'tuilivekit.voicelounge.coguest.invite'),
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(color: Colors.white, fontSize: 12)),
                                            ),
                                          ),
                                        ),
                                      ]),
                                    ),
                                  );
                                },
                              )),
                  ]),
                )),
              ],
            ]),
          ),
        );
      },
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: const Color(0x40000000),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x14FFFFFF))),
        child: child,
      );
}
