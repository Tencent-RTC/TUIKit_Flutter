import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view_pc/platform_panel.dart';

class SidePanelSlot extends StatefulWidget {
  const SidePanelSlot({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  State<SidePanelSlot> createState() => _SidePanelSlotState();
}

class _SidePanelSlotState extends State<SidePanelSlot>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _curve = Cubic(0.22, 1, 0.36, 1);

  static const _restoreSettleDelay = Duration(milliseconds: 200);

  late final AnimationController _reveal = AnimationController(vsync: this);
  Widget? _visibleChild;

  double _space = 0;

  ({
    double fromView,
    double grow,
    double fromSlot,
    double toSlot,
    double inwardShare,
  })?
  _resize;

  Rect? _windowTarget;

  Rect? _expandedFrame;

  double _shiftForPanel = 0;

  bool _hasRoomForPanel = false;

  int _resizeCount = 0;
  int _toggleCount = 0;
  Timer? _restoreTimer;

  Duration get _transitionDuration =>
      RoomKitTheme.of(context).reduceMotion ||
          defaultTargetPlatform == TargetPlatform.windows
      ? Duration.zero
      : const Duration(milliseconds: 400);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.open) {
      _visibleChild = widget.child;
      _reveal.value = 1;
      _hasRoomForPanel = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final skin = RoomKitTheme.of(context).skin;
    _space = skin.sidebarWidth + skin.bodyGap;
  }

  @override
  void didUpdateWidget(covariant SidePanelSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open) {
      _visibleChild = widget.child;
    }
    if (widget.open != oldWidget.open) {
      unawaited(widget.open ? _open() : _close());
    }
  }

  @override
  void didChangeMetrics() {
    if (!widget.open || _hasRoomForPanel) {
      return;
    }
    _restoreTimer?.cancel();
    _restoreTimer = Timer(
      _restoreSettleDelay,
      () => unawaited(_expandAfterRestore()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _restoreTimer?.cancel();
    if (widget.open || _windowTarget != null) {
      unawaited(_collapseWindowAtOnce(widget.open));
    }
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final toggle = ++_toggleCount;
    final window = await PlatformPanel.getHostWindowState();
    if (mounted && toggle == _toggleCount) {
      await _expand(window);
    }
  }

  Future<void> _close() async {
    final toggle = ++_toggleCount;
    final window = await PlatformPanel.getHostWindowState();
    if (mounted && toggle == _toggleCount) {
      await _collapse(window);
    }
  }

  Future<void> _expandAfterRestore() async {
    final toggle = _toggleCount;
    final window = await PlatformPanel.getHostWindowState();
    if (!mounted ||
        toggle != _toggleCount ||
        !widget.open ||
        _hasRoomForPanel ||
        window == null ||
        _isFixed(window)) {
      return;
    }
    await _expand(window);
  }

  Future<void> _expand(HostWindowState? window) async {
    final viewWidth = MediaQuery.sizeOf(context).width;
    final slot = _slotWidth(viewWidth);
    if (window == null || _isFixed(window)) {
      await _revealInward(slot, 1);
      return;
    }
    _hasRoomForPanel = true;
    final current = _windowTarget ?? window.frame;
    final workArea = window.workArea;
    final width = math.min(current.width + _space, workArea.width);
    if (width <= current.width) {
      _shiftForPanel = 0;
      await _revealInward(slot, 1);
      return;
    }
    final left = math.min(current.left, workArea.right - width);
    final target = Rect.fromLTWH(left, current.top, width, current.height);
    _shiftForPanel = current.left - left;
    _expandedFrame = target;
    final grow = target.width - window.frame.width;
    final remaining = _space - slot;
    _reveal.stop();
    setState(() {
      _resize = (
        fromView: viewWidth,
        grow: grow,
        fromSlot: slot,
        toSlot: _space,
        inwardShare: remaining <= 0
            ? 0
            : ((remaining - grow) / remaining).clamp(0.0, 1.0),
      );
    });
    await _resizeWindow(target);
  }

  Future<void> _collapse(HostWindowState? window) async {
    _restoreTimer?.cancel();
    final viewWidth = MediaQuery.sizeOf(context).width;
    final slot = _slotWidth(viewWidth);
    final hadRoomForPanel = _hasRoomForPanel;
    _hasRoomForPanel = false;
    if (window == null || _isFixed(window) || !hadRoomForPanel) {
      _expandedFrame = null;
      _shiftForPanel = 0;
      await _revealInward(slot, 0);
      return;
    }
    final target = _frameWithoutPanel(window);
    _expandedFrame = null;
    _shiftForPanel = 0;
    _reveal.stop();
    setState(() {
      _resize = (
        fromView: viewWidth,
        grow: target.width - window.frame.width,
        fromSlot: slot,
        toSlot: 0,
        inwardShare: 0,
      );
    });
    await _resizeWindow(target);
  }

  Future<void> _collapseWindowAtOnce(bool isOpen) async {
    final closingTarget = isOpen ? null : _windowTarget;
    if (closingTarget != null) {
      await PlatformPanel.setHostWindowFrame(closingTarget);
      return;
    }
    if (!_hasRoomForPanel) {
      return;
    }
    final window = await PlatformPanel.getHostWindowState();
    if (window == null || _isFixed(window)) {
      return;
    }
    await PlatformPanel.setHostWindowFrame(_frameWithoutPanel(window));
  }

  Rect _frameWithoutPanel(HostWindowState window) {
    final current = _windowTarget ?? window.frame;
    final width = current.width - _space;
    final left = math.min(current.left + _shiftForPanel, current.right - width);
    return Rect.fromLTWH(left, current.top, width, current.height);
  }

  bool _isFixed(HostWindowState window) {
    if (window.isFullScreen || window.isMinimized) {
      return true;
    }
    if (!window.isMaximized) {
      return false;
    }
    final expanded = _expandedFrame;
    return expanded == null || !_isSameFrame(window.frame, expanded);
  }

  static bool _isSameFrame(Rect a, Rect b) {
    return (a.left - b.left).abs() < 1 &&
        (a.top - b.top).abs() < 1 &&
        (a.width - b.width).abs() < 1 &&
        (a.height - b.height).abs() < 1;
  }

  Future<void> _resizeWindow(Rect frame) async {
    final count = ++_resizeCount;
    _windowTarget = frame;
    final transitionDuration = _transitionDuration;
    await PlatformPanel.setHostWindowFrame(frame, duration: transitionDuration);
    if (!mounted || count != _resizeCount) {
      return;
    }
    if (transitionDuration == Duration.zero) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || count != _resizeCount) {
        return;
      }
    }
    _windowTarget = null;
    await _revealInward(
      _slotWidth(MediaQuery.sizeOf(context).width),
      widget.open ? 1 : 0,
    );
  }

  Future<void> _revealInward(double slot, double target) async {
    setState(() {
      _resize = null;
      _reveal.value = slot / _space;
    });
    if (await _animateReveal(target)) {
      _releaseIfClosed();
    }
  }

  Future<bool> _animateReveal(double target) async {
    _reveal.duration = _transitionDuration;
    try {
      await _reveal.animateTo(target, curve: _curve).orCancel;
      return true;
    } on TickerCanceled {
      return false;
    }
  }

  void _releaseIfClosed() {
    if (!mounted || widget.open || _resize != null || _reveal.value > 0) {
      return;
    }
    setState(() => _visibleChild = null);
  }

  double _slotWidth(double viewWidth) {
    final resize = _resize;
    if (resize == null) {
      return _space * _reveal.value;
    }
    final progress = resize.grow.abs() < 1
        ? 1.0
        : ((viewWidth - resize.fromView) / resize.grow).clamp(0.0, 1.0);
    return resize.fromSlot + (resize.toSlot - resize.fromSlot) * progress;
  }

  @override
  Widget build(BuildContext context) {
    final width = RoomKitTheme.of(context).skin.sidebarWidth;
    final viewWidth = MediaQuery.sizeOf(context).width;

    return AnimatedBuilder(
      animation: _reveal,
      builder: (context, panel) {
        final slot = _slotWidth(viewWidth);
        final inwardShare = _resize?.inwardShare ?? 1;
        return SizedBox(
          width: slot,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerRight,
              minWidth: width,
              maxWidth: width,
              child: Transform.translate(
                offset: Offset((_space - slot) * inwardShare, 0),
                child: panel,
              ),
            ),
          ),
        );
      },
      child: SizedBox(width: width, child: _visibleChild),
    );
  }
}
