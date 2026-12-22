import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class OverflowToolbar extends StatefulWidget {
  const OverflowToolbar({
    super.key,
    required this.children,
    this.menuOnlyChildren = const [],
  });

  final List<Widget> children;

  final List<Widget> menuOnlyChildren;

  @override
  State<OverflowToolbar> createState() => _OverflowToolbarState();
}

class _OverflowToolbarState extends State<OverflowToolbar> {
  final List<ValueNotifier<ToolbarButton?>> _buttons = [];
  final List<ValueNotifier<ToolbarButton?>> _menuOnlyButtons = [];
  late int _visibleCount = widget.children.length;
  bool _isMenuOpen = false;
  bool _isRefreshScheduled = false;

  @override
  void initState() {
    super.initState();
    _ensureButtonSlots();
  }

  @override
  void didUpdateWidget(covariant OverflowToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureButtonSlots();
  }

  @override
  void dispose() {
    for (final button in [..._buttons, ..._menuOnlyButtons]) {
      button.dispose();
    }
    super.dispose();
  }

  void _ensureButtonSlots() {
    _addButtonSlots(_buttons, widget.children.length);
    _addButtonSlots(_menuOnlyButtons, widget.menuOnlyChildren.length);
  }

  void _addButtonSlots(List<ValueNotifier<ToolbarButton?>> slots, int count) {
    while (slots.length < count) {
      slots.add(
        ValueNotifier<ToolbarButton?>(null)..addListener(_onButtonChanged),
      );
    }
  }

  void _onButtonChanged() {
    if (!_isMenuOpen || _isRefreshScheduled) {
      return;
    }
    _isRefreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isRefreshScheduled = false;
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onVisibleCountChanged(int count) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _visibleCount = count;
        final hasMenuButtons =
            count < widget.children.length ||
            widget.menuOnlyChildren.isNotEmpty;
        if (!hasMenuButtons) {
          _isMenuOpen = false;
        }
      });
    });
  }

  void _select(ValueNotifier<ToolbarButton?> slot) {
    final onPressed = slot.value?.onPressed;
    setState(() => _isMenuOpen = false);
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.children;
    final menuOnlyChildren = widget.menuOnlyChildren;

    return _OverflowRow(
      gap: RoomKitTheme.of(context).skin.toolbarClusterGap,
      alwaysShowsMore: menuOnlyChildren.isNotEmpty,
      onVisibleCountChanged: _onVisibleCountChanged,
      children: [
        for (var i = 0; i < children.length; i++)
          ToolbarButtonSlot(
            key: children[i].key == null
                ? null
                : ValueKey<Key>(children[i].key!),
            button: _buttons[i],
            child: ExcludeSemantics(
              excluding: i >= _visibleCount,
              child: children[i],
            ),
          ),
        Stack(
          children: [
            Offstage(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < menuOnlyChildren.length; i++)
                    ToolbarButtonSlot(
                      button: _menuOnlyButtons[i],
                      child: menuOnlyChildren[i],
                    ),
                ],
              ),
            ),
            _buildMoreButton(context),
          ],
        ),
      ],
    );
  }

  Widget _buildMoreButton(BuildContext context) {
    final moreButton = ToolbarButton(
      icon: const RoomKitIcon(name: RoomKitIconName.more),
      label: AppLocalizations.of(context).roomMore,
      active: _isMenuOpen,
      open: _isMenuOpen,
      onPressed: () => setState(() => _isMenuOpen = !_isMenuOpen),
    );
    final menuSlots = [
      ..._menuOnlyButtons.take(widget.menuOnlyChildren.length),
      for (var i = _visibleCount; i < widget.children.length; i++) _buttons[i],
    ];
    final hiddenButtons = [
      for (final slot in menuSlots)
        if (slot.value case final button?) (slot: slot, button: button),
    ];

    if (RoomKitTheme.of(context).isMobile) {
      return Stack(
        children: [
          moreButton,
          RoomKitPopup(
            open: _isMenuOpen,
            onClose: (_) => setState(() => _isMenuOpen = false),
            child: _MoreGrid(
              children: [
                for (final hidden in hiddenButtons)
                  _MoreGridItem(
                    key: ObjectKey(hidden.slot),
                    button: hidden.button,
                    onPressed: () => _select(hidden.slot),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return RoomKitPopover(
      open: _isMenuOpen,
      onClose: () => setState(() => _isMenuOpen = false),
      content: [
        for (final hidden in hiddenButtons)
          _MoreMenuItem(
            key: ObjectKey(hidden.slot),
            icon: hidden.button.icon,
            label: hidden.button.label,
            onPressed: () => _select(hidden.slot),
          ),
      ],
      child: moreButton,
    );
  }
}

class _MoreGrid extends StatelessWidget {
  const _MoreGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 14),
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          runSpacing: 4,
          children: [
            for (final child in children)
              SizedBox(width: constraints.maxWidth / 4, child: child),
          ],
        ),
      ),
    );
  }
}

class _MoreGridItem extends StatelessWidget {
  const _MoreGridItem({
    super.key,
    required this.button,
    required this.onPressed,
  });

  final ToolbarButton button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: button.label,
      selected: button.active,
      builder: (context, _, isPressed) => AnimatedScale(
        scale: isPressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 80),
        curve: Curves.ease,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
          child: Column(
            spacing: 7,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.backgroundHover,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: 21,
                    color: button.active
                        ? colors.accent
                        : colors.foregroundPrimary,
                  ),
                  child: button.icon,
                ),
              ),
              Text(
                button.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  height: 1.2,
                  color: colors.foregroundSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreMenuItem extends StatelessWidget {
  const _MoreMenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Widget icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, isHovered, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isHovered ? colors.backgroundHover : null,
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        ),
        child: Row(
          spacing: 10,
          children: [
            IconTheme.merge(
              data: IconThemeData(size: 16, color: colors.foregroundPrimary),
              child: icon,
            ),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                color: colors.foregroundPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverflowRow extends MultiChildRenderObjectWidget {
  const _OverflowRow({
    required this.gap,
    required this.alwaysShowsMore,
    required this.onVisibleCountChanged,
    required super.children,
  });

  final double gap;

  final bool alwaysShowsMore;

  final ValueChanged<int> onVisibleCountChanged;

  @override
  _RenderOverflowRow createRenderObject(BuildContext context) =>
      _RenderOverflowRow(
        gap: gap,
        alwaysShowsMore: alwaysShowsMore,
        onVisibleCountChanged: onVisibleCountChanged,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderOverflowRow renderObject,
  ) {
    renderObject
      ..gap = gap
      ..alwaysShowsMore = alwaysShowsMore
      ..onVisibleCountChanged = onVisibleCountChanged;
  }
}

class _OverflowRowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderOverflowRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _OverflowRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _OverflowRowParentData> {
  _RenderOverflowRow({
    required double gap,
    required bool alwaysShowsMore,
    required this.onVisibleCountChanged,
  }) : _gap = gap,
       _alwaysShowsMore = alwaysShowsMore;

  double _gap;
  set gap(double value) {
    if (value == _gap) {
      return;
    }
    _gap = value;
    markNeedsLayout();
  }

  bool _alwaysShowsMore;
  set alwaysShowsMore(bool value) {
    if (value == _alwaysShowsMore) {
      return;
    }
    _alwaysShowsMore = value;
    markNeedsLayout();
  }

  ValueChanged<int> onVisibleCountChanged;

  int _visibleCount = 0;
  bool _showsMore = false;
  (int, int)? _reported;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _OverflowRowParentData) {
      child.parentData = _OverflowRowParentData();
    }
  }

  List<RenderBox> get _visibleChildren {
    final children = getChildrenAsList();
    return [...children.take(_visibleCount), if (_showsMore) children.last];
  }

  @override
  void performLayout() {
    final children = getChildrenAsList();
    final childConstraints = BoxConstraints(maxHeight: constraints.maxHeight);
    for (final child in children) {
      child.layout(childConstraints, parentUsesSize: true);
      (child.parentData! as _OverflowRowParentData).offset = Offset.zero;
    }
    final buttons = children.sublist(0, children.length - 1);
    final more = children.last;

    final showsMore =
        _alwaysShowsMore ||
        _countFitting(buttons, constraints.maxWidth) < buttons.length;
    final visibleCount = showsMore
        ? _countFitting(
            buttons,
            math.max(0, constraints.maxWidth - more.size.width - _gap),
          )
        : buttons.length;
    if (visibleCount != _visibleCount || showsMore != _showsMore) {
      _visibleCount = visibleCount;
      _showsMore = showsMore;
      markNeedsSemanticsUpdate();
    }

    final visible = _visibleChildren;
    var width = _gap * math.max(0, visible.length - 1);
    var height = 0.0;
    for (final child in visible) {
      width += child.size.width;
      height = math.max(height, child.size.height);
    }
    size = constraints.constrain(Size(width, height));

    var x = 0.0;
    for (final child in visible) {
      (child.parentData! as _OverflowRowParentData).offset = Offset(
        x,
        (size.height - child.size.height) / 2,
      );
      x += child.size.width + _gap;
    }

    final report = (_visibleCount, buttons.length);
    if (report != _reported) {
      _reported = report;
      onVisibleCountChanged(_visibleCount);
    }
  }

  int _countFitting(List<RenderBox> buttons, double available) {
    var used = 0.0;
    for (var i = 0; i < buttons.length; i++) {
      used += buttons[i].size.width + (i > 0 ? _gap : 0);
      if (used > available + 0.5) {
        return i;
      }
    }
    return buttons.length;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _visibleChildren) {
      final parentData = child.parentData! as _OverflowRowParentData;
      context.paintChild(child, offset + parentData.offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _visibleChildren) {
      final parentData = child.parentData! as _OverflowRowParentData;
      final isHit = result.addWithPaintOffset(
        offset: parentData.offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      );
      if (isHit) {
        return true;
      }
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    _visibleChildren.forEach(visitor);
  }
}
