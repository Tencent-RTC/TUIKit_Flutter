import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_status_mixin.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/common/utils/uikit_util.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

typedef BackgroundBuilder = Widget Function(Widget child);

class TextMessageWidget extends StatefulWidget {

  final MessageInfo message;
  final bool isSelf;
  final double maxWidth;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GlobalKey? bubbleKey;
  final BackgroundBuilder? backgroundBuilder;
  final VoidCallback? onResendTap;
  final MessageListConfigProtocol config;
  final bool isInMergedDetailView;

  const TextMessageWidget({
    super.key,
    required this.message,
    required this.isSelf,
    required this.maxWidth,
    required this.config,
    this.onTap,
    this.onLongPress,
    this.bubbleKey,
    this.backgroundBuilder,
    this.onResendTap,
    this.isInMergedDetailView = false,
  });

  @override
  State<TextMessageWidget> createState() => _TextMessageWidgetState();
}

class _TextMessageWidgetState extends State<TextMessageWidget> with MessageStatusMixin {
  // The translation bubble is built by MessageAttachmentBuilder and placed
  // by MessageItem outside the row holding the read receipt; inside this
  // Column it would drag the receipt to the bottom (Bug-956459).

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    final content = Container(
      key: widget.bubbleKey,
      // maxWidth already reserves an avatar column on both sides, so the bubble
      // may fill it — shrinking further would push the text off the alignment
      // a received bubble sits on.
      constraints: BoxConstraints(
        maxWidth: widget.maxWidth,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: MetricsScheme.chatBubblePaddingH,
        vertical: MetricsScheme.chatBubblePaddingV,
      ),
      child: _buildTextWithStatusAndTime(colors),
    );

    final bubble = widget.backgroundBuilder?.call(content) ??
        Container(
          decoration: _getBubbleDecoration(colors),
          child: content,
        );

    return GestureDetector(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: bubble,
    );
  }

  Widget _buildTextWithStatusAndTime(SemanticColorScheme colors) {
    final statusAndTimeWidgets = buildStatusAndTimeWidgets(
      message: widget.message,
      isSelf: widget.isSelf,
      colors: colors,
      onResendTap: widget.onResendTap,
      isShowTimeInBubble: widget.config.isShowTimeInBubble,
      enableReadReceipt: widget.config.enableReadReceipt,
      isInMergedDetailView: widget.isInMergedDetailView,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: _buildTextContent(colors),
        ),
        // The list is empty unless an in-bubble time or status is shown, and the
        // gap must go with it — otherwise every bubble carries a dead 8px that
        // reads as lopsided padding on the trailing edge.
        if (statusAndTimeWidgets.isNotEmpty) ...[
          const SizedBox(width: 8),
          ...statusAndTimeWidgets,
        ],
      ],
    );
  }

  Widget _buildTextContent(SemanticColorScheme colorsTheme) {
    final text = (widget.message.messagePayload as TextMessagePayload?)?.text ?? '';
    final style = widget.isInMergedDetailView
        ? FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorPrimary, height: 1.5)
        : FontScheme.fontBody.copyWith(
            color: widget.isSelf ? colorsTheme.textColorAntiPrimary : colorsTheme.textColorPrimary,
            height: 24 / 17,
          );

    return ExtendedText(
      _getContentSpan(text, colorsTheme),
      specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
        colorScheme: colorsTheme,
        onTapUrl: _launchUrl,
        showAtBackground: true,
        emojiSize: MetricsScheme.chatBubbleEmojiSize,
      ),
      style: style,
      // Lock every line to the text line height so inline emoji (same size as
      // the line height) never push lines apart.
      strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
    );
  }

  void _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      debugPrint('cannot open url: $url');
    }
  }

  String _getContentSpan(String text, SemanticColorScheme colors) {
    String contentData = "";
    Iterable<RegExpMatch> matches = UIKitUtil.urlReg.allMatches(text);

    int index = 0;
    for (RegExpMatch match in matches) {
      String c = text.substring(match.start, match.end);
      if (match.start == index) {
        index = match.end;
      }
      if (index < match.start) {
        String a = text.substring(index, match.start);
        index = match.end;
        contentData += a;
      }

      if (UIKitUtil.urlReg.hasMatch(c)) {
        contentData += '${HttpText.flag}$c${HttpText.flag}';
      } else {
        contentData += c;
      }
    }

    if (index < text.length) {
      String a = text.substring(index, text.length);
      contentData += a;
    }

    return contentData.isNotEmpty ? contentData : text;
  }

  Color _getBubbleColor(SemanticColorScheme colorsTheme) {
    if (widget.isSelf) {
      return colorsTheme.bgColorBubbleOwn;
    } else {
      return colorsTheme.bgColorBubbleReciprocal;
    }
  }

  ShapeDecoration _getBubbleDecoration(SemanticColorScheme colors) => MessageUtil.bubbleDecoration(
        color: _getBubbleColor(colors),
        alignment: widget.config.alignment,
        isSelf: widget.isSelf,
        radius: widget.config.textBubbleCornerRadius,
        showTail: !widget.isInMergedDetailView,
      );
}