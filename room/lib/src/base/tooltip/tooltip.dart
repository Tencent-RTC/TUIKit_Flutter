import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/behaviors/anchored_overlay.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitTooltipPlacement { top, bottom }

enum RoomKitTooltipSize { md, sm }

class RoomKitTooltip extends StatefulWidget {
  const RoomKitTooltip({
    super.key,
    required this.content,
    required this.child,
    this.placement = RoomKitTooltipPlacement.bottom,
    this.showArrow = false,
    this.size = RoomKitTooltipSize.md,
    this.delay,
  });

  final String content;
  final Widget child;
  final RoomKitTooltipPlacement placement;
  final bool showArrow;
  final RoomKitTooltipSize size;
  final Duration? delay;

  @override
  State<RoomKitTooltip> createState() => _RoomKitTooltipState();
}

class _RoomKitTooltipState extends State<RoomKitTooltip> {
  static int _openCount = 0;
  static Timer? _graceTimer;

  final OverlayPortalController _tip = OverlayPortalController();

  Timer? _showTimer;
  bool _isHovering = false;
  bool _hasFocus = false;
  bool _isOpen = false;
  bool _showsInstantly = false;

  String get _content => widget.content.trim();

  Duration get _delay {
    if (widget.delay != null) {
      return widget.delay!.isNegative ? Duration.zero : widget.delay!;
    }
    return widget.size == RoomKitTooltipSize.sm
        ? Duration.zero
        : Duration(milliseconds: 350);
  }

  bool get _isSmallMobile {
    return RoomKitTheme.of(context).isMobile &&
        widget.size == RoomKitTooltipSize.sm;
  }

  bool get _canShow => _content.isNotEmpty && !_isSmallMobile;

  @override
  void didUpdateWidget(RoomKitTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_canShow) {
      _closeAfterFrame();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isSmallMobile) {
      _closeAfterFrame();
    }
  }

  @override
  void dispose() {
    _showTimer?.cancel();
    if (_isOpen) {
      _markClosed();
    }
    super.dispose();
  }

  void _handleEnter(PointerEnterEvent event) {
    if (!RoomKitTheme.of(context).supportsHover) {
      return;
    }
    _isHovering = true;
    _scheduleShow();
  }

  void _handleExit(PointerExitEvent event) {
    _isHovering = false;
    _close();
  }

  void _handleFocusChange(bool hasFocus) {
    _hasFocus =
        hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    if (_hasFocus) {
      _scheduleShow();
    } else if (!hasFocus) {
      _close();
    }
  }

  void _scheduleShow() {
    _showTimer?.cancel();
    _showTimer = null;
    if (!_canShow || _isOpen) {
      return;
    }

    _showsInstantly = _openCount > 0 || (_graceTimer?.isActive ?? false);
    final wait = _showsInstantly ? Duration.zero : _delay;
    if (wait == Duration.zero) {
      _show();
      return;
    }
    _showTimer = Timer(wait, _show);
  }

  void _show() {
    _showTimer = null;
    if (!mounted || !_canShow || (!_isHovering && !_hasFocus) || _isOpen) {
      return;
    }
    _isOpen = true;
    _openCount += 1;
    _tip.show();
  }

  void _close() {
    _showTimer?.cancel();
    _showTimer = null;
    if (!_isOpen) {
      return;
    }
    _markClosed();
    _tip.hide();
    _graceTimer?.cancel();
    _graceTimer = Timer(Duration(milliseconds: 400), () {});
  }

  void _closeAfterFrame() {
    _showTimer?.cancel();
    _showTimer = null;
    if (!_isOpen) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _close();
      }
    });
  }

  void _markClosed() {
    _isOpen = false;
    _openCount = math.max(0, _openCount - 1);
  }

  Widget _buildOverlay(BuildContext context, Rect anchorRect) {
    final tokens = RoomKitTheme.of(context);
    final isTop = widget.placement == RoomKitTooltipPlacement.top;
    final reduceMotion = tokens.reduceMotion;
    final enterOffset = reduceMotion
        ? 0.0
        : isTop
        ? 4.0
        : -4.0;
    final duration = _showsInstantly
        ? Duration.zero
        : reduceMotion
        ? Duration(milliseconds: 150)
        : Duration(milliseconds: 180);
    final fadeShare =
        Duration(milliseconds: 150).inMicroseconds /
        Duration(milliseconds: 180).inMicroseconds;
    final fadeInterval = reduceMotion
        ? Curves.ease
        : Interval(0, fadeShare, curve: Curves.ease);

    return IgnorePointer(
      child: AnchoredOverlayLayout(
        anchorRect: anchorRect,
        preferredSide: isTop
            ? AnchoredOverlaySide.above
            : AnchoredOverlaySide.below,
        gap: 8.0,
        flip: false,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: duration,
          child: _TooltipBubble(
            key: const ValueKey('roomkit-tooltip-overlay'),
            content: _content,
            placement: widget.placement,
            showArrow: widget.showArrow,
            size: widget.size,
            tokens: tokens,
          ),
          builder: (context, value, child) {
            final slide = Cubic(0.16, 1, 0.3, 1).transform(value);
            return Opacity(
              opacity: fadeInterval.transform(value),
              child: Transform.translate(
                offset: Offset(0, enterOffset * (1 - slide)),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semanticTooltip = _content.isEmpty ? null : _content;

    return Semantics(
      tooltip: semanticTooltip,
      child: Focus(
        canRequestFocus: false,
        onFocusChange: _handleFocusChange,
        child: MouseRegion(
          onEnter: _handleEnter,
          onExit: _handleExit,
          child: AnchoredOverlay(
            controller: _tip,
            overlayBuilder: _buildOverlay,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _TooltipBubble extends StatelessWidget {
  const _TooltipBubble({
    super.key,
    required this.content,
    required this.placement,
    required this.showArrow,
    required this.size,
    required this.tokens,
  });

  final String content;
  final RoomKitTooltipPlacement placement;
  final bool showArrow;
  final RoomKitTooltipSize size;
  final RoomKitTokens tokens;

  @override
  Widget build(BuildContext context) {
    final colors = tokens.colors;
    final isSmall = size == RoomKitTooltipSize.sm;
    final fontSize = tokens.fontSizes.small;
    final panel = Container(
      padding: isSmall
          ? EdgeInsets.symmetric(horizontal: 8, vertical: 4)
          : EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colors.backgroundPopoverSolid,
        border: Border.all(color: colors.borderStrong),
        borderRadius: BorderRadius.circular(tokens.radii.small),
        boxShadow: tokens.elevation.medium,
      ),
      child: Text(
        content,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.foregroundPrimary,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
          height: 1.3,
          letterSpacing: fontSize * -0.005,
          decoration: TextDecoration.none,
        ),
      ),
    );

    if (!showArrow) {
      return panel;
    }

    final isTop = placement == RoomKitTooltipPlacement.top;
    final arrowSize = isSmall ? 6.0 : 8.0;
    final side = BorderSide(color: colors.borderStrong);
    final arrow = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: arrowSize,
        height: arrowSize,
        decoration: BoxDecoration(
          color: colors.backgroundPopoverSolid,
          border: isTop
              ? Border(right: side, bottom: side)
              : Border(left: side, top: side),
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        panel,
        Positioned(
          left: 0,
          right: 0,
          top: isTop ? null : -arrowSize / 2,
          bottom: isTop ? -arrowSize / 2 : null,
          child: Center(child: arrow),
        ),
      ],
    );
  }
}
