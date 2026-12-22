import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/utils/time_util.dart';
import 'package:tencent_chat_uikit/src/conversation_list/conversation_list.dart';
import 'package:tencent_chat_uikit/src/conversation_list/conversation_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/calling_message_data_provider.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';

import '../../common/language/gen/chat_localizations.dart';

const double _horizontalPadding = 16;
const double _avatarSpacing = 12;
const AvatarSize _avatarSize = AvatarSize.l;
const double _swipeActionWidth = 76;

class ConversationItem extends StatefulWidget {
  final ConversationInfo conversation;

  final VoidCallback? onTap;

  final VoidCallback? onLongPress;

  final VoidCallback? onMuteToggle;

  final VoidCallback? onPinToggle;

  final VoidCallback? onDelete;

  final VoidCallback? onClearHistory;

  final VoidCallback? onMarkAsRead;

  final VoidCallback? onMarkAsUnread;

  final List<ConversationCustomAction> customActions;

  final ConversationActionConfigProtocol config;

  const ConversationItem({
    super.key,
    required this.conversation,
    this.onTap,
    this.onLongPress,
    this.onMuteToggle,
    this.onPinToggle,
    this.onDelete,
    this.onClearHistory,
    this.onMarkAsRead,
    this.onMarkAsUnread,
    this.customActions = const [],
    required this.config,
  });

  @override
  State<StatefulWidget> createState() => _ConversationItemState();
}

class _ConversationItemState extends State<ConversationItem> {
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);

    return SwipeActionCell(
      key: ObjectKey(widget.conversation.conversationID),
      trailingActions: _buildSwipeActions(colorsTheme),
      backgroundColor: colorsTheme.clearColor,
      child: _buildConversationContent(context),
    );
  }

  List<SwipeAction> _buildSwipeActions(SemanticColorScheme colorsTheme) {
    final actions = <SwipeAction>[];

    if (widget.config.isSupportMarkUnread) {
      final bool hasUnread = _hasUnreadStatus();
      actions.add(SwipeAction(
        title: hasUnread ? chatLocale.markAsRead : chatLocale.markAsUnread,
        onTap: () => (hasUnread ? widget.onMarkAsRead : widget.onMarkAsUnread)?.call(),
        color: colorsTheme.tagColorLevel1,
        width: _swipeActionWidth,
        style: FontScheme.fontSubBody.copyWith(
          color: colorsTheme.textColorButton,
        ),
      ));
    }

    if (_hasMoreActions()) {
      actions.add(SwipeAction(
        title: chatLocale.more,
        onTap: () => _showMoreActions(context, colorsTheme),
        color: colorsTheme.tagColorLevel2,
        width: _swipeActionWidth,
        style: FontScheme.fontSubBody.copyWith(
          color: colorsTheme.textColorButton,
        ),
      ));
    }

    // Delete is its own red swipe button instead of living in "more".
    if (widget.config.isSupportDelete) {
      actions.add(SwipeAction(
        title: chatLocale.delete,
        onTap: () => widget.onDelete?.call(),
        color: colorsTheme.buttonColorHangupDefault,
        width: _swipeActionWidth,
        style: FontScheme.fontSubBody.copyWith(
          color: colorsTheme.textColorButton,
        ),
      ));
    }

    // SwipeActionCell lays trailing actions out from the trailing edge inward,
    // so reverse to read "mark unread | more | delete" like the design.
    return actions.reversed.toList();
  }

  bool _hasUnreadStatus() {
    return widget.conversation.unreadCount > 0 ||
        widget.conversation.conversationMarkList.any((mark) => mark == ConversationMarkType.unread);
  }

  Widget _buildConversationContent(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    String formatTime = TimeUtil.convertToFormatTime(
      widget.conversation.lastMessage?.timestamp ?? 0,
      context,
      style: TimeFormatStyle.conversationList,
    );

    return InkWell(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: widget.conversation.isPinned ? colorsTheme.listColorFocused : colorsTheme.listColorDefault,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: _horizontalPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _buildAvatar(context),
                  const SizedBox(width: _avatarSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.conversation.title ?? '',
                                style: FontScheme.fontBody.copyWith(
                                  color: colorsTheme.textColorPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatTime,
                              style: FontScheme.fontCaption.copyWith(
                                color: colorsTheme.textColorDisable,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            _buildErrorStatusIcon(colorsTheme),
                            Expanded(
                              child: _buildSubtitle(context, colorsTheme),
                            ),
                            _buildMuteIcon(colorsTheme),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _buildDivider(colorsTheme),
          ],
        ),
      ),
    );
  }

  /// Separator between items: starts at the title (aligned past the avatar) and
  /// runs to the right edge.
  Widget _buildDivider(SemanticColorScheme colorsTheme) {
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: _horizontalPadding + _avatarSize.value + _avatarSpacing,
      ),
      child: Divider(
        height: MetricsScheme.dividerThickness,
        thickness: MetricsScheme.dividerThickness,
        color: colorsTheme.strokeColorSecondary,
      ),
    );
  }

  Widget _buildSubtitle(BuildContext context, SemanticColorScheme colorsTheme) {
    final draft = widget.conversation.draft;

    String atPrefix = _buildAtMentionPrefix();

    if (draft != null && draft.isNotEmpty) {
      final singleLineDraft = draft.replaceAll('\n', ' ');

      String unreadPrefix = '';
      if (widget.conversation.receiveOption == ReceiveMessageOption.notNotify && widget.conversation.unreadCount > 0) {
        unreadPrefix = '[${_formatUnreadCount(widget.conversation.unreadCount)} ${chatLocale.messageNum}]';
      }

      return _buildSummaryLine([
        if (atPrefix.isNotEmpty)
          TextSpan(
            text: atPrefix,
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorError,
            ),
          ),
        if (unreadPrefix.isNotEmpty)
          TextSpan(
            text: unreadPrefix,
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorSummary,
            ),
          ),
        TextSpan(
          text: chatLocale.draft,
          style: FontScheme.fontSummary.copyWith(
            color: colorsTheme.textColorError,
          ),
        ),
        _buildEmojiSpan(' $singleLineDraft', colorsTheme.textColorSummary, colorsTheme),
      ]);
    }

    final abstractText = MessageUtil.getMessageAbstract(widget.conversation.lastMessage, context);

    String unreadPrefix =
        widget.conversation.receiveOption == ReceiveMessageOption.notNotify && widget.conversation.unreadCount > 0
            ? '[${_formatUnreadCount(widget.conversation.unreadCount)} ${chatLocale.messageNum}]'
            : '';

    final InlineSpan? callIcon = _buildCallIconSpan(context, colorsTheme);

    return _buildSummaryLine([
      if (atPrefix.isNotEmpty)
        TextSpan(
          text: atPrefix,
          style: FontScheme.fontSummary.copyWith(
            color: colorsTheme.textColorError,
          ),
        ),
      if (unreadPrefix.isNotEmpty)
        TextSpan(
          text: unreadPrefix,
          style: FontScheme.fontSummary.copyWith(
            color: colorsTheme.textColorSummary,
          ),
        ),
      if (callIcon != null) callIcon,
      _buildEmojiSpan(abstractText, colorsTheme.textColorSummary, colorsTheme),
    ]);
  }

  /// Single-line summary; the strut keeps rows with and without emoji the
  /// same height.
  Widget _buildSummaryLine(List<InlineSpan> spans) {
    return ExtendedText.rich(
      TextSpan(children: spans),
      style: FontScheme.fontSummary,
      strutStyle: StrutStyle.fromTextStyle(FontScheme.fontSummary, forceStrutHeight: true),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// [text] with [TUIEmoji_xxx] codes drawn as inline emoji, 1.2x the font
  /// size like Android View.
  InlineSpan _buildEmojiSpan(String text, Color color, SemanticColorScheme colorsTheme) {
    final style = FontScheme.fontSummary.copyWith(color: color);
    return ChatSpecialTextSpanBuilder(
      colorScheme: colorsTheme,
      onTapUrl: (_) {},
      emojiSize: (style.fontSize ?? 14) * 1.2,
    ).build(text, textStyle: style);
  }

  /// A voice/video icon to sit in front of the preview text, for conversations
  /// whose last message is a call. Null for every other kind of last message.
  InlineSpan? _buildCallIconSpan(BuildContext context, SemanticColorScheme colorsTheme) {
    final mediaType = MessageUtil.getCallStreamMediaType(widget.conversation.lastMessage, context);
    if (mediaType == null) {
      return null;
    }

    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: Image.asset(
          mediaType == CallStreamMediaType.audio
              ? 'chat_assets/icon/voice_call.png'
              : 'chat_assets/icon/video_call.png',
          package: 'tencent_chat_uikit',
          height: 14,
          color: colorsTheme.textColorSummary,
        ),
      ),
    );
  }

  String _buildAtMentionPrefix() {
    if (widget.conversation.unreadCount <= 0) {
      return '';
    }

    if (!widget.conversation.conversationID.startsWith('group_')) {
      return '';
    }

    final atInfoList = widget.conversation.groupAtInfoList;
    if (atInfoList == null || atInfoList.isEmpty) {
      return '';
    }

    bool hasAtAll = false;
    bool hasAtMe = false;

    for (final atInfo in atInfoList) {
      switch (atInfo.atType) {
        case GroupAtType.atAll:
          hasAtAll = true;
          break;
        case GroupAtType.atMe:
          hasAtMe = true;
          break;
        case GroupAtType.atAllAtMe:
          hasAtAll = true;
          hasAtMe = true;
          break;
      }
    }

    // Build prefix based on @ types
    // Priority: @All + @Me shows both tags, @Me shows [@Me], @All shows [@All]
    if (hasAtAll && hasAtMe) {
      return '${chatLocale.conversationListAtAll} ${chatLocale.conversationListAtMe} ';
    } else if (hasAtMe) {
      return '${chatLocale.conversationListAtMe} ';
    } else if (hasAtAll) {
      return '${chatLocale.conversationListAtAll} ';
    }

    return '';
  }

  bool _hasMoreActions() {
    return widget.config.isSupportMute ||
        widget.config.isSupportPin ||
        widget.config.isSupportClearHistory ||
        widget.customActions.isNotEmpty;
  }

  Future<void> _showMoreActions(BuildContext context, SemanticColorScheme colors) async {
    final actions = <ActionSheetItem>[];

    if (widget.config.isSupportMute) {
      final bool willMute = widget.conversation.receiveOption == ReceiveMessageOption.receive;
      actions.add(ActionSheetItem(
        title: willMute ? chatLocale.conversationMute : chatLocale.conversationUnmute,
        onTap: () => widget.onMuteToggle?.call(),
      ));
    }

    if (widget.config.isSupportPin) {
      actions.add(ActionSheetItem(
        title: widget.conversation.isPinned ? chatLocale.unpin : chatLocale.pin,
        onTap: () => widget.onPinToggle?.call(),
      ));
    }

    if (widget.config.isSupportClearHistory) {
      actions.add(ActionSheetItem(
        title: chatLocale.clearMessage,
        onTap: () => widget.onClearHistory?.call(),
      ));
    }

    for (final customAction in widget.customActions) {
      actions.add(ActionSheetItem(
        title: customAction.title,
        onTap: () => customAction.action(widget.conversation),
      ));
    }

    if (actions.isNotEmpty) {
      ActionSheet.show(
        context,
        actions: actions,
      );
    }
  }

  Widget _buildAvatar(BuildContext context) {
    final bool isMuted = widget.conversation.receiveOption == ReceiveMessageOption.notNotify;
    final bool hasUnreadMark =
        widget.conversation.conversationMarkList.any((mark) => mark == ConversationMarkType.unread);
    final int unreadCount = widget.conversation.unreadCount;
    final bool hasUnread = unreadCount > 0 || hasUnreadMark;

    AvatarBadge badge;
    if (!hasUnread) {
      badge = const NoBadge();
    } else if (isMuted) {
      badge = const DotBadge();
    } else if (unreadCount > 0) {
      badge = CountBadge(unreadCount);
    } else {
      badge = const CountBadge(1);
    }

    return Avatar.image(
      name: _getAvatarText(),
      url: widget.conversation.avatarURL!,
      badge: badge,
      size: _avatarSize,
    );
  }

  String _getAvatarText() {
    if (widget.conversation.title == null || widget.conversation.title!.isEmpty) {
      return '?';
    }

    return widget.conversation.title!.characters.first.toUpperCase();
  }

  String _formatUnreadCount(int count) {
    if (count > 99) {
      return '99+';
    }
    return count.toString();
  }

  /// Build mute icon shown on the right side of the subtitle when the
  /// conversation is muted (excluding meeting groups).
  Widget _buildMuteIcon(SemanticColorScheme colorsTheme) {
    if (widget.conversation.receiveOption == ReceiveMessageOption.notNotify &&
        widget.conversation.groupType != GroupType.meeting) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: 4.0),
        child: SvgPicture.asset(
          'chat_assets/icon/conversation_mute.svg',
          width: 16,
          height: 16,
          colorFilter: ColorFilter.mode(colorsTheme.textColorDisable, BlendMode.srcIn),
          package: 'tencent_chat_uikit',
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildErrorStatusIcon(SemanticColorScheme colorsTheme) {
    final lastMessage = widget.conversation.lastMessage;
    if (lastMessage == null) return const SizedBox.shrink();
    if (lastMessage.status == MessageStatus.sending) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 4.0),
        child: SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.textColorSecondary),
          ),
        ),
      );
    }
    if (lastMessage.status == MessageStatus.sendFail || lastMessage.status == MessageStatus.violation) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 4.0),
        child: Icon(
          Icons.error,
          size: 16,
          color: colorsTheme.textColorError,
        ),
      );
    }
    return const SizedBox.shrink();
  }
}