import 'dart:math' as math;

import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_model.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/reaction_emoji_picker.dart';

const int _columnCount = 5;
const double _cellSize = 64;
const double _panelHorizontalPadding = 8;
const double _panelVerticalPadding = 4;
const double _maxPanelWidth = _cellSize * _columnCount + _panelHorizontalPadding * 2;
const double _iconSize = 22;
const double _iconLabelGap = 6;
const double _dividerAlpha = 0.08;

class MessageMenuItem {
  final String title;
  final IconData? icon;
  final String? assetName;
  final String? package;
  final VoidCallback onTap;
  final bool isDestructive;

  const MessageMenuItem({
    required this.title,
    this.icon,
    this.assetName,
    this.package,
    required this.onTap,
    this.isDestructive = false,
  });
}

abstract class MessageMenuCallbacks {
  void onCopyMessage(MessageInfo message);

  void onDeleteMessage(MessageInfo message);

  void onRecallMessage(MessageInfo message);

  void onForwardMessage(MessageInfo message);

  void onQuoteMessage(MessageInfo message);

  void onMultiSelectMessage(MessageInfo message);

  void onResendMessage(MessageInfo message);
}

class MessageTooltip extends StatefulWidget {
  final List<MessageMenuItem> menuItems;
  final MessageInfo message;
  final VoidCallback onCloseTooltip;
  final bool isSelf;

  final bool isSupportReaction;
  final void Function(EmojiPickerModelItem emoji)? onReactionSelected;

  const MessageTooltip({
    super.key,
    required this.menuItems,
    required this.message,
    required this.onCloseTooltip,
    required this.isSelf,
    this.isSupportReaction = false,
    this.onReactionSelected,
  });

  @override
  State<StatefulWidget> createState() => MessageTooltipState();
}

class MessageTooltipState extends State<MessageTooltip> {
  @override
  Widget build(BuildContext context) {
    final colorTheme = BaseThemeProvider.colorsOf(context);

    // Background, corner radius and arrow are owned by the enclosing
    // SuperTooltip; painting them again here would cover its rounded corners.
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: math.min(MediaQuery.sizeOf(context).width - 2 * _panelHorizontalPadding, _maxPanelWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _panelHorizontalPadding,
          vertical: _panelVerticalPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_canPostEmojis) ...[
              _buildReactionPanel(),
              Container(
                height: 0.5,
                color: colorTheme.textColorFloating.withValues(alpha: _dividerAlpha),
              ),
            ],
            ..._buildMenuRows(colorTheme),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMenuRows(SemanticColorScheme colorTheme) {
    final entries = widget.menuItems.map((item) => _buildMenuItem(item, colorTheme)).toList();
    final rows = <Widget>[];
    for (var start = 0; start < entries.length; start += _columnCount) {
      final end = math.min(start + _columnCount, entries.length);
      rows.add(_buildMenuRow(entries.sublist(start, end)));
    }
    return rows;
  }

  Widget _buildMenuRow(List<Widget> entries) {
    // Equal columns, with trailing blanks so a short last row stays aligned
    // with the one above it.
    return SizedBox(
      height: _cellSize,
      child: Row(
        children: [
          for (final entry in entries) Expanded(child: entry),
          for (var i = entries.length; i < _columnCount; i++)
            const Expanded(child: SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _buildReactionPanel() {
    final reactedEmojiIds = widget.message.reactionList
        .where((r) => r.reactedByMyself && r.reactionID.trim().isNotEmpty)
        .map((r) => r.reactionID)
        .toList();
    return ReactionEmojiPicker(
      reactedEmojiIds: reactedEmojiIds,
      onEmojiClick: (emoji) {
        widget.onCloseTooltip();
        widget.onReactionSelected!(emoji);
      },
      onExpandClick: () async {
        // Capture both before closing: this widget is unmounted along with the
        // tooltip overlay, so its context can no longer host the bottom sheet.
        final onReactionSelected = widget.onReactionSelected;
        final sheetContext = Navigator.of(context).context;
        widget.onCloseTooltip();
        final selectedEmoji = await ReactionEmojiPickerSheet.show(sheetContext);
        if (selectedEmoji != null) {
          onReactionSelected?.call(selectedEmoji);
        }
      },
    );
  }

  bool get _canPostEmojis => widget.isSupportReaction && widget.onReactionSelected != null;

  Widget _buildMenuItem(MessageMenuItem item, SemanticColorScheme colorTheme) {
    return _buildEntry(
      icon: _buildMenuIcon(item, colorTheme),
      title: item.title,
      color: _itemColor(item, colorTheme),
      onTap: () {
        widget.onCloseTooltip();
        item.onTap();
      },
    );
  }

  Color _itemColor(MessageMenuItem item, SemanticColorScheme colorTheme) =>
      item.isDestructive ? colorTheme.textColorError : colorTheme.textColorFloating;

  Widget _buildEntry({
    required Widget icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: _iconLabelGap),
          Text(
            title,
            style: FontScheme.fontCaption.copyWith(
              decoration: TextDecoration.none,
              color: color,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuIcon(MessageMenuItem item, SemanticColorScheme colorTheme) {
    // Derive the icon color from the theme (ThemeState) so it stays visible in
    // both light and dark modes; destructive actions (e.g. delete) use the
    // error color to match their label.
    final color = _itemColor(item, colorTheme);
    
    if (item.assetName != null && item.assetName!.isNotEmpty) {
      final isSvg = item.assetName!.toLowerCase().endsWith('.svg');
      
      if (isSvg) {
        return SvgPicture.asset(
          item.assetName!,
          package: item.package,
          width: _iconSize,
          height: _iconSize,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          placeholderBuilder: (context) => Icon(
            item.icon,
            size: _iconSize,
            color: color,
          ),
        );
      } else {
        return Image.asset(
          item.assetName!,
          package: item.package,
          width: _iconSize,
          height: _iconSize,
          color: color,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              item.icon,
              size: _iconSize,
              color: color,
            );
          },
        );
      }
    }
    
    return Icon(
      item.icon,
      size: _iconSize,
      color: color,
    );
  }
}