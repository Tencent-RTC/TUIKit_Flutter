import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/language/gen/chat_localizations.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/recent_emoji_manager.dart';

typedef MessageReactionActionStoreFactory = MessageActionStore Function(MessageInfo message);

class MessageReactionActionPolicy {
  MessageReactionActionPolicy._();

  static const int errSvrMsgReactionCountLimit = 23005;
  static const int errSvrMsgReactionUserCountLimit = 23006;
  static const String nameSeparator = ', ';

  static List<MessageReaction> displayableReactions(List<MessageReaction> reactions) {
    return reactions
        .where((reaction) => reaction.reactionID.trim().isNotEmpty && reaction.totalUserCount > 0)
        .toList();
  }

  static String resolveAddFailureMessage(ChatLocalizations localizations, int errorCode) {
    switch (errorCode) {
      case errSvrMsgReactionCountLimit:
        return localizations.messageReactionCountLimit;
      case errSvrMsgReactionUserCountLimit:
        return localizations.messageReactionUserCountLimit;
      default:
        return localizations.messageReactionFailed;
    }
  }

  static bool needsFullUserFetch(MessageReaction reaction) {
    return reaction.reactionID.trim().isNotEmpty &&
        reaction.totalUserCount > reaction.partialUserList.length;
  }

  static String reactionSnapshotKey(String msgID, MessageReaction reaction) {
    final partialIds = reaction.partialUserList.map((user) => user.userID).join(',');
    return '$msgID|${reaction.reactionID}|${reaction.totalUserCount}|${reaction.reactedByMyself}|$partialIds';
  }

  static String reactionKeyPrefix(String msgID, String reactionID) {
    return '$msgID|$reactionID|';
  }

  static String buildUsersLabel(
    MessageReaction reaction, [
    List<UserProfile>? users,
  ]) {
    final totalUserCount = reaction.totalUserCount;
    if (totalUserCount <= 0) {
      return '';
    }
    final sourceUsers =
        (users != null && users.isNotEmpty) ? users : reaction.partialUserList;
    final seenUserIds = <String>{};
    final names = <String>[];
    for (final user in sourceUsers) {
      final userId = user.userID.trim();
      if (userId.isEmpty || seenUserIds.add(userId)) {
        final nickname = user.nickname?.trim();
        final displayName = (nickname != null && nickname.isNotEmpty)
            ? nickname
            : (userId.isNotEmpty ? userId : null);
        if (displayName != null && displayName.isNotEmpty) {
          names.add(displayName);
        }
      }
    }
    if (names.isEmpty) {
      return '$totalUserCount';
    }
    return names.join(nameSeparator);
  }
}

class MessageReactionUsersCache {
  static final MessageReactionUsersCache instance = MessageReactionUsersCache();

  static const int _pageSize = 100;
  static const int _maxPages = 5;

  final MessageReactionActionStoreFactory _storeFactory;
  final Map<String, List<UserProfile>> _usersBySnapshotKey = {};
  final Set<String> _loadingSnapshotKeys = {};
  final Map<String, Set<VoidCallback>> _listenersByMsgID = {};

  MessageReactionUsersCache({
    MessageReactionActionStoreFactory storeFactory = MessageActionStore.create,
  }) : _storeFactory = storeFactory;

  List<UserProfile> resolveUsers(MessageInfo? message, MessageReaction reaction) {
    if (!MessageReactionActionPolicy.needsFullUserFetch(reaction) ||
        message == null ||
        message.msgID.trim().isEmpty) {
      return reaction.partialUserList;
    }
    final snapshotKey = MessageReactionActionPolicy.reactionSnapshotKey(message.msgID, reaction);
    final cached = _usersBySnapshotKey[snapshotKey];
    return (cached != null && cached.isNotEmpty) ? cached : reaction.partialUserList;
  }

  void ensureLoaded(MessageInfo? message, List<MessageReaction> reactions) {
    if (message == null || message.msgID.trim().isEmpty) {
      return;
    }
    final msgID = message.msgID;
    for (final reaction in reactions) {
      if (!MessageReactionActionPolicy.needsFullUserFetch(reaction)) {
        continue;
      }
      final snapshotKey = MessageReactionActionPolicy.reactionSnapshotKey(msgID, reaction);
      if (_usersBySnapshotKey.containsKey(snapshotKey) ||
          _loadingSnapshotKeys.contains(snapshotKey)) {
        continue;
      }
      _requestAllReactionUsers(message, msgID, reaction.reactionID, snapshotKey);
    }
  }

  void subscribe(String msgID, VoidCallback listener) {
    if (msgID.isEmpty) return;
    _listenersByMsgID.putIfAbsent(msgID, () => <VoidCallback>{}).add(listener);
  }

  void unsubscribe(String msgID, VoidCallback listener) {
    if (msgID.isEmpty) return;
    final listeners = _listenersByMsgID[msgID];
    if (listeners == null) return;
    listeners.remove(listener);
    if (listeners.isEmpty) {
      _listenersByMsgID.remove(msgID);
    }
  }

  @visibleForTesting
  void clear() {
    _usersBySnapshotKey.clear();
    _loadingSnapshotKeys.clear();
    _listenersByMsgID.clear();
  }

  Future<void> _requestAllReactionUsers(
    MessageInfo message,
    String msgID,
    String reactionID,
    String snapshotKey,
  ) async {
    _loadingSnapshotKeys.add(snapshotKey);
    try {
      final actionStore = _storeFactory(message);
      final firstPage = await actionStore.loadReactionUsers(
        reactionID: reactionID,
        count: _pageSize,
      );
      if (!firstPage.isSuccess) {
        _loadingSnapshotKeys.remove(snapshotKey);
        return;
      }
      int page = 1;
      while (actionStore.state.hasMoreReactionUsers.value && page < _maxPages) {
        final nextPage = await actionStore.loadMoreReactionUsers();
        if (!nextPage.isSuccess) {
          break;
        }
        page++;
      }
      _finishLoad(msgID, reactionID, snapshotKey, actionStore.state.reactionUserList.value);
    } catch (_) {
      _loadingSnapshotKeys.remove(snapshotKey);
    }
  }

  void _finishLoad(
    String msgID,
    String reactionID,
    String snapshotKey,
    List<UserProfile> users,
  ) {
    _loadingSnapshotKeys.remove(snapshotKey);
    if (users.isEmpty) {
      return;
    }
    final prefix = MessageReactionActionPolicy.reactionKeyPrefix(msgID, reactionID);
    _usersBySnapshotKey.removeWhere((key, _) => key.startsWith(prefix));
    _usersBySnapshotKey[snapshotKey] = List<UserProfile>.of(users);
    _notifyListeners(msgID);
  }

  void _notifyListeners(String msgID) {
    final listeners = _listenersByMsgID[msgID];
    if (listeners == null || listeners.isEmpty) return;
    for (final listener in List<VoidCallback>.of(listeners)) {
      listener();
    }
  }
}

class MessageReactionExecutor {
  MessageReactionExecutor._();

  static Future<void> toggleReaction({
    required BuildContext context,
    required MessageInfo message,
    required String reactionID,
    bool recordRecentOnAdd = false,
    bool? isReactedOverride,
    MessageListStore? messageListStore,
    MessageReactionActionStoreFactory storeFactory = MessageActionStore.create,
  }) async {
    final trimmedReactionID = reactionID.trim();
    if (trimmedReactionID.isEmpty) return;

    final latestMessage = _resolveLatestMessage(message, messageListStore);
    final isReacted = isReactedOverride ??
        latestMessage.reactionList.any(
          (reaction) => reaction.reactionID == trimmedReactionID && reaction.reactedByMyself,
        );

    final localizations = ChatLocalizations.of(context);
    final fallbackContext = Scaffold.maybeOf(context)?.context;
    final actionStore = storeFactory(latestMessage);

    if (isReacted) {
      await actionStore.removeReaction(reactionID: trimmedReactionID);
      return;
    }

    if (recordRecentOnAdd) {
      RecentEmojiManager.addRecentEmoji(trimmedReactionID);
    }

    final result = await actionStore.addReaction(reactionID: trimmedReactionID);
    if (!result.isSuccess) {
      final errorText = MessageReactionActionPolicy.resolveAddFailureMessage(
        localizations,
        result.errorCode,
      );
      if (context.mounted) {
        Toast.error(context, errorText);
      } else if (fallbackContext != null && fallbackContext.mounted) {
        Toast.error(fallbackContext, errorText);
      }
    }
  }

  static MessageInfo _resolveLatestMessage(
    MessageInfo message,
    MessageListStore? messageListStore,
  ) {
    final msgID = message.msgID;
    if (messageListStore == null || msgID.isEmpty) {
      return message;
    }
    for (final candidate in messageListStore.state.messageList.value) {
      if (candidate.msgID == msgID) {
        return candidate;
      }
    }
    return message;
  }
}
