import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitToastType { success, warning, error, info }

enum RoomKitToastPlacement { top, stage }

class RoomKitToastHandle {
  RoomKitToastHandle._();

  _ToastRecord? _record;

  bool get isActive => _record?.isActive ?? false;

  void close() => _record?.close();
}

abstract final class RoomKitToast {
  static final Map<OverlayState, _TopToastHost> _topHosts = {};
  static final Set<_RoomKitToastStageState> _stageHosts = {};

  static RoomKitToastHandle show(
    BuildContext context, {
    required String message,
    Duration? duration,
    RoomKitToastType? type,
    bool? showIcon,
    RoomKitToastPlacement placement = RoomKitToastPlacement.top,
    BuildContext? targetContext,
  }) {
    final handle = RoomKitToastHandle._();
    final isMobile = RoomKitTheme.of(context).isMobile;
    final resolvedDuration =
        duration ??
        switch (placement) {
          RoomKitToastPlacement.top when isMobile => Duration(
            milliseconds: 2000,
          ),
          RoomKitToastPlacement.top => Duration(milliseconds: 2200),
          RoomKitToastPlacement.stage => Duration(milliseconds: 2000),
        };
    final record = _ToastRecord(
      handle: handle,
      message: message,
      duration: resolvedDuration,
      type: type ?? RoomKitToastType.success,
      showIcon:
          showIcon ?? (placement == RoomKitToastPlacement.top || type != null),
      placement: placement,
      isMobile: isMobile,
      callerThemes: placement == RoomKitToastPlacement.top
          ? InheritedTheme.capture(from: context, to: null)
          : null,
    );
    handle._record = record;

    switch (placement) {
      case RoomKitToastPlacement.top:
        final overlay = Overlay.of(context, rootOverlay: true);
        final host = _topHosts.putIfAbsent(
          overlay,
          () => _TopToastHost(
            overlay: overlay,
            onEmpty: () => _topHosts.remove(overlay),
          ),
        );
        host.add(record);
        break;
      case RoomKitToastPlacement.stage:
        final stageContext = targetContext ?? context;
        final stage = stageContext
            .getInheritedWidgetOfExactType<_RoomKitToastStageScope>()
            ?.state;
        if (stage == null) {
          throw FlutterError(
            'Stage toasts require targetContext to be below '
            'RoomKitToastStage.',
          );
        }
        stage.show(record);
    }

    record.armTimer();
    return handle;
  }

  static void close() {
    for (final host in _topHosts.values.toList()) {
      host.closeAll();
    }
    for (final stage in _stageHosts.toList()) {
      stage.closeToast();
    }
  }
}

class RoomKitToastStage extends StatefulWidget {
  const RoomKitToastStage({super.key, required this.child});

  final Widget child;

  @override
  State<RoomKitToastStage> createState() => _RoomKitToastStageState();
}

class _RoomKitToastStageState extends State<RoomKitToastStage> {
  _ToastRecord? _record;

  @override
  void initState() {
    super.initState();
    RoomKitToast._stageHosts.add(this);
  }

  void show(_ToastRecord record) {
    _record?.removeImmediately();
    record.onRemoved = _remove;
    setState(() => _record = record);
  }

  void closeToast() => _record?.close();

  void _remove(_ToastRecord record) {
    if (!mounted || !identical(_record, record)) {
      return;
    }
    setState(() => _record = null);
  }

  @override
  void dispose() {
    RoomKitToast._stageHosts.remove(this);
    final record = _record;
    _record = null;
    record?.onRemoved = null;
    record?.removeImmediately();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;
    return _RoomKitToastStageScope(
      state: this,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (record != null)
            Positioned.fill(
              left: 24.0,
              right: 24.0,
              child: IgnorePointer(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340.0),
                    child: _ToastPresentation(
                      key: ObjectKey(record),
                      record: record,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoomKitToastStageScope extends InheritedWidget {
  const _RoomKitToastStageScope({required this.state, required super.child});

  final _RoomKitToastStageState state;

  @override
  bool updateShouldNotify(_RoomKitToastStageScope oldWidget) =>
      state != oldWidget.state;
}

class _TopToastHost {
  _TopToastHost({required this.overlay, required this.onEmpty});

  final OverlayState overlay;
  final VoidCallback onEmpty;
  final List<_ToastRecord> records = [];
  OverlayEntry? _entry;

  void add(_ToastRecord record) {
    record.onRemoved = _remove;
    records.insert(0, record);
    final existingEntry = _entry;
    if (existingEntry != null) {
      existingEntry.markNeedsBuild();
      return;
    }
    final entry = OverlayEntry(builder: _build);
    _entry = entry;
    overlay.insert(entry);
  }

  void closeAll() {
    for (final record in records.toList()) {
      record.close();
    }
  }

  void _remove(_ToastRecord record) {
    records.remove(record);
    if (records.isNotEmpty) {
      _entry?.markNeedsBuild();
      return;
    }

    final entry = _entry;
    _entry = null;
    entry?.remove();
    entry?.dispose();
    onEmpty();
  }

  Widget _build(BuildContext context) {
    final isMobile = records.first.isMobile;
    final stack = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6.0,
      children: [
        for (final record in records)
          KeyedSubtree(
            key: ObjectKey(record),
            child: record.applyCallerThemes(_ToastPresentation(record: record)),
          ),
      ],
    );

    return Positioned.fill(
      top: isMobile ? 0 : 20.0,
      left: 24.0,
      right: 24.0,
      child: IgnorePointer(
        child: Align(
          alignment: isMobile ? Alignment.center : Alignment.topCenter,
          child: stack,
        ),
      ),
    );
  }
}

class _ToastRecord extends ChangeNotifier {
  _ToastRecord({
    required this.handle,
    required this.message,
    required this.duration,
    required this.type,
    required this.showIcon,
    required this.placement,
    required this.isMobile,
    required this.callerThemes,
  });

  final RoomKitToastHandle handle;
  final String message;
  final Duration duration;
  final RoomKitToastType type;
  final bool showIcon;
  final RoomKitToastPlacement placement;
  final bool isMobile;

  bool get isStage => placement == RoomKitToastPlacement.stage;
  bool get isMobileTop => isMobile && !isStage;

  final CapturedThemes? callerThemes;

  Widget applyCallerThemes(Widget child) => callerThemes?.wrap(child) ?? child;

  Timer? _timer;
  bool _isClosing = false;
  bool _isRemoved = false;
  bool _hasPresenter = false;
  void Function(_ToastRecord record)? onRemoved;

  bool get isActive => !_isClosing && !_isRemoved;
  bool get isClosing => _isClosing;

  void armTimer() {
    if (duration <= Duration.zero) {
      return;
    }
    _timer = Timer(duration, close);
  }

  void attachPresenter() {
    _hasPresenter = true;
    if (_isClosing) {
      notifyListeners();
    }
  }

  void detachPresenter() {
    _hasPresenter = false;
  }

  void close() {
    if (_isClosing || _isRemoved) {
      return;
    }
    _isClosing = true;
    _timer?.cancel();
    notifyListeners();
    if (!_hasPresenter) {
      completeRemoval();
    }
  }

  void completeRemoval() {
    if (_isRemoved) {
      return;
    }
    _isRemoved = true;
    _timer?.cancel();
    handle._record = null;
    onRemoved?.call(this);
  }

  void removeImmediately() {
    _isClosing = true;
    completeRemoval();
  }
}

class _ToastPresentation extends StatefulWidget {
  const _ToastPresentation({super.key, required this.record});

  final _ToastRecord record;

  @override
  State<_ToastPresentation> createState() => _ToastPresentationState();
}

class _ToastPresentationState extends State<_ToastPresentation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener(_handleAnimationStatus);
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    widget.record.addListener(_handleRecordChanged);
    widget.record.attachPresenter();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = RoomKitTheme.of(context).reduceMotion
        ? Duration(milliseconds: 200)
        : Duration(milliseconds: 250);
    if (_hasStarted) {
      return;
    }
    _hasStarted = true;
    if (widget.record.isClosing) {
      widget.record.completeRemoval();
    } else {
      _controller.forward();
    }
  }

  void _handleRecordChanged() {
    if (!widget.record.isClosing) {
      return;
    }
    if (_controller.value == 0 || widget.record.isMobileTop) {
      widget.record.completeRemoval();
      return;
    }
    _controller.reverse();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && widget.record.isClosing) {
      widget.record.completeRemoval();
    }
  }

  @override
  void dispose() {
    widget.record.removeListener(_handleRecordChanged);
    widget.record.detachPresenter();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = RoomKitTheme.of(context).reduceMotion;
    final record = widget.record;
    final enterOffset = reduceMotion || record.isMobileTop || record.isStage
        ? 0.0
        : 8.0;
    final enterShift = reduceMotion || !record.isStage ? 0.0 : 0.04;
    final enterScale = reduceMotion
        ? 1.0
        : record.isMobileTop
        ? 0.94
        : 0.96;
    final scaleAlignment = record.isStage || record.isMobileTop
        ? Alignment.center
        : Alignment.topCenter;
    final forwardCurve = reduceMotion ? Curves.ease : Cubic(0.16, 1, 0.3, 1);

    return AnimatedBuilder(
      animation: _controller,
      child: _ToastSurface(record: record),
      builder: (context, child) {
        final curve = _controller.status == AnimationStatus.reverse
            ? forwardCurve.flipped
            : forwardCurve;
        final value = curve.transform(_controller.value);
        return Opacity(
          opacity: value,
          child: FractionalTranslation(
            translation: Offset(0, enterShift * (1 - value)),
            child: Transform.translate(
              offset: Offset(0, -enterOffset * (1 - value)),
              child: Transform.scale(
                scale: enterScale + (1 - enterScale) * value,
                alignment: scaleAlignment,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _ToastLook { desktop, stage, mobilePill }

class _ToastSurface extends StatelessWidget {
  const _ToastSurface({required this.record});

  final _ToastRecord record;

  _ToastLook get _look => record.isMobile
      ? _ToastLook.mobilePill
      : record.isStage
      ? _ToastLook.stage
      : _ToastLook.desktop;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final look = _look;
    final isMobile = look == _ToastLook.mobilePill;

    final fontSize = look == _ToastLook.stage
        ? tokens.fontSizes.small
        : tokens.fontSizes.medium;
    final foreground = switch (look) {
      _ToastLook.desktop => colors.foregroundPrimary,
      _ToastLook.stage => colors.foregroundOnMedia,
      _ToastLook.mobilePill => Color(0xFFFFFFFF),
    };
    final textStyle = DefaultTextStyle.of(context).style.merge(
      TextStyle(
        color: foreground,
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        height: isMobile ? 1.45 : 1.35,
        letterSpacing: fontSize * (look == _ToastLook.stage ? -0.01 : -0.005),
        decoration: TextDecoration.none,
      ),
    );

    Widget text = Text(
      record.message,
      textAlign: TextAlign.center,
      style: textStyle,
      maxLines: switch (look) {
        _ToastLook.desktop => 1,
        _ToastLook.stage => null,
        _ => 2,
      },
      softWrap: look != _ToastLook.desktop,
      overflow: look == _ToastLook.stage ? null : TextOverflow.ellipsis,
    );
    if (isMobile) {
      text = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260.0),
        child: text,
      );
    }

    final radius = switch (look) {
      _ToastLook.desktop => tokens.skin.panelRadius,
      _ToastLook.stage => tokens.radii.control,
      _ToastLook.mobilePill => 8.0,
    };
    final hasChrome = look == _ToastLook.desktop;
    final decoration = BoxDecoration(
      color: switch (look) {
        _ToastLook.desktop => colors.backgroundPopover,
        _ToastLook.stage => Color.fromRGBO(0, 0, 0, 0.72),
        _ToastLook.mobilePill => Color.fromRGBO(0, 0, 0, 0.75),
      },
      borderRadius: BorderRadius.circular(radius),
      border: hasChrome ? Border.all(color: colors.borderStrong) : null,
      boxShadow: hasChrome ? tokens.elevation.large : null,
    );

    Widget surface = Container(
      padding: isMobile
          ? EdgeInsets.symmetric(horizontal: 16, vertical: 6)
          : EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6.0,
        children: [
          if (record.showIcon && !isMobile)
            RoomKitIcon(
              name: switch (record.type) {
                RoomKitToastType.success => RoomKitIconName.toastSuccess,
                RoomKitToastType.warning => RoomKitIconName.toastWarning,
                RoomKitToastType.error => RoomKitIconName.toastError,
                RoomKitToastType.info => RoomKitIconName.toastInfo,
              },
              size: 14.0,
              color: switch (record.type) {
                RoomKitToastType.success => colors.success,
                RoomKitToastType.warning => Color(0xFFF5A623),
                RoomKitToastType.error => Color(0xFFF5222D),
                RoomKitToastType.info => Color(0xFF1890FF),
              },
            ),
          Flexible(child: text),
        ],
      ),
    );

    if (look == _ToastLook.stage) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
          child: surface,
        ),
      );
    }

    return Semantics(
      container: true,
      liveRegion: true,
      label: record.message,
      child: ExcludeSemantics(child: surface),
    );
  }
}
