import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide AlertDialog;
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/utils/time_util.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/asr_display_manager.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/calling_message_data_provider.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_reaction_manager.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_resender.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/translation_display_manager.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_attachments.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_status_mixin.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_read_receipt_view.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_tooltip.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/quote_message_preview.dart';
import '../../common/language/gen/chat_localizations.dart';

class MessageItem extends StatelessWidget with MessageStatusMixin {
  final MessageInfo message;
  final String conversationID;
  final bool isGroup;
  final double maxWidth;
  final MessageListStore messageListStore;
  final bool isHighlighted;
  final VoidCallback? onHighlightComplete;
  final OnUserClick? onUserClick;
  final OnUserLongPress? onUserLongPress;
  final OnCallMessageClick? onCallMessageClick;
  final List<MessageCustomAction> customActions;
  final MessageListConfigProtocol config;

  final bool isMultiSelectMode;
  final bool isSelected;
  final VoidCallback? onToggleSelection;
  final VoidCallback? onEnterMultiSelectMode;

  final bool isInMergedDetailView;

  final AsrDisplayManager? asrDisplayManager;
  final void Function(MessageInfo message, GlobalKey asrBubbleKey)? onAsrBubbleLongPress;

  final TranslationDisplayManager? translationDisplayManager;
  final void Function(MessageInfo message, GlobalKey translationBubbleKey)? onTranslationBubbleLongPress;

  final void Function(MessageInfo message)? onQuotePreviewTap;

  final void Function(MessageInfo message)? onQuoteMessage;

  /// In merged detail view: the bundle's full message list, used as the
  /// static data source for image / video viewers when [isInMergedDetailView]
  /// is true. The page's MessageListStore is empty in that mode, so the
  /// viewer needs this fallback list to render any media at all.
  final List<MessageInfo>? mergedMediaMessages;

  const MessageItem({
    super.key,
    required this.message,
    required this.conversationID,
    this.isGroup = false,
    this.maxWidth = 200,
    required this.messageListStore,
    required this.isHighlighted,
    this.onHighlightComplete,
    this.onUserClick,
    this.onUserLongPress,
    this.onCallMessageClick,
    this.customActions = const [],
    required this.config,
    this.isMultiSelectMode = false,
    this.isSelected = false,
    this.onToggleSelection,
    this.onEnterMultiSelectMode,
    this.isInMergedDetailView = false,
    this.asrDisplayManager,
    this.onAsrBubbleLongPress,
    this.translationDisplayManager,
    this.onTranslationBubbleLongPress,
    this.onQuotePreviewTap,
    this.onQuoteMessage,
    this.mergedMediaMessages,
  });

  @override
  Widget build(BuildContext context) {
    bool isSelf = message.isSentBySelf;
    String? avatarURL = message.rawMessage?.faceUrl;
    String senderName = ChatUtil.getMessageSenderName(message);
    CallingMessageDataProvider provider = CallingMessageDataProvider(message, context);

    if (provider.isCallingSignal && provider.participantType == CallParticipantType.c2c) {
      if (provider.content.isEmpty) {
        return Container();
      }

      isSelf = provider.direction == CallMessageDirection.outcoming;
      if (!isSelf) {
        return _buildWithConversationInfo(isSelf, avatarURL, senderName);
      }
    }

    Widget messageBubble = MessageBubble(
      message: message,
      conversationID: conversationID,
      isSelf: isSelf,
      maxWidth: maxWidth,
      config: config,
      messageListStore: messageListStore,
      isHighlighted: isHighlighted,
      onHighlightComplete: onHighlightComplete,
      customActions: customActions,
      menuCallbacks: _buildMenuCallbacks(context),
      isInMergedDetailView: isInMergedDetailView,
      isMultiSelectMode: isMultiSelectMode,
      asrDisplayManager: asrDisplayManager,
      onAsrBubbleLongPress: onAsrBubbleLongPress,
      translationDisplayManager: translationDisplayManager,
      onTranslationBubbleLongPress: onTranslationBubbleLongPress,
      onCallMessageClick: onCallMessageClick,
      mergedMediaMessages: mergedMediaMessages,
    );

    if (message.messageType == MessageType.tips ||
        message.status == MessageStatus.revoked ||
        MessageUtil.isSystemStyleCustomMessagePayload(message, context)) {
      if (!config.isShowSystemMessage) {
        return const SizedBox.shrink();
      }
      return messageBubble;
    }

    if (isInMergedDetailView) {
      return _buildMergedDetailRow(context, messageBubble, isSelf, avatarURL, senderName);
    }

    Widget messageRow;
    switch (config.alignment) {
      case AppBuilder.MESSAGE_ALIGNMENT_TWO_SIDED:
        messageRow = _buildTwoSidedLayout(context, messageBubble, isSelf, avatarURL, senderName);
        break;
      case AppBuilder.MESSAGE_ALIGNMENT_LEFT:
        messageRow = _buildLeftAlignedLayout(context, messageBubble, isSelf, avatarURL, senderName);
        break;
      case AppBuilder.MESSAGE_ALIGNMENT_RIGHT:
        messageRow = _buildRightAlignedLayout(context, messageBubble, isSelf, avatarURL, senderName);
        break;
      default:
        messageRow = _buildTwoSidedLayout(context, messageBubble, isSelf, avatarURL, senderName);
    }

    if (isMultiSelectMode) {
      return _buildMultiSelectRow(messageRow, isSelf);
    }

    return messageRow;
  }

  Widget _buildMultiSelectRow(Widget messageRow, bool isSelf) {
    return GestureDetector(
      onTap: onToggleSelection,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MessageCheckbox(
            isSelected: isSelected,
            isEnabled: true,
          ),
          const SizedBox(width: 14),
          Expanded(child: messageRow),
        ],
      ),
    );
  }

  MessageMenuCallbacks? _buildMenuCallbacks(BuildContext context) {
    if (isMultiSelectMode) {
      return null;
    }
    return DefaultMessageMenuCallbacks(
      context: context,
      messageListStore: messageListStore,
      messageActionStore: MessageActionStore.create(message),
      conversationID: conversationID,
      config: config,
      onMultiSelectTriggered: onEnterMultiSelectMode,
      onQuoteMessageCallback: onQuoteMessage,
    );
  }

  void _showResendConfirmDialog(BuildContext context) {
    final locale = ChatLocalizations.of(context);
    AtomicAlertDialog.showWithConfig(
      context,
      config: AlertDialogConfig(
        content: locale.resendTips,
        cancelConfig: ButtonConfig(text: locale.cancel),
        confirmConfig: ButtonConfig(
          text: locale.confirm,
          type: TextColorPreset.blue,
          onClick: () => _handleResendMessage(),
        ),
      ),
    );
  }

  /// Handle resend message.
  ///
  /// Goes through [MessageResender] which deletes the failed row first
  /// and then sends a fresh message. This avoids the duplicate-row issue
  /// caused by minting a new msgID via [MessageInputStore.sendMessage] —
  /// see [MessageResender] for the rationale and the cross-platform
  /// alignment with the Kotlin team.
  void _handleResendMessage() {
    MessageResender.resend(message: message, conversationID: conversationID);
  }

  void _showReadReceiptDetail(BuildContext context) {
    final messageActionStore = MessageActionStore.create(message);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MessageReadReceiptView(
          messageActionStore: messageActionStore,
          messageListStore: messageListStore,
          message: message,
        ),
      ),
    );
  }

  Widget _buildWithConversationInfo(bool isSelf, String? defaultAvatarURL, String defaultSenderName) {
    return FutureBuilder<ConversationInfo?>(
      future: _fetchConversationInfo(),
      builder: (context, snapshot) {
        String? avatarURL = defaultAvatarURL;
        String senderName = defaultSenderName;

        if (snapshot.hasData && snapshot.data != null) {
          final conversationInfo = snapshot.data!;
          avatarURL = conversationInfo.avatarURL ?? defaultAvatarURL;
          senderName = conversationInfo.title ?? defaultSenderName;
        }

        return _buildMessageLayout(isSelf, avatarURL, senderName, context);
      },
    );
  }

  Future<ConversationInfo?> _fetchConversationInfo() async {
    try {
      ConversationListStore conversationListStore = ConversationListStore.create();
      final result = await conversationListStore.getConversationInfo(conversationID: conversationID);
      if (result.isSuccess && result.conversationInfo != null) {
        return result.conversationInfo;
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching conversation info: $e');
      return null;
    }
  }

  Widget _buildMessageLayout(bool isSelf, String? avatarUrl, String senderName, BuildContext context) {
    Widget messageBubble = MessageBubble(
      message: message,
      conversationID: conversationID,
      isSelf: isSelf,
      maxWidth: maxWidth,
      config: config,
      messageListStore: messageListStore,
      isHighlighted: isHighlighted,
      onHighlightComplete: onHighlightComplete,
      customActions: customActions,
      isInMergedDetailView: isInMergedDetailView,
      isMultiSelectMode: isMultiSelectMode,
      asrDisplayManager: asrDisplayManager,
      onAsrBubbleLongPress: onAsrBubbleLongPress,
      translationDisplayManager: translationDisplayManager,
      onTranslationBubbleLongPress: onTranslationBubbleLongPress,
      onCallMessageClick: onCallMessageClick,
      mergedMediaMessages: mergedMediaMessages,
    );

    if (message.messageType == MessageType.tips ||
        message.status == MessageStatus.revoked ||
        MessageUtil.isSystemStyleCustomMessagePayload(message, context)) {
      if (!config.isShowSystemMessage) {
        return const SizedBox.shrink();
      }
      return messageBubble;
    }

    switch (config.alignment) {
      case AppBuilder.MESSAGE_ALIGNMENT_TWO_SIDED:
        return _buildTwoSidedLayout(context, messageBubble, isSelf, avatarUrl, senderName);
      case AppBuilder.MESSAGE_ALIGNMENT_LEFT:
        return _buildLeftAlignedLayout(context, messageBubble, isSelf, avatarUrl, senderName);
      case AppBuilder.MESSAGE_ALIGNMENT_RIGHT:
        return _buildRightAlignedLayout(context, messageBubble, isSelf, avatarUrl, senderName);
      default:
        return _buildTwoSidedLayout(context, messageBubble, isSelf, avatarUrl, senderName);
    }
  }

  /// Build the optional attachment widget (ASR / translation bubble) that
  /// hangs below the main bubble. See `MessageAttachmentBuilder` for why
  /// this lives here instead of inside `SoundMessageWidget` /
  /// `TextMessageWidget`.
  Widget? _buildAttachmentIfAny(bool isSelf) {
    return MessageAttachmentBuilder.buildIfAny(
      message: message,
      isSelf: isSelf,
      maxWidth: maxWidth,
      config: config,
      isInMergedDetailView: isInMergedDetailView,
      asrDisplayManager: asrDisplayManager,
      onAsrBubbleLongPress: onAsrBubbleLongPress,
      translationDisplayManager: translationDisplayManager,
      onTranslationBubbleLongPress: onTranslationBubbleLongPress,
    );
  }

  Widget _buildTwoSidedLayout(BuildContext context, Widget messageBubble, bool isSelf,
      [String? avatarUrl, String? senderName]) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: MetricsScheme.chatCellSpacing / 2), // 8pt above + 8pt below: adjacent messages 16pt apart
      child: Row(
        mainAxisAlignment: isSelf ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: isSelf
            ? _buildSelfMessage(context, messageBubble, avatarUrl, senderName)
            : _buildOtherMessage(context, messageBubble, avatarUrl, senderName),
      ),
    );
  }

  Widget _buildLeftAlignedLayout(BuildContext context, Widget messageBubble, bool isSelf,
      [String? avatarUrl, String? senderName]) {
    final displayAvatarUrl = avatarUrl ?? message.from.avatarURL;
    final displaySenderName = _resolveSenderName(senderName);
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);

    final shouldShowAvatar = isInMergedDetailView || config.isShowLeftAvatar;
    final shouldShowNickname = _shouldShowNickname(isSelf: isSelf, isRightAligned: false);

    final statusIndicator = isSelf
        ? buildOutsideBubbleStatusIndicator(
            message: message,
            colorsTheme: colors,
            onResendTap: message.status == MessageStatus.sendFail ? () => _showResendConfirmDialog(context) : null,
          )
        : null;

    final readReceiptLabel = isSelf
        ? buildOutsideReadReceiptLabel(
            message: message,
            colorsTheme: colors,
            locale: locale,
            enableReadReceipt: config.enableReadReceipt,
            isInMergedDetailView: isInMergedDetailView,
            onTap: () => _showReadReceiptDetail(context),
          )
        : null;

    final reactionBar = _buildReactionBar(context, isRightAligned: false);
    final attachment = _buildAttachmentIfAny(isSelf);
    final quotePreview = _buildQuotePreview();
    final inlineTime = isInMergedDetailView ? _buildInlineTime(context, colors) : null;

    final messageColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (shouldShowNickname && displaySenderName.isNotEmpty)
          _buildNickname(colors, displaySenderName),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(child: messageBubble),
            if (statusIndicator != null) ...[
              const SizedBox(width: 8),
              statusIndicator,
            ],
            if (readReceiptLabel != null) ...[
              const SizedBox(width: 8),
              readReceiptLabel,
            ],
          ],
        ),
        if (reactionBar != null) reactionBar,
        if (quotePreview != null) quotePreview,
        // ASR / translation bubble (when present) hangs *below*
        // the row so it doesn't shift the receipt down — see
        // Bug-956459.
        if (attachment != null) attachment,
        _buildViolationHintText(context),
      ],
    );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: MetricsScheme.chatCellSpacing / 2), // 8pt above + 8pt below: adjacent messages 16pt apart
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (shouldShowAvatar)
            GestureDetector(
              onTap: isInMergedDetailView
                  ? null
                  : () {
                      if (isMultiSelectMode) {
                        onToggleSelection?.call();
                        return;
                      }
                      if (!isSelf && onUserClick != null) {
                        onUserClick!(message.from.userID);
                      }
                    },
              onLongPress: isInMergedDetailView || isSelf
                  ? null
                  : () {
                      if (isMultiSelectMode) return;
                      if (onUserLongPress != null) {
                        onUserLongPress!(message.from.userID, displaySenderName);
                      }
                    },
              child: Avatar(
                content: AvatarImageContent(url: displayAvatarUrl, name: displaySenderName),
              ),
            ),
          if (shouldShowAvatar) SizedBox(width: config.avatarSpacing),
          // With a trailing timestamp the column has to claim the leftover
          // width so the time is pushed to the row's edge; without one it
          // shrink-wraps the bubble as usual.
          if (inlineTime != null)
            Expanded(child: messageColumn)
          else
            Flexible(child: messageColumn),
          if (inlineTime != null) inlineTime,
        ],
      ),
    );
  }

  /// One row of the merged-forward transcript: avatar, then a "name … time"
  /// header over the content, with a hairline under the text column. Rows
  /// carry their own time because the transcript has no dividers.
  Widget _buildMergedDetailRow(BuildContext context, Widget messageBubble, bool isSelf,
      [String? avatarUrl, String? senderName]) {
    final colors = BaseThemeProvider.colorsOf(context);
    final displayAvatarUrl = avatarUrl ?? message.from.avatarURL;
    final displaySenderName = _resolveSenderName(senderName);
    final timeText = TimeUtil.convertToFormatTime(
      message.timestamp ?? 0,
      context,
      style: TimeFormatStyle.messageList,
    );
    final reactionBar = _buildReactionBar(context, isRightAligned: false);
    final quotePreview = _buildQuotePreview();
    final attachment = _buildAttachmentIfAny(isSelf);

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar(
            content: AvatarImageContent(url: displayAvatarUrl, name: displaySenderName),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: colors.strokeColorSecondary,
                    width: MetricsScheme.dividerThickness,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          displaySenderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FontScheme.fontTip.copyWith(color: colors.textColorSecondary),
                        ),
                      ),
                      if (timeText.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 8),
                          child: Text(
                            timeText,
                            maxLines: 1,
                            style: FontScheme.fontCaption.copyWith(color: colors.textColorSummary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  messageBubble,
                  if (reactionBar != null) reactionBar,
                  if (quotePreview != null) quotePreview,
                  if (attachment != null) attachment,
                  _buildViolationHintText(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Timestamp pinned to the trailing edge of a merged-detail row.
  ///
  /// The main chat interleaves standalone time dividers between messages, but
  /// a merged bundle is a flat transcript with no dividers, so every row has
  /// to carry its own time.
  Widget? _buildInlineTime(BuildContext context, SemanticColorScheme colors) {
    final timeText = TimeUtil.convertToFormatTime(
      message.timestamp ?? 0,
      context,
      style: TimeFormatStyle.messageList,
    );
    if (timeText.isEmpty) return null;

    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        timeText,
        style: FontScheme.caption3Regular.copyWith(color: colors.textColorSecondary),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildRightAlignedLayout(BuildContext context, Widget messageBubble, bool isSelf,
      [String? avatarUrl, String? senderName]) {
    final displayAvatarUrl = avatarUrl ?? message.from.avatarURL;
    final displaySenderName = _resolveSenderName(senderName);
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final shouldShowNickname = _shouldShowNickname(isSelf: isSelf, isRightAligned: true);

    final statusIndicator = isSelf
        ? buildOutsideBubbleStatusIndicator(
            message: message,
            colorsTheme: colors,
            onResendTap: message.status == MessageStatus.sendFail ? () => _showResendConfirmDialog(context) : null,
          )
        : null;

    final readReceiptLabel = isSelf
        ? buildOutsideReadReceiptLabel(
            message: message,
            colorsTheme: colors,
            locale: locale,
            enableReadReceipt: config.enableReadReceipt,
            isInMergedDetailView: isInMergedDetailView,
            onTap: () => _showReadReceiptDetail(context),
          )
        : null;

    final reactionBar = _buildReactionBar(context, isRightAligned: true);
    final attachment = _buildAttachmentIfAny(isSelf);
    final quotePreview = _buildQuotePreview();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: MetricsScheme.chatCellSpacing / 2), // 8pt above + 8pt below: adjacent messages 16pt apart
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (shouldShowNickname && displaySenderName.isNotEmpty)
                  _buildNickname(colors, displaySenderName),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (readReceiptLabel != null) ...[
                      readReceiptLabel,
                      const SizedBox(width: 8),
                    ],
                    if (statusIndicator != null) ...[
                      statusIndicator,
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: messageBubble),
                  ],
                ),
                if (reactionBar != null) reactionBar,
                if (quotePreview != null) quotePreview,
                if (attachment != null) attachment,
                _buildViolationHintText(context),
              ],
            ),
          ),
          if (config.isShowLeftAvatar) SizedBox(width: config.avatarSpacing),
          if (config.isShowLeftAvatar)
            GestureDetector(
              onTap: () {
                if (isMultiSelectMode) {
                  onToggleSelection?.call();
                  return;
                }
                if (!isSelf && onUserClick != null) {
                  onUserClick!(message.from.userID);
                }
              },
              child: Avatar(
                content: AvatarImageContent(url: displayAvatarUrl, name: displaySenderName),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildSelfMessage(BuildContext context, Widget messageBubble, [String? avatarUrl, String? senderName]) {
    final displayAvatarUrl = avatarUrl ?? message.from.avatarURL;
    final displaySenderName = _resolveSenderName(senderName);
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final shouldShowNickname = _shouldShowNickname(isSelf: true, isRightAligned: true);

    final statusIndicator = buildOutsideBubbleStatusIndicator(
      message: message,
      colorsTheme: colors,
      onResendTap: message.status == MessageStatus.sendFail ? () => _showResendConfirmDialog(context) : null,
    );

    final readReceiptLabel = buildOutsideReadReceiptLabel(
      message: message,
      colorsTheme: colors,
      locale: locale,
      enableReadReceipt: config.enableReadReceipt,
      isInMergedDetailView: isInMergedDetailView,
      onTap: () => _showReadReceiptDetail(context),
    );

    final reactionBar = _buildReactionBar(context, isRightAligned: true);
    final attachment = _buildAttachmentIfAny(true);
    final quotePreview = _buildQuotePreview();

    return [
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (shouldShowNickname && displaySenderName.isNotEmpty)
              _buildNickname(colors, displaySenderName),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (readReceiptLabel != null) ...[
                  readReceiptLabel,
                  const SizedBox(width: 8),
                ],
                if (statusIndicator != null) ...[
                  statusIndicator,
                  const SizedBox(width: 8),
                ],
                Flexible(child: messageBubble),
              ],
            ),
            if (reactionBar != null) reactionBar,
            if (quotePreview != null) quotePreview,
            if (attachment != null) attachment,
            _buildViolationHintText(context),
          ],
        ),
      ),
      if (config.isShowRightAvatar) SizedBox(width: config.avatarSpacing),
      if (config.isShowRightAvatar)
        Avatar(
          content: AvatarImageContent(url: displayAvatarUrl, name: displaySenderName),
        ),
    ];
  }

  List<Widget> _buildOtherMessage(BuildContext context, Widget messageBubble, [String? avatarUrl, String? senderName]) {
    final colors = BaseThemeProvider.colorsOf(context);
    final displayAvatarUrl = avatarUrl ?? message.from.avatarURL;
    final displaySenderName = _resolveSenderName(senderName);
    final shouldShowNickname = _shouldShowNickname(isSelf: false, isRightAligned: false);
    final reactionBar = _buildReactionBar(context, isRightAligned: false);
    final attachment = _buildAttachmentIfAny(false);
    final quotePreview = _buildQuotePreview();

    return [
      if (config.isShowLeftAvatar)
        GestureDetector(
          onTap: () {
            if (isMultiSelectMode) {
              onToggleSelection?.call();
              return;
            }
            if (onUserClick != null) {
              onUserClick!(message.from.userID);
            }
          },
          onLongPress: () {
            if (isMultiSelectMode) return;
            if (onUserLongPress != null) {
              onUserLongPress!(message.from.userID, displaySenderName);
            }
          },
          child: Avatar(
            content: AvatarImageContent(url: displayAvatarUrl, name: displaySenderName),
          ),
        ),
      if (config.isShowLeftAvatar) SizedBox(width: config.avatarSpacing),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (shouldShowNickname && displaySenderName.isNotEmpty)
              _buildNickname(colors, displaySenderName),
            messageBubble,
            if (reactionBar != null) reactionBar,
            if (quotePreview != null) quotePreview,
            if (attachment != null) attachment,
            _buildViolationHintText(context),
          ],
        ),
      ),
    ];
  }

  bool _shouldShowNickname({
    required bool isSelf,
    required bool isRightAligned,
  }) {
    if (isInMergedDetailView) {
      return false;
    }
    final isGroupChat = isGroup || message.conversationType == ConversationType.group;
    final policyShowNickname = isSelf
        ? config.alignment != AppBuilder.MESSAGE_ALIGNMENT_TWO_SIDED
        : isGroupChat;
    final configShowNickname = isRightAligned
        ? config.isShowRightNickname
        : config.isShowLeftNickname;
    return policyShowNickname && configShowNickname;
  }

  String _resolveSenderName([String? senderName]) {
    if (senderName != null && senderName.isNotEmpty) {
      return senderName;
    }
    final rawName = ChatUtil.getMessageSenderName(message);
    if (rawName.isNotEmpty) {
      return rawName;
    }
    final from = message.from;
    if (from.nameCard != null && from.nameCard!.isNotEmpty) {
      return from.nameCard!;
    }
    if (from.friendRemark != null && from.friendRemark!.isNotEmpty) {
      return from.friendRemark!;
    }
    if (from.nickname != null && from.nickname!.isNotEmpty) {
      return from.nickname!;
    }
    return from.userID;
  }

  Widget _buildNickname(SemanticColorScheme colors, String displaySenderName) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 4),
      child: Text(
        displaySenderName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: FontScheme.fontCaption.copyWith(color: colors.textColorSecondary),
      ),
    );
  }

  Widget? _buildReactionBar(BuildContext context, {required bool isRightAligned}) {
    if (!config.isSupportReaction || message.status != MessageStatus.sendSuccess) {
      return null;
    }
    final displayable =
        MessageReactionActionPolicy.displayableReactions(message.reactionList);
    if (displayable.isEmpty) {
      return null;
    }

    final canClick = !isInMergedDetailView && !isMultiSelectMode;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: MessageReactionBar(
          reactionList: displayable,
          isSelf: isRightAligned,
          message: message,
          maxWidth: maxWidth,
          onEmojiClick: canClick
              ? (reaction) {
                  MessageReactionExecutor.toggleReaction(
                    context: context,
                    message: message,
                    reactionID: reaction.reactionID,
                    isReactedOverride: reaction.reactedByMyself,
                    recordRecentOnAdd: false,
                    messageListStore: messageListStore,
                  );
                }
              : null,
        ),
      ),
    );
  }

  /// Preview of the message this one replies to, hung under the bubble on the
  /// same side as it. It sits outside the bubble so that a reply reads as
  /// "here's what I said, and here's what I was answering".
  Widget? _buildQuotePreview() {
    final quoteInfo = message.quoteInfo;
    if (quoteInfo == null) return null;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: QuoteMessagePreview(
        quoteInfo: quoteInfo,
        maxWidth: maxWidth * 0.9,
        onTap: onQuotePreviewTap != null ? () => onQuotePreviewTap!(message) : null,
      ),
    );
  }

  Widget _buildViolationHintText(BuildContext context) {
    if (message.status != MessageStatus.violation) {
      return const SizedBox.shrink();
    }

    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        locale.messageTypeSecurityStrike,
        style: FontScheme.caption3Regular.copyWith(
          color: colors.textColorError,
        ),
      ),
    );
  }
}