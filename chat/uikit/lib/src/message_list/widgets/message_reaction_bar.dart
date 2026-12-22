import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_model.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_reaction_manager.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/recent_emoji_manager.dart';

const int _emojiClickThrottleMs = 500;
const double _chipSpacing = 6;
const double _chipRunSpacing = 6;
const double _chipCornerRadius = 6;
const double _chipHorizontalPadding = 9;
const double _chipVerticalPadding = 5;
const double _chipInnerSpacing = 6;
const double _chipEmojiSize = 20;
const double _chipDividerWidth = 1;
const double _chipDividerHeight = 12;
const double _chipPressedAlpha = 31 / 255;
const double _headerInsetWidth =
    _chipEmojiSize + _chipInnerSpacing + _chipDividerWidth + _chipInnerSpacing;
const double _emojiBoxWidth =
    _chipHorizontalPadding + _chipEmojiSize + _chipInnerSpacing;

const String _lrm = '\u200E';
const String _rlm = '\u200F';
const String _wordJoiner = '\u2060';

class MessageReactionBar extends StatefulWidget {
  final List<MessageReaction> reactionList;
  final bool isSelf;
  final MessageInfo? message;
  final double? maxWidth;
  final void Function(MessageReaction reaction)? onEmojiClick;
  final List<UserProfile> Function(MessageReaction reaction)? reactionUsersProvider;
  final MessageReactionUsersCache? usersCache;
  final int Function()? clockMs;

  const MessageReactionBar({
    super.key,
    required this.reactionList,
    required this.isSelf,
    this.message,
    this.maxWidth,
    this.onEmojiClick,
    this.reactionUsersProvider,
    this.usersCache,
    this.clockMs,
  });

  @override
  State<MessageReactionBar> createState() => _MessageReactionBarState();
}

class _MessageReactionBarState extends State<MessageReactionBar> {
  String _subscribedMsgID = '';
  int _lastEmojiClickTimeMs = 0;

  MessageReactionUsersCache get _cache =>
      widget.usersCache ?? MessageReactionUsersCache.instance;

  @override
  void initState() {
    super.initState();
    _syncSubscription();
    _ensureUsersLoaded();
  }

  @override
  void didUpdateWidget(MessageReactionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSubscription();
    _ensureUsersLoaded();
  }

  @override
  void dispose() {
    if (_subscribedMsgID.isNotEmpty) {
      _cache.unsubscribe(_subscribedMsgID, _onReactionUsersUpdated);
      _subscribedMsgID = '';
    }
    super.dispose();
  }

  void _syncSubscription() {
    final nextMsgID = widget.message?.msgID ?? '';
    if (nextMsgID == _subscribedMsgID) return;
    if (_subscribedMsgID.isNotEmpty) {
      _cache.unsubscribe(_subscribedMsgID, _onReactionUsersUpdated);
    }
    _subscribedMsgID = nextMsgID;
    if (nextMsgID.isNotEmpty) {
      _cache.subscribe(nextMsgID, _onReactionUsersUpdated);
    }
  }

  void _ensureUsersLoaded() {
    final displayable =
        MessageReactionActionPolicy.displayableReactions(widget.reactionList);
    if (displayable.isEmpty) return;
    _cache.ensureLoaded(widget.message, displayable);
  }

  void _onReactionUsersUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleEmojiTap(MessageReaction reaction) {
    final callback = widget.onEmojiClick;
    if (callback == null) return;
    final now = widget.clockMs?.call() ?? DateTime.now().millisecondsSinceEpoch;
    if (_lastEmojiClickTimeMs > 0 && now - _lastEmojiClickTimeMs < _emojiClickThrottleMs) {
      return;
    }
    _lastEmojiClickTimeMs = now;
    callback(reaction);
  }

  @override
  Widget build(BuildContext context) {
    final displayable =
        MessageReactionActionPolicy.displayableReactions(widget.reactionList);
    if (displayable.isEmpty) return const SizedBox.shrink();

    final colors = BaseThemeProvider.colorsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double availableMaxWidth;
        if (widget.maxWidth != null && widget.maxWidth! > 0) {
          availableMaxWidth = constraints.hasBoundedWidth
              ? math.min(widget.maxWidth!, constraints.maxWidth)
              : widget.maxWidth!;
        } else if (constraints.hasBoundedWidth) {
          availableMaxWidth = constraints.maxWidth;
        } else {
          availableMaxWidth = MetricsScheme.chatBubbleMaxW;
        }

        return Wrap(
          spacing: _chipSpacing,
          runSpacing: _chipRunSpacing,
          alignment: widget.isSelf ? WrapAlignment.end : WrapAlignment.start,
          children: displayable
              .map(
                (reaction) => _buildChip(
                  context,
                  reaction,
                  colors,
                  availableMaxWidth,
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildChip(
    BuildContext context,
    MessageReaction reaction,
    SemanticColorScheme colors,
    double maxChipWidth,
  ) {
    final emoji =
        RecentEmojiManager.getEmojiByReactionID(context, reaction.reactionID);
    final users = widget.reactionUsersProvider?.call(reaction) ??
        _cache.resolveUsers(widget.message, reaction);
    final label = MessageReactionActionPolicy.buildUsersLabel(reaction, users);
    final hasLabel = label.isNotEmpty;

    final textDirection = Directionality.of(context);
    final isRtl = textDirection == TextDirection.rtl;
    final effectiveTextStyle = DefaultTextStyle.of(context).style.merge(
          FontScheme.fontCaption.copyWith(
            color: colors.textColorSecondary,
          ),
        );
    final pressedColor =
        colors.textColorPrimary.withValues(alpha: _chipPressedAlpha);
    final canClick = widget.onEmojiClick != null;

    if (emoji != null && hasLabel) {
      return _buildEmojiWithLabelChip(
        context: context,
        reaction: reaction,
        emoji: emoji,
        label: label,
        colors: colors,
        textStyle: effectiveTextStyle,
        textDirection: textDirection,
        isRtl: isRtl,
        maxChipWidth: maxChipWidth,
        pressedColor: pressedColor,
        canClick: canClick,
      );
    }

    if (emoji != null) {
      return _buildEmojiOnlyChip(
        reaction: reaction,
        emoji: emoji,
        colors: colors,
        pressedColor: pressedColor,
        canClick: canClick,
      );
    }

    if (hasLabel) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxChipWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bgColorTagMask,
            borderRadius: BorderRadius.circular(_chipCornerRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _chipHorizontalPadding,
              vertical: _chipVerticalPadding,
            ),
            child: Text(
              label,
              style: effectiveTextStyle,
              textAlign: TextAlign.start,
              textDirection: textDirection,
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildEmojiWithLabelChip({
    required BuildContext context,
    required MessageReaction reaction,
    required EmojiPickerModelItem emoji,
    required String label,
    required SemanticColorScheme colors,
    required TextStyle textStyle,
    required TextDirection textDirection,
    required bool isRtl,
    required double maxChipWidth,
    required Color pressedColor,
    required bool canClick,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final leadingMark = isRtl ? _rlm : _lrm;
    final span = TextSpan(
      style: textStyle,
      children: [
        const WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: SizedBox(
            width: _headerInsetWidth,
            height: _chipEmojiSize,
          ),
        ),
        TextSpan(text: '$leadingMark$_wordJoiner$label'),
      ],
    );

    final maxTextWidth = math.max(0.0, maxChipWidth - _chipHorizontalPadding * 2);
    final textPainter = TextPainter(
      text: span,
      textDirection: textDirection,
      textScaler: textScaler,
      textAlign: TextAlign.start,
    )..setPlaceholderDimensions(const [
        PlaceholderDimensions(
          size: Size(_headerInsetWidth, _chipEmojiSize),
          alignment: PlaceholderAlignment.middle,
        ),
      ]);
    textPainter.layout(maxWidth: maxTextWidth);

    final lines = textPainter.computeLineMetrics();
    final lineCount = math.max(lines.length, 1);
    final isMultiLine = lineCount > 1;
    final firstLineHeight = lines.isNotEmpty
        ? math.max(lines.first.height, _chipEmojiSize)
        : math.max(textPainter.height, _chipEmojiSize);

    double maxLineWidth = textPainter.width;
    if (lines.isNotEmpty) {
      maxLineWidth = 0;
      for (final line in lines) {
        if (line.width > maxLineWidth) {
          maxLineWidth = line.width;
        }
      }
    }
    final measuredTextHeight = math.max(textPainter.height, _chipEmojiSize);
    textPainter.dispose();

    final contentWidth =
        math.min(maxTextWidth, maxLineWidth.ceilToDouble() + 1.0);
    final chipWidth =
        math.min(maxChipWidth, contentWidth + _chipHorizontalPadding * 2);
    final chipHeight = measuredTextHeight + _chipVerticalPadding * 2;

    final firstLineCenterY = _chipVerticalPadding + firstLineHeight / 2;
    final emojiTop = math.max(0.0, firstLineCenterY - _chipEmojiSize / 2);
    final dividerTop =
        math.max(0.0, firstLineCenterY - _chipDividerHeight / 2);
    final emojiClickableHeight = isMultiLine
        ? math.min(chipHeight, _chipVerticalPadding + firstLineHeight)
        : chipHeight;

    final emojiBorderRadius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(_chipCornerRadius),
      bottomStart: Radius.circular(isMultiLine ? 0 : _chipCornerRadius),
    ).resolve(textDirection);

    Widget emojiContent = Padding(
      padding: EdgeInsetsDirectional.only(
        start: _chipHorizontalPadding,
        end: _chipInnerSpacing,
        top: emojiTop,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: _buildEmojiImage(emoji, colors),
      ),
    );

    if (canClick) {
      emojiContent = Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: emojiBorderRadius,
            splashColor: pressedColor,
            highlightColor: pressedColor,
            onTap: () => _handleEmojiTap(reaction),
            child: emojiContent,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(_chipCornerRadius),
      child: Container(
        width: chipWidth,
        color: colors.bgColorTagMask,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: _chipHorizontalPadding,
                vertical: _chipVerticalPadding,
              ),
              child: Text.rich(
                span,
                textAlign: TextAlign.start,
                textDirection: textDirection,
              ),
            ),
            PositionedDirectional(
              start: _emojiBoxWidth,
              top: dividerTop,
              child: IgnorePointer(
                child: Container(
                  width: _chipDividerWidth,
                  height: _chipDividerHeight,
                  decoration: BoxDecoration(
                    color: colors.strokeColorModule,
                    borderRadius: BorderRadius.circular(_chipDividerWidth / 2),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: isMultiLine ? null : 0,
              height: isMultiLine ? emojiClickableHeight : null,
              width: _emojiBoxWidth,
              child: emojiContent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmojiOnlyChip({
    required MessageReaction reaction,
    required EmojiPickerModelItem emoji,
    required SemanticColorScheme colors,
    required Color pressedColor,
    required bool canClick,
  }) {
    final borderRadius = BorderRadius.circular(_chipCornerRadius);
    Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _chipHorizontalPadding,
        vertical: _chipVerticalPadding,
      ),
      child: _buildEmojiImage(emoji, colors),
    );

    if (canClick) {
      content = Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: borderRadius,
            splashColor: pressedColor,
            highlightColor: pressedColor,
            onTap: () => _handleEmojiTap(reaction),
            child: content,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.bgColorTagMask),
        child: content,
      ),
    );
  }

  Widget _buildEmojiImage(
    EmojiPickerModelItem emoji,
    SemanticColorScheme colors,
  ) {
    return Image.asset(
      emoji.path,
      package: 'tencent_chat_uikit',
      width: _chipEmojiSize,
      height: _chipEmojiSize,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.sentiment_satisfied_alt,
        size: _chipEmojiSize,
        color: colors.textColorSecondary,
      ),
    );
  }
}
