import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_name_and_role.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/joined_participants_section.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_manage_bar.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/participant_search_empty.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/participant_list/pending_participants_section.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/user_picker/user_picker.dart';

class ParticipantList extends StatefulWidget {
  const ParticipantList({super.key});

  @override
  State<ParticipantList> createState() => _ParticipantListState();
}

class _ParticipantListState extends State<ParticipantList> {
  late final RoomParticipantStore _store = RoomParticipantStore.create(
    RoomStore.shared.state.currentRoom.value?.roomID ?? '',
  );

  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  late final Listenable _changes = Listenable.merge([
    _store.state.participantList,
    _store.state.pendingParticipantList,
    RoomStore.shared.state.currentRoom,
    _search,
  ]);

  bool _isPickerOpen = false;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _changes,
      builder: (context, _) {
        final participantCount =
            RoomStore.shared.state.currentRoom.value?.participantCount ?? 0;

        final searchKeyword = _search.text.trim();
        final joinedParticipants = _store.state.participantList.value;
        final pendingParticipants = _store.state.pendingParticipantList.value;
        final visibleJoinedParticipants = _filterParticipantsByKeyword(
          joinedParticipants,
          searchKeyword,
        );
        final visiblePendingParticipants = _filterParticipantsByKeyword(
          pendingParticipants,
          searchKeyword,
        );
        final isSearchEmpty =
            searchKeyword.isNotEmpty &&
            visibleJoinedParticipants.isEmpty &&
            visiblePendingParticipants.isEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _buildSearchBar(),
            ),
            Expanded(
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(scrollbars: false),
                child: CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        isSearchEmpty ? 0 : 12,
                      ),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (visibleJoinedParticipants.isNotEmpty)
                            JoinedParticipantsSection(
                              store: _store,
                              participants: visibleJoinedParticipants,
                              headerBuilder: (isCollapsed, onToggle) =>
                                  _buildSectionHeader(
                                    title: AppLocalizations.of(
                                      context,
                                    ).participantsJoined,
                                    count: participantCount,
                                    isCollapsed: isCollapsed,
                                    onToggle: onToggle,
                                  ),
                            ),
                          if (searchKeyword.isEmpty ||
                              visiblePendingParticipants.isNotEmpty)
                            PendingParticipantsSection(
                              participants: visiblePendingParticipants,
                              headerBuilder: (isCollapsed, onToggle, action) =>
                                  _buildSectionHeader(
                                    title: AppLocalizations.of(
                                      context,
                                    ).participantsPending,
                                    count: visiblePendingParticipants.length,
                                    hasDivider: true,
                                    isCollapsed: isCollapsed,
                                    onToggle: onToggle,
                                    action: action,
                                  ),
                            ),
                        ],
                      ),
                    ),
                    if (isSearchEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: ParticipantSearchEmpty(
                            query: searchKeyword,
                            onClear: _clearSearch,
                            onInvite: _openPicker,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const ParticipantManageBar(),
            UserPicker(
              open: _isPickerOpen,
              joinedAndPendingUserIDs: {
                for (final participant in [
                  ...joinedParticipants,
                  ...pendingParticipants,
                ])
                  participant.userID,
              },
              onConfirm: (userIDs) {
                _closePicker();
                unawaited(
                  PendingParticipantsSection.callUserToRoom(context, userIDs),
                );
              },
              onClose: _closePicker,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar() {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: RoomKitInput(
              controller: _search,
              focusNode: _searchFocus,
              size: RoomKitInputSize.sm,
              placeholder: l10n.participantsSearchPlaceholder,
              prefix: const RoomKitIcon(name: RoomKitIconName.search),
            ),
          ),
          RoomKitButton(
            icon: RoomKitIconName.userPlus,
            pill: true,
            semanticsLabel: l10n.participantsInvite,
            onPressed: _openPicker,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required int count,
    required bool isCollapsed,
    required VoidCallback onToggle,
    bool hasDivider = false,
    Widget? action,
  }) {
    final colors = RoomKitTheme.of(context).colors;
    final fontSize = RoomKitTheme.of(context).fontSizes.small;
    return Container(
      margin: hasDivider ? const EdgeInsets.only(top: 10) : null,
      padding: hasDivider ? const EdgeInsets.only(top: 8) : null,
      decoration: hasDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: colors.borderSubtle)),
            )
          : null,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Flexible(
              child: RoomKitPressable(
                onPressed: onToggle,
                builder: (context, isHovered, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    AnimatedRotation(
                      turns: isCollapsed ? -0.25 : 0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.ease,
                      child: RoomKitIcon(
                        name: RoomKitIconName.collapse,
                        size: 12,
                        color: colors.foregroundTertiary,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          color: isHovered
                              ? colors.foregroundPrimary
                              : colors.foregroundSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: colors.foregroundTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }

  List<RoomParticipant> _filterParticipantsByKeyword(
    List<RoomParticipant> participants,
    String searchKeyword,
  ) {
    final keyword = searchKeyword.toLowerCase();
    if (keyword.isEmpty) {
      return participants;
    }
    return [
      for (final participant in participants)
        if (participant.displayName.toLowerCase().contains(keyword) ||
            participant.userName.toLowerCase().contains(keyword))
          participant,
    ];
  }

  void _clearSearch() {
    _search.clear();
    _searchFocus.requestFocus();
  }

  void _openPicker() => setState(() => _isPickerOpen = true);

  void _closePicker() => setState(() => _isPickerOpen = false);
}
