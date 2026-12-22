import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/merged_message_detail_page.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import '../../../common/language/gen/chat_localizations.dart';

class MergedMessageWidget extends StatefulWidget {
  final MessageInfo message;
  final bool isSelf;
  final double maxWidth;
  final MessageListConfigProtocol config;
  final VoidCallback? onLongPress;
  final GlobalKey? bubbleKey;
  final MessageListStore messageListStore;
  final bool isInMergedDetailView;

  final Color? bubbleColor;

  const MergedMessageWidget({
    super.key,
    required this.message,
    required this.isSelf,
    required this.maxWidth,
    required this.config,
    this.onLongPress,
    this.bubbleKey,
    required this.messageListStore,
    this.isInMergedDetailView = false,
    this.bubbleColor,
  });

  @override
  State<MergedMessageWidget> createState() => _MergedMessageWidgetState();
}

const double _cardWidth = 236;
const int _maxAbstractCount = 4;

class _MergedMessageWidgetState extends State<MergedMessageWidget> {
  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final mergedInfo = (widget.message.messagePayload as MergedMessagePayload?);
    final abstracts = (mergedInfo?.abstractList ?? const <String>[]).take(_maxAbstractCount).toList();

    return GestureDetector(
      onTap: () => _openMergedMessagePayloadDetail(context),
      onLongPress: widget.onLongPress,
      child: Container(
        key: widget.bubbleKey,
        width: widget.maxWidth < _cardWidth ? widget.maxWidth : _cardWidth,
        padding: EdgeInsets.all(MetricsScheme.chatBubblePaddingH),
        decoration: MessageUtil.bubbleDecoration(
          color: widget.bubbleColor ?? colors.bgColorBubbleReciprocal,
          alignment: widget.config.alignment,
          isSelf: widget.isSelf,
          radius: widget.config.textBubbleCornerRadius,
          showTail: !widget.isInMergedDetailView,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              mergedInfo?.title ?? _chatHistoryText(context),
              style: FontScheme.fontSubBody.copyWith(
                color: colors.textColorPrimary,
                height: 22 / 16,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            for (var index = 0; index < abstracts.length; index++)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                // ExtendedText so [TUIEmoji_*] tokens in the preview render as
                // inline emoji images rather than raw tokens.
                child: ExtendedText(
                  abstracts[index],
                  specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
                    colorScheme: colors,
                    onTapUrl: (_) {},
                  ),
                  style: FontScheme.fontTip.copyWith(
                    color: colors.textColorSecondary,
                    height: 18 / 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Container(
                width: double.infinity,
                height: 0.5,
                color: colors.strokeColorPrimary,
              ),
            ),
            Text(
              _chatHistoryText(context),
              style: FontScheme.fontCaption.copyWith(
                color: colors.textColorTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMergedMessagePayloadDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MergedMessageDetailPage(
          message: widget.message,
          messageListStore: widget.messageListStore,
          messageListConfig: widget.config,
        ),
      ),
    );
  }

  String _chatHistoryText(BuildContext context) {
    return ChatLocalizations.of(context).chatHistory;
  }
}