import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import '../schedule_time.dart';
import 'schedule_header.dart';

typedef ScheduleMember = ({
  String userID,
  String name,
  String? avatarURL,
  bool isHost,
});
typedef ScheduleFace = ({String name, String? avatarURL});

List<ScheduleMember> resolveScheduleMembers(
  RoomInfo room,
  List<RoomUser>? attendees,
) {
  final self = LoginStore.shared.loginState.loginUserInfo;
  final contacts = scheduleContactsByUserID(excludeSelf: false);
  final result = <ScheduleMember>[];
  String first(List<String?> values) => values
      .map((s) => s?.trim() ?? '')
      .firstWhere((s) => s.isNotEmpty, orElse: () => '');
  for (final user in scheduleMembers(room, attendees)) {
    final id = user.userID.trim();
    final contact = contacts[id];
    final me = id.isNotEmpty && id == self?.userID.trim() ? self : null;
    final host = result.isEmpty;
    final name = first([
      user.userName,
      me?.nickname,
      if (contact != null) scheduleContactDisplayName(contact),
      id,
    ]);
    if (!host && name.isEmpty) continue;
    final avatar = first([user.avatarURL, me?.avatarURL, contact?.avatarURL]);
    result.add((
      userID: id,
      name: name,
      avatarURL: avatar.isEmpty ? null : avatar,
      isHost: host,
    ));
  }
  return result;
}

String scheduleMemberCount(AppLocalizations l10n, int count) => count > 3
    ? l10n.scheduleMembersMore('$count')
    : l10n.scheduleMembersCount('$count');

Widget scheduleFace(RoomKitTokens tokens, ScheduleFace face) => DecoratedBox(
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    border: Border.all(
      color: tokens.colors.backgroundSurface,
      width: 1.5,
      strokeAlign: BorderSide.strokeAlignOutside,
    ),
  ),
  child: RoomKitAvatar(src: face.avatarURL, alt: face.name, size: 24),
);

Widget scheduleFaceStack(RoomKitTokens tokens, List<ScheduleFace> faces) =>
    SizedBox(
      width: 24 + 18.0 * (faces.length - 1),
      height: 24,
      child: Stack(
        children: [
          for (var i = 0; i < faces.length; i++)
            Positioned(left: 18.0 * i, child: scheduleFace(tokens, faces[i])),
        ],
      ),
    );

class ScheduleMembers extends StatefulWidget {
  const ScheduleMembers({super.key, required this.members});

  final List<ScheduleMember> members;

  @override
  State<ScheduleMembers> createState() => _ScheduleMembersState();
}

class _ScheduleMembersState extends State<ScheduleMembers> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Material(
      color: tokens.colors.backgroundCanvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScheduleHeader(
            title: l10n.scheduleParticipantsTitle('${widget.members.length}'),
            onBack: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: RoomKitInput(
              controller: _search,
              size: RoomKitInputSize.sm,
              height: 36,
              clearable: true,
              placeholder: l10n.participantsSearchPlaceholder,
              prefix: const RoomKitIcon(name: RoomKitIconName.search),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _search,
                builder: (_, value, _) {
                  final query = value.text.trim().toLowerCase();
                  final matches = widget.members.where(
                    (m) =>
                        m.name.toLowerCase().contains(query) ||
                        m.userID.toLowerCase().contains(query),
                  );
                  if (matches.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Text(
                          l10n.participantsSearchEmpty,
                          style: TextStyle(
                            fontSize: tokens.fontSizes.medium,
                            color: tokens.colors.foregroundTertiary,
                          ),
                        ),
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: scheduleGroup(tokens, [
                      for (final member in matches)
                        _member(tokens, l10n, member),
                    ]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _member(
    RoomKitTokens tokens,
    AppLocalizations l10n,
    ScheduleMember member,
  ) {
    final colors = tokens.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        spacing: 12,
        children: [
          RoomKitAvatar(src: member.avatarURL, alt: member.name, size: 36),
          Flexible(
            child: Text(
              member.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                color: colors.foregroundPrimary,
              ),
            ),
          ),
          if (member.isHost)
            Container(
              height: 18,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: BorderRadius.circular(tokens.radii.small),
              ),
              child: Text(
                l10n.calendarOwner,
                style: TextStyle(
                  fontSize: tokens.fontSizes.extraSmall,
                  fontWeight: FontWeight.w600,
                  color: colors.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
