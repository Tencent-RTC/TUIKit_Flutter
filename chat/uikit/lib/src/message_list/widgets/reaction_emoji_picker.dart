import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/language/gen/chat_localizations.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_model.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/recent_emoji_manager.dart';

const int _quickEmojiCount = 6;
const double _rowHeight = 52;
const double _rowInset = 8;
const double _cellSize = 30;
const double _emojiSize = 30;

/// Emoji slots in the quick row; the trailing cell belongs to the expand button.
const int quickReactionEmojiCount = _quickEmojiCount;

class ReactionEmojiPicker extends StatefulWidget {
  final void Function(EmojiPickerModelItem emoji) onEmojiClick;

  final VoidCallback onExpandClick;

  /// Kept for source compatibility; the quick row is always visible, so
  /// there is nothing to collapse back to.
  final VoidCallback? onCollapseClick;

  final List<String> reactedEmojiIds;

  const ReactionEmojiPicker({
    super.key,
    required this.onEmojiClick,
    required this.onExpandClick,
    this.onCollapseClick,
    this.reactedEmojiIds = const [],
  });

  @override
  State<ReactionEmojiPicker> createState() => _ReactionEmojiPickerState();
}

class _ReactionEmojiPickerState extends State<ReactionEmojiPicker> {
  List<EmojiPickerModelItem> _quickEmojis = [];
  bool _isLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isLoaded) {
      _isLoaded = true;
      _loadQuickEmojis();
    }
  }

  @override
  void didUpdateWidget(ReactionEmojiPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reactedEmojiIds.length != widget.reactedEmojiIds.length ||
        !_listEquals(oldWidget.reactedEmojiIds, widget.reactedEmojiIds)) {
      _loadQuickEmojis();
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _loadQuickEmojis() async {
    final emojis = await RecentEmojiManager.getQuickEmojis(
      context,
      count: quickReactionEmojiCount,
      prioritizedIds: widget.reactedEmojiIds,
    );
    if (mounted) {
      setState(() {
        _quickEmojis = emojis;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    // Fixed slot count keeps the row from jumping once recent emojis load.
    final cells = <Widget>[
      for (final emoji in _quickEmojis.take(quickReactionEmojiCount))
        _ReactionEmojiItem(
          emoji: emoji,
          onTap: () => widget.onEmojiClick(emoji),
        ),
    ];
    while (cells.length < quickReactionEmojiCount) {
      cells.add(const SizedBox(width: _cellSize, height: _cellSize));
    }
    cells.add(_buildExpandButton(colors));

    return SizedBox(
      height: _rowHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _rowInset),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: cells,
        ),
      ),
    );
  }

  Widget _buildExpandButton(SemanticColorScheme colors) {
    return GestureDetector(
      onTap: widget.onExpandClick,
      child: SvgPicture.asset(
        'chat_assets/icon/menu_reaction_expand.svg',
        package: 'tencent_chat_uikit',
        width: _cellSize,
        height: _cellSize,
        colorFilter: ColorFilter.mode(colors.textColorFloating, BlendMode.srcIn),
      ),
    );
  }
}

class _ReactionEmojiItem extends StatelessWidget {
  final EmojiPickerModelItem emoji;
  final VoidCallback onTap;

  const _ReactionEmojiItem({
    required this.emoji,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: _cellSize,
        height: _cellSize,
        child: Center(
          child: Image.asset(
            emoji.path,
            package: 'tencent_chat_uikit',
            width: _emojiSize,
            height: _emojiSize,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                Icons.sentiment_satisfied_alt,
                size: _emojiSize,
                color: colors.textColorSecondary,
              );
            },
          ),
        ),
      ),
    );
  }
}

const double _sheetEmojiSize = 32;
const double _sheetCellHeight = 48;

class ReactionEmojiPickerSheet extends StatefulWidget {
  final void Function(EmojiPickerModelItem emoji) onEmojiClick;
  final ScrollController? scrollController;
  final VoidCallback? onDismiss;

  const ReactionEmojiPickerSheet({
    super.key,
    required this.onEmojiClick,
    this.scrollController,
    this.onDismiss,
  });

  @override
  State<ReactionEmojiPickerSheet> createState() => _ReactionEmojiPickerSheetState();

  static Future<EmojiPickerModelItem?> show(BuildContext context) {
    // Unfocus and clear primary focus to prevent keyboard from popping up when sheet closes
    final currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
      FocusManager.instance.primaryFocus?.unfocus();
    }

    return showModalBottomSheet<EmojiPickerModelItem>(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(),
      builder: (sheetContext) => GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.of(sheetContext).pop();
        },
        behavior: HitTestBehavior.opaque,
        child: GestureDetector(
          onTap: () {},
          child: DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.35,
            maxChildSize: 0.85,
            builder: (context, scrollController) => ReactionEmojiPickerSheet(
              scrollController: scrollController,
              onDismiss: () {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(sheetContext).pop();
              },
              onEmojiClick: (emoji) {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(sheetContext).pop(emoji);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactionEmojiPickerSheetState extends State<ReactionEmojiPickerSheet> {
  List<EmojiPickerModelItem> _recentEmojis = [];
  bool _isLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isLoaded) {
      _isLoaded = true;
      _loadRecentEmojis();
    }
  }

  Future<void> _loadRecentEmojis() async {
    final ids = await RecentEmojiManager.getRecentEmojiIds();
    if (!mounted) return;
    final emojis = <EmojiPickerModelItem>[];
    for (final id in ids) {
      final emoji = RecentEmojiManager.getEmojiByReactionID(context, id);
      if (emoji != null) {
        emojis.add(emoji);
      }
    }
    setState(() {
      _recentEmojis = emojis;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final chatLocal = ChatLocalizations.of(context);
    final allEmojis = RecentEmojiManager.getAllEmojis(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: colors.bgColorDialog,
        borderRadius: BorderRadius.vertical(top: Radius.circular(MetricsScheme.sheetRadius)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onDismiss,
            child: SizedBox(
              width: double.infinity,
              height: 28,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.switchColorOff,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: CustomScrollView(
              controller: widget.scrollController,
              slivers: [
                if (_recentEmojis.isNotEmpty) ...[
                  _buildSectionTitle(chatLocal.recentlyUsed, colors, topPadding: 4),
                  _buildEmojiGrid(_recentEmojis, colors),
                  _buildSectionTitle(chatLocal.allEmojis, colors, topPadding: 16),
                ] else
                  _buildSectionTitle(chatLocal.allEmojis, colors, topPadding: 4),
                _buildEmojiGrid(allEmojis, colors),
                SliverPadding(padding: EdgeInsets.only(bottom: bottomInset + 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    SemanticColorScheme colors, {
    double topPadding = 12,
  }) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(20, topPadding, 20, 8),
      sliver: SliverToBoxAdapter(
        child: Text(
          title,
          style: FontScheme.fontSummary.copyWith(
            color: colors.textColorSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEmojiGrid(
    List<EmojiPickerModelItem> emojis,
    SemanticColorScheme colors,
  ) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          mainAxisExtent: _sheetCellHeight,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        delegate: SliverChildBuilderDelegate(
          childCount: emojis.length,
          (context, index) {
            final emoji = emojis[index];
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onEmojiClick(emoji),
              child: Center(
                child: Image.asset(
                  emoji.path,
                  package: 'tencent_chat_uikit',
                  width: _sheetEmojiSize,
                  height: _sheetEmojiSize,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.sentiment_satisfied_alt,
                      size: _sheetEmojiSize,
                      color: colors.textColorSecondary,
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}