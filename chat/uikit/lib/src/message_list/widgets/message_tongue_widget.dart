import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

enum TongueType {
  none,
  backToLatest,
  newMessages,
  atMention,
  unreadMessages,
  backToQuote,
}

class TongueState {
  final TongueType type;
  final int newMessageCount;
  final String? atMentionText;
  final int? atMessageSeq;
  final int unreadCount;
  final bool isLoading;

  const TongueState({
    this.type = TongueType.none,
    this.newMessageCount = 0,
    this.atMentionText,
    this.atMessageSeq,
    this.unreadCount = 0,
    this.isLoading = false,
  });

  TongueState copyWith({
    TongueType? type,
    int? newMessageCount,
    String? atMentionText,
    int? atMessageSeq,
    int? unreadCount,
    bool? isLoading,
  }) {
    return TongueState(
      type: type ?? this.type,
      newMessageCount: newMessageCount ?? this.newMessageCount,
      atMentionText: atMentionText ?? this.atMentionText,
      atMessageSeq: atMessageSeq ?? this.atMessageSeq,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// A floating tongue widget displayed in the message list.
/// Supports multiple display modes:
/// 1. "Back to latest" - scroll back to bottom (bottom-right, double down arrow)
/// 2. "x new messages" - new message count indicator (bottom-right, double down arrow)
/// 3. "@mention" - at-mention navigation (bottom-right, double up arrow)
/// 4. "Back to quote" - return to quoted source message (bottom-right, double down arrow)
class MessageTongueWidget extends StatelessWidget {
  final TongueState tongueState;
  final VoidCallback onTap;
  final String backToLatestText;
  final String Function(int count)? newMessageCountText;
  final String? backToQuoteText;

  const MessageTongueWidget({
    super.key,
    required this.tongueState,
    required this.onTap,
    required this.backToLatestText,
    this.newMessageCountText,
    this.backToQuoteText,
  });

  bool get _isUpDirection =>
      tongueState.type == TongueType.unreadMessages || tongueState.type == TongueType.atMention;

  @override
  Widget build(BuildContext context) {
    if (tongueState.type == TongueType.none) {
      return const SizedBox.shrink();
    }

    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final text = _getDisplayText();

    return GestureDetector(
      onTap: tongueState.isLoading ? null : onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: colorsTheme.listColorDefault,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: colorsTheme.shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLeadingIcon(colorsTheme),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: FontScheme.fontSummary.copyWith(
                  color: colorsTheme.buttonColorPrimaryDefault,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeadingIcon(SemanticColorScheme colorsTheme) {
    if (tongueState.isLoading) {
      return const CupertinoActivityIndicator(radius: 8);
    }
    return _buildDoubleArrow(colorsTheme);
  }

  Widget _buildDoubleArrow(SemanticColorScheme colorsTheme) {
    final color = colorsTheme.buttonColorPrimaryDefault;
    return SvgPicture.asset(
      _isUpDirection ? 'chat_assets/icon/tongue_up.svg' : 'chat_assets/icon/tongue_down.svg',
      package: 'tencent_chat_uikit',
      width: 16,
      height: 16,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  String _getDisplayText() {
    switch (tongueState.type) {
      case TongueType.backToLatest:
        return backToLatestText;
      case TongueType.newMessages:
        if (newMessageCountText != null) {
          return newMessageCountText!(tongueState.newMessageCount);
        }
        return '${tongueState.newMessageCount}';
      case TongueType.atMention:
        return tongueState.atMentionText ?? '';
      case TongueType.unreadMessages:
        if (newMessageCountText != null) {
          return newMessageCountText!(tongueState.unreadCount);
        }
        return '${tongueState.unreadCount}';
      case TongueType.backToQuote:
        return backToQuoteText ?? '';
      case TongueType.none:
        return '';
    }
  }
}