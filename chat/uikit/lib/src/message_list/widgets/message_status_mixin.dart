import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../message_list_config.dart';

mixin MessageStatusMixin {
  static bool shouldShowReadReceipt({
    required MessageInfo message,
    required bool enableReadReceipt,
    bool isInMergedDetailView = false,
  }) {
    if (isInMergedDetailView) return false;
    if (!enableReadReceipt) return false;
    if (!message.isSentBySelf) return false;
    if (!message.needReadReceipt) return false;
    if (message.status != MessageStatus.sendSuccess) return false;
    if (message.messageType == MessageType.tips) return false;
    return true;
  }

  /// Build status indicator (sendFail, violation, or sending) - to be shown outside bubble
  /// Returns null if no status to show
  Widget? buildOutsideBubbleStatusIndicator({
    required MessageInfo message,
    required SemanticColorScheme colorsTheme,
    VoidCallback? onResendTap,
  }) {
    switch (message.status) {
      case MessageStatus.sendFail:
      case MessageStatus.violation:
        return GestureDetector(
          onTap: onResendTap,
          child: Icon(
            Icons.error,
            size: 20,
            color: colorsTheme.buttonColorHangupDefault,
          ),
        );
      case MessageStatus.sending:
        return SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 1,
            valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.textColorSecondary),
          ),
        );
      default:
        return null;
    }
  }

  bool hasErrorStatus(MessageInfo message) {
    return message.status == MessageStatus.sendFail || message.status == MessageStatus.violation;
  }

  bool shouldShowStatusOutsideBubble(MessageInfo message) {
    return message.status == MessageStatus.sendFail ||
        message.status == MessageStatus.violation ||
        message.status == MessageStatus.sending;
  }

  Widget buildMessageStatusIndicator({
    required MessageInfo message,
    required bool isSelf,
    required SemanticColorScheme colorsTheme,
    bool isOverlay = false,
    VoidCallback? onResendTap,
    bool enableReadReceipt = false,
    bool isInMergedDetailView = false,
  }) {
    if (!isSelf) return const SizedBox.shrink();

    switch (message.status) {
      case MessageStatus.sendSuccess:
        return const SizedBox.shrink();
      case MessageStatus.sending:
      case MessageStatus.sendFail:
      case MessageStatus.violation:
        // Shown outside the bubble by message_item.dart.
        return const SizedBox.shrink();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget buildMessageTimeIndicator({
    required DateTime? dateTime,
    required SemanticColorScheme colorsTheme,
    bool isOverlay = false,
    bool isSelf = false,
  }) {
    if (dateTime == null) return const SizedBox.shrink();

    Color textColor = isOverlay
        ? colorsTheme.textColorAntiPrimary
        : (isSelf ? colorsTheme.textColorAntiSecondary : colorsTheme.textColorTertiary);

    return Text(
      _formatMessageTime(dateTime),
      style: FontScheme.caption3Regular.copyWith(
        color: textColor,
        height: 1.5,
      ),
    );
  }

  /// Image / video bubble: [content] with the status and time overlaid at
  /// the bottom right.
  Widget buildMediaMessageFrame({
    required BuildContext context,
    required MessageInfo message,
    required bool isSelf,
    required MessageListConfigProtocol config,
    required bool isInMergedDetailView,
    required double maxWidth,
    required GlobalKey? bubbleKey,
    required VoidCallback onTap,
    required VoidCallback? onLongPress,
    required Widget Function(SemanticColorScheme colorsTheme) contentBuilder,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    final statusAndTimeWidgets = buildStatusAndTimeWidgets(
      message: message,
      isSelf: isSelf,
      colors: colorsTheme,
      isOverlay: true,
      isShowTimeInBubble: config.isShowTimeInBubble,
      enableReadReceipt: config.enableReadReceipt,
      isInMergedDetailView: isInMergedDetailView,
    );

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        key: bubbleKey,
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: EdgeInsets.zero,
        child: Stack(
          children: [
            contentBuilder(colorsTheme),
            if (statusAndTimeWidgets.isNotEmpty)
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorsTheme.bgColorDefault,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: statusAndTimeWidgets),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> buildStatusAndTimeWidgets({
    required MessageInfo message,
    required bool isSelf,
    required SemanticColorScheme colors,
    bool isOverlay = false,
    VoidCallback? onResendTap,
    bool isShowTimeInBubble = true,
    bool enableReadReceipt = false,
    bool isInMergedDetailView = false,
  }) {
    final widgets = <Widget>[];

    final statusWidget = buildMessageStatusIndicator(
      message: message,
      isSelf: isSelf,
      colorsTheme: colors,
      isOverlay: isOverlay,
      onResendTap: onResendTap,
      enableReadReceipt: enableReadReceipt,
      isInMergedDetailView: isInMergedDetailView,
    );

    if (statusWidget is! SizedBox || statusWidget.child != null) {
      widgets.add(statusWidget);
      widgets.add(const SizedBox(width: 3));
    }

    if (isShowTimeInBubble) {
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch((message.timestamp ?? 0) * 1000);
      final timeWidget = buildMessageTimeIndicator(
        dateTime: dateTime,
        colorsTheme: colors,
        isOverlay: isOverlay,
        isSelf: isSelf,
      );

      if (timeWidget is! SizedBox || timeWidget.child != null) {
        widgets.add(timeWidget);
      }
    }

    return widgets;
  }

  String _formatMessageTime(DateTime dateTime) {
    return "${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}";
  }

  /// Build read receipt text label to be shown **outside** the bubble (on the left side).
  ///
  /// Rules:
  /// - Only for self-sent, successfully delivered messages with enableReadReceipt = true.
  /// - C2C: peer read → gray "已读", unread → link color "未读" (spec 02-01).
  /// - Group: all read → gray "全部已读", partially read → gray "N人已读",
  ///   no one read → link color "未读" (spec 02-04).
  /// - Returns null when nothing should be shown.
  Widget? buildOutsideReadReceiptLabel({
    required MessageInfo message,
    required SemanticColorScheme colorsTheme,
    required ChatLocalizations locale,
    required bool enableReadReceipt,
    bool isInMergedDetailView = false,
    VoidCallback? onTap,
  }) {
    if (!shouldShowReadReceipt(
      message: message,
      enableReadReceipt: enableReadReceipt,
      isInMergedDetailView: isInMergedDetailView,
    )) {
      return null;
    }

    final isGroup = message.conversationType == ConversationType.group;

    String text;
    bool isUnread;
    if (!isGroup) {
      isUnread = message.readReceiptInfo?.isPeerRead != true;
      text = isUnread ? locale.groupDeliveredTo : locale.groupReadBy;
    } else {
      final readCount = message.readReceiptInfo?.readCount ?? 0;
      final unreadCount = message.readReceiptInfo?.unreadCount ?? 0;
      final totalCount = readCount + unreadCount;
      isUnread = readCount <= 0;

      if (totalCount > 0 && readCount == totalCount) {
        text = locale.readReceiptAllRead;
      } else if (readCount > 0) {
        text = locale.readReceiptNPersonRead(readCount);
      } else {
        text = locale.groupDeliveredTo;
      }
    }

    final textWidget = Text(
      text,
      style: FontScheme.fontCaption.copyWith(
        color: isUnread ? colorsTheme.textColorLink : colorsTheme.textColorTertiary,
        height: 16 / 12,
      ),
    );

    if (isGroup && onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: textWidget,
      );
    }

    return textWidget;
  }
}