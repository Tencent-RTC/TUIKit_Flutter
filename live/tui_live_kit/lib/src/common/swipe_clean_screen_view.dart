import 'dart:math' as math;

import 'package:flutter/material.dart';

typedef CleanScreenBuilder = Widget Function(BuildContext context, double progress, Widget? child);

class SwipeCleanScreenView extends StatefulWidget {
  const SwipeCleanScreenView({
    super.key,
    required this.builder,
    this.child,
    this.swipeEnabled = true,
    this.onSwipeRight,
    this.onSwipeLeft,
  });

  final CleanScreenBuilder builder;
  final Widget? child;
  final bool swipeEnabled;
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeLeft;

  @override
  State<SwipeCleanScreenView> createState() => SwipeCleanScreenViewState();
}

class SwipeCleanScreenViewState extends State<SwipeCleanScreenView> with SingleTickerProviderStateMixin {
  bool isCleanMode = false;
  double _horizontalDistance = 0;
  bool _swipeConsumed = false;
  late final AnimationController _cleanController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  bool get consumesDownEvent => isCleanMode;

  double get progress => _cleanController.value.clamp(0.0, 1.0);

  @override
  void dispose() {
    _cleanController.dispose();
    super.dispose();
  }

  void setCleanMode(bool clean, {bool animated = true}) {
    if (isCleanMode == clean) return;
    setState(() => isCleanMode = clean);
    if (clean) {
      widget.onSwipeRight?.call();
    } else {
      widget.onSwipeLeft?.call();
    }
    final double target = clean ? 1.0 : 0.0;
    if (!animated) {
      _cleanController.value = target;
      return;
    }
    _cleanController.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: consumesDownEvent ? HitTestBehavior.opaque : HitTestBehavior.translucent,
      onHorizontalDragStart: widget.swipeEnabled ? _handleDragStart : null,
      onHorizontalDragUpdate: widget.swipeEnabled ? _handleDragUpdate : null,
      onHorizontalDragEnd: widget.swipeEnabled ? _handleDragEnd : null,
      child: AnimatedBuilder(
        animation: _cleanController,
        builder: (BuildContext context, Widget? child) => widget.builder(context, progress, child),
        child: widget.child,
      ),
    );
  }

  void _handleDragStart(DragStartDetails details) {
    _horizontalDistance = 0;
    _swipeConsumed = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (_swipeConsumed) return;
    _horizontalDistance += details.primaryDelta ?? 0;
    final double threshold = math.min(54, MediaQuery.sizeOf(context).width * 0.14);
    if (_horizontalDistance >= threshold) {
      _swipeConsumed = true;
      _handleSwipeRight();
    } else if (_horizontalDistance <= -threshold) {
      _swipeConsumed = true;
      _handleSwipeLeft();
    }
  }

  void _handleSwipeRight() {
    if (isCleanMode) return;
    setCleanMode(true);
  }

  void _handleSwipeLeft() {
    if (!isCleanMode) return;
    setCleanMode(false);
  }

  void _handleDragEnd(DragEndDetails details) {
    _swipeConsumed = false;
  }
}
