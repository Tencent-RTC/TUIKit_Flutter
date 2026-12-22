import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/behaviors/anchored_overlay.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitPopoverPlacement { top, bottom }

enum RoomKitPopoverAlignment { start, center, end }

class RoomKitPopover extends StatefulWidget {
  const RoomKitPopover({
    super.key,
    required this.child,
    required this.content,
    this.open = false,
    this.placement = RoomKitPopoverPlacement.top,
    this.alignment = RoomKitPopoverAlignment.center,
    this.showArrow = false,
    this.onClose,
  });

  final Widget child;

  final List<Widget> content;

  final bool open;
  final RoomKitPopoverPlacement placement;
  final RoomKitPopoverAlignment alignment;

  final bool showArrow;

  final VoidCallback? onClose;

  @override
  State<RoomKitPopover> createState() => _RoomKitPopoverState();
}

class _RoomKitPopoverState extends State<RoomKitPopover> {
  static const _minimumFlipHeight = 80.0;
  static const _viewportMargin = 8.0;

  static final Set<_RoomKitPopoverState> _openPanels = {};

  final OverlayPortalController _panel = OverlayPortalController();
  final GlobalKey _panelKey = GlobalKey(debugLabel: 'RoomKitPopoverPanel');
  final Object _tapRegionGroup = Object();

  double _panelHeight = 0;

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _scheduleShow();
    }
  }

  @override
  void didUpdateWidget(RoomKitPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) {
      return;
    }
    if (widget.open) {
      _scheduleShow();
    } else {
      _scheduleHide();
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _openPanels.remove(this);
    super.dispose();
  }

  void _scheduleShow() {
    HardwareKeyboard.instance.addHandler(_handleKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open) {
        return;
      }
      _dismissOthers();
      _openPanels.add(this);
      _panel.show();
      _measurePanel();
    });
  }

  void _scheduleHide() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _openPanels.remove(this);
    _panelHeight = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.open) {
        _panel.hide();
      }
    });
  }

  void _dismissOthers() {
    for (final other in _openPanels.toList()) {
      if (other != this && other.mounted && other.widget.open) {
        other.widget.onClose?.call();
      }
    }
  }

  void _measurePanel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open) {
        return;
      }
      final box = _panelKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize || box.size.height == _panelHeight) {
        return;
      }
      setState(() => _panelHeight = box.size.height);
    });
  }

  bool _handleKey(KeyEvent event) {
    final onClose = widget.onClose;
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !widget.open ||
        onClose == null) {
      return false;
    }
    onClose();
    return true;
  }

  AnchoredOverlaySide _resolveSide(Rect anchorRect, double viewportHeight) {
    final gap = 12.0;
    final needed = math.max(_panelHeight, _minimumFlipHeight) + gap;
    final above = anchorRect.top - _viewportMargin;
    final below = viewportHeight - anchorRect.bottom - _viewportMargin;
    final prefersAbove = widget.placement == RoomKitPopoverPlacement.top;

    if (prefersAbove) {
      return above < needed && below > above
          ? AnchoredOverlaySide.below
          : AnchoredOverlaySide.above;
    }
    return below < needed && above > below
        ? AnchoredOverlaySide.above
        : AnchoredOverlaySide.below;
  }

  Widget _buildOverlay(BuildContext context, Rect anchorRect) {
    final tokens = RoomKitTheme.of(context);
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final side = _resolveSide(anchorRect, viewportHeight);

    return TapRegion(
      groupId: _tapRegionGroup,
      child: AnchoredOverlayLayout(
        anchorRect: anchorRect,
        preferredSide: side,
        alignment: switch (widget.alignment) {
          RoomKitPopoverAlignment.start => AnchoredOverlayAlignment.start,
          RoomKitPopoverAlignment.center => AnchoredOverlayAlignment.center,
          RoomKitPopoverAlignment.end => AnchoredOverlayAlignment.end,
        },
        gap: 12.0,
        viewportMargin: _viewportMargin,
        child: _PopoverPanel(
          key: _panelKey,
          content: widget.content,
          alignment: widget.alignment,
          showArrow: widget.showArrow,
          isAbove: side == AnchoredOverlaySide.above,
          tokens: tokens,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapRegionGroup,
      onTapOutside: widget.open ? (_) => widget.onClose?.call() : null,
      child: AnchoredOverlay(
        controller: _panel,
        overlayBuilder: _buildOverlay,
        child: widget.child,
      ),
    );
  }
}

class _PopoverPanel extends StatefulWidget {
  const _PopoverPanel({
    super.key,
    required this.content,
    required this.alignment,
    required this.showArrow,
    required this.isAbove,
    required this.tokens,
  });

  final List<Widget> content;
  final RoomKitPopoverAlignment alignment;
  final bool showArrow;
  final bool isAbove;
  final RoomKitTokens tokens;

  @override
  State<_PopoverPanel> createState() => _PopoverPanelState();
}

class _PopoverPanelState extends State<_PopoverPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 200),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final panel = Container(
      padding: EdgeInsets.all(8.0),
      constraints: BoxConstraints(minWidth: 160.0),
      decoration: BoxDecoration(
        color: tokens.colors.backgroundPopoverSolid,
        borderRadius: BorderRadius.circular(tokens.skin.panelRadius),
        border: Border.all(color: tokens.colors.borderStrong),
        boxShadow: tokens.elevation.large,
      ),
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          overscroll: false,
          physics: const ClampingScrollPhysics(),
        ),
        child: SingleChildScrollView(
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6.0,
              children: widget.content,
            ),
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _controller,
      child: widget.showArrow
          ? Stack(
              clipBehavior: Clip.none,
              children: [panel, _buildArrow(tokens)],
            )
          : panel,
      builder: (context, child) {
        final reduceMotion = tokens.reduceMotion;
        final progress = (reduceMotion ? Curves.ease : Cubic(0.23, 1, 0.32, 1))
            .transform(_controller.value);
        final shift = reduceMotion ? 0.0 : (1 - progress) * 8.0;
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, widget.isAbove ? shift : -shift),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildArrow(RoomKitTokens tokens) {
    final side = BorderSide(color: tokens.colors.borderStrong);
    final arrow = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 12.0,
        height: 12.0,
        decoration: BoxDecoration(
          color: tokens.colors.backgroundPopoverSolid,
          border: widget.isAbove
              ? Border(right: side, bottom: side)
              : Border(left: side, top: side),
        ),
      ),
    );
    final overhang = -12.0 / 2;
    final top = widget.isAbove ? null : overhang;
    final bottom = widget.isAbove ? overhang : null;

    return switch (widget.alignment) {
      RoomKitPopoverAlignment.center => Positioned(
        left: 0,
        right: 0,
        top: top,
        bottom: bottom,
        child: Center(child: arrow),
      ),
      RoomKitPopoverAlignment.start => Positioned(
        left: 24.0,
        top: top,
        bottom: bottom,
        child: arrow,
      ),
      RoomKitPopoverAlignment.end => Positioned(
        right: 24.0,
        top: top,
        bottom: bottom,
        child: arrow,
      ),
    };
  }
}
