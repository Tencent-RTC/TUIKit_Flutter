import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/behaviors/anchored_overlay.dart';
import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

@immutable
class RoomKitSelectOption {
  const RoomKitSelectOption({
    required this.value,
    required this.label,
    this.disabled = false,
  });

  final String value;
  final String label;
  final bool disabled;
}

enum RoomKitSelectSize { sm, md, lg }

class RoomKitSelect extends StatefulWidget {
  const RoomKitSelect({
    super.key,
    required this.options,
    this.value,
    this.placeholder = '请选择',
    this.disabled = false,
    this.size = RoomKitSelectSize.md,
    this.onChanged,
  });

  final List<RoomKitSelectOption> options;
  final String? value;
  final String placeholder;
  final bool disabled;
  final RoomKitSelectSize size;
  final ValueChanged<String>? onChanged;

  @override
  State<RoomKitSelect> createState() => _RoomKitSelectState();
}

class _RoomKitSelectState extends State<RoomKitSelect>
    with WidgetsBindingObserver {
  static _RoomKitSelectState? _openedSelect;

  final OverlayPortalController _menu = OverlayPortalController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'RoomKitSelect');
  final Object _tapRegionGroup = Object();
  final GlobalKey _activeOptionKey = GlobalKey(
    debugLabel: 'RoomKitSelectActiveOption',
  );

  ScrollPosition? _ancestorScrollPosition;
  bool _isOpen = false;
  bool _isHovered = false;
  bool _isFocused = false;
  int _activeIndex = -1;

  RoomKitSelectOption? get _selectedOption {
    final index = _selectedIndex();
    return index < 0 ? null : widget.options[index];
  }

  bool get _canOpen => !widget.disabled && widget.options.isNotEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (nextPosition != _ancestorScrollPosition) {
      _ancestorScrollPosition?.removeListener(_handleAncestorScroll);
      _ancestorScrollPosition = nextPosition;
      _ancestorScrollPosition?.addListener(_handleAncestorScroll);
    }
  }

  @override
  void didUpdateWidget(RoomKitSelect oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canOpen) {
      _closeAfterFrame();
      return;
    }
    if (!_isOpen) {
      return;
    }
    if (oldWidget.value != widget.value ||
        !_hasSameValues(oldWidget.options, widget.options)) {
      _activeIndex = _selectedIndex();
      _ensureActiveVisible();
    }
  }

  @override
  void didChangeMetrics() {
    _close();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ancestorScrollPosition?.removeListener(_handleAncestorScroll);
    if (_openedSelect == this) {
      _openedSelect = null;
    }
    _focusNode.dispose();
    super.dispose();
  }

  bool _hasSameValues(
    List<RoomKitSelectOption> previous,
    List<RoomKitSelectOption> next,
  ) {
    if (previous.length != next.length) {
      return false;
    }
    for (var index = 0; index < previous.length; index += 1) {
      if (previous[index].value != next[index].value) {
        return false;
      }
    }
    return true;
  }

  int _selectedIndex() {
    final value = widget.value;
    if (value == null) {
      return -1;
    }
    return widget.options.indexWhere((option) => option.value == value);
  }

  void _handleAncestorScroll() {
    _close();
  }

  void _handleFocusChange(bool focused) {
    if (_isFocused != focused && mounted) {
      setState(() => _isFocused = focused);
    }
    if (!focused) {
      _close();
    }
  }

  void _handleTapOutside() {
    _close();
    _focusNode.unfocus();
  }

  void _handleTap() {
    if (!_canOpen) {
      return;
    }
    _focusNode.requestFocus();
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    if (!_canOpen || _isOpen) {
      return;
    }
    _openedSelect?._close();
    _openedSelect = this;
    _activeIndex = _selectedIndex();
    setState(() => _isOpen = true);
    _menu.show();
    _ensureActiveVisible();
  }

  void _close() {
    if (!_isOpen) {
      return;
    }
    _isOpen = false;
    _activeIndex = -1;
    _menu.hide();
    if (_openedSelect == this) {
      _openedSelect = null;
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _closeAfterFrame() {
    if (!_isOpen) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _close();
      }
    });
  }

  void _moveActive(int step) {
    final enabledIndexes = <int>[
      for (var index = 0; index < widget.options.length; index += 1)
        if (!widget.options[index].disabled) index,
    ];
    if (enabledIndexes.isEmpty) {
      return;
    }
    final current = enabledIndexes.indexOf(_activeIndex);
    final nextPosition = current < 0
        ? (step > 0 ? 0 : enabledIndexes.length - 1)
        : (current + step) % enabledIndexes.length;
    setState(() => _activeIndex = enabledIndexes[nextPosition]);
    _ensureActiveVisible();
  }

  void _ensureActiveVisible() {
    if (!_isOpen || _activeIndex < 0) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final optionContext = _activeOptionKey.currentContext;
      if (!mounted || !_isOpen || optionContext == null) {
        return;
      }
      Scrollable.ensureVisible(optionContext, alignment: 0.5);
    });
  }

  void _select(int index) {
    final option = widget.options[index];
    if (option.disabled) {
      return;
    }
    final changed = widget.value != option.value;
    _close();
    _focusNode.requestFocus();
    if (changed) {
      widget.onChanged?.call(option.value);
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || widget.disabled) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (!_isOpen) {
        return KeyEventResult.ignored;
      }
      _close();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab) {
      _close();
      return KeyEventResult.ignored;
    }

    final isArrow =
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp;
    final isSelectionKey =
        key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space;
    if (!isArrow && !isSelectionKey) {
      return KeyEventResult.ignored;
    }
    if (!_isOpen) {
      _open();
      return KeyEventResult.handled;
    }
    if (isArrow) {
      _moveActive(key == LogicalKeyboardKey.arrowDown ? 1 : -1);
    } else if (_activeIndex >= 0 && !widget.options[_activeIndex].disabled) {
      _select(_activeIndex);
    }
    return KeyEventResult.handled;
  }

  Widget _buildOverlay(BuildContext context, Rect anchorRect) {
    final tokens = RoomKitTheme.of(context);
    final isLarge = widget.size == RoomKitSelectSize.lg;
    final panelWidth = isLarge
        ? anchorRect.width
        : math.min(280.0, math.max(160.0, anchorRect.width));

    return TapRegion(
      groupId: _tapRegionGroup,
      child: AnchoredOverlayLayout(
        anchorRect: anchorRect,
        preferredSide: AnchoredOverlaySide.below,
        alignment: isLarge
            ? AnchoredOverlayAlignment.start
            : AnchoredOverlayAlignment.end,
        gap: isLarge ? 4.0 : 6.0,
        maxHeight: isLarge ? 280.0 : 240.0,
        maxWidth: panelWidth,
        child: SizedBox(
          key: const ValueKey('roomkit-select-overlay'),
          width: panelWidth,
          child: _SelectPanel(
            options: widget.options,
            activeOptionKey: _activeOptionKey,
            selectedValue: widget.value,
            activeIndex: _activeIndex,
            size: widget.size,
            tokens: tokens,
            onHover: (index) {
              if (widget.options[index].disabled) {
                return;
              }
              setState(() => _activeIndex = index);
            },
            onSelect: _select,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final selected = _selectedOption;
    final label = selected?.label ?? widget.placeholder;
    final isPlaceholder = selected == null;
    final isLarge = widget.size == RoomKitSelectSize.lg;
    final height = switch (widget.size) {
      RoomKitSelectSize.sm => 28.0,
      RoomKitSelectSize.md => 32.0,
      RoomKitSelectSize.lg => 40.0,
    };
    final (paddingLeft, paddingRight, caretRight) = switch (widget.size) {
      RoomKitSelectSize.sm => (8.0, 22.0, 6.0),
      RoomKitSelectSize.md => (10.0, 28.0, 8.0),
      RoomKitSelectSize.lg => (10.0, 30.0, 10.0),
    };
    final isFocusedOrOpen = !widget.disabled && (_isOpen || _isFocused);
    final hasAccentBorder =
        isFocusedOrOpen || (!widget.disabled && _isHovered && !isLarge);

    final trigger = Semantics(
      button: true,
      enabled: !widget.disabled,
      expanded: _isOpen,
      value: selected?.label,
      hint: isPlaceholder ? widget.placeholder : null,
      onTap: widget.disabled ? null : _handleTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.disabled ? null : _handleTap,
        child: Opacity(
          opacity: widget.disabled ? tokens.disabledOpacity : 1,
          child: Stack(
            key: const ValueKey('roomkit-select-trigger'),
            clipBehavior: Clip.none,
            children: [
              Container(
                height: height,
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.only(
                  left: paddingLeft,
                  right: paddingRight,
                ),
                decoration: BoxDecoration(
                  color: widget.disabled
                      ? tokens.colors.backgroundSurfaceSecondary
                      : tokens.colors.backgroundRaised,
                  border: Border.all(
                    color: hasAccentBorder
                        ? tokens.colors.accent
                        : tokens.colors.border,
                  ),
                  borderRadius: BorderRadius.circular(
                    isLarge ? tokens.radii.control : tokens.radii.small,
                  ),
                  boxShadow: isFocusedOrOpen && isLarge
                      ? [
                          BoxShadow(
                            color: tokens.colors.accent,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: widget.size == RoomKitSelectSize.sm
                        ? tokens.fontSizes.small
                        : tokens.fontSizes.medium,
                    fontWeight: FontWeight.w400,
                    color: isPlaceholder
                        ? tokens.colors.foregroundTertiary
                        : tokens.colors.foregroundPrimary,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: caretRight,
                child: Center(
                  child: AnimatedRotation(
                    turns: _isOpen ? 0.5 : 0,
                    duration: Duration(milliseconds: 150),
                    curve: Curves.ease,
                    child: RoomKitIcon(
                      name: RoomKitIconName.collapse,
                      size: 12.0,
                      color: _isOpen && !isLarge
                          ? tokens.colors.accent
                          : tokens.colors.foregroundTertiary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return SizedBox(
      width: isLarge ? null : 220.0,
      child: TapRegion(
        groupId: _tapRegionGroup,
        onTapOutside: (_) => _handleTapOutside(),
        child: MouseRegion(
          cursor: widget.disabled
              ? SystemMouseCursors.forbidden
              : SystemMouseCursors.click,
          onEnter: (_) {
            if (!_isHovered) {
              setState(() => _isHovered = true);
            }
          },
          onExit: (_) {
            if (_isHovered) {
              setState(() => _isHovered = false);
            }
          },
          child: Focus(
            focusNode: _focusNode,
            canRequestFocus: !widget.disabled,
            onFocusChange: _handleFocusChange,
            onKeyEvent: _handleKey,
            child: AnchoredOverlay(
              controller: _menu,
              overlayBuilder: _buildOverlay,
              child: trigger,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectPanel extends StatelessWidget {
  const _SelectPanel({
    required this.options,
    required this.activeOptionKey,
    required this.selectedValue,
    required this.activeIndex,
    required this.size,
    required this.tokens,
    required this.onHover,
    required this.onSelect,
  });

  final List<RoomKitSelectOption> options;
  final GlobalKey activeOptionKey;
  final String? selectedValue;
  final int activeIndex;
  final RoomKitSelectSize size;
  final RoomKitTokens tokens;
  final ValueChanged<int> onHover;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6.0),
      decoration: BoxDecoration(
        color: tokens.colors.backgroundPopoverSolid,
        border: Border.all(color: tokens.colors.border),
        borderRadius: BorderRadius.circular(
          size == RoomKitSelectSize.lg
              ? tokens.radii.small
              : tokens.radii.panel,
        ),
        boxShadow: tokens.elevation.large,
      ),
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          padding: EdgeInsets.zero,
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < options.length; index += 1)
                _buildOption(index),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(int index) {
    final option = options[index];
    final isLarge = size == RoomKitSelectSize.lg;
    final isSelected = selectedValue == option.value;
    final isActive = activeIndex == index;
    final isAccented =
        !option.disabled && (isSelected || (isActive && !isLarge));
    final isTinted = !option.disabled && !isAccented && isActive;

    return Semantics(
      key: ValueKey('roomkit-select-option-${option.value}'),
      selected: isSelected,
      enabled: !option.disabled,
      button: true,
      onTap: option.disabled ? null : () => onSelect(index),
      child: MouseRegion(
        cursor: option.disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        onEnter: (_) => onHover(index),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: option.disabled ? null : () => onSelect(index),
          child: Opacity(
            opacity: option.disabled ? tokens.disabledOpacity : 1,
            child: Container(
              key: isActive ? activeOptionKey : null,
              height: isLarge ? 36.0 : 30.0,
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              decoration: BoxDecoration(
                color: isAccented
                    ? tokens.colors.accentSoft
                    : isTinted
                    ? _tintColor(tokens)
                    : null,
                borderRadius: BorderRadius.circular(tokens.radii.small),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.medium,
                        fontWeight: FontWeight.w500,
                        color: isAccented
                            ? tokens.colors.accent
                            : tokens.colors.foregroundPrimary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                  SizedBox(width: isLarge ? 10.0 : 8.0),
                  if (isSelected)
                    RoomKitIcon(
                      name: RoomKitIconName.yes,
                      size: 14.0,
                      color: tokens.colors.accent,
                    )
                  else
                    const SizedBox.square(dimension: 14.0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _tintColor(RoomKitTokens tokens) {
    if (tokens.isLight) {
      return tokens.skin.toolWell;
    }
    return Color.lerp(
      tokens.colors.backgroundCanvas,
      tokens.colors.accent,
      0.04,
    )!;
  }
}
