import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A trailing button revealed by [SwipeActionCell].
class SwipeAction {
  final String title;
  final TextStyle style;
  final Color color;
  final double width;

  /// The cell closes after the returned future completes.
  final FutureOr<void> Function() onTap;

  const SwipeAction({
    required this.title,
    required this.style,
    required this.color,
    this.width = 80,
    required this.onTap,
  });
}

/// Swipe left to reveal [trailingActions], iOS style. The first action sits
/// at the trailing edge. Opening one cell closes the others, and scrolling the
/// enclosing list closes it.
class SwipeActionCell extends StatefulWidget {
  final Widget child;
  final List<SwipeAction> trailingActions;
  final Color backgroundColor;

  const SwipeActionCell({
    required Key key,
    required this.child,
    required this.trailingActions,
    required this.backgroundColor,
  }) : super(key: key);

  @override
  State<SwipeActionCell> createState() => _SwipeActionCellState();
}

class _SwipeActionCellState extends State<SwipeActionCell> with SingleTickerProviderStateMixin {
  static const Duration _animationDuration = Duration(milliseconds: 400);
  static const Curve _animationCurve = Curves.easeOutQuart;
  static final Set<_SwipeActionCellState> _cells = {};

  late final AnimationController _controller = AnimationController(vsync: this, duration: _animationDuration);
  Animation<double>? _animation;
  ScrollPosition? _scrollPosition;
  double _offset = 0;
  bool _isClosing = false;

  double get _actionsWidth => widget.trailingActions.fold(0.0, (sum, action) => sum + action.width);

  bool get _isOpen => _offset != 0;

  @override
  void initState() {
    super.initState();
    _cells.add(this);
    _controller.addListener(() => setState(() => _offset = _animation!.value));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scrollPosition?.isScrollingNotifier.removeListener(_onScrollingChanged);
    _scrollPosition = Scrollable.maybeOf(context)?.position;
    _scrollPosition?.isScrollingNotifier.addListener(_onScrollingChanged);
  }

  @override
  void dispose() {
    _cells.remove(this);
    _scrollPosition?.isScrollingNotifier.removeListener(_onScrollingChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onScrollingChanged() {
    if (_isOpen && _scrollPosition!.isScrollingNotifier.value) _close();
  }

  TickerFuture _animateTo(double target) {
    _animation = Tween<double>(begin: _offset, end: target)
        .animate(CurvedAnimation(parent: _controller, curve: _animationCurve));
    return _controller.forward(from: 0);
  }

  void _open() => _animateTo(-_actionsWidth);

  Future<void> _close() async {
    if (!mounted) return;
    _isClosing = true;
    await _animateTo(0).orCancel.catchError((_) {});
    _isClosing = false;
  }

  void _onDragStart(DragStartDetails details) {
    _controller.stop();
    for (final cell in _cells) {
      if (cell != this && cell._isOpen) cell._close();
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final double delta = details.delta.dx;
    if (widget.trailingActions.isEmpty || (delta >= 0 && _offset >= 0)) return;
    final double maxWidth = _actionsWidth;
    // Rubber-band past the buttons, capped at 100 extra.
    double offset = _offset + (-_offset > maxWidth && delta < 0 ? delta / 9 : delta);
    offset = offset.clamp(-maxWidth - 100, 0.0);
    setState(() => _offset = offset);
  }

  void _onDragEnd(DragEndDetails details) {
    final double velocity = details.velocity.pixelsPerSecond.dx;
    if (velocity < 0) {
      widget.trailingActions.isNotEmpty ? _open() : _close();
    } else if (velocity > 0) {
      _close();
    } else if (_offset < 0) {
      -_offset < _actionsWidth / 4 ? _close() : _open();
    }
  }

  Future<void> _onActionTap(SwipeAction action) async {
    if (_isClosing) return;
    await action.onTap();
    await _close();
  }

  @override
  Widget build(BuildContext context) {
    final DeviceGestureSettings? gestureSettings = MediaQuery.maybeOf(context)?.gestureSettings;
    final bool isOpen = _isOpen;
    final gestures = <Type, GestureRecognizerFactory>{
      TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
        () => TapGestureRecognizer(),
        (instance) => instance
          ..onTap = isOpen ? () => _controller.isAnimating ? null : _close() : null
          ..gestureSettings = gestureSettings,
      ),
      _TrailingDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<_TrailingDragGestureRecognizer>(
        () => _TrailingDragGestureRecognizer(),
        (instance) => instance
          ..onStart = _onDragStart
          ..onUpdate = _onDragUpdate
          ..onEnd = _onDragEnd
          ..gestureSettings = gestureSettings
          ..isActionShowing = _offset < 0
          ..canDragToLeft = widget.trailingActions.isNotEmpty,
      ),
    };

    return ClipRect(
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: gestures,
        child: ColoredBox(
          color: widget.backgroundColor,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                Transform.translate(
                  offset: Offset(_offset, 0),
                  transformHitTests: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: IgnorePointer(ignoring: _offset.abs() > 20, child: widget.child),
                  ),
                ),
                if (_offset < 0) Positioned.fill(child: _buildActions(constraints.maxWidth)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Each button spans from its left edge to the cell's trailing edge and the
  /// first action is painted last, so it covers the ones behind it. Buttons
  /// stretch proportionally while rubber-banding.
  Widget _buildActions(double cellWidth) {
    final actions = widget.trailingActions;
    final double factor = _offset / _actionsWidth;
    double sumWidth = 0;
    final buttons = <Widget>[];
    for (final action in actions) {
      sumWidth += action.width;
      buttons.add(GestureDetector(
        onTap: () => _onActionTap(action),
        child: Transform.translate(
          offset: Offset(cellWidth + sumWidth * factor, 0),
          child: ColoredBox(
            color: action.color,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: action.width,
                child: Center(
                  child: Text(action.title, overflow: TextOverflow.clip, maxLines: 1, style: action.style),
                ),
              ),
            ),
          ),
        ),
      ));
    }
    return Stack(children: buttons.reversed.toList());
  }
}

/// Only joins the gesture arena for leftward drags while closed, so rightward
/// swipes still reach ancestors such as the iOS back gesture.
class _TrailingDragGestureRecognizer extends HorizontalDragGestureRecognizer {
  late bool canDragToLeft;
  late bool isActionShowing;

  @override
  void handleEvent(PointerEvent event) {
    final double delta = event.delta.dx;
    if (isActionShowing || (canDragToLeft && delta < 0) || delta == 0) {
      super.handleEvent(event);
    }
  }
}