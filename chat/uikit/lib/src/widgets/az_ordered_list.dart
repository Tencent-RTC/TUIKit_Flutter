import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/color_scheme.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/font.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/theme_state.dart';
import 'package:tencent_chat_uikit/src/third_party/azlistview/azlistview.dart';
import 'package:tencent_chat_uikit/src/common/utils/pinyin_initial.dart';

import 'package:tencent_chat_uikit/src/base_component/basic_controls/avatar.dart';

/// Row metrics shared by the list item and its divider, so the divider always
/// starts where the label starts.
const double azItemHorizontalPadding = 16;
const double azItemAvatarSpacing = 12;
const AvatarSize azItemAvatarSize = AvatarSize.m;

/// contactItemH (00-04).
const double azItemHeight = 56;

/// Letter section header height (01-07 / 05-01).
const double azSectionHeaderHeight = 32;

/// Index tag for [name], same rule as Android View AtomicAZOrderedList.getFirstLetter:
/// ASCII letter -> upper case; Chinese -> first pinyin letter; anything else
/// (digit, emoji, symbol, other scripts, empty) -> "#".
/// The first character is taken by grapheme so emoji / surrogate pairs are
/// never split into an invalid UTF-16 string (which makes text layout throw).
String azIndexTagOf(String name) {
  if (name.isEmpty) return '#';
  final String first = name.characters.first;
  if (RegExp(r'^[A-Za-z]$').hasMatch(first)) {
    return first.toUpperCase();
  }
  return pinyinInitialOf(first) ?? '#';
}

/// Sort order shared by AZ lists: letter groups A-Z, "#" last, then label
/// case-insensitively inside a group (Android View groupAndSort).
int azCompareTagged(String tagA, String labelA, String tagB, String labelB) {
  if (tagA == '#' && tagB != '#') return 1;
  if (tagA != '#' && tagB == '#') return -1;
  if (tagA == tagB) {
    return labelA.toLowerCase().compareTo(labelB.toLowerCase());
  }
  return tagA.compareTo(tagB);
}

class AZOrderedListItem {
  final String key;
  final String label;
  final String? avatarURL;
  final dynamic extraData;
  final Widget Function(BuildContext context)? nameAccessoryBuilder;

  const AZOrderedListItem({
    required this.key,
    required this.label,
    this.avatarURL,
    this.extraData,
    this.nameAccessoryBuilder,
  });
}

class AZOrderedListConfig {
  final bool showIndexBar;
  final String emptyText;
  final Widget? emptyIcon;
  final Function(AZOrderedListItem)? onItemClick;

  const AZOrderedListConfig({
    this.showIndexBar = true,
    this.emptyText = '',
    this.emptyIcon,
    this.onItemClick,
  });
}

class ItemModel extends ISuspensionBean {
  final AZOrderedListItem item;
  String tagIndex = '';
  bool isSelected = false;

  /// Placeholder row that renders [AZOrderedList.header] inside the scroll
  /// view, so the header scrolls with the list like Android View.
  final bool isHeader;

  ItemModel({required this.item, this.isHeader = false});

  @override
  String getSuspensionTag() => tagIndex;

  @override
  bool isShowSuspension = true;
}

class AZOrderedList extends StatefulWidget {
  final List<AZOrderedListItem> dataSource;
  final AZOrderedListConfig config;
  final Widget? header;
  final Widget? footer;

  const AZOrderedList({
    super.key,
    required this.dataSource,
    required this.config,
    this.header,
    this.footer,
  });

  @override
  State<AZOrderedList> createState() => _AZOrderedListState();
}

class _AZOrderedListState extends State<AZOrderedList> {
  List<ItemModel> _itemList = [];
  late SemanticColorScheme colorsTheme;

  @override
  void initState() {
    super.initState();
    _initItemList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  @override
  void didUpdateWidget(AZOrderedList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataSource != widget.dataSource) {
      _initItemList();
    }
  }

  void _initItemList() {
    final List<ItemModel> showList = [];
    for (var item in widget.dataSource) {
      final model = ItemModel(item: item);
      final name = item.label;

      model.tagIndex = azIndexTagOf(name);

      showList.add(model);
    }

    showList.sort((a, b) => azCompareTagged(a.tagIndex, a.item.label, b.tagIndex, b.item.label));

    SuspensionUtil.setShowSuspensionStatus(showList);

    setState(() {
      _itemList = showList;
    });
  }

  void _onItemTap(ItemModel itemModel) {
    final item = itemModel.item;
    widget.config.onItemClick?.call(item);
  }

  @override
  Widget build(BuildContext context) {
    return _buildListView();
  }

  Widget _buildListView() {
    Widget listView;

    if (_itemList.isEmpty) {
      listView = Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            widget.config.emptyIcon ??
                Icon(
                  Icons.people_outline,
                  size: 80,
                  color: colorsTheme.textColorSecondary,
                ),
            const SizedBox(height: 16),
            Text(
              widget.config.emptyText,
              style: FontScheme.fontSubBody.copyWith(
                color: colorsTheme.textColorSecondary,
              ),
            ),
          ],
        ),
      );
    } else {
      // The header scrolls with the rows (Android View adds it as the first
      // RecyclerView item); it is a non-suspension bean with an empty tag.
      final List<ItemModel> beans = [
        if (widget.header != null)
          ItemModel(item: const AZOrderedListItem(key: '', label: ''), isHeader: true)..isShowSuspension = false,
        ..._itemList,
      ];
      listView = Container(
        color: colorsTheme.listColorDefault,
        child: _buildScrollingList(beans),
      );
      if (widget.footer == null) return listView;
      return Column(
        children: [
          Expanded(child: listView),
          widget.footer!,
        ],
      );
    }

    if (widget.header != null || widget.footer != null) {
      return Column(
        children: [
          if (widget.header != null) widget.header!,
          Expanded(
            child: Container(
              color: colorsTheme.listColorDefault,
              child: listView,
            ),
          ),
          if (widget.footer != null) widget.footer!,
        ],
      );
    }

    return listView;
  }

  Widget _buildBeanWidget(ItemModel bean) {
    if (bean.isHeader) return widget.header ?? const SizedBox.shrink();
    return _buildItemWidget(bean);
  }

  Widget _buildScrollingList(List<ItemModel> beans) {
    return AzListView(
      data: beans,
      itemCount: beans.length,
      itemBuilder: (context, index) => _buildBeanWidget(beans[index]),
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      susItemHeight: azSectionHeaderHeight,
      susItemBuilder: (context, index) => _buildSuspensionWidget(beans[index].getSuspensionTag()),
      // Android View shows every group letter in the index bar, "#" included.
      indexBarData: widget.config.showIndexBar ? SuspensionUtil.getTagIndexList(_itemList) : const [],
      indexBarOptions: IndexBarOptions(
        needRebuild: true,
        ignoreDragCancel: true,
        textStyle: FontScheme.fontTab.copyWith(color: colorsTheme.textColorSecondary),
        downTextStyle: FontScheme.fontTab.copyWith(color: colorsTheme.textColorButton),
        downItemDecoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colorsTheme.buttonColorPrimaryDefault,
        ),
        indexHintWidth: 40,
        indexHintHeight: 40,
        indexHintDecoration: BoxDecoration(
          color: colorsTheme.buttonColorPrimaryDefault,
          borderRadius: BorderRadius.circular(6),
        ),
        indexHintAlignment: Alignment.centerRight,
        indexHintChildAlignment: Alignment.center,
        indexHintOffset: const Offset(-20, 0),
        indexHintTextStyle: FontScheme.fontProfileName.copyWith(
          color: colorsTheme.textColorButton,
        ),
      ),
    );
  }

  Widget _buildItemWidget(ItemModel itemModel) {
    final item = itemModel.item;

    return InkWell(
      onTap: () => _onItemTap(itemModel),
      splashColor: colorsTheme.clearColor,
      highlightColor: colorsTheme.clearColor,
      child: Container(
        color: colorsTheme.listColorDefault,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: azItemHorizontalPadding,
                vertical: (azItemHeight - 40) / 2,
              ),
              child: Row(
                children: [
                  Avatar.image(
                    name: item.label,
                    url: item.avatarURL,
                    size: azItemAvatarSize,
                  ),
                  const SizedBox(width: azItemAvatarSpacing),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            item.label,
                            style: FontScheme.fontBody.copyWith(
                              color: colorsTheme.textColorPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.nameAccessoryBuilder != null) ...[
                          const SizedBox(width: 8),
                          item.nameAccessoryBuilder!(context),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            buildAZItemDivider(colorsTheme),
          ],
        ),
      ),
    );
  }

  Widget _buildSuspensionWidget(String tag) {
    // Empty tag = the scrolling header placeholder. "#" gets a section
    // header like every other group (Android View AtomicAZOrderedList).
    if (tag.isEmpty) {
      return const SizedBox.shrink();
    }

    // 01-07 / 05-01: 32pt letter header on the bottom-bar gray.
    return Container(
      height: azSectionHeaderHeight,
      width: double.infinity,
      padding: const EdgeInsetsDirectional.only(start: azItemHorizontalPadding),
      alignment: AlignmentDirectional.centerStart,
      color: colorsTheme.bgColorBottomBar,
      child: Text(
        tag,
        style: FontScheme.fontSummary.copyWith(
          color: colorsTheme.textColorSecondary,
        ),
      ),
    );
  }
}

/// Divider aligned with the label column: starts where the text starts and
/// stops [azItemHorizontalPadding] short of the right edge.
Widget buildAZItemDivider(SemanticColorScheme colorsTheme) {
  return Padding(
    padding: EdgeInsetsDirectional.only(
      start: azItemHorizontalPadding + azItemAvatarSize.value + azItemAvatarSpacing,
    ),
    child: Divider(
      height: 0.5,
      thickness: 0.5,
      color: colorsTheme.strokeColorSecondary,
    ),
  );
}