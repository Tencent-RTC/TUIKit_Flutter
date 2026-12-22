import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

import 'message_item.dart';
import 'message_menu.dart';

enum _MessageAction { recall, delete }

class MessageList extends StatefulWidget {
  const MessageList({
    super.key,
    required this.store,
    required this.participants,
    required this.isActive,
    required this.onEdit,
    required this.onRetry,
  });

  final MessageListStore store;
  final RoomParticipantStore participants;
  final bool isActive;
  final ValueChanged<MessageInfo> onEdit;
  final ValueChanged<MessageInfo> onRetry;

  @override
  State<MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<MessageList> {
  final _scrollController = ScrollController();
  final _listKey = GlobalKey();
  final Set<String> _pendingActions = {};

  bool _loading = true;
  bool _loadFailed = false;
  bool _loadingOlder = false;
  bool _pinnedToBottom = true;
  bool _scrollScheduled = false;
  String? _lastMessageID;
  int _lastMessageCount = 0;
  MessageInfo? _menuMessage;
  Offset _menuPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.store.state.messageList.addListener(_onMessagesChanged);
    unawaited(_loadMessages());
  }

  @override
  void didUpdateWidget(covariant MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isActive) {
      _menuMessage = null;
    } else if (_pinnedToBottom) {
      _scheduleScrollToBottom();
    }
  }

  @override
  void dispose() {
    widget.store.state.messageList.removeListener(_onMessagesChanged);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final result = await widget.store.loadMessages();
      if (mounted) setState(() => _loadFailed = !result.isSuccess);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _scheduleScrollToBottom();
      }
    }
  }

  Future<void> _loadOlderMessages() async {
    if (_loading ||
        _loadingOlder ||
        !widget.store.state.hasOlderMessages.value) {
      return;
    }

    final previousExtent = _scrollController.position.maxScrollExtent;
    final previousOffset = _scrollController.offset;
    setState(() {
      _loadingOlder = true;
      _menuMessage = null;
    });

    try {
      final result = await widget.store.loadOlderMessages();
      if (!mounted) return;
      if (!result.isSuccess &&
          result.errorCode != RoomErrorCode.operationInProgress) {
        _showFailure();
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final addedExtent =
            _scrollController.position.maxScrollExtent - previousExtent;
        _scrollController.jumpTo(
          (previousOffset + addedExtent).clamp(
            0.0,
            _scrollController.position.maxScrollExtent,
          ),
        );
      });
    } catch (_) {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  void _onMessagesChanged() {
    final messages = widget.store.state.messageList.value;
    final newestMessage = messages.lastOrNull;
    final sentNewMessage =
        !_loadingOlder &&
        messages.length > _lastMessageCount &&
        newestMessage != null &&
        newestMessage.msgID != _lastMessageID &&
        newestMessage.isSentBySelf;

    if (sentNewMessage) {
      _pinnedToBottom = true;
    }
    _lastMessageID = newestMessage?.msgID;
    _lastMessageCount = messages.length;
    if (_pinnedToBottom && !_loadingOlder) {
      _scheduleScrollToBottom();
    }
  }

  void _scheduleScrollToBottom() {
    if (_scrollScheduled) return;
    _scrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollScheduled = false;
      if (mounted && _pinnedToBottom && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  bool _isStacked(List<MessageInfo> messages, int index) {
    if (index <= 0 || index >= messages.length) return false;
    final previous = messages[index - 1];
    final current = messages[index];
    bool isNotice(MessageInfo message) =>
        message.status == MessageStatus.revoked ||
        message.messageType == MessageType.file ||
        message.messageType == MessageType.video;
    return !isNotice(previous) &&
        !isNotice(current) &&
        previous.from.userID == current.from.userID &&
        previous.isSentBySelf == current.isSentBySelf;
  }

  void _openMenu(MessageInfo message, Offset globalPosition) {
    if (message.status == MessageStatus.revoked ||
        message.messageType == MessageType.file ||
        message.messageType == MessageType.video) {
      return;
    }
    final listBox = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (listBox == null) return;

    setState(() {
      _menuMessage = message;
      _menuPosition = listBox.globalToLocal(globalPosition);
    });
  }

  Future<void> _runAction(MessageInfo message, _MessageAction action) async {
    if (_pendingActions.contains(message.msgID)) return;
    setState(() {
      _menuMessage = null;
      _pendingActions.add(message.msgID);
    });

    try {
      if (action == _MessageAction.recall &&
          (!message.isSentBySelf ||
              message.status != MessageStatus.sendSuccess)) {
        return;
      }

      final actionStore = MessageActionStore.create(message);
      final result = action == _MessageAction.recall
          ? await actionStore.revoke()
          : await actionStore.delete();
      if (!mounted) return;
      if (!result.isSuccess &&
          result.errorCode != RoomErrorCode.operationInProgress) {
        _showFailure();
      }
    } catch (_) {
      if (mounted) _showFailure();
    } finally {
      if (mounted) {
        setState(() => _pendingActions.remove(message.msgID));
      }
    }
  }

  void _showFailure() {
    RoomKitToast.show(
      context,
      message: AppLocalizations.of(context).roomErrorFailureDefault,
      type: RoomKitToastType.error,
    );
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification is! ScrollUpdateNotification ||
        notification.scrollDelta == null) {
      return false;
    }

    final nearBottom = notification.metrics.extentAfter < 32;
    if (_pinnedToBottom != nearBottom || _menuMessage != null) {
      setState(() {
        _pinnedToBottom = nearBottom;
        _menuMessage = null;
      });
    }
    if (!nearBottom && notification.metrics.pixels < 48) {
      unawaited(_loadOlderMessages());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.store.state.messageList,
        widget.participants.state.participantList,
      ]),
      builder: (context, _) {
        final messages = widget.store.state.messageList.value
            .where(_isVisibleMessage)
            .toList(growable: false);
        final participantByID = {
          for (final participant
              in widget.participants.state.participantList.value)
            participant.userID: participant,
        };

        return LayoutBuilder(
          builder: (context, constraints) =>
              _buildList(context, constraints, messages, participantByID),
        );
      },
    );
  }

  bool _isVisibleMessage(MessageInfo message) {
    if (message.status == MessageStatus.deleted) return false;
    if (message.messageType == MessageType.file ||
        message.messageType == MessageType.video) {
      return !message.isSentBySelf;
    }
    return message.messageType == MessageType.text ||
        message.messageType == MessageType.image;
  }

  Widget _buildList(
    BuildContext context,
    BoxConstraints constraints,
    List<MessageInfo> messages,
    Map<String, RoomParticipant> participantByID,
  ) {
    final menuMessage = _menuMessage;
    final menuActionCount = menuMessage == null
        ? 0
        : 1 +
              (menuMessage.isSentBySelf &&
                      menuMessage.status == MessageStatus.sendSuccess
                  ? 1
                  : 0);
    final colors = RoomKitTheme.of(context).colors;

    return Stack(
      key: _listKey,
      children: [
        Positioned.fill(
          child: _loading
              ? const Center(
                  child: RoomKitLoading(variant: RoomKitLoadingVariant.inline),
                )
              : NotificationListener<ScrollMetricsNotification>(
                  onNotification: (_) {
                    if (_pinnedToBottom) _scheduleScrollToBottom();
                    return false;
                  },
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _handleScroll,
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(
                        context,
                      ).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: messages.isEmpty
                            ? SizedBox(
                                height: math.max(
                                  160,
                                  constraints.maxHeight - 24,
                                ),
                                child: _MessageListEmpty(failed: _loadFailed),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_loadingOlder)
                                    const SizedBox(
                                      height: 24,
                                      child: Center(
                                        child: RoomKitLoading(
                                          variant: RoomKitLoadingVariant.inline,
                                        ),
                                      ),
                                    ),
                                  for (
                                    var index = 0;
                                    index < messages.length;
                                    index++
                                  )
                                    MessageItem(
                                      key: ValueKey(messages[index].msgID),
                                      message: messages[index],
                                      participant:
                                          participantByID[messages[index]
                                              .from
                                              .userID],
                                      stacked: _isStacked(messages, index),
                                      followedBySameSender: _isStacked(
                                        messages,
                                        index + 1,
                                      ),
                                      onMenu: (position) =>
                                          _openMenu(messages[index], position),
                                      onEdit: () =>
                                          widget.onEdit(messages[index]),
                                      onRetry: () =>
                                          widget.onRetry(messages[index]),
                                    ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
        ),
        if (!_pinnedToBottom && messages.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 12,
            child: _JumpToLatestButton(
              onPressed: () {
                setState(() => _pinnedToBottom = true);
                _scheduleScrollToBottom();
              },
            ),
          ),
        if (menuMessage != null)
          Positioned(
            left: (_menuPosition.dx + 6).clamp(
              8.0,
              math.max(8, constraints.maxWidth - 120),
            ),
            top: (_menuPosition.dy + 6).clamp(
              8.0,
              math.max(8, constraints.maxHeight - menuActionCount * 32 - 20),
            ),
            child: TapRegion(
              onTapOutside: (_) => setState(() => _menuMessage = null),
              child: MessageMenu(
                onRecall:
                    menuMessage.isSentBySelf &&
                        menuMessage.status == MessageStatus.sendSuccess
                    ? () => _runAction(menuMessage, _MessageAction.recall)
                    : null,
                onDelete: () => _runAction(menuMessage, _MessageAction.delete),
              ),
            ),
          ),
        if (_loadingOlder)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(height: 1, color: colors.border),
          ),
      ],
    );
  }
}

class _MessageListEmpty extends StatelessWidget {
  const _MessageListEmpty({this.failed = false});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Opacity(
              opacity: 0.42,
              child: RoomKitIcon(
                name: RoomKitIconName.chatEmpty,
                size: 28,
                color: tokens.colors.foregroundTertiary,
              ),
            ),
          ),
          Text(
            failed ? l10n.roomErrorFailureDefault : l10n.roomChatEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: tokens.fontSizes.medium,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: tokens.colors.foregroundSecondary,
            ),
          ),
          if (!failed)
            Text(
              l10n.roomChatEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                height: 1.6,
                color: tokens.colors.foregroundTertiary,
              ),
            ),
        ],
      ),
    );
  }
}

class _JumpToLatestButton extends StatelessWidget {
  const _JumpToLatestButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;

    return GestureDetector(
      onTap: onPressed,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.backgroundRaised,
            border: Border.all(color: colors.border),
            boxShadow: [
              BoxShadow(
                color: colors.backgroundInverse.withValues(alpha: 0.18),
                offset: const Offset(0, 2),
                blurRadius: 6.06,
              ),
            ],
          ),
          child: Center(
            child: RoomKitIcon(
              name: RoomKitIconName.collapse,
              size: 14,
              color: colors.foregroundIcon,
            ),
          ),
        ),
      ),
    );
  }
}
