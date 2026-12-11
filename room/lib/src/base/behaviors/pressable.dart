import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

typedef RoomKitPressableBuilder =
    Widget Function(BuildContext context, bool isHovered, bool isPressed);

class RoomKitPressable extends StatefulWidget {
  const RoomKitPressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.semanticsLabel,
    this.semanticsValue,
    this.excludeSemantics = true,
    this.selected,
    this.inMutuallyExclusiveGroup,
    this.expanded,
    this.disabledCursor = SystemMouseCursors.forbidden,
  });

  final VoidCallback? onPressed;

  final RoomKitPressableBuilder builder;

  final String? semanticsLabel;

  final String? semanticsValue;

  final bool excludeSemantics;

  final bool? selected;

  final bool? inMutuallyExclusiveGroup;

  final bool? expanded;

  final MouseCursor disabledCursor;

  @override
  State<RoomKitPressable> createState() => _RoomKitPressableState();
}

class _RoomKitPressableState extends State<RoomKitPressable> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setHovered(bool value) {
    if (_isHovered != value) {
      setState(() => _isHovered = value);
    }
  }

  void _setPressed(bool value) {
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  void didUpdateWidget(covariant RoomKitPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) {
      _isPressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final isEnabled = onPressed != null;
    final label = widget.semanticsLabel;
    final isHovered =
        isEnabled && _isHovered && RoomKitTheme.of(context).supportsHover;

    return Semantics(
      button: true,
      enabled: isEnabled ? null : false,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      expanded: widget.expanded,
      label: label,
      value: widget.semanticsValue,
      excludeSemantics: widget.excludeSemantics && label != null,
      onTap: onPressed,
      child: MouseRegion(
        cursor: isEnabled ? SystemMouseCursors.click : widget.disabledCursor,
        onEnter: (_) => _setHovered(true),
        onExit: (_) {
          _setHovered(false);
          _setPressed(false);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: isEnabled ? () => _setPressed(false) : null,
          onTap: onPressed,
          child: widget.builder(context, isHovered, _isPressed),
        ),
      ),
    );
  }
}
