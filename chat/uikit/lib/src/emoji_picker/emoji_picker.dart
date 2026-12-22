import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../common/language/gen/chat_localizations.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/color_scheme.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/font.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/metrics.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/theme_state.dart';
import '../message_list/utils/recent_emoji_manager.dart';
import 'emoji_picker_config.dart';
import 'emoji_picker_model.dart';

class EmojiPicker extends StatefulWidget {
  Function(Map<String, dynamic> data)? onEmojiClick;
  VoidCallback? onSendClick;
  VoidCallback? onDeleteClick;

  EmojiPicker({
    super.key,
    this.onEmojiClick,
    this.onSendClick,
    this.onDeleteClick,
  });

  @override
  State<StatefulWidget> createState() => EmojiPickerState();
}

typedef OnTabClickCallback = void Function(int currentIndex);

class EmojiPickerState extends State<EmojiPicker> {
  int activeTabIndex = 0;
  late OnTabClickCallback onTabClickCallback;
  late final Future<void> _recentStickersLoaded;

  void handleTabClick(int index) {
    if (index != activeTabIndex) {
      setState(() {
        activeTabIndex = index;
      });
    } else {
      debugPrint("activeIndex is same. do nothing");
    }
  }

  @override
  void initState() {
    super.initState();

    onTabClickCallback = handleTabClick;
    _recentStickersLoaded = RecentEmojiManager.loadRecentStickers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    EmojiPickerConfig.loadData(context);
  }

  @override
  Widget build(BuildContext context) {
    if (EmojiPickerConfig.customStickerLists.isEmpty) {
      return const EmojiPickerError();
    }
    // 只有一组表情时，顶部那排分类 tab 只剩一个图标、白占一行，直接收起（含分隔线）。
    final showTabs = EmojiPickerConfig.customStickerLists.length > 1;
    return FutureBuilder<void>(
      future: _recentStickersLoaded,
      builder: (context, snapshot) => Column(
        children: [
          if (showTabs)
            EmojiPickerTab(
              onTabClickCallback: onTabClickCallback,
              activeTabIndex: activeTabIndex,
            ),
          EmojiPickerContent(
            activeTabIndex: activeTabIndex,
            onEmojiClick: widget.onEmojiClick,
            onSendClick: widget.onSendClick,
            onDeleteClick: widget.onDeleteClick,
          ),
        ],
      ),
    );
  }
}

class EmojiPickerError extends StatelessWidget {
  const EmojiPickerError({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Padding(
        padding: EdgeInsets.only(right: 10),
        child: Icon(Icons.error_outline),
      ),
    ]);
  }
}

class EmojiPickerTab extends StatefulWidget {
  final OnTabClickCallback onTabClickCallback;
  final int activeTabIndex;

  const EmojiPickerTab({
    super.key,
    required this.onTabClickCallback,
    required this.activeTabIndex,
  });

  @override
  State<StatefulWidget> createState() => EmojiPickerTabState();
}

class EmojiPickerTabState extends State<EmojiPickerTab> {
  late SemanticColorScheme colorsTheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colorsTheme.strokeColorPrimary, width: MetricsScheme.dividerThickness)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: EmojiPickerConfig.customStickerLists.map(
            (e) {
              int index = EmojiPickerConfig.customStickerLists.indexOf(e);
              bool showActiveStyle = index == widget.activeTabIndex;
              bool isLastIndex = index == EmojiPickerConfig.customStickerLists.length - 1;

              return GestureDetector(
                onTap: () {
                  widget.onTabClickCallback(index);
                },
                child: Container(
                  height: 40,
                  width: 40,
                  decoration: BoxDecoration(
                    color: showActiveStyle ? colorsTheme.listColorDefault : colorsTheme.clearColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  margin: EdgeInsets.only(right: isLastIndex ? 0 : 10),
                  child: Align(
                    alignment: Alignment.center,
                    child: Image(
                      image: AssetImage(e.iconPath, package: 'tencent_chat_uikit'),
                      width: e.iconSize,
                    ),
                  ),
                ),
              );
            },
          ).toList(),
        ),
      ),
    );
  }
}

class EmojiPickerContent extends StatefulWidget {
  final int activeTabIndex;
  Function(Map<String, dynamic> data)? onEmojiClick;
  VoidCallback? onSendClick;
  VoidCallback? onDeleteClick;

  EmojiPickerContent({
    super.key,
    required this.activeTabIndex,
    this.onEmojiClick,
    this.onSendClick,
    this.onDeleteClick,
  });

  @override
  State<StatefulWidget> createState() => EmojiPickerContentState();
}

class EmojiPickerContentState extends State<EmojiPickerContent> {
  late ChatLocalizations chatLocale;
  late SemanticColorScheme colorsTheme;

  /// 最近使用区最多显示多少个，与 Android RECENT_EMOJI_DISPLAY_COUNT 一致。
  static const int _recentDisplayCount = 8;

  sendStickerMessage(int type, String name, int stickerIndex) {
    if (name.startsWith('[') && name.endsWith(']')) {
      var adjustName = name.substring(1, name.length - 1);
      name = adjustName.toLowerCase().startsWith('tuiemoji') ? name : adjustName;
    }

    if (widget.onEmojiClick != null) {
      widget.onEmojiClick!({
        "type": type,
        "name": name,
        "stickerIndex": stickerIndex,
        "eventType": "stickClick",
      });
    }
  }

  /// 只有内置表情组（type == 0）才有「最近使用 / 全部」分组；自定义表情组与 Android 一样不分段。
  bool get _isBuiltInGroup {
    final groups = EmojiPickerConfig.customStickerLists;
    if (widget.activeTabIndex < 0 || widget.activeTabIndex >= groups.length) return false;
    return groups[widget.activeTabIndex].type == 0;
  }

  List<EmojiPickerModelItem> _recentStickers(List<EmojiPickerModelItem> all) {
    if (all.isEmpty) return const [];
    final byName = {for (final item in all) item.name: item};
    final result = <EmojiPickerModelItem>[];
    for (final name in RecentEmojiManager.recentStickerNames) {
      final item = byName[name];
      if (item != null && !result.any((e) => e.name == item.name)) {
        result.add(item);
        if (result.length >= _recentDisplayCount) break;
      }
    }
    return result;
  }

  Widget _buildSectionHeader(String title, {bool followsRecents = false}) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(8, followsRecents ? 4 : 8, 8, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          style: FontScheme.fontTip.copyWith(color: colorsTheme.textColorSecondary),
        ),
      ),
    );
  }

  Widget _buildEmojiGrid({
    required List<EmojiPickerModelItem> stickers,
    required int crossAxisCount,
    required int stickerType,
    required int stickerIndex,
  }) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: 1.0,
        mainAxisSpacing: 0,
        crossAxisSpacing: 0,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final item = stickers[index];
          return GestureDetector(
            onTap: () {
              if (_isBuiltInGroup) {
                RecentEmojiManager.addRecentSticker(item.name);
              }
              sendStickerMessage(stickerType, item.name, stickerIndex);
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Image(
                image: AssetImage(item.path, package: 'tencent_chat_uikit'),
              ),
            ),
          );
        },
        childCount: stickers.length,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  @override
  Widget build(BuildContext context) {
    List<EmojiPickerModelItem> currentStickerList = [];
    int crossAxisCount = 7;
    int stickerType = 0;
    int stickerIndex = 0;
    if (EmojiPickerConfig.customStickerLists.elementAtOrNull(widget.activeTabIndex) != null) {
      currentStickerList = EmojiPickerConfig.customStickerLists[widget.activeTabIndex].stickers;
      crossAxisCount = EmojiPickerConfig.customStickerLists[widget.activeTabIndex].rowNum;
      stickerType = EmojiPickerConfig.customStickerLists[widget.activeTabIndex].type;
      stickerIndex = EmojiPickerConfig.customStickerLists[widget.activeTabIndex].index;
    }

    final showSections = _isBuiltInGroup && currentStickerList.isNotEmpty;

    return Expanded(
      child: SafeArea(
        top: false,
        maintainBottomViewPadding: true,
        child: Stack(
          children: [
            ValueListenableBuilder<int>(
              valueListenable: RecentEmojiManager.recentStickerVersion,
              builder: (context, _, __) {
                final recents = showSections ? _recentStickers(currentStickerList) : const <EmojiPickerModelItem>[];
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(8),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (recents.isNotEmpty) ...[
                            SliverToBoxAdapter(child: _buildSectionHeader(chatLocale.recentlyUsed)),
                            _buildEmojiGrid(
                              stickers: recents,
                              crossAxisCount: crossAxisCount,
                              stickerType: stickerType,
                              stickerIndex: stickerIndex,
                            ),
                          ],
                          if (showSections)
                            SliverToBoxAdapter(
                              child: _buildSectionHeader(chatLocale.allEmojis, followsRecents: recents.isNotEmpty),
                            ),
                          _buildEmojiGrid(
                            stickers: currentStickerList,
                            crossAxisCount: crossAxisCount,
                            stickerType: stickerType,
                            stickerIndex: stickerIndex,
                          ),
                          if (widget.onDeleteClick != null || widget.onSendClick != null)
                            const SliverToBoxAdapter(child: SizedBox(height: 60)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            if (widget.onDeleteClick != null || widget.onSendClick != null)
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: _buildActionButtons(colorsTheme, chatLocale),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(SemanticColorScheme colorsTheme, ChatLocalizations chatLocale) {
    return Container(
      // Spec 02-15: white delete key and green send key, 56 × 40, 6pt corners.
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.onDeleteClick != null)
            GestureDetector(
              onTap: widget.onDeleteClick,
              child: Container(
                width: 56,
                height: 40,
                margin: const EdgeInsetsDirectional.only(end: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorsTheme.listColorDefault,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(color: colorsTheme.shadowColor, blurRadius: 4, offset: const Offset(0, 1)),
                  ],
                ),
                child: SvgPicture.asset(
                  'chat_assets/icon/emoji_delete.svg',
                  package: 'tencent_chat_uikit',
                  width: 22,
                  height: 18,
                  colorFilter: ColorFilter.mode(colorsTheme.textColorPrimary, BlendMode.srcIn),
                  matchTextDirection: true,
                ),
              ),
            ),
          if (widget.onSendClick != null)
            GestureDetector(
              onTap: widget.onSendClick,
              child: Container(
                width: 56,
                height: 40,
                decoration: BoxDecoration(
                  color: colorsTheme.buttonColorPrimaryDefault,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: Text(
                    chatLocale.send,
                    style: FontScheme.fontAction.copyWith(
                      color: colorsTheme.textColorButton,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}