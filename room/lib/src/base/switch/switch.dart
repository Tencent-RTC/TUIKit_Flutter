import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitSwitchSize { sm, md, lg }

class RoomKitSwitch extends StatefulWidget {
  const RoomKitSwitch({
    super.key,
    this.checked = false,
    this.disabled = false,
    this.size = RoomKitSwitchSize.md,
    this.onChanged,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
  });

  final bool checked;
  final bool disabled;
  final RoomKitSwitchSize size;

  final ValueChanged<bool>? onChanged;

  final String? semanticsLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<RoomKitSwitch> createState() => _RoomKitSwitchState();
}

class _RoomKitSwitchState extends State<RoomKitSwitch> {
  bool _isHovered = false;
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
    final isMobile = tokens.isMobile;
    final (trackWidth, trackHeight, knobSize) = switch (widget.size) {
      RoomKitSwitchSize.sm => (24.0, 14.0, 12.0),
      RoomKitSwitchSize.md => (32.0, 18.0, 16.0),
      RoomKitSwitchSize.lg => (40.0, 22.0, 20.0),
    };
    final inset = 1.0;
    final knobMove = trackWidth - knobSize - inset * 2;
    final showHover =
        _isEnabled && _isHovered && !widget.checked && tokens.supportsHover;

    final duration = isMobile
        ? Duration(milliseconds: 180)
        : Duration(milliseconds: 200);

    final track = AnimatedContainer(
      duration: duration,
      curve: isMobile ? Curves.ease : Curves.ease,
      width: trackWidth,
      height: trackHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(trackHeight / 2),
        color: widget.checked
            ? colors.toggleOn
            : showHover
            ? colors.toggleOffHover
            : colors.toggleOff,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedPositioned(
            duration: duration,
            curve: isMobile ? Curves.ease : Cubic(0.34, 1.56, 0.64, 1),
            top: inset,
            left: widget.checked ? inset + knobMove : inset,
            child: Container(
              width: knobSize,
              height: knobSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.controlKnob,
                boxShadow: isMobile
                    ? tokens.elevation.toggleKnobSmall
                    : tokens.elevation.toggleKnob,
              ),
            ),
          ),
        ],
      ),
    );

    const focusRingInset = 2.0 + 2.0;
    final switchBody = Stack(
      clipBehavior: Clip.none,
      children: [
        track,
        if (_isEnabled && _isFocused)
          Positioned.fill(
            left: -focusRingInset,
            top: -focusRingInset,
            right: -focusRingInset,
            bottom: -focusRingInset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    trackHeight / 2 + focusRingInset,
                  ),
                  border: Border.all(color: colors.focusRing, width: 2.0),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      container: true,
      toggled: widget.checked,
      enabled: _isEnabled,
      label: widget.semanticsLabel,
      onTap: _isEnabled ? _toggle : null,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: _isEnabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _isEnabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        onShowHoverHighlight: (value) {
          if (_isHovered != value) {
            setState(() => _isHovered = value);
          }
        },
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
          onTap: _toggle,
          child: Opacity(
            opacity: widget.disabled ? tokens.disabledOpacity : 1,
            child: switchBody,
          ),
        ),
      ),
    );
  }
}
