import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../common/language/gen/chat_localizations.dart';
import 'conversation_list_config.dart';
import 'widgets/conversation_item.dart';

export 'widgets/conversation_item.dart';

class ConversationCustomAction {
  final String title;
  final void Function(ConversationInfo) action;

  const ConversationCustomAction({
    required this.title,
    required this.action,
  });
}

typedef ConversationListHidePredicate = bool Function(ConversationInfo conversation);

class ConversationList extends StatefulWidget {
  final Function(ConversationInfo)? onConversationClick;
  final List<ConversationCustomAction> customActions;
  final ConversationActionConfigProtocol config;

  /// When this returns true the conversation is left out of the list. Hidden
  /// conversations still count toward the total unread count.
  final ConversationListHidePredicate? shouldHideConversation;

  const ConversationList({
    super.key,
    this.onConversationClick,
    this.customActions = const [],
    this.config = const ChatConversationActionConfig(),
    this.shouldHideConversation,
  });

  @override
  State<ConversationList> createState() => _ConversationListState();
}

class _ConversationListState extends State<ConversationList> {
  late ConversationListStore conversationListStore;
  final ScrollController _scrollController = ScrollController();
  List<ConversationInfo> conversations = [];
  bool isLoading = false;
  bool hasMoreConversations = true;

  late final VoidCallback _conversationListChangedListener;
  late final VoidCallback _scrollListenerCallback;

  @override
  void initState() {
    super.initState();

    _conversationListChangedListener = _onConversationListChanged;
    _scrollListenerCallback = _scrollListener;

    conversationListStore = ConversationListStore.create();

    conversationListStore.state.conversationList.addListener(_conversationListChangedListener);

    _scrollController.addListener(_scrollListenerCallback);

    _loadConversations();
  }

  @override
  void dispose() {
    conversationListStore.state.conversationList.removeListener(_conversationListChangedListener);
    _scrollController.removeListener(_scrollListenerCallback);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ConversationList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shouldHideConversation != widget.shouldHideConversation) {
      conversations = _visibleConversations();
    }
  }

  void _onConversationListChanged() {
    setState(() {
      conversations = _visibleConversations();
    });
  }

  List<ConversationInfo> _visibleConversations() {
    final all = conversationListStore.state.conversationList.value;
    final hide = widget.shouldHideConversation;
    if (hide == null) return all.toList();
    return all.where((conversation) => !hide(conversation)).toList();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      if (!isLoading && hasMoreConversations) {
        _loadMoreConversations();
      }
    }
  }

  Future<void> _loadConversations() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });
    final option = ConversationLoadOption();

    final result = await conversationListStore.loadConversations(option: option);
    setState(() {
      hasMoreConversations = result.isSuccess && conversationListStore.state.hasMoreConversations.value;
      isLoading = false;
    });
  }

  Future<void> _loadMoreConversations() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });
    final result = await conversationListStore.loadMoreConversations();
    setState(() {
      hasMoreConversations = result.isSuccess && conversationListStore.state.hasMoreConversations.value;
      isLoading = false;
    });
  }

  void _handleMuteConversation(ConversationInfo conversationInfo) async {
    final willMute = conversationInfo.receiveOption == ReceiveMessageOption.receive;
    conversationListStore.setReceiveMessageOpt(
      conversationID: conversationInfo.conversationID,
      opt: willMute ? ReceiveMessageOption.notNotify : ReceiveMessageOption.receive,
    );
  }

  void _handlePinConversation(ConversationInfo conversationInfo) async {
    if (conversationInfo.isPinned) {
      conversationListStore.pinConversation(conversationID: conversationInfo.conversationID, pin: false);
    } else {
      conversationListStore.pinConversation(conversationID: conversationInfo.conversationID, pin: true);
    }
  }

  void _handleClearHistoryMessage(ConversationInfo conversationInfo) {
    _showConfirmDialog(
      content: ChatLocalizations.of(context).clearMsgTip,
      confirmText: ChatLocalizations.of(context).clearAction,
      onConfirm: () {
        conversationListStore.clearConversationMessages(conversationID: conversationInfo.conversationID);
      },
    );
  }

  void _handleDeleteConversation(ConversationInfo conversationInfo) {
    final locale = ChatLocalizations.of(context);
    ActionSheet.show(
      context,
      title: locale.deleteConversationTip,
      message: locale.deleteConversationDesc,
      actions: [
        ActionSheetItem(
          title: locale.delete,
          isDestructive: true,
          onTap: () {
            conversationListStore.deleteConversation(conversationID: conversationInfo.conversationID);
          },
        ),
      ],
    );
  }

  /// Guards the irreversible swipe actions. The action sheet has already closed
  /// by the time this runs, so the dialog is the only thing on screen.
  void _showConfirmDialog({
    required String content,
    required VoidCallback onConfirm,
    String? confirmText,
  }) {
    final locale = ChatLocalizations.of(context);
    AtomicAlertDialog.showWithConfig(
      context,
      config: AlertDialogConfig(
        content: content,
        cancelConfig: ButtonConfig(text: locale.cancel),
        confirmConfig: ButtonConfig(
          text: confirmText ?? locale.confirm,
          type: TextColorPreset.red,
          onClick: onConfirm,
        ),
      ),
    );
  }

  void _handleMarkAsRead(ConversationInfo conversationInfo) async {
    conversationListStore.clearConversationUnreadCount(conversationID: conversationInfo.conversationID);
    conversationListStore.markConversation(
      conversationIDList: [conversationInfo.conversationID],
      markType: ConversationMarkType.unread,
      enable: false,
    );
  }

  void _handleMarkAsUnread(ConversationInfo conversationInfo) async {
    conversationListStore.markConversation(
      conversationIDList: [conversationInfo.conversationID],
      markType: ConversationMarkType.unread,
      enable: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Container(
      color: colorsTheme.listColorDefault,
      child: Stack(
        children: [
          ListView.builder(
            controller: _scrollController,
            itemCount: conversations.length + (isLoading && hasMoreConversations ? 1 : 0),
            itemBuilder: (context, index) {
              if (isLoading && hasMoreConversations && index == conversations.length) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.buttonColorPrimaryDefault),
                    ),
                  ),
                );
              }

              final conversation = conversations[index];

              return ConversationItem(
                conversation: conversation,
                onMuteToggle: () {
                  _handleMuteConversation(conversation);
                },
                onPinToggle: () {
                  _handlePinConversation(conversation);
                },
                onDelete: () {
                  _handleDeleteConversation(conversation);
                },
                onClearHistory: () {
                  _handleClearHistoryMessage(conversation);
                },
                onMarkAsRead: () {
                  _handleMarkAsRead(conversation);
                },
                onMarkAsUnread: () {
                  _handleMarkAsUnread(conversation);
                },
                onTap: () {
                  _handleMarkAsRead(conversation);
                  if (widget.onConversationClick != null) {
                    widget.onConversationClick!(conversation);
                  }
                },
                customActions: widget.customActions,
                config: widget.config,
              );
            },
          ),
          if (isLoading && conversations.isEmpty)
            Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.buttonColorPrimaryDefault),
              ),
            ),
        ],
      ),
    );
  }
}