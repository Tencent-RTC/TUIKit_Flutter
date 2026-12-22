import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

abstract final class RoomKitConfig {
  static final ValueNotifier<List<ContactInfo>?> _contacts = ValueNotifier(
    null,
  );

  static String? _shareLinkURL;
  static String Function(String roomID)? _shareLinkBuilder;
  static final List<FutureOr<bool?> Function()> _shareChecks = [];
  static bool _isDefaultMirrorApplied = false;

  static ValueListenable<List<ContactInfo>?> get contacts => _contacts;

  static void setContacts(List<ContactInfo>? contactList) {
    final seen = <String>{};
    final valid = <ContactInfo>[];
    for (final contact in contactList ?? const <ContactInfo>[]) {
      final userID = contact.userID.trim();
      if (userID.isEmpty || !seen.add(userID)) {
        continue;
      }
      valid.add(
        ContactInfo(
          userID: userID,
          nickname: contact.nickname,
          avatarURL: contact.avatarURL,
          aboutMe: contact.aboutMe,
          onlineStatus: contact.onlineStatus,
          isInBlacklist: contact.isInBlacklist,
          isFriend: contact.isFriend,
          friendRemark: contact.friendRemark,
        ),
      );
    }
    _contacts.value = valid.isEmpty ? null : valid;
  }

  static String? shareLinkOf(String roomID) {
    final builder = _shareLinkBuilder;
    if (builder != null) {
      return builder(roomID);
    }
    return _shareLinkURL;
  }

  static void setShareLink({
    String? url,
    String Function(String roomID)? builder,
  }) {
    _shareLinkURL = url;
    _shareLinkBuilder = builder;
  }

  static VoidCallback addShareCheck(FutureOr<bool?> Function() check) {
    _shareChecks.add(check);
    return () => _shareChecks.remove(check);
  }

  static Future<bool> canStartShare() async {
    for (final check in List.of(_shareChecks)) {
      try {
        if (await check() == false) {
          return false;
        }
      } on Object catch (error, stack) {
        debugPrint('[RoomKit] share check failed: $error\n$stack');
        return false;
      }
    }
    return true;
  }

  static void applyDefaultMirror() {
    if (_isDefaultMirrorApplied) {
      return;
    }
    _isDefaultMirrorApplied = true;
    DeviceStore.shared.switchMirror(
      RoomKitTheme.tokens.isMobile ? MirrorType.auto : MirrorType.enable,
    );
  }

  static void clearShareChecks() => _shareChecks.clear();

  @visibleForTesting
  static void reset() {
    _contacts.value = null;
    _shareLinkURL = null;
    _shareLinkBuilder = null;
    _shareChecks.clear();
    _isDefaultMirrorApplied = false;
  }
}
