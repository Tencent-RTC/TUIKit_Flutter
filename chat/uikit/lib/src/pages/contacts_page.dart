import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/tencent_chat_uikit.dart';
import 'package:tencent_chat_uikit/src/contact_list/pages/add_friend.dart';
import 'package:tencent_chat_uikit/src/contact_list/pages/add_group.dart';

import 'chat_page.dart';
import '../common/language/gen/chat_localizations.dart';

const String addFriendMenuString = "addFriend";
const String addGroupMenuString = "addGroup";

class ContactsPage extends StatelessWidget {
  final VoidCallback? onBackPressed;

  /// Forwarded to every [ChatPage] opened from this page, so a host can add
  /// more-panel actions no matter how the user reached the conversation.
  final ChatMessageInputConfig messageInputConfig;

  /// Forwarded to every [ChatPage] opened from this page, so a host can render
  /// custom messages no matter how the user reached the conversation.
  final ChatMessageListConfig messageListConfig;
  final List<ActionSheetItem>? chatSettingExtraActions;

  const ContactsPage({
    super.key,
    this.onBackPressed,
    this.messageInputConfig = const ChatMessageInputConfig(
      isShowAudioCall: true,
      isShowVideoCall: true,
    ),
    this.messageListConfig = const ChatMessageListConfig(),
    this.chatSettingExtraActions,
  });

  ChatPage _chatPage(ConversationInfo conversation) {
    return ChatPage(
      conversation: conversation,
      messageInputConfig: messageInputConfig,
      messageListConfig: messageListConfig,
      chatSettingExtraActions: chatSettingExtraActions,
    );
  }

  void _onSendMessageClick(BuildContext context, {String? userID, String? groupID}) async {
    ConversationInfo conversation;
    ConversationListStore conversationListStore = ConversationListStore.create();
    if (userID != null) {
      String conversationID = '$c2cConversationIDPrefix$userID';
      final convResult = await conversationListStore.getConversationInfo(conversationID: conversationID);
      conversation = convResult.conversationInfo ?? ConversationInfo(
                    conversationID: conversationID,
                    title: userID,
                    type: ConversationType.c2c,
                  );
    } else if (groupID != null) {
      String conversationID = '$groupConversationIDPrefix$groupID';
      final convResult = await conversationListStore.getConversationInfo(conversationID: conversationID);
      conversation = convResult.conversationInfo ?? ConversationInfo(
                    conversationID: conversationID,
                    title: groupID,
                    type: ConversationType.group,
                  );
    } else {
      return;
    }

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => _chatPage(conversation),
        ),
      );
    }
  }

  void _onGroupClick(BuildContext context, ContactInfo contactInfo) {
    ConversationInfo conversationInfo = ConversationInfo(
      conversationID: 'group_${contactInfo.userID}',
      type: ConversationType.group,
      avatarURL: contactInfo.avatarURL,
      title: contactInfo.nickname,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _chatPage(conversationInfo),
      ),
    );
  }

  void _onContactClick(BuildContext context, ContactInfo contactInfo) {
    _onSendMessageClick(context, userID: contactInfo.userID);
  }

  @override
  Widget build(BuildContext context) {
    ChatLocalizations chatLocale = ChatLocalizations.of(context);
    SemanticColorScheme colorsScheme = BaseThemeProvider.colorsOf(context);
    return Scaffold(
      backgroundColor: colorsScheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsScheme.bgColorDefault,
        surfaceTintColor: colorsScheme.clearColor,
        toolbarHeight: MetricsScheme.navBarH,
        automaticallyImplyLeading: false,
        leading: onBackPressed != null
            ? IconButton.buttonContent(
                content: IconOnlyContent(ChatNavBackIcon(color: colorsScheme.textColorPrimary)),
                type: ButtonType.noBorder,
                size: ButtonSize.l,
                onClick: onBackPressed,
              )
            : null,
        title: Text(chatLocale.contact,
            style: FontScheme.fontNavTitle.copyWith(color: colorsScheme.textColorPrimary)),
        centerTitle: true,
        scrolledUnderElevation: 0,
        actions: [
          ChatFloatingMenuButton<String>(
            iconAsset: 'chat_assets/icon/nav_add_friend.svg',
            items: [
              ChatFloatingMenuItem(
                value: addFriendMenuString,
                iconAsset: 'chat_assets/icon/menu_add_friend.svg',
                text: chatLocale.addFriend,
              ),
              ChatFloatingMenuItem(
                value: addGroupMenuString,
                iconAsset: 'chat_assets/icon/menu_create_group.svg',
                text: chatLocale.addGroup,
              ),
            ],
            onSelected: (String value) {
              switch (value) {
                case addFriendMenuString:
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddFriend(),
                    ),
                  );
                  break;
                case addGroupMenuString:
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddGroup(),
                    ),
                  );
                  break;
              }
            },
          ),
        ],
      ),
      body: ContactList(
        onGroupClick: (ContactInfo contactInfo) {
          _onGroupClick(context, contactInfo);
        },
        onContactClick: (ContactInfo contactInfo) {
          _onContactClick(context, contactInfo);
        },
      ),
    );
  }
}