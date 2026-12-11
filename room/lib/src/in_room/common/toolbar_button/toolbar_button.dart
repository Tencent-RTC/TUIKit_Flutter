import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';

class ToolbarButton extends StatefulWidget {
  const ToolbarButton({
    super.key,
    required this.icon,
    required this.label,
    this.active = false,
    this.open = false,
    this.onPressed,
    this.badge,
    this.menu,
    this.menuLabel,
  });

  final Widget icon;

  final String label;

  final bool active;

  final bool open;

  final VoidCallback? onPressed;

  final Widget? badge;

  final List<Widget> Function(VoidCallback close)? menu;

  final String? menuLabel;

  @override
  State<ToolbarButton> createState() => _ToolbarButtonState();
}

class ToolbarButtonSlot extends InheritedWidget {
  const ToolbarButtonSlot({
    super.key,
    required this.button,
    required super.child,
  });

  final ValueNotifier<ToolbarButton?> button;

  @override
  bool updateShouldNotify(ToolbarButtonSlot oldWidget) =>
      button != oldWidget.button;
}

class _ToolbarButtonState extends State<ToolbarButton> {
  bool _isHovered = false;
  bool _isMenuOpen = false;
  ValueNotifier<ToolbarButton?>? _slot;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final slot = context
        .dependOnInheritedWidgetOfExactType<ToolbarButtonSlot>()
        ?.button;
    if (slot != _slot) {
      _releaseSlot();
      _slot = slot;
    }
    _slot?.value = widget;
  }

  @override
  void didUpdateWidget(covariant ToolbarButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _slot?.value = widget;
  }

  @override
  void dispose() {
    _releaseSlot();
    super.dispose();
  }

  void _releaseSlot() {
    final slot = _slot;
    if (slot != null && identical(slot.value, widget)) {
      slot.value = null;
    }
  }

  void _activate() => widget.onPressed?.call();

  void _setMenuOpen(bool value) => setState(() => _isMenuOpen = value);

  @override
  Widget build(BuildContext context) {
    if (RoomKitTheme.of(context).isMobile) {
      return RoomKitPressable(
        onPressed: _activate,
        semanticsLabel: widget.label,
        selected: widget.active,
        builder: (context, _, isPressed) => AnimatedScale(
          scale: isPressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 80),
          curve: Curves.ease,
          child: _buildCircle(context),
        ),
      );
    }
    final menu = widget.menu;
    final tooltip = RoomKitTooltip(
      content: _isMenuOpen || widget.open ? '' : widget.label,
      size: RoomKitTooltipSize.sm,
      placement: RoomKitTooltipPlacement.top,
      child: menu == null
          ? RoomKitPressable(
              onPressed: _activate,
              semanticsLabel: widget.label,
              selected: widget.active,
              builder: (context, isHovered, isPressed) => AnimatedScale(
                scale: isPressed ? 0.96 : 1,
                duration: const Duration(milliseconds: 80),
                curve: Curves.ease,
                child: _buildChip(context, isHovered, widget.icon),
              ),
            )
          : MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: _buildChip(
                context,
                _isHovered && RoomKitTheme.of(context).supportsHover,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [_buildToggle(), _buildCaret(context)],
                ),
              ),
            ),
    );
    if (menu == null) {
      return tooltip;
    }
    return RoomKitPopover(
      open: _isMenuOpen,
      onClose: () => _setMenuOpen(false),
      content: menu(() => _setMenuOpen(false)),
      child: tooltip,
    );
  }

  Widget _buildChip(BuildContext context, bool isHovered, Widget content) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final skin = tokens.skin;
    final background = widget.active
        ? colors.accentSoft
        : isHovered
        ? skin.toolButtonHoverBackground
        : skin.toolButtonBackground;
    final foreground = widget.active ? colors.accent : colors.foregroundPrimary;

    final chip = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: skin.toolButtonMinWidth,
        minHeight: skin.toolButtonHeight ?? 0,
        maxHeight: skin.toolButtonHeight ?? double.infinity,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.ease,
        padding: widget.menu == null
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
            : skin.toolButtonPadding,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(skin.toolButtonRadius),
        ),
        child: IconTheme.merge(
          data: IconThemeData(size: 22, color: foreground),
          child: content,
        ),
      ),
    );
    return Stack(clipBehavior: Clip.none, children: [chip, ?widget.badge]);
  }

  Widget _buildCircle(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final circle = Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.active ? colors.accentSoft : colors.backgroundHover,
      ),
      child: IconTheme.merge(
        data: IconThemeData(
          size: 20,
          color: widget.active ? colors.accent : colors.foregroundPrimary,
        ),
        child: widget.icon,
      ),
    );
    return Stack(clipBehavior: Clip.none, children: [circle, ?widget.badge]);
  }

  Widget _buildToggle() {
    return RoomKitPressable(
      onPressed: _activate,
      semanticsLabel: widget.label,
      selected: widget.active,
      builder: (context, _, _) =>
          SizedBox.square(dimension: 26, child: Center(child: widget.icon)),
    );
  }

  Widget _buildCaret(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final isOpen = _isMenuOpen;
    return RoomKitPressable(
      onPressed: () => _setMenuOpen(!isOpen),
      semanticsLabel: widget.menuLabel ?? widget.label,
      expanded: isOpen,
      builder: (context, isHovered, _) => SizedBox(
        width: 16,
        height: 24,
        child: Center(
          child: RotatedBox(
            quarterTurns: isOpen ? 0 : 2,
            child: RoomKitIcon(
              name: RoomKitIconName.collapse,
              size: 9,
              color: isHovered
                  ? colors.foregroundPrimary
                  : colors.foregroundTertiary,
            ),
          ),
        ),
      ),
    );
  }
}
