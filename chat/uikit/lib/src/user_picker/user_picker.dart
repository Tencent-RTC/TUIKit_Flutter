import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:tencent_chat_uikit/src/base_component/basic_controls/avatar.dart';
import 'package:tencent_chat_uikit/src/base_component/basic_controls/button.dart' as atomicx;
import '../common/language/gen/chat_localizations.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/color_scheme.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/font.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/metrics.dart';
import 'package:tencent_chat_uikit/src/base_component/basic_controls/nav_back_icon.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/theme_state.dart';
import 'package:tencent_chat_uikit/src/third_party/azlistview/azlistview.dart';
import 'package:tencent_chat_uikit/src/third_party/scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:tencent_chat_uikit/src/widgets/az_ordered_list.dart' show azIndexTagOf, azCompareTagged, azSectionHeaderHeight;

class UserPickerData {
  final String key;
  final String label;
  final String? avatarURL;
  final dynamic extraData;
  final bool isPreSelected;

  const UserPickerData({
    required this.key,
    required this.label,
    this.avatarURL,
    this.extraData,
    this.isPreSelected = false,
  });
}

class SelectableItemModel extends ISuspensionBean {
  final UserPickerData item;
  String tagIndex = '';

  SelectableItemModel({required this.item});

  @override
  String getSuspensionTag() => tagIndex;

  @override
  bool isShowSuspension = true;
}

class UserPicker extends StatefulWidget {
  final List<UserPickerData> dataSource;
  final List<String>? defaultSelectedItems;
  final List<String>? lockedItems;
  final int? maxCount;
  final Function(List<UserPickerData>)? onSelectedChanged;
  final Function(List<UserPickerData>)? onMaxCountExceed;
  final String? title;
  final String? confirmText;
  final bool showSelectedList;
  final VoidCallback? onReachEnd;
  final Function(List<UserPickerData>)? onConfirm;

  /// Optional widget to display at the top of the list (before the sorted items)
  final Widget? headerWidget;

  /// Shows a spinner in place of the list while the caller fetches [dataSource].
  ///
  /// Callers should prefer this over rendering their own loading scaffold, so the
  /// app bar stays identical across the fetch and nothing shifts once data lands.
  final bool isLoading;

  const UserPicker({
    super.key,
    required this.dataSource,
    this.defaultSelectedItems,
    this.lockedItems,
    this.onSelectedChanged,
    this.onMaxCountExceed,
    this.title,
    this.confirmText,
    this.onConfirm,
    this.showSelectedList = false,
    this.onReachEnd,
    this.maxCount,
    this.headerWidget,
    this.isLoading = false,
  });

  @override
  State<UserPicker> createState() => _UserPickerState();
}

class _UserPickerState extends State<UserPicker> {
  List<SelectableItemModel> _itemList = [];
  List<UserPickerData> _selectedItems = [];
  ItemPositionsListener? _itemPositionsListener;
  bool _isLoadingMore = false;

  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
    _initItemList();

    if (widget.onReachEnd != null) {
      _itemPositionsListener = ItemPositionsListener.create();
      _itemPositionsListener!.itemPositions.addListener(_positionListener);
    }
  }

  @override
  void dispose() {
    _itemPositionsListener?.itemPositions.removeListener(_positionListener);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  @override
  void didUpdateWidget(UserPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dataSource != oldWidget.dataSource) {
      _initItemList();
      _isLoadingMore = false;
    }
  }

  void _initItemList() {
    final List<SelectableItemModel> showList = [];

    // Preserve currently selected items by key when dataSource updates
    final previousSelectedKeys = _selectedItems.map((item) => item.key).toSet();

    _selectedItems = [];
    final defaultKeys = widget.defaultSelectedItems ?? [];
    final lockedKeys = widget.lockedItems ?? [];

    for (var item in widget.dataSource) {
      if (defaultKeys.contains(item.key)) {
        _selectedItems.add(item);
      }
    }

    for (var item in widget.dataSource) {
      final model = SelectableItemModel(item: item);
      final name = item.label;

      model.tagIndex = azIndexTagOf(name);

      showList.add(model);

      if ((item.isPreSelected || lockedKeys.contains(item.key)) &&
          !_selectedItems.any((selected) => selected.key == item.key)) {
        _selectedItems.add(item);
      }

      // Restore previously selected items that exist in new dataSource
      if (previousSelectedKeys.contains(item.key) && !_selectedItems.any((selected) => selected.key == item.key)) {
        _selectedItems.add(item);
      }
    }

    showList.sort((a, b) => azCompareTagged(a.tagIndex, a.item.label, b.tagIndex, b.item.label));

    SuspensionUtil.setShowSuspensionStatus(showList);

    setState(() {
      _itemList = showList;
    });
  }

  void _notifySelectionChanged() {
    if (widget.onSelectedChanged != null) {
      final lockedKeys = widget.lockedItems ?? [];

      final selectedByUser = _selectedItems.where((item) {
        return !item.isPreSelected && !lockedKeys.contains(item.key);
      }).toList();

      widget.onSelectedChanged!(selectedByUser);
    }
  }

  void _onItemTap(SelectableItemModel itemModel) {
    final item = itemModel.item;
    final lockedKeys = widget.lockedItems ?? [];

    if (item.isPreSelected || lockedKeys.contains(item.key)) {
      return;
    }

    setState(() {
      if (widget.maxCount == 1) {
        _selectedItems.removeWhere((selected) => !selected.isPreSelected && !lockedKeys.contains(selected.key));
        _selectedItems.add(item);
      } else {
        final isSelected = _selectedItems.any((selected) => selected.key == item.key);
        if (isSelected) {
          _selectedItems.removeWhere((selected) => selected.key == item.key);
        } else {
          if (widget.maxCount != null) {
            if (_selectedItems.length >= widget.maxCount!) {
              if (widget.onMaxCountExceed != null) {
                widget.onMaxCountExceed!(_selectedItems);
              }
              return;
            }
          }

          _selectedItems.add(item);
        }
      }

      _notifySelectionChanged();
    });
  }

  void _positionListener() {
    if (_itemPositionsListener == null || _isLoadingMore || widget.onReachEnd == null) {
      return;
    }

    final positions = _itemPositionsListener!.itemPositions.value;
    if (positions.isEmpty) return;

    final lastVisibleItem = positions.reduce((a, b) => a.index > b.index ? a : b);

    if (lastVisibleItem.itemTrailingEdge > 0.8 && lastVisibleItem.index >= _itemList.length - 3) {
      _isLoadingMore = true;
      widget.onReachEnd!();

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _isLoadingMore = false;
        }
      });
    }
  }

  void _onConfirm() async {
    final lockedKeys = widget.lockedItems ?? [];

    final newSelectedItems = _selectedItems.where((item) {
      return !item.isPreSelected && !lockedKeys.contains(item.key);
    }).toList();

    if (widget.onConfirm != null) {
      try {
        await widget.onConfirm!(newSelectedItems);
      } catch (e) {
        debugPrint('onConfirm callback error: $e');
      }
    } else {
      if (mounted) {
        Navigator.of(context).pop(newSelectedItems);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockedKeys = widget.lockedItems ?? [];

    final newSelectedCount = _selectedItems.where((item) {
      return !item.isPreSelected && !lockedKeys.contains(item.key);
    }).length;

    final hasSelection = !widget.isLoading && (widget.maxCount == 1 ? _selectedItems.isNotEmpty : newSelectedCount > 0);

    return Scaffold(
      backgroundColor: colorsTheme.listColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorTopBar,
        toolbarHeight: MetricsScheme.navBarH,
        scrolledUnderElevation: 0,
        leading: atomicx.IconButton.buttonContent(
          content: atomicx.IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: atomicx.ButtonType.noBorder,
          size: atomicx.ButtonSize.l,
          onClick: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title ?? '',
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          // 01-08: small filled brand button in the nav bar.
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: GestureDetector(
                onTap: hasSelection ? _onConfirm : null,
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasSelection ? colorsTheme.buttonColorPrimaryDefault : colorsTheme.buttonColorPrimaryDisabled,
                    borderRadius: BorderRadius.circular(MetricsScheme.smallButtonRadius),
                  ),
                  child: Text(
                    widget.confirmText ?? chatLocale.confirm,
                    style: FontScheme.fontAction.copyWith(
                      fontWeight: FontWeight.w600,
                      color: hasSelection ? colorsTheme.textColorButton : colorsTheme.textColorButtonDisabled,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: widget.isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: colorsTheme.textColorSecondary,
              ),
            )
          : Column(
              children: [
                if (widget.showSelectedList) _buildSelectedListWidget(),
                if (widget.headerWidget != null) widget.headerWidget!,
                Expanded(
                  child: _itemList.isEmpty
                      ? const Center()
                      : AzListView(
                          data: _itemList,
                          itemCount: _itemList.length,
                          itemPositionsListener: _itemPositionsListener,
                          itemBuilder: (context, index) {
                            final itemModel = _itemList[index];
                            return _buildItemWidget(itemModel);
                          },
                          physics: const BouncingScrollPhysics(),
                          susItemBuilder: (context, index) {
                            final itemModel = _itemList[index];
                            return _buildSuspensionWidget(itemModel.getSuspensionTag());
                          },
                          susItemHeight: azSectionHeaderHeight,
                          indexBarData: SuspensionUtil.getTagIndexList(_itemList),
                          indexBarOptions: IndexBarOptions(
                            needRebuild: true,
                            ignoreDragCancel: true,
                            downTextStyle: TextStyle(fontSize: 12, color: colorsTheme.textColorButton),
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
                            indexHintTextStyle: TextStyle(
                              fontSize: 20,
                              color: colorsTheme.textColorButton,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildSelectedListWidget() {
    final lockedKeys = widget.lockedItems ?? [];

    final selectedByUser =
        _selectedItems.where((item) => !item.isPreSelected && !lockedKeys.contains(item.key)).toList();

    if (selectedByUser.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: colorsTheme.listColorDefault,
        border: Border(
          bottom: BorderSide(
            color: colorsTheme.strokeColorPrimary,
            width: 1,
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: selectedByUser.length,
        itemBuilder: (context, index) {
          final item = selectedByUser[index];
          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Avatar.image(
                      name: item.label,
                      url: item.avatarURL,
                    ),
                    Positioned(
                      right: -4,
                      top: -4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedItems.removeWhere((selected) => selected.key == item.key);
                          });
                          _notifySelectionChanged();
                        },
                        child: SvgPicture.asset(
                          'chat_assets/icon/close.svg',
                          width: 18,
                          height: 18,
                          package: 'tencent_chat_uikit',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 50,
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorsTheme.textColorPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildItemWidget(SelectableItemModel itemModel) {
    final item = itemModel.item;
    final lockedKeys = widget.lockedItems ?? [];

    final isSelected = _selectedItems.any((selected) => selected.key == item.key);
    final isDisabled = item.isPreSelected || lockedKeys.contains(item.key);

    return InkWell(
      onTap: () => _onItemTap(itemModel),
      child: Container(
        height: MetricsScheme.contactItemH,
        padding: const EdgeInsetsDirectional.only(start: 16),
        color: colorsTheme.listColorDefault,
        child: Row(
          children: [
            _buildCheckBox(isSelected, isDisabled),
            const SizedBox(width: 12),
            Avatar.image(
              name: item.label,
              url: item.avatarURL,
              size: AvatarSize.m,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: MetricsScheme.contactItemH,
                alignment: AlignmentDirectional.centerStart,
                padding: const EdgeInsetsDirectional.only(end: 28),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colorsTheme.strokeColorSecondary,
                      width: MetricsScheme.dividerThickness,
                    ),
                  ),
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontScheme.fontBody.copyWith(
                    color: isDisabled ? colorsTheme.textColorDisable : colorsTheme.textColorPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckBox(bool isSelected, bool isDisabled) {
    Color backgroundColor;
    Color borderColor;

    if (isDisabled) {
      backgroundColor = colorsTheme.textColorDisable;
      borderColor = colorsTheme.textColorDisable;
    } else if (isSelected) {
      backgroundColor = colorsTheme.checkboxColorSelected;
      borderColor = colorsTheme.checkboxColorSelected;
    } else {
      backgroundColor = colorsTheme.clearColor;
      borderColor = colorsTheme.textColorTertiary;
    }

    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: (isSelected || isDisabled)
          ? Icon(
              Icons.check,
              size: 14,
              color: colorsTheme.textColorButton,
            )
          : null,
    );
  }

  Widget _buildSuspensionWidget(String tag) {
    if (tag.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: azSectionHeaderHeight,
      width: double.infinity,
      padding: const EdgeInsetsDirectional.only(start: 16.0),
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