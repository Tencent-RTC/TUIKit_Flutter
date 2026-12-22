import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

import 'call_entry_state.dart';

class EntryContactController extends ChangeNotifier {
  EntryContactController({
    required this.friends,
    required this.loadFriends,
    required this.lookup,
    required this.self,
  }) {
    friends.addListener(notifyListeners);
  }

  final ValueListenable<List<ContactInfo>> friends;
  final Future<CompletionHandler> Function() loadFriends;
  final Future<GetContactInfoCompletionHandler> Function(List<String>) lookup;
  final UserProfile? Function() self;
  final _selected = <String, ContactInfo>{};
  String _query = '';
  ContactInfo? _remote;
  int _searchGeneration = 0;
  bool _closed = false;
  bool _loadingFriends = false;
  bool loading = true;
  bool loadFailed = false;

  Iterable<ContactInfo> get selected => _selected.values;
  bool get isFull => _selected.length >= CallEntrySelection.maxCallees;
  bool get showingResults => _query.isNotEmpty;
  bool get showingRemote => _remote != null;
  bool isSelected(ContactInfo contact) => _selected.containsKey(_key(contact));
  bool isSelf(String id) => id.toLowerCase() == self()?.userID.toLowerCase();

  List<ContactInfo> get visibleContacts {
    final remote = _remote;
    if (remote != null) return [remote];
    final rows = friends.value.where((contact) => !isSelf(contact.userID));
    if (showingResults) return rows.where((contact) => _matches(contact, _query)).toList();
    final byId = {for (final row in rows) _key(row): row};
    return [
      for (final id in _selected.keys)
        if (byId[id] case final row?) row,
      for (final row in rows)
        if (!isSelected(row)) row,
    ];
  }

  static String displayName(ContactInfo contact) => [contact.friendRemark, contact.nickname]
      .whereType<String>()
      .firstWhere((value) => value.isNotEmpty, orElse: () => contact.userID);

  static String _key(ContactInfo contact) => contact.userID.toLowerCase();

  bool _matches(ContactInfo contact, String query) =>
      _key(contact).contains(query) || displayName(contact).toLowerCase().contains(query);

  Future<void> reload() async {
    if (_loadingFriends) return;
    _loadingFriends = true;
    loading = true;
    loadFailed = false;
    notifyListeners();
    final result = await loadFriends();
    if (_closed) return;
    _loadingFriends = false;
    loading = false;
    loadFailed = !result.isSuccess;
    notifyListeners();
  }

  // Feedback is returned only for the current request. Selection changes may clear the query.
  Future<({String? feedback, String detail, bool consumed})> submitSearch(String raw) async {
    const noFeedback = (feedback: null, detail: '', consumed: false);
    if (isFull) return noFeedback;
    final generation = ++_searchGeneration;
    final query = raw.trim();
    final ids = <String, String>{};
    for (final id in query.split(CallEntrySelection.idSeparators)) {
      if (id.isNotEmpty) ids.putIfAbsent(id.toLowerCase(), () => id);
    }
    if (ids.isEmpty) {
      clearSearch();
      return (feedback: 'callSearchNeedQuery', detail: '', consumed: false);
    }
    if (ids.keys.any((id) => isSelf(id) || id == self()?.nickname?.trim().toLowerCase())) {
      clearSearch();
      return (feedback: 'callSelfOnly', detail: '', consumed: false);
    }

    final batch = CallEntrySelection.idSeparators.hasMatch(query);
    final normalized = query.toLowerCase();
    if (!batch && friends.value.any((row) => !isSelf(row.userID) && _matches(row, normalized))) {
      _remote = null;
      _query = normalized;
      notifyListeners();
      return noFeedback;
    }

    final result = await lookup(ids.values.toList());
    if (_closed || generation != _searchGeneration) return noFeedback;
    // IM reports 70107 when the requested account does not exist.
    if (!result.isSuccess && result.errorCode != 70107) {
      return (feedback: 'callSearchNetworkFailed', detail: '', consumed: false);
    }
    if (!batch) {
      final profile = result.contactInfoList.firstOrNull;
      if (profile == null) {
        clearSearch();
        return (feedback: 'callSearchUnregistered', detail: '', consumed: false);
      }
      _remote = profile;
      _query = normalized;
      notifyListeners();
      return noFeedback;
    }

    final profiles = {for (final row in result.contactInfoList) _key(row): row};
    final additions = ids.keys.where(profiles.containsKey).map((id) => profiles[id]!);
    final feedback = _append(additions);
    if (feedback != null) return (feedback: feedback, detail: '', consumed: false);
    final missing = ids.keys.where((id) => !profiles.containsKey(id)).map((id) => ids[id]!).join('、');
    clearSearch();
    return (feedback: missing.isEmpty ? null : 'callSearchIdsUnregistered', detail: missing, consumed: true);
  }

  String? _append(Iterable<ContactInfo> contacts) {
    if (contacts.any((contact) => isSelf(contact.userID))) return 'callSelfOnly';
    final additions = {for (final contact in contacts) _key(contact): contact};
    if ({..._selected.keys, ...additions.keys}.length > CallEntrySelection.maxCallees) return 'callTooMany';
    for (final entry in additions.entries) {
      _selected.putIfAbsent(entry.key, () => entry.value);
    }
    return null;
  }

  String? toggle(ContactInfo contact) {
    if (isSelected(contact)) {
      if (!showingRemote) remove(contact);
      return null;
    }
    final feedback = _append([contact]);
    if (feedback == null) notifyListeners();
    return feedback;
  }

  void remove(ContactInfo contact) {
    _selected.remove(_key(contact));
    notifyListeners();
  }

  void clearSelection() {
    _selected.clear();
    notifyListeners();
  }

  void clearSearch() {
    _searchGeneration++;
    _query = '';
    _remote = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    friends.removeListener(notifyListeners);
    super.dispose();
  }
}
