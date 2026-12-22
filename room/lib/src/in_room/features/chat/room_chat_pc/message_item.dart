import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

import 'emoji_message.dart';
import 'image_message.dart';
import 'text_message.dart';

class MessageItem extends StatelessWidget {
  const MessageItem({
    super.key,
    required this.message,
    required this.participant,
    required this.stacked,
    required this.followedBySameSender,
    required this.onMenu,
    required this.onEdit,
    required this.onRetry,
  });

  final MessageInfo message;
  final RoomParticipant? participant;
  final bool stacked;
  final bool followedBySameSender;
  final ValueChanged<Offset> onMenu;
  final VoidCallback onEdit;
  final VoidCallback onRetry;

  String get _senderName {
    return [
      participant?.nameCard,
      participant?.userName,
      message.from.nameCard,
      message.from.nickname,
      message.from.friendRemark,
      message.from.userID,
    ].whereType<String>().firstWhere(
      (name) => name.trim().isNotEmpty,
      orElse: () => '',
    );
  }

  Widget _buildContent() {
    final payload = message.messagePayload;
    if (payload is TextMessagePayload) {
      if (EmojiMessage.containsOnlyEmoji(payload.text)) {
        return EmojiMessage(text: payload.text, isSelf: message.isSentBySelf);
      }
      return TextMessage(text: payload.text, isSelf: message.isSentBySelf);
    }
    if (payload is ImageMessagePayload) {
      return ImageMessage(payload: payload);
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final name = _senderName;

    if (message.status == MessageStatus.revoked) {
      return _RecalledMessageItem(message: message, name: name, onEdit: onEdit);
    }
    if (message.messageType == MessageType.file ||
        message.messageType == MessageType.video) {
      return const _UnsupportedMessageItem();
    }

    final isSelf = message.isSentBySelf;
    final avatar = SizedBox(
      width: 28,
      child: stacked
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: RoomKitAvatar(
                size: 28,
                alt: name,
                src: participant?.avatarURL.isNotEmpty == true
                    ? participant!.avatarURL
                    : message.from.avatarURL,
              ),
            ),
    );
    final content = Expanded(
      child: Column(
        crossAxisAlignment: isSelf
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (!stacked)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: isSelf
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                spacing: 8,
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        name,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.small,
                          fontWeight: FontWeight.w600,
                          color: tokens.colors.foregroundPrimary,
                        ),
                      ),
                    ),
                  ),
                  if (message.timestamp case final timestamp?)
                    Text(
                      DateFormat.Hm().format(
                        DateTime.fromMillisecondsSinceEpoch(timestamp * 1000),
                      ),
                      style: TextStyle(
                        fontSize: tokens.fontSizes.small,
                        color: tokens.colors.foregroundTertiary,
                      ),
                    ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: isSelf
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            spacing: 6,
            children: [
              if (message.status == MessageStatus.sendFail ||
                  (message.isSentBySelf &&
                      message.status == MessageStatus.violation))
                _RetryButton(
                  tooltip: l10n.roomChatFailureSend,
                  onPressed: onRetry,
                ),
              Flexible(child: _buildContent()),
            ],
          ),
          if (message.status == MessageStatus.sending)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.roomChatSending,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  color: tokens.colors.foregroundTertiary,
                ),
              ),
            ),
        ],
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTapDown: (details) => onMenu(details.globalPosition),
      onLongPressStart: tokens.isMobile
          ? (details) {
              Feedback.forLongPress(context);
              onMenu(details.globalPosition);
            }
          : null,
      child: Padding(
        padding: EdgeInsets.only(bottom: followedBySameSender ? 8 : 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: isSelf ? [content, avatar] : [avatar, content],
        ),
      ),
    );
  }
}

class _RetryButton extends StatefulWidget {
  const _RetryButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  State<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<_RetryButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final double opacity = _pressed
        ? 0.7
        : (_hovered && tokens.supportsHover ? 0.8 : 1.0);

    return Semantics(
      button: true,
      label: widget.tooltip,
      child: RoomKitTooltip(
        content: widget.tooltip,
        placement: RoomKitTooltipPlacement.top,
        size: RoomKitTooltipSize.sm,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: Opacity(
              opacity: opacity,
              child: SizedBox.square(
                dimension: 16,
                child: RoomKitIcon(
                  name: RoomKitIconName.chatFail,
                  size: 16,
                  color: tokens.colors.danger,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecalledMessageItem extends StatelessWidget {
  const _RecalledMessageItem({
    required this.message,
    required this.name,
    required this.onEdit,
  });

  final MessageInfo message;
  final String name;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              message.isSentBySelf
                  ? l10n.roomChatYouRecalled
                  : l10n.roomChatRecalled(name),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: tokens.fontSizes.small,
                height: 18 / tokens.fontSizes.small,
                color: tokens.colors.foregroundTertiary,
              ),
            ),
          ),
          if (message.isSentBySelf &&
              message.messagePayload is TextMessagePayload) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onEdit,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Text(
                  l10n.roomChatReedit,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.small,
                    height: 18 / tokens.fontSizes.small,
                    color: tokens.colors.accent,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnsupportedMessageItem extends StatelessWidget {
  const _UnsupportedMessageItem();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        l10n.roomChatUnsupported,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: tokens.fontSizes.small,
          height: 18 / tokens.fontSizes.small,
          color: tokens.colors.foregroundTertiary,
        ),
      ),
    );
  }
}
