import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../../message_list/utils/message_summary_registry.dart';
import '../../message_list/utils/message_utils.dart';

const double _cardPaddingH = 8;
const double _cardPaddingV = 6;
const double _cardMinHeight = 32;
const double _closeSize = 16;
const double _closeTouchSize = 32;

class QuotePreviewBar extends StatelessWidget {
  final MessageInfo quotedMessage;
  final VoidCallback onClose;
  final double? startPadding;
  final double? endPadding;

  const QuotePreviewBar({
    super.key,
    required this.quotedMessage,
    required this.onClose,
    this.startPadding,
    this.endPadding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final senderName = _getSenderName();
    final resolvedStartPadding = startPadding ?? (8 + MetricsScheme.inputIconSize + 8);
    final resolvedEndPadding = endPadding ?? 8;

    return Container(
      color: colors.bgColorBottomBar,
      padding: EdgeInsetsDirectional.only(
        start: resolvedStartPadding,
        end: resolvedEndPadding,
        bottom: 8,
      ),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: _cardMinHeight),
        padding: const EdgeInsetsDirectional.only(start: _cardPaddingH),
        decoration: BoxDecoration(
          color: colors.bgColorTagMask,
          borderRadius: BorderRadius.circular(MetricsScheme.inputFieldRadius),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: _cardPaddingV),
                child: _buildContent(context, colors, locale, senderName),
              ),
            ),
            _buildCloseButton(colors),
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton(SemanticColorScheme colors) {
    return GestureDetector(
      onTap: onClose,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: _closeTouchSize,
        height: _closeTouchSize,
        child: Center(
          child: Container(
            width: _closeSize,
            height: _closeSize,
            decoration: BoxDecoration(
              color: colors.textColorTertiary,
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              'chat_assets/icon/quote_close_x.svg',
              package: 'tencent_chat_uikit',
              width: _closeSize,
              height: _closeSize,
              colorFilter: ColorFilter.mode(colors.textColorButton, BlendMode.srcIn),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    SemanticColorScheme colors,
    ChatLocalizations locale,
    String senderName,
  ) {
    final textStyle = FontScheme.fontTip.copyWith(
      color: colors.textColorSecondary,
      height: 18 / 13,
    );
    final summary = _getContentSummary(context, locale);
    final String displayText;
    if (senderName.isEmpty) {
      displayText = summary;
    } else if (summary.isEmpty) {
      displayText = senderName;
    } else {
      displayText = '$senderName：$summary';
    }

    // Use ExtendedText so [TUIEmoji_*] tokens in the quoted text render as
    // inline emoji images instead of literal text, matching the message
    // bubble's quote preview.
    return ExtendedText(
      displayText,
      specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
        colorScheme: colors,
        onTapUrl: (_) {},
      ),
      style: textStyle,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  String _getSenderName() {
    final fromRaw = ChatUtil.getMessageSenderName(quotedMessage);
    if (fromRaw.isNotEmpty) return fromRaw;
    final sender = quotedMessage.from;
    for (final candidate in [sender.nameCard, sender.friendRemark, sender.nickname]) {
      final name = candidate?.trim();
      if (name != null && name.isNotEmpty) return name;
    }
    return sender.userID;
  }

  String _getContentSummary(BuildContext context, ChatLocalizations locale) {
    final payload = quotedMessage.messagePayload;

    switch (payload) {
      case TextMessagePayload p:
        return p.text;
      case StreamMessagePayload p:
        return p.markdown.replaceAll(RegExp(r'\s+'), ' ').trim();
      case ImageMessagePayload _:
        return locale.messageTypeImage;
      case VideoMessagePayload _:
        return locale.messageTypeVideo;
      case AudioMessagePayload p:
        return MessageUtil.quoteAudioText(p, locale);
      case FileMessagePayload p:
        final fileName = p.fileName ?? '';
        return fileName.isNotEmpty ? '${locale.messageTypeFile} $fileName' : locale.messageTypeFile;
      case FaceMessagePayload _:
        return locale.messageTypeSticker;
      case CustomMessagePayload p:
        final businessID = customMessageBusinessID(quotedMessage);
        if (businessID != null) {
          final summary = MessageSummaryRegistry.summaryFor(businessID, context, quotedMessage);
          if (summary != null && summary.isNotEmpty) {
            return summary;
          }
        }
        final desc = p.description?.trim();
        if (desc != null && desc.isNotEmpty) {
          return desc;
        }
        if (p.customData.isNotEmpty) {
          final customInfo = ChatUtil.jsonData2Dictionary(p.customData);
          final text = customInfo?['text']?.toString().trim();
          if (text != null && text.isNotEmpty) {
            return text;
          }
        }
        return locale.messageTypeCustom;
      case MergedMessagePayload _:
        return '[${locale.chatHistory}]';
      default:
        return locale.messageTypeUnknown;
    }
  }
}
