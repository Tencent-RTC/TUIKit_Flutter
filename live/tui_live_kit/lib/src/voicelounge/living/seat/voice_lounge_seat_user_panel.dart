library;

import '../confirm/voice_lounge_confirmation.dart';
import 'voice_lounge_seat_store.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeSeatUserPanel extends StatefulWidget {
  const VoiceLoungeSeatUserPanel({
    super.key,
    required this.userID,
    this.store,
  });

  final String userID;
  final VoiceLoungeSeatStore? store;

  @override
  State<VoiceLoungeSeatUserPanel> createState() => _VoiceLoungeSeatUserPanelState();
}

class _VoiceLoungeSeatUserPanelState extends State<VoiceLoungeSeatUserPanel> {
  VoiceLoungeSeatStore? _store;
  bool _busy = false;
  bool _dismissScheduled = false;
  bool? _pendingAdmin;
  bool? _pendingCohost;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_store != null) return;
    _store = widget.store ?? VoiceLoungeSeatStore(session: VoiceLoungeScope.of(context));
    _store!.addListener(_onChanged);
  }

  VoiceLoungeSeat? get _seat {
    final VoiceLoungeSeat? seat = _store?.seatForUser(widget.userID);
    return seat?.state == VoiceLoungeSeatState.occupied ? seat : null;
  }

  bool get _canManage =>
      mounted &&
      _store?.canInteract == true &&
      _store!.session.isHost &&
      widget.userID.isNotEmpty &&
      widget.userID != _store!.session.selfUserID &&
      _seat != null &&
      _seat!.role != VoiceLoungeSeatRole.host;

  void _onChanged() {
    if (!mounted) return;
    final VoiceLoungeSeat? seat = _seat;
    if (_pendingAdmin == seat?.isAdmin) _pendingAdmin = null;
    if (_pendingCohost == (seat?.role == VoiceLoungeSeatRole.cohost)) {
      _pendingCohost = null;
    }
    if (_canManage || _dismissScheduled) return;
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

  void _dismiss() {
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _perform(
    Future<CompletionHandler> Function() action, {
    VoidCallback? onSuccess,
    VoidCallback? onFailure,
  }) async {
    if (_busy || !_canManage) return;
    final binding = _store!.session.stores;
    setState(() => _busy = true);
    try {
      final CompletionHandler result = await action();
      if (!mounted || _store?.canInteract != true || !identical(binding, _store!.session.stores)) {
        return;
      }
      _store!.session.reportOperationResult(result);
      if (result.isSuccess) {
        if (_canManage) onSuccess?.call();
      } else {
        onFailure?.call();
      }
    } on Exception {
      if (mounted && _store?.canInteract == true && identical(binding, _store!.session.stores)) {
        onFailure?.call();
        _store!.session.showToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleMute(bool muted) async {
    final VoiceLoungeSeat? seat = _seat;
    final LiveSeatStore? sdk = _store?.session.stores?.seat;
    if (!_canManage || _busy || seat == null || sdk == null) {
      return;
    }
    if (!muted && seat.sdkSeat.userInfo.allowOpenMicrophone) {
      _store!.muteCache.set(false, widget.userID);
      _store!.session.requestOpenMicrophone(widget.userID);
      return;
    }
    await _perform(
      () => muted
          ? sdk.closeRemoteMicrophone(widget.userID)
          : sdk.openRemoteMicrophone(
              userID: widget.userID,
              policy: DeviceControlPolicy.unlockOnly,
            ),
      onSuccess: () {
        _store!.muteCache.set(muted, widget.userID);
        if (!muted) _store!.session.requestOpenMicrophone(widget.userID);
      },
    );
  }

  Future<void> _toggleAdmin(bool admin) async {
    final LiveAudienceStore? sdk = _store?.session.stores?.audience;
    if (!_canManage || _busy || _pendingAdmin != null || sdk == null) {
      return;
    }
    setState(() => _pendingAdmin = admin);
    await _perform(
      () => admin ? sdk.setAdministrator(widget.userID) : sdk.revokeAdministrator(widget.userID),
      onFailure: () => _pendingAdmin = null,
    );
  }

  Future<void> _toggleCohost(bool cohost) async {
    final VoiceLoungeSeat? seat = _seat;
    final LiveSeatStore? sdk = _store?.session.stores?.seat;
    if (!_canManage ||
        _busy ||
        _pendingCohost != null ||
        !_store!.session.config.seatLayout.hasCohost ||
        sdk == null ||
        seat == null) {
      return;
    }
    final binding = _store!.session.stores;
    int targetIndex = 1;
    MoveSeatPolicy policy = MoveSeatPolicy.abortWhenOccupied;
    if (!cohost) {
      final List<SeatInfo> free = sdk.liveSeatState.seatList.value
          .where((item) =>
              item.index >= 2 &&
              item.index < _store!.session.config.seatLayout.seatCount &&
              item.userInfo.userID.isEmpty &&
              !item.isLocked)
          .toList()
        ..sort((a, b) => a.index.compareTo(b.index));
      if (free.isEmpty) {
        _dismiss();
        await sdk.kickUserOutOfSeat(widget.userID);
        return;
      }
      targetIndex = free.first.index;
    } else {
      final SeatInfo target =
          sdk.liveSeatState.seatList.value.firstWhere((item) => item.index == 1, orElse: () => SeatInfo(index: 1));
      if (target.isLocked) {
        _store!.session.showToast(vl('tuilivekit.voicelounge.seat.locked'));
        return;
      }
      final String occupant = target.userInfo.userID;
      if (occupant.isNotEmpty && occupant != widget.userID) {
        setState(() => _busy = true);
        final bool? confirmed = await showVoiceLoungeConfirm(
          context: context,
          title: vl('tuilivekit.voicelounge.seat.cohost_replace_title'),
          message: vlFormat(
            'tuilivekit.voicelounge.seat.cohost_replace_message',
            <String>[target.userInfo.userName.isEmpty ? occupant : target.userInfo.userName],
          ),
          confirmLabel: vl('tuilivekit.voicelounge.seat.cohost_replace_confirm'),
        );
        if (!mounted) return;
        setState(() => _busy = false);
        if (confirmed != true ||
            !_canManage ||
            !identical(binding, _store!.session.stores) ||
            !_store!.session.config.seatLayout.hasCohost) {
          return;
        }
        final SeatInfo current =
            sdk.liveSeatState.seatList.value.firstWhere((item) => item.index == 1, orElse: () => SeatInfo(index: 1));
        if (current.isLocked || current.userInfo.userID != occupant || _seat?.index != seat.index) {
          return;
        }
        policy = MoveSeatPolicy.swapPosition;
      }
    }
    if (!_canManage || !identical(binding, _store!.session.stores)) return;
    setState(() => _pendingCohost = cohost);
    await _perform(
      () => sdk.moveUserToSeat(userID: widget.userID, targetIndex: targetIndex, policy: policy),
      onFailure: () => _pendingCohost = null,
    );
  }

  Future<void> _kick() async {
    final LiveSeatStore? sdk = _store?.session.stores?.seat;
    if (sdk == null || !_canManage) return;
    _dismiss();
    await sdk.kickUserOutOfSeat(widget.userID);
  }

  @override
  void dispose() {
    _store?.removeListener(_onChanged);
    if (widget.store == null) _store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSeatStore? store = _store;
    if (store == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: store,
      builder: (context, child) {
        final VoiceLoungeSeat? seat = _seat;
        if (seat == null || !_canManage) return const SizedBox.shrink();
        final Color accent = VoiceLoungeTheme(store.session.config.skin).mid;
        final bool cohostLocked =
            store.session.stores?.seat.liveSeatState.seatList.value.any((item) => item.index == 1 && item.isLocked) ??
                false;
        final bool disabled = _busy || store.session.pendingCoGuestUsers.contains(widget.userID);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                    height: 62, child: VoiceLoungeSheetHeader(title: vl('tuilivekit.voicelounge.seat.sheet_title'))),
                _PanelCard(
                    child: SizedBox(
                  height: 80,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(children: <Widget>[
                      VoiceLoungeAvatar(url: seat.avatarURL, name: seat.name, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(seat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                              vlFormat('tuilivekit.voicelounge.seat.meta',
                                  <String>['${seat.index}', vl('tuilivekit.voicelounge.seat.on_mic')]),
                              style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      )),
                      if (seat.isMuted)
                        _Badge(label: vl('tuilivekit.voicelounge.seat.badge_muted'), color: const Color(0xFFFF5C6B)),
                      if (seat.isAdmin) ...<Widget>[
                        const SizedBox(width: 6),
                        _Badge(label: vl('tuilivekit.voicelounge.seat.badge_admin'), color: accent),
                      ],
                    ]),
                  ),
                )),
                const SizedBox(height: 12),
                _PanelCard(
                    child: Column(children: <Widget>[
                  _PanelRow(
                      asset: seat.isMuted ? 'livekit_voicelounge_seat_muted' : 'livekit_voicelounge_seat_mic',
                      label:
                          vl(seat.isMuted ? 'tuilivekit.voicelounge.seat.unmute' : 'tuilivekit.voicelounge.seat.mute'),
                      trailing: VoiceLoungeSwitch(
                          value: seat.isMuted,
                          color: accent,
                          onChanged: disabled ? null : (value) => unawaited(_toggleMute(value)))),
                  const _PanelDivider(),
                  _PanelRow(
                      asset: 'livekit_voicelounge_seat_admin',
                      label: vl((_pendingAdmin ?? seat.isAdmin)
                          ? 'tuilivekit.voicelounge.seat.admin_revoke'
                          : 'tuilivekit.voicelounge.seat.admin_set'),
                      trailing: VoiceLoungeSwitch(
                          value: _pendingAdmin ?? seat.isAdmin,
                          color: accent,
                          onChanged:
                              disabled || _pendingAdmin != null ? null : (value) => unawaited(_toggleAdmin(value)))),
                  if (store.session.config.seatLayout.hasCohost) ...<Widget>[
                    const _PanelDivider(),
                    _PanelRow(
                        dimmed: cohostLocked,
                        onTap: cohostLocked
                            ? () => store.session.showToast(vl('tuilivekit.voicelounge.seat.featured_host_locked'))
                            : null,
                        asset: 'livekit_voicelounge_seat_featured_host',
                        label: vl((_pendingCohost ?? (seat.role == VoiceLoungeSeatRole.cohost))
                            ? 'tuilivekit.voicelounge.seat.cohost_revoke'
                            : 'tuilivekit.voicelounge.seat.cohost_set'),
                        trailing: VoiceLoungeSwitch(
                            value: _pendingCohost ?? (seat.role == VoiceLoungeSeatRole.cohost),
                            color: accent,
                            onChanged: disabled || cohostLocked || _pendingCohost != null
                                ? null
                                : (value) => unawaited(_toggleCohost(value)))),
                  ],
                ])),
                const SizedBox(height: 12),
                _PanelCard(
                    child: _PanelRow(
                        asset: 'livekit_voicelounge_seat_kick',
                        label: vl('tuilivekit.voicelounge.seat.kick'),
                        color: const Color(0xFFFF5C6B),
                        onTap: disabled ? null : () => unawaited(_kick()))),
              ],
            ),
          ),
        );
      },
    );
  }
}

class VoiceLoungeSeatSheet extends StatelessWidget {
  const VoiceLoungeSeatSheet({super.key, required this.seat, required this.isMine});

  final SeatInfo seat;
  final bool isMine;

  @override
  Widget build(BuildContext context) => VoiceLoungeSeatUserPanel(userID: seat.userInfo.userID);
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(16)), child: child);
}

class _PanelRow extends StatelessWidget {
  const _PanelRow(
      {required this.asset,
      required this.label,
      this.trailing,
      this.onTap,
      this.dimmed = false,
      this.color = const Color(0xD9FFFFFF)});

  final String asset;
  final String label;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool dimmed;
  final Color color;

  @override
  Widget build(BuildContext context) => Opacity(
      opacity: dimmed ? 0.4 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: <Widget>[
                Image.asset('assets/$asset.png', package: 'tencent_live_uikit', width: 22, height: 22, color: color),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: TextStyle(color: color, fontSize: 13))),
                if (trailing != null) trailing!,
              ]),
            )),
      ));
}

class _PanelDivider extends StatelessWidget {
  const _PanelDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 0.5, indent: 16, endIndent: 16, color: Color(0x14FFFFFF));
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: color.withAlpha(41),
            border: Border.all(color: color.withAlpha(128), width: 0.5),
            borderRadius: BorderRadius.circular(4)),
        child: Text(label, style: TextStyle(color: color, fontSize: 11)),
      );
}
