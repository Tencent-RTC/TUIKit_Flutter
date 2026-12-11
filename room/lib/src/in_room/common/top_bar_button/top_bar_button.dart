import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';

class TopBarButton extends StatefulWidget {
  const TopBarButton({
    super.key,
    required this.semanticsLabel,
    required this.child,
    this.onPressed,
    this.dropdown,
    this.dropdownAlignment = RoomKitPopoverAlignment.start,
    this.tooltip,
    this.compact = true,
  }) : assert(
         (onPressed == null) != (dropdown == null),
         'onPressed 与 dropdown 只能传一个',
       );

  final String semanticsLabel;

  final Widget child;

  final VoidCallback? onPressed;

  final List<Widget> Function(VoidCallback close)? dropdown;

  final RoomKitPopoverAlignment dropdownAlignment;

  final String? tooltip;

  final bool compact;

  static bool isDropdownOpenOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_DropdownOpenScope>()
          ?.isOpen ??
      false;

  @override
  State<TopBarButton> createState() => _TopBarButtonState();
}

class _TopBarButtonState extends State<TopBarButton> {
  bool _isDropdownOpen = false;

  void _setDropdownOpen(bool isOpen) {
    if (isOpen != _isDropdownOpen) {
      setState(() => _isDropdownOpen = isOpen);
    }
  }

  void _handleTap() {
    if (widget.dropdown == null) {
      widget.onPressed?.call();
    } else {
      _setDropdownOpen(!_isDropdownOpen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final skin = tokens.skin;
    final dropdown = widget.dropdown;
    final size = widget.compact ? skin.topbarItemHeight : 36.0;
    final radius = widget.compact ? skin.topbarItemRadius : skin.controlRadius;
    final tooltip = widget.tooltip;

    Widget button = RoomKitPressable(
      onPressed: _handleTap,
      semanticsLabel: widget.semanticsLabel,
      expanded: dropdown == null ? null : _isDropdownOpen,
      builder: (context, isHovered, _) {
        final isActive = _isDropdownOpen || isHovered;
        final foreground = isActive
            ? colors.foregroundPrimary
            : colors.foregroundSecondary;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.ease,
          height: size,
          constraints: BoxConstraints(minWidth: size),
          decoration: BoxDecoration(
            color: isActive
                ? skin.topbarItemHover
                : skin.topbarItemHover.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Center(
            widthFactor: 1,
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: foreground),
                child: _DropdownOpenScope(
                  isOpen: _isDropdownOpen,
                  child: widget.child,
                ),
              ),
            ),
          ),
        );
      },
    );

    if (tooltip != null) {
      button = RoomKitTooltip(
        content: _isDropdownOpen ? '' : tooltip,
        size: RoomKitTooltipSize.sm,
        child: button,
      );
    }
    if (dropdown == null) {
      return button;
    }
    if (tokens.isMobile) {
      return Stack(
        children: [
          button,
          RoomKitPopup(
            open: _isDropdownOpen,
            onClose: (_) => _setDropdownOpen(false),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: dropdown(() => _setDropdownOpen(false)),
            ),
          ),
        ],
      );
    }
    return RoomKitPopover(
      open: _isDropdownOpen,
      placement: RoomKitPopoverPlacement.bottom,
      alignment: widget.dropdownAlignment,
      onClose: () => _setDropdownOpen(false),
      content: dropdown(() => _setDropdownOpen(false)),
      child: button,
    );
  }
}

class _DropdownOpenScope extends InheritedWidget {
  const _DropdownOpenScope({required this.isOpen, required super.child});

  final bool isOpen;

  @override
  bool updateShouldNotify(_DropdownOpenScope oldWidget) =>
      isOpen != oldWidget.isOpen;
}
