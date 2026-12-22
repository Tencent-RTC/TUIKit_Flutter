import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_calls_uikit/tencent_calls_uikit.dart' show TUICallKit;

import '../settings/call_settings_view.dart';
import 'call_entry_state.dart';
import 'call_entry_view.dart';
import 'entry_contact_controller.dart';

class CallEntryViewController extends StatefulWidget {
  const CallEntryViewController({super.key, this.onCallPendingChanged});

  final ValueChanged<bool>? onCallPendingChanged;

  @override
  State<CallEntryViewController> createState() => _CallEntryViewControllerState();
}

class _CallEntryViewControllerState extends State<CallEntryViewController> {
  final _selection = CallEntrySelection();
  final _store = ContactStore.shared;
  late final _contacts = EntryContactController(
    friends: _store.state.friendList,
    loadFriends: _store.loadFriends,
    lookup: (ids) => _store.getContactInfo(userIDList: ids),
    self: () => LoginStore.shared.loginState.loginUserInfo,
  );
  bool _isCalling = false;

  @override
  void initState() {
    super.initState();
    unawaited(_contacts.reload());
  }

  @override
  void dispose() {
    _contacts.dispose();
    super.dispose();
  }

  void _setCalling(bool pending) {
    setState(() => _isCalling = pending);
    widget.onCallPendingChanged?.call(pending);
  }

  Future<void> _startCall() async {
    if (_isCalling) return;
    final ids = _contacts.selected.map((contact) => contact.userID).toList();
    if (ids.isEmpty || ids.any(_contacts.isSelf)) {
      showCallEntryFeedback(context, ids.isEmpty ? 'callEmptyCallee' : 'callSelfOnly');
      return;
    }
    FocusScope.of(context).unfocus();
    _setCalling(true);
    final media = _selection.media;
    try {
      if (media == CallMediaType.video) DeviceStore.shared.updateVideoQuality(_selection.resolution.quality);
      final kit = TUICallKit.instance;
      await kit.enableAITranscriber(_selection.captions);
      final result = await kit.calls(ids, media, CallParams());
      if (mounted && !result.isSuccess && result.errorCode != -1101 && result.errorCode != -1102) {
        showCallEntryFeedback(context, 'callFailed', '${result.errorCode} ${result.errorMessage ?? ''}');
      }
    } finally {
      if (mounted) _setCalling(false);
    }
  }

  @override
  Widget build(BuildContext context) => CallEntryView(
        contacts: _contacts,
        selection: _selection,
        busy: _isCalling,
        onCall: _startCall,
        onCaptionsChanged: (enable) => unawaited(TUICallKit.instance.enableAITranscriber(enable)),
        onMoreSettings: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const CallSettingsView()),
        ),
      );
}
