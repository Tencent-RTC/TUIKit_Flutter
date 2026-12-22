
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/utils/offline_push_util.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/forward/forward_target_selector.dart';
import '../../../common/language/gen/chat_localizations.dart';

enum ForwardType {
  separate,

  merged,
}

class ForwardService {
  static const String _groupConversationIDPrefix = 'group_';

  static const int _forwardSeparateLimit = 30;

  /// Validate if messages can be forwarded (all must be sendSuccess)
  /// Returns error message if validation fails, null if valid
  static String? validateMessagesStatus(BuildContext context, List<MessageInfo> messages) {
    final locale = ChatLocalizations.of(context);
    final hasFailedMessage = messages.any((msg) => msg.status != MessageStatus.sendSuccess);
    if (hasFailedMessage) {
      return locale.forwardFailedMessageTip;
    }
    return null;
  }

  /// Validate if separate forward limit is exceeded
  /// Returns error message if validation fails, null if valid
  static String? validateSeparateForwardLimit(BuildContext context, List<MessageInfo> messages, ForwardType forwardType) {
    if (forwardType != ForwardType.separate) return null;
    
    final locale = ChatLocalizations.of(context);
    if (messages.length > _forwardSeparateLimit) {
      return locale.forwardSeparateLimitTip;
    }
    return null;
  }

  /// Execute single message forward flow
  /// Single message forward skips type selection and goes directly to conversation selector
  /// Note: Caller should validate message status before calling this method
  static Future<bool> forwardSingleMessage({
    required BuildContext context,
    required MessageInfo message,
    required MessageListStore messageListStore,
    required MessageListConfigProtocol config,
    String? excludeConversationID,
  }) async {
    final selectResult = await ForwardTargetSelectorPage.show(
      context,
    );
    if (selectResult == null || selectResult.conversationIDs.isEmpty) {
      return false;
    }

    final success = await _executeForward(
      context: context,
      messages: [message],
      messageListStore: messageListStore,
      forwardType: ForwardType.separate,
      targetConversationIDs: selectResult.conversationIDs,
      sourceConversationID: excludeConversationID,
      needReadReceipt: config.enableReadReceipt,
    );

    return success;
  }

  static Future<ForwardType?> showForwardTypeSelector(BuildContext context) {
    return _showForwardTypeSelector(context);
  }

  /// Execute multiple messages forward with pre-selected forward type
  /// Used when validation is done externally (e.g., from multi-select mode)
  static Future<bool> forwardMessagesWithType({
    required BuildContext context,
    required List<MessageInfo> messages,
    required MessageListStore messageListStore,
    required MessageListConfigProtocol config,
    required ForwardType forwardType,
    String? sourceConversationID,
  }) async {
    if (messages.isEmpty) {
      return false;
    }

    final selectResult = await ForwardTargetSelectorPage.show(
      context,
    );
    if (selectResult == null || selectResult.conversationIDs.isEmpty) {
      return false;
    }

    final success = await _executeForward(
      context: context,
      messages: messages,
      messageListStore: messageListStore,
      forwardType: forwardType,
      targetConversationIDs: selectResult.conversationIDs,
      sourceConversationID: sourceConversationID,
      needReadReceipt: config.enableReadReceipt,
    );

    return success;
  }

  static Future<bool> _executeForward({
    required BuildContext context,
    required List<MessageInfo> messages,
    required MessageListStore messageListStore,
    required ForwardType forwardType,
    required List<String> targetConversationIDs,
    String? sourceConversationID,
    required bool needReadReceipt,
    bool supportExtension = false,
    OfflinePushInfo? offlinePushInfo,
  }) async {
    try {
      final forwardOption = ForwardMessageOption(
        forwardType: forwardType == ForwardType.separate ? MessageForwardType.separate : MessageForwardType.merged,
        mergedForwardInfo: forwardType == ForwardType.merged
            ? _buildMergedForwardInfo(context, messages, sourceConversationID)
            : null,
        sendMessageOption: SendMessageOption(
          needReadReceipt: needReadReceipt,
          isExtensionEnabled: supportExtension,
          offlinePushInfo: offlinePushInfo,
        ),
      );

      int failureCount = 0;
      for (final targetConversationID in targetConversationIDs) {
        final result = await messageListStore.forwardMessages(
          messageList: messages,
          option: forwardOption,
          conversationID: targetConversationID,
        );
        if (!result.isSuccess) {
          failureCount++;
        }
      }

      return failureCount == 0;
    } catch (e) {
      debugPrint('Forward error: $e');
      return false;
    }
  }

  static MergedForwardInfo _buildMergedForwardInfo(
    BuildContext context,
    List<MessageInfo> messages,
    String? conversationID,
  ) {
    final locale = ChatLocalizations.of(context);

    final title = _generateMergedTitle(locale, messages, conversationID);

    final abstractList = _generateAbstractList(context, messages);

    final compatibleText = _getCompatibleText(locale);

    return MergedForwardInfo(
      title: title,
      abstractList: abstractList,
      compatibleText: compatibleText,
    );
  }

  static String _generateMergedTitle(
    ChatLocalizations locale,
    List<MessageInfo> messages,
    String? conversationID,
  ) {
    if (messages.isEmpty) {
      return locale.chatHistory;
    }

    final isGroupChat = conversationID?.startsWith(_groupConversationIDPrefix) ?? false;

    if (isGroupChat) {
      return locale.groupChatHistory;
    } else {
      final senderNames = <String>[];
      final seenSenders = <String>{};

      for (final message in messages) {
        final sender = message.from.userID;
        if (!seenSenders.contains(sender)) {
          seenSenders.add(sender);
          final name = message.from.nickname ?? sender;
          senderNames.add(name);
        }
        if (senderNames.length >= 2) {
          break;
        }
      }

      if (senderNames.length == 2) {
        return locale.chatHistoryForSomebodyFormat(senderNames[0], senderNames[1]);
      } else if (senderNames.length == 1) {
        return locale.c2cChatHistoryFormat(senderNames[0]);
      } else {
        return locale.chatHistory;
      }
    }
  }

  static List<String> _generateAbstractList(BuildContext context, List<MessageInfo> messages) {
    final abstractList = <String>[];

    for (int i = 0; i < messages.length && abstractList.length < 4; i++) {
      final message = messages[i];
      final senderName = ChatUtil.getMessageSenderName(message);
      final content = _getMessageAbstract(context, message);

      if (content.isNotEmpty) {
        abstractList.add('$senderName: $content');
      }
    }

    return abstractList;
  }

  static String _getMessageAbstract(BuildContext context, MessageInfo message) {
    final locale = ChatLocalizations.of(context);
    switch (message.messageType) {
      case MessageType.text:
        return (message.messagePayload as TextMessagePayload?)?.text ?? '';
      case MessageType.image:
        return locale.messageTypeImage;
      case MessageType.video:
        return locale.messageTypeVideo;
      case MessageType.audio:
        return locale.messageTypeVoice;
      case MessageType.file:
        return locale.messageTypeFile;
      case MessageType.face:
        return locale.messageTypeSticker;
      case MessageType.merged:
        return '[${locale.chatHistory}]';
      case MessageType.custom:
        return MessageUtil.getMessageAbstract(message, context);
      default:
        return '';
    }
  }

  static String _getCompatibleText(ChatLocalizations locale) {
    return locale.forwardCompatibleText;
  }

  static Future<ForwardType?> _showForwardTypeSelector(BuildContext context) async {
    final locale = ChatLocalizations.of(context);
    ForwardType? selectedType;

    await ActionSheet.show(
      context,
      actions: [
        ActionSheetItem(
          title: locale.forwardIndividually,
          onTap: () {
            selectedType = ForwardType.separate;
          },
        ),
        ActionSheetItem(
          title: locale.forwardMerged,
          onTap: () {
            selectedType = ForwardType.merged;
          },
        ),
      ],
    );

    return selectedType;
  }

  /// Forward text as a text message (used for ASR text, translation text, etc.)
  /// Uses MessageInputStore.sendMessage to send text to each target conversation
  static Future<bool> forwardText({
    required BuildContext context,
    required String text,
    String? excludeConversationID,
  }) async {
    if (text.isEmpty) {
      return false;
    }

    final selectResult = await ForwardTargetSelectorPage.show(
      context,
    );
    if (selectResult == null || selectResult.conversationIDs.isEmpty) {
      return false;
    }

    final conversationListStore = ConversationListStore.create();

    int failureCount = 0;

    for (final targetConversationID in selectResult.conversationIDs) {
      final messageInputStore = MessageInputStore.create(conversationID: targetConversationID);

      final textPayload = TextSendMessagePayload(text: text);

      final tempMessageInfo = MessageInfo();
      tempMessageInfo.messageType = MessageType.text;
      tempMessageInfo.messagePayload = TextMessagePayload(text: text);
      final conversation = conversationListStore.state.conversationList.value
          .where((conv) => conv.conversationID == targetConversationID)
          .firstOrNull;
      final pushInfo = OfflinePushUtil.create(
        context: context,
        conversationID: targetConversationID,
        message: tempMessageInfo,
        chatName: (conversation?.title?.isNotEmpty ?? false) ? conversation!.title : null,
        timPushFeatures: const {'fcmPushType': 'data', 'fcmNotificationType': 'timpush'},
      );

      final result = await messageInputStore.sendMessage(
        payload: textPayload,
        option: SendMessageOption(offlinePushInfo: pushInfo),
      );
      if (!result.isSuccess) {
        failureCount++;
        debugPrint('Failed to send text to $targetConversationID: ${result.errorCode}, ${result.errorMessage}');
      }
    }

    return failureCount == 0;
  }
}