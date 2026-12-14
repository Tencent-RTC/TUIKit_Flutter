library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import '../../settings/voice_lounge_settings.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeCoGuestPanel extends StatelessWidget {
  const VoiceLoungeCoGuestPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final stores = session.stores;
    if (stores == null) return const SizedBox.shrink();
    return SizedBox(
      height: session.isHost ? 520 : 270,
      child: SafeArea(
        top: false,
        child: Column(children: <Widget>[
          SizedBox(
              height: 66,
              child: VoiceLoungeSheetHeader(
                  title: vl(session.isHost
                      ? 'tuilivekit.voicelounge.coguest.manage_title'
                      : 'tuilivekit.voicelounge.coguest.title'))),
          Expanded(
              child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              stores.coGuest.coGuestState.connected,
              stores.coGuest.coGuestState.applicants,
              stores.seat.liveSeatState.seatList,
            ]),
            builder: (context, child) {
              if (!session.isHost) return _AudienceControls(session: session);
              final List<SeatUserInfo> connected = stores.coGuest.coGuestState.connected.value
                  .where((user) => user.userID.isNotEmpty && user.userID != session.selfUserID)
                  .toList();
              final List<LiveUserInfo> applicants = stores.coGuest.coGuestState.applicants.value
                  .where((user) => user.userID.isNotEmpty && user.userID != session.selfUserID)
                  .toList();
              return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: <Widget>[
                _CoGuestCard(
                  title: vl('tuilivekit.voicelounge.coguest.connected'),
                  empty: vl('tuilivekit.voicelounge.coguest.connected_empty'),
                  rows: <Widget>[
                    for (final SeatUserInfo user in connected)
                      _CoGuestRow(
                        user: LiveUserInfo(userID: user.userID, userName: user.userName, avatarURL: user.avatarURL),
                        skin: session.config.skin,
                        actions: <_RowAction>[
                          _RowAction(
                            key: 'hang_up',
                            label: vl('tuilivekit.voicelounge.coguest.hang_up'),
                            style: _ActionStyle.destructive,
                            enabled: !session.pendingCoGuestUsers.contains(user.userID),
                            onTap: () => session.kickGuestOffSeat(user.userID),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _CoGuestCard(
                  title: vlFormat('tuilivekit.voicelounge.coguest.applicant_count', <String>['${applicants.length}']),
                  empty: vl('tuilivekit.voicelounge.coguest.applicants_empty'),
                  rows: <Widget>[
                    for (final LiveUserInfo user in applicants)
                      _CoGuestRow(
                        user: user,
                        skin: session.config.skin,
                        actions: <_RowAction>[
                          _RowAction(
                            key: 'connect',
                            label: vl(session.hasFreeGuestSeat
                                ? 'tuilivekit.voicelounge.coguest.connect'
                                : 'tuilivekit.voicelounge.coguest.seat_full'),
                            style: session.hasFreeGuestSeat ? _ActionStyle.tinted : _ActionStyle.disabled,
                            showsMic: session.hasFreeGuestSeat,
                            enabled: session.hasFreeGuestSeat && !session.pendingCoGuestUsers.contains(user.userID),
                            onTap: () => session.acceptSeatApplication(user.userID),
                          ),
                          _RowAction(
                            key: 'reject',
                            label: vl('tuilivekit.voicelounge.coguest.reject_apply'),
                            style: _ActionStyle.destructive,
                            enabled: !session.pendingCoGuestUsers.contains(user.userID),
                            onTap: () => session.rejectSeatApplication(user.userID),
                          ),
                        ],
                      ),
                  ],
                ),
              ]);
            },
          )),
        ]),
      ),
    );
  }
}

class _CoGuestCard extends StatelessWidget {
  const _CoGuestCard({required this.title, required this.empty, required this.rows});

  final String title;
  final String empty;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: VoiceLoungeTheme.card, borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 17),
              child: Text(title,
                  style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 13, fontWeight: FontWeight.w500))),
          if (rows.isNotEmpty) const Divider(height: 1, indent: 16, endIndent: 16, color: Color(0x1FFFFFFF)),
          if (rows.isEmpty)
            SizedBox(
                height: 118,
                child: Center(child: Text(empty, style: const TextStyle(color: Colors.white54, fontSize: 14))))
          else
            ...rows,
        ]),
      );
}

enum _ActionStyle { tinted, destructive, disabled }

class _RowAction {
  const _RowAction({
    required this.key,
    required this.label,
    required this.style,
    required this.onTap,
    this.enabled = true,
    this.showsMic = false,
  });

  final String key;
  final String label;
  final _ActionStyle style;
  final Future<void> Function() onTap;
  final bool enabled;
  final bool showsMic;
}

class _CoGuestRow extends StatelessWidget {
  const _CoGuestRow({required this.user, required this.skin, required this.actions});

  final LiveUserInfo user;
  final VoiceLoungeSkin skin;
  final List<_RowAction> actions;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 72,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 12),
          child: Row(children: <Widget>[
            VoiceLoungeAvatar(url: user.avatarURL, name: user.userName, size: 44),
            const SizedBox(width: 14),
            Expanded(
                child: Text(user.userName.isEmpty ? user.userID : user.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 14))),
            const SizedBox(width: 10),
            for (int i = 0; i < actions.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 8),
              _ActionButton(action: actions[i], skin: skin, userID: user.userID),
            ],
          ]),
        ),
      );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.skin, required this.userID});

  final _RowAction action;
  final VoiceLoungeSkin skin;
  final String userID;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeTheme theme = VoiceLoungeTheme(skin);
    final (Color fill, Color stroke) = switch (action.style) {
      _ActionStyle.tinted => (theme.deep.withValues(alpha: 0.55), theme.mid.withValues(alpha: 0.8)),
      _ActionStyle.destructive => (
          VoiceLoungeTheme.rose.withValues(alpha: 0.55),
          VoiceLoungeTheme.rose.withValues(alpha: 0.8)
        ),
      _ActionStyle.disabled => (const Color(0x0FFFFFFF), const Color(0x0FFFFFFF)),
    };
    final bool disabledStyle = action.style == _ActionStyle.disabled;
    return Opacity(
      opacity: action.enabled || disabledStyle ? 1 : 0.5,
      child: GestureDetector(
        key: ValueKey<String>('voice_lounge_${action.key}_$userID'),
        behavior: HitTestBehavior.opaque,
        onTap: action.enabled ? () => unawaited(action.onTap()) : null,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration:
              BoxDecoration(color: fill, borderRadius: BorderRadius.circular(10), border: Border.all(color: stroke)),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
            if (action.showsMic) ...<Widget>[
              Image.asset('assets/livekit_coguest_mic.png', package: 'tencent_live_uikit', width: 14, height: 14),
              const SizedBox(width: 4),
            ],
            Text(action.label,
                style: TextStyle(
                    color: disabledStyle ? const Color(0x66FFFFFF) : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

class _AudienceControls extends StatelessWidget {
  const _AudienceControls({required this.session});

  final VoiceLoungeSession session;

  @override
  Widget build(BuildContext context) {
    final LiveUserInfo? inviter = session.pendingHostInvitation;
    final bool onSeat =
        session.stores!.seat.liveSeatState.seatList.value.any((seat) => seat.userInfo.userID == session.selfUserID);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
        if (inviter != null) ...<Widget>[
          Text(
              vlFormat('tuilivekit.voicelounge.coguest.invitation',
                  <String>[inviter.userName.isEmpty ? inviter.userID : inviter.userName]),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 16),
          VoiceLoungePrimaryButton(
              label: vl('tuilivekit.voicelounge.coguest.accept'),
              onTap: () => unawaited(session.respondToSeatInvitation(true))),
          TextButton(
              onPressed: () => unawaited(session.respondToSeatInvitation(false)),
              child: Text(vl('tuilivekit.voicelounge.coguest.reject'))),
        ] else
          VoiceLoungePrimaryButton(
            label: vl(onSeat
                ? 'tuilivekit.voicelounge.seat.leave'
                : session.isApplyingForSeat
                    ? 'tuilivekit.voicelounge.coguest.cancel'
                    : 'tuilivekit.voicelounge.coguest.apply'),
            isEnabled: !session.pendingCoGuestUsers.contains(session.selfUserID),
            onTap: () => unawaited(onSeat
                ? session.leaveGuestSeat()
                : session.isApplyingForSeat
                    ? session.cancelSeatApplication()
                    : session.applyForSeat(-1)),
          ),
      ]),
    );
  }
}
