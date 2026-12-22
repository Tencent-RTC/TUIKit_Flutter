import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/participants/user_picker/user_picker.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_time.dart';

class ScheduleAttendeeField extends StatefulWidget {
  const ScheduleAttendeeField({
    super.key,
    required this.userIDs,
    required this.onChanged,
  });

  final List<String> userIDs;
  final ValueChanged<List<String>> onChanged;

  @override
  State<ScheduleAttendeeField> createState() => _ScheduleAttendeeFieldState();
}

class _ScheduleAttendeeFieldState extends State<ScheduleAttendeeField> {
  final _search = TextEditingController();
  bool _menuOpen = false;
  bool _pickerOpen = false;

  @override
  void initState() {
    super.initState();
    _search.addListener(_onKeywordChanged);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onKeywordChanged() =>
      setState(() => _menuOpen = _search.text.trim().isNotEmpty);

  void _add(String id) {
    _search.clear();
    if (id.isNotEmpty && !widget.userIDs.contains(id)) {
      widget.onChanged([...widget.userIDs, id]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final contacts = scheduleContactsByUserID();
    final keyword = _search.text.trim().toLowerCase();
    bool matchesKeyword(ContactInfo contact) {
      final name = scheduleContactDisplayName(contact).toLowerCase();
      return !widget.userIDs.contains(contact.userID) &&
          (name.contains(keyword) ||
              contact.userID.toLowerCase().contains(keyword));
    }

    final matches = keyword.isEmpty
        ? <ContactInfo>[]
        : contacts.values.where(matchesKeyword).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoomKitPopover(
          open: _menuOpen,
          placement: RoomKitPopoverPlacement.bottom,
          alignment: RoomKitPopoverAlignment.start,
          onClose: () => setState(() => _menuOpen = false),
          content: [
            SizedBox(width: 288, child: _suggestions(tokens, l10n, matches)),
          ],
          child: RoomKitInput(
            controller: _search,
            size: RoomKitInputSize.md,
            height: 44,
            placeholder: l10n.scheduleParticipantsPlaceholder,
            clearable: true,
            onSubmitted: (_) {
              if (matches.isNotEmpty) _add(matches.first.userID);
            },
            suffix: RoomKitPressable(
              onPressed: () => setState(() => _pickerOpen = true),
              semanticsLabel: l10n.schedulePickContacts,
              builder: (_, hovered, _) => Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: hovered ? tokens.colors.backgroundHover : null,
                  borderRadius: BorderRadius.circular(tokens.radii.small),
                ),
                child: RoomKitIcon(
                  name: RoomKitIconName.userPlus,
                  size: 14,
                  color: hovered
                      ? tokens.colors.foregroundPrimary
                      : tokens.colors.foregroundSecondary,
                ),
              ),
            ),
          ),
        ),
        if (widget.userIDs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final id in widget.userIDs)
                  _chip(tokens, id, contacts[id.trim()]),
                _count(
                  tokens,
                  l10n.scheduleAttendeeCount('${widget.userIDs.length}'),
                ),
              ],
            ),
          ),
        UserPicker(
          open: _pickerOpen,
          isScheduling: true,
          initialSelectedUserIDs: {...widget.userIDs},
          onConfirm: (userIDs) {
            setState(() => _pickerOpen = false);
            widget.onChanged(userIDs);
          },
          onClose: () => setState(() => _pickerOpen = false),
        ),
      ],
    );
  }

  Widget _suggestions(
    RoomKitTokens tokens,
    AppLocalizations l10n,
    List<ContactInfo> matches,
  ) {
    final colors = tokens.colors;
    if (matches.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: Text(
          l10n.scheduleAttendeeEmpty,
          style: TextStyle(
            fontSize: tokens.fontSizes.medium,
            color: colors.foregroundTertiary,
          ),
        ),
      );
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView.builder(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 2),
        itemCount: matches.length,
        itemBuilder: (_, index) {
          final contact = matches[index];
          final name = scheduleContactDisplayName(contact);
          return RoomKitPressable(
            onPressed: () => _add(contact.userID),
            semanticsLabel: name,
            builder: (_, hovered, _) => Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: hovered ? colors.backgroundHover : null,
                borderRadius: BorderRadius.circular(tokens.radii.small),
              ),
              child: Row(
                spacing: 8,
                children: [
                  RoomKitAvatar(src: contact.avatarURL, alt: name, size: 20),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.medium,
                        color: colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _chip(RoomKitTokens tokens, String id, ContactInfo? contact) {
    final colors = tokens.colors;
    final name = contact == null ? id : scheduleContactDisplayName(contact);
    return Container(
      height: 28,
      padding: const EdgeInsets.only(left: 4, right: 6),
      decoration: BoxDecoration(
        color: colors.backgroundHover,
        borderRadius: BorderRadius.circular(tokens.radii.extraLarge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoomKitAvatar(src: contact?.avatarURL, alt: name, size: 20),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                color: colors.foregroundPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          RoomKitPressable(
            onPressed: () => widget.onChanged(
              widget.userIDs.where((selected) => selected != id).toList(),
            ),
            semanticsLabel: name,
            builder: (_, hovered, _) => Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: hovered ? colors.backgroundHoverStrong : null,
                shape: BoxShape.circle,
              ),
              child: RoomKitIcon(
                name: RoomKitIconName.close,
                size: 10,
                color: colors.foregroundSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _count(RoomKitTokens tokens, String label) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: tokens.colors.accentSoft,
        borderRadius: BorderRadius.circular(tokens.radii.pill),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: tokens.fontSizes.small,
              fontWeight: FontWeight.w500,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: tokens.colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
