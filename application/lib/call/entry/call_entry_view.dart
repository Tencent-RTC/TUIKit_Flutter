import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../common/app_strings.dart';
import '../common/call_access_toast.dart';
import 'call_entry_state.dart';
import 'entry_contact_controller.dart';

const _brand = Color(0xff1c66e6);
const _background = Color(0xfff2f3f5);
const _fill = Color(0xffe9ebef);
const _ink = Color(0xff18191c);
const _secondary = Color(0xff8f959e);
const _muted = Color(0xffa6abb3);
const _arrow = Color(0xffc3c7cc);
const _line = Color(0xffeef0f2);
const _border = Color(0xffdcdfe3);
const _disabled = Color(0xffa9bede);

class CallEntryView extends StatefulWidget {
  const CallEntryView({
    super.key,
    required this.contacts,
    required this.selection,
    required this.busy,
    required this.onCall,
    required this.onCaptionsChanged,
    required this.onMoreSettings,
  });

  final EntryContactController contacts;
  final CallEntrySelection selection;
  final bool busy;
  final VoidCallback onCall;
  final ValueChanged<bool> onCaptionsChanged;
  final VoidCallback onMoreSettings;

  @override
  State<CallEntryView> createState() => _CallEntryViewState();
}

class _CallEntryViewState extends State<CallEntryView> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  EntryContactController get _contacts => widget.contacts;
  CallEntrySelection get _selection => widget.selection;
  String _text(String key, [Object? value]) => AppStrings.of(context, key, value);

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    _focus.unfocus();
    final result = await _contacts.submitSearch(query);
    if (!mounted) return;
    if (result.consumed) _input.clear();
    if (result.feedback case final feedback?) showCallEntryFeedback(context, feedback, result.detail);
  }

  void _select(ContactInfo contact) {
    final consume = _contacts.showingResults && !_contacts.isSelected(contact);
    final feedback = _contacts.toggle(contact);
    if (feedback != null) {
      showCallEntryFeedback(context, feedback);
    } else if (consume) {
      _input.clear();
      _contacts.clearSearch();
      _focus.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: Text(_text('call'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          centerTitle: true,
          toolbarHeight: 44,
          automaticallyImplyLeading: false,
          backgroundColor: _background,
          foregroundColor: _ink,
          scrolledUnderElevation: 0,
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: ListenableBuilder(
              listenable: _contacts,
              builder: (context, _) => LayoutBuilder(
                builder: (context, bounds) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _searchRow(),
                    const SizedBox(height: 10),
                    Expanded(child: _contactList(bounds.maxHeight)),
                    const SizedBox(height: 20),
                    _bottomBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _searchRow() => SizedBox(
        height: 40,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([_input, _focus]),
                builder: (context, _) {
                  final active = _focus.hasFocus || _input.text.isNotEmpty;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: active ? Colors.white : _fill,
                      borderRadius: BorderRadius.circular(10),
                      border: active ? Border.all(color: _brand, width: 1.5) : null,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(width: 10),
                        _asset('icon_search', 17),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _input,
                            focusNode: _focus,
                            enabled: !widget.busy,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.search,
                            textAlignVertical: TextAlignVertical.center,
                            style: const TextStyle(fontSize: 14, color: _ink),
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.zero,
                              border: const OutlineInputBorder(borderSide: BorderSide.none),
                              hintText: _text(_contacts.isFull ? 'callSearchFull' : 'callSearchHint'),
                              hintStyle: const TextStyle(fontSize: 14, color: _muted),
                            ),
                            onSubmitted: _contacts.isFull ? null : _search,
                            contextMenuBuilder: (context, field) => AdaptiveTextSelectionToolbar.buttonItems(
                              anchors: field.contextMenuAnchors,
                              buttonItems: [
                                for (final item in field.contextMenuButtonItems)
                                  if (item.type == ContextMenuButtonType.paste)
                                    item.copyWith(onPressed: () async {
                                      final clip = await Clipboard.getData(Clipboard.kTextPlain);
                                      if (!mounted || !_focus.hasFocus) return;
                                      final value = clip?.text?.trim() ?? '';
                                      if (CallEntrySelection.idSeparators.hasMatch(value)) {
                                        ContextMenuController.removeAny();
                                        await _search(value);
                                      } else {
                                        item.onPressed?.call();
                                      }
                                    })
                                  else
                                    item,
                              ],
                            ),
                          ),
                        ),
                        if (_input.text.isNotEmpty)
                          Semantics(
                            button: true,
                            label: _text('callClearInput'),
                            child: InkWell(
                              onTap: () {
                                _input.clear();
                                _contacts.clearSearch();
                                _focus.requestFocus();
                              },
                              child: SizedBox(
                                width: 34,
                                height: 40,
                                child: Center(
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(color: _arrow, shape: BoxShape.circle),
                                    child: const Text('×', style: TextStyle(color: Colors.white, fontSize: 13)),
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 34),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              style: _filled(10, 14, FontWeight.w500),
              onPressed: _contacts.isFull || widget.busy ? null : () => _search(_input.text),
              child: Text(_text('callSearch')),
            ),
          ],
        ),
      );

  Widget _contactList(double height) {
    final rows = _contacts.visibleContacts;
    final selected = _contacts.selected.toList();
    // Keep the list scrollable and let the chips join it when the keyboard leaves little room.
    final inlineSelection = height < 400;
    final chips = selected.isEmpty ? null : _selectedSection(selected);
    final list = CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (inlineSelection && chips != null) SliverToBoxAdapter(child: chips),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_text(_contacts.showingResults ? 'callSearchResults' : 'callFriends'), style: _hint),
                if (_contacts.showingResults && rows.isNotEmpty)
                  Text(_text('callMatchCount', rows.length), style: _hint),
              ],
            ),
          ),
        ),
        if (rows.isEmpty)
          SliverToBoxAdapter(child: _emptyState())
        else
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) =>
                _contactRow(rows[index], first: index == 0, last: index == rows.length - 1),
          ),
      ],
    );
    return inlineSelection || chips == null ? list : Column(children: [chips, Expanded(child: list)]);
  }

  Widget _selectedSection(List<ContactInfo> selected) {
    final remaining = (CallEntrySelection.maxCallees - selected.length).toString();
    final parts = _text('callRemaining').split('{value}');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: parts.first),
                      TextSpan(text: remaining, style: const TextStyle(color: _brand, fontWeight: FontWeight.w600)),
                      TextSpan(text: parts.last),
                    ]),
                    style: _hint),
              ),
              _textAction(_text('callClearSelection'), _contacts.clearSelection, size: 12),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(minHeight: 52, maxHeight: 212),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: _fill),
            child: SingleChildScrollView(
              primary: false,
              child: Wrap(spacing: 8, runSpacing: 8, children: [for (final contact in selected) _chip(contact)]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(ContactInfo contact) {
    final name = EntryContactController.displayName(contact);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.only(left: 4, right: 6),
        child: SizedBox(
          height: 32,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _avatar(contact, 24),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 84),
                child: Text(name, style: const TextStyle(fontSize: 13, color: _ink), overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 6),
              Semantics(
                button: true,
                label: _text('callRemoveContact', name),
                child: InkWell(
                  onTap: () => _contacts.remove(contact),
                  child: const SizedBox(width: 20, height: 32, child: Center(child: Text('×', style: _hint))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contactRow(ContactInfo contact, {required bool first, required bool last}) {
    final remote = _contacts.showingRemote;
    final selected = _contacts.isSelected(contact);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(first ? 12 : 0), bottom: Radius.circular(last ? 12 : 0)),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        selected: selected,
        child: InkWell(
          onTap: widget.busy || (remote && selected) ? null : () => _select(contact),
          child: Column(
            children: [
              if (!first) const Divider(height: 0, thickness: 0, color: _line),
              Container(
                constraints: const BoxConstraints(minHeight: 58),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _avatar(contact, 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(EntryContactController.displayName(contact),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: _ink, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(AppStrings.of(context, 'callUserId', contact.userID),
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: _hint),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (remote)
                      Text(_text(selected ? 'callContactAdded' : 'callContactAdd'),
                          style:
                              TextStyle(color: selected ? _muted : _brand, fontSize: 14, fontWeight: FontWeight.w600))
                    else ...[
                      DecoratedBox(
                        decoration:
                            BoxDecoration(color: _brand.withValues(alpha: .18), borderRadius: BorderRadius.circular(9)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          child: Text(_text('callFriendTag'), style: const TextStyle(color: _brand, fontSize: 10)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? _brand : Colors.transparent,
                          border: Border.all(color: selected ? _brand : _arrow, width: 1.5),
                        ),
                        child: selected ? _asset('icon_check', 12) : null,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    final searching = _contacts.showingResults;
    final loading = !searching && _contacts.loading;
    final failed = !searching && _contacts.loadFailed;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 190),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!loading) ...[_asset('icon_empty_person', 34), const SizedBox(height: 10)],
            Text(
              _text(searching
                  ? 'callNoMatches'
                  : loading
                      ? 'callLoadingFriends'
                      : failed
                          ? 'callLoadFriendsFailed'
                          : 'callNoFriends'),
              style: const TextStyle(color: _secondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            if (failed)
              _textAction(_text('retry'), _contacts.reload, size: 13)
            else if (!loading) ...[
              const SizedBox(height: 6),
              Text(_text(searching ? 'callNoMatchesHint' : 'callNoFriendsHint'),
                  style: const TextStyle(color: _muted, fontSize: 12), textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    final video = _selection.media == CallMediaType.video;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _parameter(
                        Text(_choice(video ? 'callVideo' : 'callAudio')),
                        () => setState(() {
                              _selection.media = video ? CallMediaType.audio : CallMediaType.video;
                            })),
                    const SizedBox(width: 8),
                    _parameter(
                      Text(_text('callCaptions', _text(_selection.captions ? 'callOn' : 'callOff'))),
                      () {
                        setState(() => _selection.captions = !_selection.captions);
                        widget.onCaptionsChanged(_selection.captions);
                      },
                      active: _selection.captions,
                    ),
                    if (video) ...[
                      const SizedBox(width: 8),
                      _parameter(Text(_choice(_selection.resolution.label)), _chooseResolution),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            _parameter(_asset('icon_settings', 18), widget.onMoreSettings, label: _text('callMoreSettings')),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: FilledButton(
            style: _filled(12, 17, FontWeight.w600),
            onPressed: widget.busy || _contacts.selected.isEmpty ? null : widget.onCall,
            child: Text(_text('startCall')),
          ),
        ),
      ],
    );
  }

  String _choice(String key) => '${_text(key)} ▾';

  Future<void> _chooseResolution() async {
    _focus.unfocus();
    final picked = await showModalBottomSheet<CallEntryResolution>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: const Color(0x6b0a0c10),
      isScrollControlled: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .7),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(_text('callVideoQuality'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    Positioned(
                      right: 12,
                      child: Semantics(
                        label: _text('cancel'),
                        button: true,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          child: SizedBox.square(
                            dimension: 36,
                            child: Center(
                              child: Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: Color(0xffeef0f4), shape: BoxShape.circle),
                                child: const Text('×', style: TextStyle(color: _secondary, fontSize: 14)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 0, thickness: 0, color: _line),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final option in CallEntryResolution.values) ...[
                      if (option != CallEntryResolution.values.first)
                        const Divider(height: 0, thickness: 0, color: _line),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        minTileHeight: 52,
                        selected: option == _selection.resolution,
                        selectedColor: _brand,
                        textColor: _ink,
                        title: Text(_text(option.label),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: option == _selection.resolution ? FontWeight.w600 : FontWeight.w400)),
                        trailing: option == _selection.resolution
                            ? const Text('✓',
                                style: TextStyle(color: _brand, fontSize: 15, fontWeight: FontWeight.bold))
                            : null,
                        onTap: () => Navigator.pop(context, option),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && picked != null) setState(() => _selection.resolution = picked);
  }

  Widget _parameter(Widget child, VoidCallback action, {bool active = false, String? label}) => Semantics(
        label: label,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(30, 28),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: EdgeInsets.symmetric(horizontal: label == null ? 12 : 0),
            foregroundColor: active ? _brand : _ink,
            backgroundColor: Colors.white,
            textStyle: const TextStyle(fontSize: 12),
            side: BorderSide(color: active ? _brand : _border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: widget.busy ? null : action,
          child: child,
        ),
      );
}

const _hint = TextStyle(fontSize: 12, color: _secondary);

Widget _asset(String name, double size) => SvgPicture.asset('assets/call/$name.svg', width: size, height: size);

Widget _avatar(ContactInfo contact, double size) {
  final url = contact.avatarURL ?? '';
  final fallback = Image.asset('assets/call/default_avatar.png', fit: BoxFit.cover);
  return SizedBox.square(
    dimension: size,
    child: ClipOval(
        child: url.isEmpty
            ? fallback
            : Image.network(url,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, synchronous) => frame == null ? fallback : child,
                errorBuilder: (context, error, stack) => fallback)),
  );
}

Widget _textAction(String label, VoidCallback action, {required double size}) => TextButton(
      style: TextButton.styleFrom(
        foregroundColor: _brand,
        minimumSize: const Size(0, 22),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: TextStyle(fontSize: size),
      ),
      onPressed: action,
      child: Text(label),
    );

ButtonStyle _filled(double radius, double size, FontWeight weight) => FilledButton.styleFrom(
      backgroundColor: _brand,
      disabledBackgroundColor: _disabled,
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      textStyle: TextStyle(fontSize: size, fontWeight: weight),
    );

void showCallEntryFeedback(BuildContext context, String key, [String detail = '']) {
  final message = AppStrings.of(context, key, detail);
  CallAccessToast.show(context, message);
}
