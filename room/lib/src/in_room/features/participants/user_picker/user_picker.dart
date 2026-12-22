import 'dart:async';
import 'dart:collection';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

class UserPicker extends StatefulWidget {
  const UserPicker({
    super.key,
    required this.open,
    this.isScheduling = false,
    this.disabledUserIDs = const {},
    this.initialSelectedUserIDs = const {},
    required this.onConfirm,
    required this.onClose,
  });

  final bool open;
  final bool isScheduling;
  final Set<String> disabledUserIDs;
  final Set<String> initialSelectedUserIDs;
  final ValueChanged<List<String>> onConfirm;
  final VoidCallback onClose;

  @override
  State<UserPicker> createState() => _UserPickerState();
}

class _UserPickerState extends State<UserPicker> {
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  final LinkedHashSet<String> _selectedUserIDs = LinkedHashSet<String>();
  late final Listenable _changes = Listenable.merge([
    RoomKitConfig.contacts,
    ContactStore.shared.state.friendList,
    _search,
  ]);

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _prepareOpen();
    }
  }

  @override
  void didUpdateWidget(covariant UserPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !oldWidget.open) {
      _prepareOpen();
    } else {
      _selectedUserIDs.removeWhere(widget.disabledUserIDs.contains);
    }
  }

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
        final selfUserID =
            LoginStore.shared.loginState.loginUserInfo?.userID.trim() ?? '';
        final contacts =
            RoomKitConfig.contacts.value ??
            ContactStore.shared.state.friendList.value;
        final contactsByUserID = {
          for (final contact in contacts)
            if (contact.userID.trim() != selfUserID) contact.userID: contact,
        };
        final keyword = _search.text.trim().toLowerCase();
        final matchedContacts = keyword.isEmpty
            ? contactsByUserID.values.toList()
            : [
                for (final contact in contactsByUserID.values)
                  if (contact.displayName.toLowerCase().contains(keyword) ||
                      contact.userID.toLowerCase().contains(keyword))
                    contact,
              ];
        final selectedContacts = [
          for (final userID in _selectedUserIDs)
            if (contactsByUserID[userID] case final contact?)
              contact
            else if (widget.isScheduling)
              ContactInfo(userID: userID),
        ];
        return RoomKitTheme.of(context).isMobile
            ? _buildMobilePopup(matchedContacts, selectedContacts)
            : _buildDesktopDialog(matchedContacts, selectedContacts);
      },
    );
  }

  Widget _buildDesktopDialog(
    List<ContactInfo> matchedContacts,
    List<ContactInfo> selectedContacts,
  ) {
    final bodyHeight = (MediaQuery.sizeOf(context).height - 48 - 140).clamp(
      160.0,
      380.0,
    );
    return RoomKitDialog(
      open: widget.open,
      title: AppLocalizations.of(context).userPickerTitle,
      width: 640,
      centerOnMobile: false,
      onClose: widget.onClose,
      body: SizedBox(
        height: bodyHeight,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: _buildDesktopContactPane(matchedContacts),
              ),
              Expanded(
                flex: 2,
                child: _buildDesktopPickedPane(selectedContacts),
              ),
            ],
          ),
        ),
      ),
      footer: _buildDesktopFooter(selectedContacts),
    );
  }

  Widget _buildDesktopContactPane(List<ContactInfo> matchedContacts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 16, bottom: 8),
          child: _buildSearchInput(),
        ),
        Expanded(child: _buildContactList(matchedContacts)),
      ],
    );
  }

  Widget _buildDesktopPickedPane(List<ContactInfo> selectedContacts) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: RoomKitTheme.of(context).colors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDesktopPickedHeader(selectedContacts),
          Expanded(child: _buildDesktopPickedList(selectedContacts)),
        ],
      ),
    );
  }

  Widget _buildDesktopPickedHeader(List<ContactInfo> selectedContacts) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 36,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.only(left: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.userPickerSelectedCount('${selectedContacts.length}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                fontWeight: FontWeight.w500,
                color: tokens.colors.foregroundSecondary,
              ),
            ),
          ),
          SizedBox(
            height: 24,
            child: RoomKitButton(
              variant: RoomKitButtonVariant.subtle,
              size: RoomKitButtonSize.sm,
              onPressed: selectedContacts.isEmpty
                  ? null
                  : () => setState(_selectedUserIDs.clear),
              child: Text(l10n.userPickerClear),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopPickedList(List<ContactInfo> selectedContacts) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    if (selectedContacts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: Text(
            l10n.userPickerPickedEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: tokens.fontSizes.small,
              color: tokens.colors.foregroundTertiary,
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      itemCount: selectedContacts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 2),
      itemBuilder: (context, index) {
        final contact = selectedContacts[index];
        return _ContactRow(
          key: ValueKey(contact.userID),
          contact: contact,
          trailing: (isHovered) => Opacity(
            opacity: isHovered ? 1 : 0,
            child: RoomKitButton(
              icon: RoomKitIconName.close,
              variant: RoomKitButtonVariant.subtle,
              semanticsLabel: l10n.userPickerRemove,
              onPressed: () => _toggle(contact.userID),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopFooter(List<ContactInfo> selectedContacts) {
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: RoomKitTheme.of(context).colors.border),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 10,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 80),
            child: RoomKitButton(
              variant: RoomKitButtonVariant.ghost,
              size: RoomKitButtonSize.sm,
              onPressed: widget.onClose,
              child: Text(AppLocalizations.of(context).roomCommonCancel),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 80),
            child: RoomKitButton(
              variant: RoomKitButtonVariant.primary,
              size: RoomKitButtonSize.sm,
              onPressed: _confirmAction(selectedContacts),
              child: Text(_confirmLabel(selectedContacts)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobilePopup(
    List<ContactInfo> matchedContacts,
    List<ContactInfo> selectedContacts,
  ) {
    final l10n = AppLocalizations.of(context);
    return RoomKitPopup(
      open: widget.open,
      title: l10n.userPickerTitle,
      heightFactor: 0.84,
      onClose: (_) => widget.onClose(),
      start: RoomKitPopupButton(
        label: l10n.roomCommonCancel,
        onPressed: widget.onClose,
      ),
      end: RoomKitPopupButton(
        label: _confirmLabel(selectedContacts),
        isPrimary: true,
        onPressed: _confirmAction(selectedContacts),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: _buildSearchInput(),
          ),
          if (selectedContacts.isNotEmpty)
            _buildMobilePickedAvatarRow(selectedContacts),
          Expanded(child: _buildContactList(matchedContacts)),
        ],
      ),
    );
  }

  Widget _buildMobilePickedAvatarRow(List<ContactInfo> selectedContacts) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.colors.border)),
      ),
      child: Row(
        spacing: 10,
        children: [
          Text(
            AppLocalizations.of(
              context,
            ).userPickerSelectedCount('${selectedContacts.length}'),
            style: TextStyle(
              fontSize: tokens.fontSizes.medium,
              color: tokens.colors.foregroundSecondary,
            ),
          ),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: selectedContacts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) => Center(
                child: RoomKitAvatar(
                  key: ValueKey(selectedContacts[index].userID),
                  src: selectedContacts[index].avatarURL,
                  alt: selectedContacts[index].displayName,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchInput() {
    final isMobile = RoomKitTheme.of(context).isMobile;
    return RoomKitInput(
      controller: _search,
      focusNode: _searchFocus,
      autofocus: !isMobile,
      clearable: !isMobile,
      placeholder: AppLocalizations.of(context).participantsSearchPlaceholder,
      size: RoomKitInputSize.sm,
      height: 36,
      prefix: const RoomKitIcon(name: RoomKitIconName.search),
    );
  }

  Widget _buildContactList(List<ContactInfo> contacts) {
    final tokens = RoomKitTheme.of(context);
    if (contacts.isEmpty) {
      return Center(
        child: Text(
          AppLocalizations.of(context).participantsContactEmpty,
          style: TextStyle(
            fontSize: tokens.fontSizes.medium,
            color: tokens.colors.foregroundTertiary,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: tokens.isMobile
          ? const EdgeInsets.fromLTRB(8, 4, 8, 8)
          : const EdgeInsets.only(right: 8, bottom: 8),
      itemCount: contacts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 2),
      itemBuilder: (context, index) {
        final contact = contacts[index];
        final isInvited = widget.disabledUserIDs.contains(contact.userID);
        final row = _ContactRow(
          key: ValueKey(contact.userID),
          contact: contact,
          subtitle: isInvited
              ? AppLocalizations.of(context).participantsContactInvited
              : null,
          onPressed: isInvited ? null : () => _toggle(contact.userID),
          trailing: (_) => IgnorePointer(
            child: RoomKitCheckbox(
              circular: true,
              checked: _selectedUserIDs.contains(contact.userID) || isInvited,
              semanticsLabel: contact.displayName,
            ),
          ),
        );
        return isInvited
            ? Opacity(opacity: tokens.disabledOpacity, child: row)
            : row;
      },
    );
  }

  String _confirmLabel(List<ContactInfo> selectedContacts) {
    final l10n = AppLocalizations.of(context);
    if (widget.isScheduling) {
      return l10n.roomCommonConfirm;
    }
    return selectedContacts.isEmpty
        ? l10n.userPickerInvite
        : l10n.userPickerInviteCount('${selectedContacts.length}');
  }

  VoidCallback? _confirmAction(List<ContactInfo> selectedContacts) {
    if (!widget.isScheduling && selectedContacts.isEmpty) {
      return null;
    }
    return () => widget.onConfirm([
      for (final contact in selectedContacts) contact.userID,
    ]);
  }

  void _prepareOpen() {
    _search.clear();
    _selectedUserIDs
      ..clear()
      ..addAll(widget.initialSelectedUserIDs);
    if (RoomKitConfig.contacts.value == null) {
      unawaited(_loadFriends());
    }
  }

  Future<void> _loadFriends() async {
    final result = await ContactStore.shared.loadFriends();
    if (!result.isSuccess && mounted) {
      RoomError.showToast(context, result);
    }
  }

  void _toggle(String userID) {
    if (widget.disabledUserIDs.contains(userID)) {
      return;
    }
    if (!RoomKitTheme.of(context).isMobile && _search.text.trim().isNotEmpty) {
      _search.clear();
      _searchFocus.requestFocus();
    }
    setState(() {
      if (!_selectedUserIDs.remove(userID)) {
        _selectedUserIDs.add(userID);
      }
    });
  }
}

class _ContactRow extends StatefulWidget {
  const _ContactRow({
    super.key,
    required this.contact,
    required this.trailing,
    this.subtitle,
    this.onPressed,
  });

  final ContactInfo contact;
  final Widget Function(bool isHovered) trailing;
  final String? subtitle;
  final VoidCallback? onPressed;

  @override
  State<_ContactRow> createState() => _ContactRowState();
}

class _ContactRowState extends State<_ContactRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    if (widget.onPressed != null) {
      return RoomKitPressable(
        semanticsLabel: widget.contact.displayName,
        onPressed: widget.onPressed,
        builder: (context, isHovered, isPressed) =>
            _buildRow(isHovered || isPressed),
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: _buildRow(_isHovered && RoomKitTheme.of(context).supportsHover),
    );
  }

  Widget _buildRow(bool isHovered) {
    final tokens = RoomKitTheme.of(context);
    final hover = tokens.colors.backgroundHover;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.ease,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isHovered ? hover : hover.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
      ),
      child: Row(
        spacing: 10,
        children: [
          RoomKitAvatar(
            src: widget.contact.avatarURL,
            alt: widget.contact.displayName,
            size: 32,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.contact.displayName,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    fontWeight: FontWeight.w500,
                    height: 18 / tokens.fontSizes.medium,
                    color: tokens.colors.foregroundPrimary,
                  ),
                ),
                if (widget.subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      widget.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.small,
                        color: tokens.colors.foregroundTertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          widget.trailing(isHovered),
        ],
      ),
    );
  }
}

extension _ContactDisplayName on ContactInfo {
  String get displayName => [nickname, friendRemark, userID]
      .firstWhere(
        (name) => name != null && name.trim().isNotEmpty,
        orElse: () => userID,
      )!
      .trim();
}
