import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/search/utils/text_highlighter.dart';
import 'package:tencent_chat_uikit/src/chat_setting/widgets/setting_widgets.dart';

import 'search_bar.dart';
import 'search_message_in_conversation_page.dart';
import 'search_result_more_page.dart';
import '../common/language/gen/chat_localizations.dart';

class SearchResultWidget extends StatelessWidget {
  final SearchStore searchStore;
  final String keyword;
  final OnContactSelect? onContactSelect;
  final OnGroupSelect? onGroupSelect;
  final OnConversationSelect? onConversationSelect;
  final OnMessageSelect? onMessageSelect;

  const SearchResultWidget({
    super.key,
    required this.searchStore,
    required this.keyword,
    this.onContactSelect,
    this.onGroupSelect,
    this.onConversationSelect,
    this.onMessageSelect,
  });

  @override
  Widget build(BuildContext context) {
    final chatLocale = ChatLocalizations.of(context);
    final state = searchStore.state;

    return ListView(
      children: [
        if (state.friendList.value.isNotEmpty)
          _buildFriendSection(
            context: context,
            title: chatLocale.contact,
            friends: state.friendList.value,
            chatLocale: chatLocale,
          ),
        if (state.groupList.value.isNotEmpty)
          _buildGroupSection(
            context: context,
            title: chatLocale.groups,
            groups: state.groupList.value,
            chatLocale: chatLocale,
          ),
        if (state.messageResults.value.isNotEmpty)
          _buildMessageSection(
            context: context,
            title: chatLocale.chatHistory,
            messageResults: state.messageResults.value,
            chatLocale: chatLocale,
          ),
      ],
    );
  }

  void _openMore(BuildContext context, SearchType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultMorePage(
          searchType: type,
          keyword: keyword,
          onContactSelect: onContactSelect,
          onGroupSelect: onGroupSelect,
          onConversationSelect: onConversationSelect,
          onMessageSelect: onMessageSelect,
        ),
      ),
    );
  }

  /// 03-01 section: white card, 40pt header (13pt secondary), at most three
  /// rows, then a 48pt "more" row in link color.
  Widget _buildSection({
    required BuildContext context,
    required String title,
    required int totalCount,
    required Widget Function(int index) itemBuilder,
    required SearchType type,
    required ChatLocalizations chatLocale,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final bool showMoreButton = totalCount > 3;
    final int itemCount = totalCount > 3 ? 3 : totalCount;

    return Container(
      color: colorsTheme.listColorDefault,
      margin: EdgeInsets.only(bottom: MetricsScheme.groupGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            padding: const EdgeInsetsDirectional.only(start: 16, end: 16, top: 6),
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              title,
              style: FontScheme.fontTip.copyWith(color: colorsTheme.textColorSecondary),
            ),
          ),
          for (int i = 0; i < itemCount; i++) itemBuilder(i),
          if (showMoreButton)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openMore(context, type),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        chatLocale.more,
                        style: FontScheme.fontSummary.copyWith(color: colorsTheme.textColorLink),
                      ),
                    ),
                    SettingWidgets.buildChevron(context),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFriendSection({
    required BuildContext context,
    required String title,
    required List<FriendSearchInfo> friends,
    required ChatLocalizations chatLocale,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return _buildSection(
      context: context,
      title: title,
      totalCount: friends.length,
      type: SearchType.friend,
      chatLocale: chatLocale,
      itemBuilder: (index) => _buildFriendItem(context, friends[index], colorsTheme),
    );
  }

  Widget _buildGroupSection({
    required BuildContext context,
    required String title,
    required List<GroupSearchInfo> groups,
    required ChatLocalizations chatLocale,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return _buildSection(
      context: context,
      title: title,
      totalCount: groups.length,
      type: SearchType.group,
      chatLocale: chatLocale,
      itemBuilder: (index) => _buildGroupItem(context, groups[index], colorsTheme),
    );
  }

  Widget _buildMessageSection({
    required BuildContext context,
    required String title,
    required List<MessageSearchResultItem> messageResults,
    required ChatLocalizations chatLocale,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return _buildSection(
      context: context,
      title: title,
      totalCount: messageResults.length,
      type: SearchType.message,
      chatLocale: chatLocale,
      itemBuilder: (index) => _buildMessageResultItem(context, messageResults[index], colorsTheme, chatLocale),
    );
  }

  /// 56pt result row: 40pt avatar, 17pt title / 14pt subtitle with the keyword
  /// tinted brand green, divider from the text start.
  Widget _buildResultRow({
    required SemanticColorScheme colorsTheme,
    required String displayName,
    required String avatar,
    required String? subtitle,
    required VoidCallback onTap,
  }) {
    final titleStyle = FontScheme.fontBody.copyWith(color: colorsTheme.textColorPrimary);
    final subtitleStyle = FontScheme.fontSummary.copyWith(color: colorsTheme.textColorSecondary);
    final highlight = colorsTheme.buttonColorPrimaryDefault;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: MetricsScheme.contactItemH),
        padding: const EdgeInsetsDirectional.only(start: 16),
        child: Row(
          children: [
            Avatar.image(
              name: displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
              url: avatar,
              size: AvatarSize.m,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                constraints: BoxConstraints(minHeight: MetricsScheme.contactItemH),
                padding: const EdgeInsetsDirectional.only(end: 16, top: 8, bottom: 8),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colorsTheme.strokeColorSecondary, width: MetricsScheme.dividerThickness),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextHighlighter.buildHighlightedText(displayName, keyword, titleStyle, highlight),
                    if (subtitle != null && subtitle.isNotEmpty)
                      TextHighlighter.buildHighlightedText(subtitle, keyword, subtitleStyle, highlight),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFriendItem(BuildContext context, FriendSearchInfo friend, SemanticColorScheme colorsTheme) {
    final displayName = friend.friendRemark?.isNotEmpty == true
        ? friend.friendRemark!
        : (friend.userInfo?.nickname?.isNotEmpty == true ? friend.userInfo!.nickname! : friend.userID);
    return _buildResultRow(
      colorsTheme: colorsTheme,
      displayName: displayName,
      avatar: friend.userInfo?.avatarURL ?? '',
      subtitle: 'ID:${friend.userID}',
      onTap: () => onContactSelect?.call(friend),
    );
  }

  Widget _buildGroupItem(BuildContext context, GroupSearchInfo group, SemanticColorScheme colorsTheme) {
    final displayName = (group.groupName?.isNotEmpty == true) ? group.groupName! : group.groupID;
    return _buildResultRow(
      colorsTheme: colorsTheme,
      displayName: displayName,
      avatar: group.groupAvatarURL ?? '',
      subtitle: 'groupID: ${group.groupID}',
      onTap: () => onGroupSelect?.call(group),
    );
  }

  Widget _buildMessageResultItem(BuildContext context, MessageSearchResultItem messageResult,
      SemanticColorScheme colorsTheme, ChatLocalizations chatLocale) {
    String subtitle;
    if (messageResult.messageCount > 1) {
      subtitle = chatLocale.chatRecords(messageResult.messageCount);
    } else if (messageResult.messageList.isNotEmpty) {
      subtitle = MessageUtil.getMessageAbstract(messageResult.messageList.first, context);
    } else {
      subtitle = '';
    }

    return _buildResultRow(
      colorsTheme: colorsTheme,
      displayName: messageResult.conversationShowName,
      avatar: messageResult.conversationAvatarURL ?? '',
      subtitle: subtitle,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SearchMessageInConversationPage(
              conversationID: messageResult.conversationID,
              conversationName: messageResult.conversationShowName,
              conversationAvatar: messageResult.conversationAvatarURL ?? '',
              keyword: keyword,
              onConversationSelect: onConversationSelect,
              onMessageSelect: onMessageSelect,
            ),
          ),
        );
      },
    );
  }
}
