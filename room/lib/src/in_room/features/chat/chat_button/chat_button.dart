import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class ChatButton extends StatefulWidget {
  const ChatButton({
    super.key,
    this.active = false,
    this.isChatActive,
    this.onPressed,
  });

  final bool active;
  final bool? isChatActive;
  final VoidCallback? onPressed;

  @override
  State<ChatButton> createState() => _ChatButtonState();
}

class _ChatButtonState extends State<ChatButton> {
  late final ConversationListStore _conversations;
  late final MessageListStore _messageEvents;
  late final StreamSubscription<MessageEvent> _messageSubscription;
  late final String _conversationID;
  Future<void> _unreadWork = Future.value();
  int _unreadCount = 0;

  bool get _isVisible => widget.isChatActive ?? widget.active;

  @override
  void initState() {
    super.initState();
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    _conversationID = '$groupConversationIDPrefix$roomID';
    _conversations = ConversationListStore.create();
    _messageEvents = MessageListStore.create(conversationID: _conversationID);
    _messageSubscription = _messageEvents.messageEventStream.listen(
      _onMessageEvent,
    );
    _conversations.state.conversationList.addListener(_onConversationsChanged);
    unawaited(_loadConversations());
  }

  @override
  void didUpdateWidget(covariant ChatButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasVisible = oldWidget.isChatActive ?? oldWidget.active;
    if (_isVisible && !wasVisible) {
      _queueUnreadSync(clear: true);
    }
  }

  @override
  void dispose() {
    unawaited(_messageSubscription.cancel());
    _conversations.state.conversationList.removeListener(
      _onConversationsChanged,
    );
    super.dispose();
  }

  Future<void> _loadConversations() async {
    try {
      await _conversations.loadConversations();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    _syncUnreadFromList();
    _queueUnreadSync(clear: _isVisible);
  }

  void _onConversationsChanged() {
    final unreadCount = _syncUnreadFromList();
    if (_isVisible && unreadCount != null && unreadCount > 0) {
      _queueUnreadSync(clear: true);
    }
  }

  void _onMessageEvent(MessageEvent event) {
    if (event is! OnReceiveNewMessage) return;
    _queueUnreadSync(clear: _isVisible);
  }

  int? _syncUnreadFromList() {
    for (final conversation in _conversations.state.conversationList.value) {
      if (conversation.conversationID == _conversationID) {
        _setUnreadCount(conversation.unreadCount);
        return conversation.unreadCount;
      }
    }
    return null;
  }

  void _queueUnreadSync({required bool clear}) {
    _unreadWork = _unreadWork.then((_) => _synchronizeUnread(clear: clear));
  }

  Future<void> _synchronizeUnread({required bool clear}) async {
    try {
      if (clear) {
        final clearResult = await _conversations.clearConversationUnreadCount(
          conversationID: _conversationID,
        );
        if (!clearResult.isSuccess) {
          return;
        }
      }

      final infoResult = await _conversations.getConversationInfo(
        conversationID: _conversationID,
      );
      if (!mounted) return;
      final conversation = infoResult.conversationInfo;
      if (infoResult.isSuccess && conversation != null) {
        _setUnreadCount(conversation.unreadCount);
      }
    } catch (_) {
      return;
    }
  }

  void _setUnreadCount(int value) {
    if (mounted && value != _unreadCount) {
      setState(() => _unreadCount = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolbarButton(
      icon: const RoomKitIcon(name: RoomKitIconName.chat),
      label: AppLocalizations.of(context).roomChatTitle,
      active: widget.active,
      onPressed: widget.onPressed,
      badge: _unreadCount > 0
          ? const Positioned(top: 6, right: 8, child: _UnreadDot())
          : null,
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: RoomKitTheme.of(context).colors.danger,
        shape: BoxShape.circle,
      ),
    ),
  );
}
