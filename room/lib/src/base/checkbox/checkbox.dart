import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

class RoomKitCheckbox extends StatefulWidget {
  const RoomKitCheckbox({
    super.key,
    this.checked = false,
    this.circular = false,
    this.disabled = false,
    this.onChanged,
    this.child,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
  }) : assert(child != null || semanticsLabel != null);

  final bool checked;
  final bool circular;
  final bool disabled;
  final ValueChanged<bool>? onChanged;
  final Widget? child;
  final String? semanticsLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<RoomKitCheckbox> createState() => _RoomKitCheckboxState();
}

class _RoomKitCheckboxState extends State<RoomKitCheckbox> {
  bool _isFocused = false;

  bool get _isEnabled => !widget.disabled && widget.onChanged != null;

  void _toggle() {
    if (!_isEnabled) {
      return;
    }
    widget.onChanged!(!widget.checked);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final fontSize = tokens.fontSizes.medium;

    final checkboxBox = Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: const Cubic(0.16, 1, 0.3, 1),
          width: 16,
          height: 16,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.checked ? colors.accent : colors.backgroundSurface,
            border: Border.all(
              color: widget.checked ? colors.accent : colors.borderStrong,
              width: 1.5,
            ),
            shape: widget.circular ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circular ? null : BorderRadius.circular(4),
          ),
          child: widget.checked
              ? RoomKitIcon(
                  name: RoomKitIconName.checkSm,
                  size: 12,
                  color: colors.foregroundOnAccent,
                )
              : null,
        ),
        if (_isEnabled && _isFocused)
          Positioned.fill(
            left: -4,
            top: -4,
            right: -4,
            bottom: -4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: colors.accent, width: 2),
                  shape: widget.circular ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: widget.circular
                      ? null
                      : BorderRadius.circular(8),
                ),
              ),
            ),
          ),
      ],
    );

    final checkbox = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        checkboxBox,
        if (widget.child != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: DefaultTextStyle.merge(
              style: TextStyle(fontSize: fontSize, height: 22 / fontSize),
              child: widget.child!,
            ),
          ),
        ],
      ],
    );

    return Semantics(
      container: true,
      checked: widget.checked,
      enabled: _isEnabled,
      label: widget.semanticsLabel,
      onTap: _isEnabled ? _toggle : null,
      excludeSemantics: widget.semanticsLabel != null,
      child: FocusableActionDetector(
        enabled: _isEnabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _isEnabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowFocusHighlight: (value) {
          if (_isFocused != value) {
            setState(() => _isFocused = value);
          }
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _toggle,
          child: Opacity(
            opacity: widget.disabled ? tokens.disabledOpacity : 1,
            child: checkbox,
          ),
        ),
      ),
    );
  }
}
