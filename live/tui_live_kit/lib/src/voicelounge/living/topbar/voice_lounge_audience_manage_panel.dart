library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../player/living/follow_service.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';

class VoiceLoungeAudienceManagePanel extends StatefulWidget {
  const VoiceLoungeAudienceManagePanel({super.key, required this.user});

  final LiveUserInfo user;

  @override
  State<VoiceLoungeAudienceManagePanel> createState() => _VoiceLoungeAudienceManagePanelState();
}

class _VoiceLoungeAudienceManagePanelState extends State<VoiceLoungeAudienceManagePanel> {
  final PlayerFollowService _follow = PlayerFollowService.shared;
  VoiceLoungeSession? _session;
  int _generation = 0;
  bool _busy = false;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (identical(_session, session)) return;
    _session = session;
    _generation++;
    _busy = false;
    _scheduleFollowRefresh();
  }

  @override
  void didUpdateWidget(VoiceLoungeAudienceManagePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.userID == widget.user.userID) return;
    _generation++;
    _busy = false;
    _scheduleFollowRefresh();
  }

  void _scheduleFollowRefresh() {
    final int generation = _generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _generation || _closing) return;
      final VoiceLoungeSession? session = _session;
      final LiveAudienceStore? store = session?.stores?.audience;
      if (session == null || store == null || !_canManage(session, store)) {
        return;
      }
      unawaited(_refreshFollow(session, generation, widget.user.userID));
    });
  }

  bool _canManage(VoiceLoungeSession session, LiveAudienceStore store) {
    final String userID = widget.user.userID;
    final stores = session.stores;
    return session.isHost &&
        !session.isEnding &&
        session.connectState == ConnectState.connected &&
        stores != null &&
        identical(stores.audience, store) &&
        userID.isNotEmpty &&
        userID != session.selfUserID &&
        userID != session.hostUserID &&
        !stores.seat.liveSeatState.seatList.value.any((seat) => seat.userInfo.userID == userID) &&
        !stores.coGuest.coGuestState.connected.value.any((user) => user.userID == userID);
  }

  bool _isCurrent(VoiceLoungeSession session, int generation, String userID) =>
      mounted &&
      !_closing &&
      generation == _generation &&
      identical(_session, session) &&
      widget.user.userID == userID &&
      !session.isEnding;

  void _dismissPanel() {
    if (!mounted || _closing) return;
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route is! PopupRoute || !route.isCurrent) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  String get _displayName {
    final String rawName = widget.user.userName.isEmpty ? widget.user.userID : widget.user.userName;
    return rawName.characters.length > 15 ? '${rawName.characters.take(15).string}…' : rawName;
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final stores = session.stores;
    final LiveAudienceStore? store = stores?.audience;
    return SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable?>[
          _follow,
          store?.liveAudienceState.messageBannedUserList,
          stores?.seat.liveSeatState.seatList,
          stores?.coGuest.coGuestState.connected,
        ]),
        builder: (context, child) {
          if (store == null || !_canManage(session, store)) {
            final int generation = _generation;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted &&
                  generation == _generation &&
                  identical(_session, session) &&
                  (store == null || !_canManage(session, store))) {
                _dismissPanel();
              }
            });
            return const SizedBox.shrink();
          }
          final bool following = _follow.isFollowing(widget.user.userID);
          final bool muted =
              store.liveAudienceState.messageBannedUserList.value.any((user) => user.userID == widget.user.userID);
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
              SizedBox(
                  height: 24,
                  child: Center(
                      child: Text(_displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)))),
              const SizedBox(height: 26),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: <Widget>[
                    _AudienceAction(
                      label: vl(following
                          ? 'tuilivekit.voicelounge.living.unfollow'
                          : 'tuilivekit.voicelounge.living.follow'),
                      asset:
                          following ? 'livekit_voicelounge_audience_followed' : 'livekit_voicelounge_audience_follow',
                      onTap: _busy || _follow.isLoading(widget.user.userID)
                          ? null
                          : () => unawaited(_toggleFollow(session, store)),
                    ),
                    _AudienceAction(
                      label: vl(muted
                          ? 'tuilivekit.voicelounge.seat.audience_unmute'
                          : 'tuilivekit.voicelounge.seat.audience_mute'),
                      asset: 'livekit_voicelounge_audience_mute_comment',
                      onTap: _busy ? null : () => unawaited(_toggleMute(session, store)),
                    ),
                    _AudienceAction(
                      label: vl('tuilivekit.voicelounge.seat.audience_kick'),
                      asset: 'livekit_voicelounge_audience_kick',
                      destructive: true,
                      onTap: _busy ? null : () => unawaited(_kick(session, store)),
                    ),
                  ]),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }

  Future<void> _refreshFollow(VoiceLoungeSession session, int generation, String userID) async {
    final String? error = await _follow.refresh(userID);
    if (error != null && _isCurrent(session, generation, userID)) {
      session.showToast(vl('tuilivekit.voicelounge.error.generic'));
    }
  }

  Future<void> _toggleFollow(VoiceLoungeSession session, LiveAudienceStore store) async {
    if (_busy || _closing || !_canManage(session, store)) return;
    final int generation = _generation;
    final String userID = widget.user.userID;
    setState(() => _busy = true);
    try {
      final String? error = await _follow.toggle(userID);
      if (error != null && _isCurrent(session, generation, userID)) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      if (_isCurrent(session, generation, userID)) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _toggleMute(VoiceLoungeSession session, LiveAudienceStore store) async {
    if (_busy || _closing || !_canManage(session, store)) return;
    final String userID = widget.user.userID;
    final String name = _displayName;
    final bool muted = store.liveAudienceState.messageBannedUserList.value.any((user) => user.userID == userID);
    setState(() => _busy = true);
    _dismissPanel();
    try {
      final CompletionHandler result = await store.disableSendMessage(userID: userID, isDisable: !muted);
      if (!identical(session.stores?.audience, store) || session.isEnding) {
        return;
      }
      session.reportOperationResult(result);
      if (result.isSuccess) {
        session.showToast(vlFormat(
            muted
                ? 'tuilivekit.voicelounge.seat.audience_unmuted_toast'
                : 'tuilivekit.voicelounge.seat.audience_muted_toast',
            <String>[name]));
      }
    } on Object {
      if (identical(session.stores?.audience, store) && !session.isEnding) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      if (mounted && !_closing && widget.user.userID == userID) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _kick(VoiceLoungeSession session, LiveAudienceStore store) async {
    if (_busy || _closing || !_canManage(session, store)) return;
    final int generation = _generation;
    final String userID = widget.user.userID;
    setState(() => _busy = true);
    try {
      _dismissPanel();
      final CompletionHandler result = await store.kickUserOutOfRoom(userID);
      if (identical(session.stores?.audience, store) && !session.isEnding) {
        session.reportOperationResult(result);
      }
    } on Object {
      if (identical(session.stores?.audience, store) && !session.isEnding) {
        session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      if (_isCurrent(session, generation, userID)) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}

class _AudienceAction extends StatelessWidget {
  const _AudienceAction({required this.label, required this.asset, this.onTap, this.destructive = false});

  final String label;
  final String asset;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final Color color = destructive ? const Color(0xFFFF5C6B) : Colors.white;
    return Semantics(
      label: label,
      button: true,
      enabled: onTap != null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 64,
          height: 82,
          child: Column(children: <Widget>[
            Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x14FFFFFF)),
                alignment: Alignment.center,
                child: Image.asset('assets/$asset.png',
                    package: 'tencent_live_uikit', width: 24, height: 24, color: color)),
            const SizedBox(height: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: TextStyle(color: color, fontSize: 12)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
