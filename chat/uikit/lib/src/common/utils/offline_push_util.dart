import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_manager.dart';

import '../language/gen/chat_localizations.dart';

/// Builds the offline push info attached to outgoing messages.
class OfflinePushUtil {
  static const String _groupConversationIDPrefix = 'group_';

  /// [chatName] is the conversation title, used as the push title in groups.
  /// [timPushFeatures] goes into the ext JSON as-is.
  static OfflinePushInfo create({
    required BuildContext context,
    required String conversationID,
    required MessageInfo message,
    required String? chatName,
    required Map<String, Object> timPushFeatures,
  }) {
    final isGroup = conversationID.startsWith(_groupConversationIDPrefix);
    final groupId = isGroup ? conversationID.substring(_groupConversationIDPrefix.length) : '';

    final loginUserInfo = LoginStore.shared.loginState.loginUserInfo;
    final selfUserId = loginUserInfo?.userID ?? '';
    final selfName = loginUserInfo?.nickname ?? selfUserId;
    final title = isGroup ? (chatName ?? groupId) : selfName;
    final description = _trimDescription(_messageAbstract(context, message));

    final entity = <String, dynamic>{
      'sender': isGroup ? groupId : selfUserId,
      'nickname': title,
      'chatType': isGroup ? 2 : 1,
      'version': 1,
      'action': 1,
    };
    if (description.isNotEmpty) entity['content'] = description;
    if (loginUserInfo?.avatarURL != null) entity['faceUrl'] = loginUserInfo?.avatarURL;

    String ext;
    try {
      ext = jsonEncode({'entity': entity, 'timPushFeatures': timPushFeatures});
    } catch (e) {
      ext = '{}';
    }

    final pushInfo = OfflinePushInfo();
    pushInfo.title = title;
    pushInfo.description = description;
    pushInfo.extensionInfo = {
      'ext': ext,
      'AndroidOPPOChannelID': 'tuikit',
      'AndroidHuaWeiCategory': 'IM',
      'AndroidVIVOCategory': 'IM',
      'AndroidHonorImportance': 'NORMAL',
      'AndroidMeizuNotifyType': 1,
      'iOSInterruptionLevel': 'time-sensitive',
      'enableIOSBackgroundNotification': false,
    };
    return pushInfo;
  }

  static String _messageAbstract(BuildContext context, MessageInfo message) {
    final locale = ChatLocalizations.of(context);
    switch (message.messageType) {
      case MessageType.text:
        // Convert emoji codes to localized names
        return EmojiManager.createLocalizedStringFromEmojiCodes(
            context, (message.messagePayload as TextMessagePayload?)?.text ?? '');
      case MessageType.image:
        return locale.messageTypeImage;
      case MessageType.video:
        return locale.messageTypeVideo;
      case MessageType.file:
        return locale.messageTypeFile;
      case MessageType.audio:
        return locale.messageTypeVoice;
      case MessageType.face:
        return locale.messageTypeSticker;
      case MessageType.merged:
        return '[${locale.chatHistory}]';
      default:
        return '';
    }
  }

  static String _trimDescription(String text, {int maxLength = 50}) {
    final normalized = text.trim().replaceAll('\n', ' ').replaceAll('\r', ' ');
    return normalized.length <= maxLength ? normalized : normalized.substring(0, maxLength);
  }
}
