library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../live_kit_resources.dart';

class LikeAnimationController extends ChangeNotifier {
  LikeAnimationController({Duration Function()? now, LikeStore Function(String liveID)? storeFactory})
      : _now = now ?? (() => _clock.elapsed),
        _storeFactory = storeFactory ?? LikeStore.create;

  static const double screenClickIconSize = 40;
  static const Duration screenClickDuration = Duration(milliseconds: 660);
  static const double receiveLikeIconSize = 24;
  static const double buttonClickIconSize = 36;
  static const int maximumIconCount = 14;
  static const List<String> likeDrawables = <String>[
    'livekit_like_thumb',
    'livekit_like_thumb',
    'livekit_like_heart',
    'livekit_like_heart',
    'livekit_like_double_heart',
    'livekit_like_fire',
    'livekit_like_sparkle',
  ];

  static final Stopwatch _clock = Stopwatch()..start();
  static const Duration _sendInterval = Duration(seconds: 6);

  final Duration Function() _now;
  final LikeStore Function(String liveID) _storeFactory;
  final math.Random _random = math.Random();
  final List<PlayingLikeIcon> screenClickIconList = <PlayingLikeIcon>[];
  final List<PlayingLikeIcon> receiveLikeIconList = <PlayingLikeIcon>[];
  final List<PlayingLikeIcon> buttonClickIconList = <PlayingLikeIcon>[];
  final List<Timer> pendingLikePopList = <Timer>[];
  int _nextEntryID = 0;
  bool _isDisposed = false;
  Size _viewSize = Size.zero;
  String? _currentLiveID;
  LikeStore? _likeStore;
  LikeListener? _likeListener;
  void Function(int)? _sendAction;
  int _pendingLikeCount = 0;
  Duration? _lastLikeSendTime;
  Timer? _flushTask;
  int _generation = 0;
  bool _stageTapEnabled = false;
  DateTime? _lastTapAt;

  List<_LikeEntry> get _visibleEntries => List<_LikeEntry>.unmodifiable(<_LikeEntry>[
        for (final PlayingLikeIcon icon in screenClickIconList) icon.entry,
        for (final PlayingLikeIcon icon in receiveLikeIconList) icon.entry,
        for (final PlayingLikeIcon icon in buttonClickIconList) icon.entry,
      ]);

  void bind(String liveID, {LikeStore? store}) {
    if (liveID.isEmpty) {
      unbind();
      return;
    }
    if (_isDisposed || liveID == _currentLiveID) return;
    resetSender();
    _unbindListener();
    _currentLiveID = liveID;
    final LikeStore boundStore = store ?? _storeFactory(liveID);
    _likeStore = boundStore;
    final LikeListener listener = LikeListener(
      onReceiveLikesMessage: (String eventLiveID, int totalLikesReceived, LiveUserInfo sender) {
        if (eventLiveID == _currentLiveID) {
          handleReceiveLikesMessage(totalLikesReceived);
        }
      },
    );
    _likeListener = listener;
    boundStore.addLikeListener(listener);
    _sendAction = (int count) {
      boundStore.sendLike(count).then((CompletionHandler result) {
        if (!result.isSuccess) {
          debugPrint('[TUILiveKit][LikeAnimationView] sendLike failed liveID=$liveID, count=$count, '
              'code=${result.errorCode}, desc=${result.errorMessage}');
        }
      }, onError: (Object error) {
        debugPrint('[TUILiveKit][LikeAnimationView] sendLike failed liveID=$liveID, count=$count, error=$error');
      });
    };
  }

  void unbind() {
    if (_isDisposed) return;
    resetSender();
    _unbindListener();
    _currentLiveID = null;
    _lastTapAt = null;
    removeAllAnimations();
  }

  void showButtonLike({required Offset origin}) {
    if (_isDisposed) return;
    _showButtonClickAnimator(origin: origin, assetName: _randomDrawable());
    sendLike();
  }

  void enableTouchInteraction() {
    _stageTapEnabled = true;
    _lastTapAt = null;
  }

  void resetStageTap() {
    _lastTapAt = null;
  }

  void handleStageTap({required Offset point}) {
    if (_isDisposed || !_stageTapEnabled) return;
    final DateTime now = DateTime.now();
    final DateTime? last = _lastTapAt;
    _lastTapAt = now;
    final bool isContinuous = last != null && now.difference(last) <= const Duration(milliseconds: 420);
    if (!isContinuous) return;
    showStageLike(point: point);
  }

  void showStageLike({required Offset point}) {
    if (_isDisposed) return;
    final String assetName = _randomDrawable();
    sendLike();
    _showScreenClickAnimator(point: point, assetName: assetName, iconSize: screenClickIconSize);
    _showReceiveLikeAnimator(origin: defaultAuxiliaryOrigin(), assetName: assetName);
  }

  void removeAllAnimations() {
    if (_isDisposed) return;
    _cancelPendingLikePops();
    if (screenClickIconList.isEmpty && receiveLikeIconList.isEmpty && buttonClickIconList.isEmpty) {
      return;
    }
    screenClickIconList.clear();
    receiveLikeIconList.clear();
    buttonClickIconList.clear();
    notifyListeners();
  }

  void removeEntry(int id) {
    bool removed = false;
    for (final List<PlayingLikeIcon> icons in <List<PlayingLikeIcon>>[
      screenClickIconList,
      receiveLikeIconList,
      buttonClickIconList,
    ]) {
      final int index = icons.indexWhere((PlayingLikeIcon icon) => icon.entry.id == id);
      if (index >= 0) {
        icons.removeAt(index);
        removed = true;
      }
    }
    if (removed && !_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    resetSender();
    _unbindListener();
    _isDisposed = true;
    _cancelPendingLikePops();
    screenClickIconList.clear();
    receiveLikeIconList.clear();
    buttonClickIconList.clear();
    super.dispose();
  }

  void _unbindListener() {
    final LikeStore? store = _likeStore;
    final LikeListener? listener = _likeListener;
    if (store != null && listener != null) {
      store.removeLikeListener(listener);
    }
    _likeStore = null;
    _likeListener = null;
  }

  void sendLike() {
    if (_sendAction == null) return;
    _pendingLikeCount++;
    final Duration elapsed = _lastLikeSendTime == null ? _sendInterval : _now() - _lastLikeSendTime!;
    if (elapsed >= _sendInterval) {
      flushLikes();
    } else if (_flushTask == null) {
      final int currentGeneration = _generation;
      _flushTask = Timer(_sendInterval - elapsed, () {
        if (_generation == currentGeneration) flushLikes();
      });
    }
  }

  void flushLikes() {
    _generation++;
    _flushTask?.cancel();
    _flushTask = null;
    if (_pendingLikeCount == 0) return;
    final int count = _pendingLikeCount;
    _pendingLikeCount = 0;
    _lastLikeSendTime = _now();
    _sendAction?.call(count);
  }

  void resetSender() {
    _generation++;
    _flushTask?.cancel();
    _flushTask = null;
    _sendAction = null;
    _pendingLikeCount = 0;
    _lastLikeSendTime = null;
  }

  void handleReceiveLikesMessage(int count) {
    if (_isDisposed || count <= 0) return;
    final int safeCount = count.clamp(1, 6);
    final Offset origin = defaultAuxiliaryOrigin();
    for (int index = 0; index < safeCount; index++) {
      late final Timer timer;
      timer = Timer(Duration(milliseconds: index * 120), () {
        pendingLikePopList.remove(timer);
        if (_isDisposed) return;
        _showReceiveLikeAnimator(origin: origin, assetName: _randomDrawable());
      });
      pendingLikePopList.add(timer);
    }
  }

  Offset defaultAuxiliaryOrigin() {
    const double halfIcon = receiveLikeIconSize * 0.5;
    return Offset(_viewSize.width - 28 - halfIcon, _viewSize.height - 96 - halfIcon);
  }

  void _cancelPendingLikePops() {
    for (final Timer timer in pendingLikePopList) {
      timer.cancel();
    }
    pendingLikePopList.clear();
  }

  void _startAnimator(_LikeEntry entry) {
    final List<PlayingLikeIcon> icons = switch (entry.kind) {
      _LikeIconKind.screenClick => screenClickIconList,
      _LikeIconKind.receiveLike => receiveLikeIconList,
      _LikeIconKind.buttonClick => buttonClickIconList,
    };
    if (icons.length >= maximumIconCount) icons.removeAt(0);
    icons.add(PlayingLikeIcon(entry));
    notifyListeners();
  }

  void _showScreenClickAnimator({required Offset point, required String assetName, required double iconSize}) {
    _startAnimator(
      _LikeEntry.screenClick(id: _nextEntryID++, assetName: assetName, point: point, size: iconSize),
    );
  }

  void _showReceiveLikeAnimator({required Offset origin, required String assetName}) {
    _startAnimator(
      _LikeEntry.receiveLike(
        id: _nextEntryID++,
        assetName: assetName,
        origin: origin.translate(_randomBetween(-8, 8), 0),
        size: receiveLikeIconSize,
        rise: _randomBetween(120, 140),
        offsets: <double>[
          -_randomBetween(4, 6),
          -_randomBetween(1, 3),
          -_randomBetween(5, 7),
          -_randomBetween(3, 5),
        ],
        duration: Duration(milliseconds: _randomBetween(1800, 2050).round()),
      ),
    );
  }

  void _showButtonClickAnimator({required Offset origin, required String assetName}) {
    _startAnimator(
      _LikeEntry.buttonClick(
        id: _nextEntryID++,
        assetName: assetName,
        origin: origin.translate(_randomBetween(-5, 5), 0),
        size: buttonClickIconSize,
        rise: _randomBetween(120, 150),
        offsets: <double>[
          -_randomBetween(4, 6),
          -_randomBetween(1, 3),
          -_randomBetween(5, 7),
          -_randomBetween(3, 5),
        ],
        duration: Duration(milliseconds: _randomBetween(1500, 1700).round()),
      ),
    );
  }

  String _randomDrawable() {
    return likeDrawables[_random.nextInt(likeDrawables.length)];
  }

  double _randomBetween(double lower, double upper) {
    return lower + _random.nextDouble() * (upper - lower);
  }
}

enum _LikeIconKind { screenClick, receiveLike, buttonClick }

class PlayingLikeIcon {
  PlayingLikeIcon(this.entry);

  final _LikeEntry entry;
}

class _LikeEntry {
  _LikeEntry.screenClick({required this.id, required this.assetName, required Offset point, required this.size})
      : kind = _LikeIconKind.screenClick,
        position = point,
        rise = 0,
        offsets = const <double>[],
        duration = LikeAnimationController.screenClickDuration;

  _LikeEntry.receiveLike({
    required this.id,
    required this.assetName,
    required Offset origin,
    required this.size,
    required this.rise,
    required this.offsets,
    required this.duration,
  })  : kind = _LikeIconKind.receiveLike,
        position = origin;

  _LikeEntry.buttonClick({
    required this.id,
    required this.assetName,
    required Offset origin,
    required this.size,
    required this.rise,
    required this.offsets,
    required this.duration,
  })  : kind = _LikeIconKind.buttonClick,
        position = origin;

  final int id;
  final _LikeIconKind kind;
  final String assetName;
  final Offset position;
  final double size;
  final double rise;
  final List<double> offsets;
  final Duration duration;
}

class LikeAnimationView extends StatefulWidget {
  const LikeAnimationView({
    super.key,
    required this.controller,
  });

  final LikeAnimationController controller;

  @override
  State<LikeAnimationView> createState() => _LikeAnimationViewState();
}

class _LikeAnimationViewState extends State<LikeAnimationView> {
  @override
  void didUpdateWidget(covariant LikeAnimationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeAllAnimations();
    }
  }

  @override
  void dispose() {
    widget.controller.unbind();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints constraints) {
      widget.controller._viewSize = constraints.biggest;
      return IgnorePointer(
        child: ClipRect(
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (BuildContext context, Widget? child) {
              return Stack(
                children: <Widget>[
                  for (final _LikeEntry entry in widget.controller._visibleEntries)
                    switch (entry.kind) {
                      _LikeIconKind.screenClick => _MainReactionView(
                          key: ObjectKey(entry),
                          entry: entry,
                          onCompleted: () => widget.controller.removeEntry(entry.id),
                        ),
                      _LikeIconKind.receiveLike => _AuxiliaryReactionView(
                          key: ObjectKey(entry),
                          entry: entry,
                          onCompleted: () => widget.controller.removeEntry(entry.id),
                        ),
                      _LikeIconKind.buttonClick => _ButtonReactionView(
                          key: ObjectKey(entry),
                          entry: entry,
                          onCompleted: () => widget.controller.removeEntry(entry.id),
                        ),
                    },
                ],
              );
            },
          ),
        ),
      );
    });
  }
}

class _MainReactionView extends StatefulWidget {
  const _MainReactionView({super.key, required this.entry, required this.onCompleted});

  final _LikeEntry entry;
  final VoidCallback onCompleted;

  @override
  State<_MainReactionView> createState() => _MainReactionViewState();
}

class _MainReactionViewState extends State<_MainReactionView> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _rotation;
  late final Animation<double> _translationY;
  late final Animation<double> _opacity;

  static const List<double> _weights = <double>[30.303, 21.212, 13.637, 34.848];

  static const List<Curve> _curves = <Curve>[
    Cubic(0.2, 0.82, 0.32, 1),
    Cubic(0.18, 0.72, 0.24, 1),
    Cubic(0.24, 0.76, 0.3, 1),
    Curves.easeOut,
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: LikeAnimationController.screenClickDuration,
      vsync: this,
    );
    _scale = _sequence(<double>[0.04, 1, 1, 1, 1.18]);
    _rotation = _sequence(<double>[-28, -28, 8, -4, -4]);
    _translationY = _sequence(<double>[0, 0, 0, 0, -6]);
    _opacity = _sequence(<double>[1, 1, 1, 1, 0], curved: false);
    _controller.forward().whenComplete(widget.onCompleted);
  }

  Animation<double> _sequence(List<double> values, {bool curved = true}) {
    return TweenSequence<double>(<TweenSequenceItem<double>>[
      for (int index = 0; index < _weights.length; index++)
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: values[index], end: values[index + 1])
              .chain(CurveTween(curve: curved ? _curves[index] : Curves.linear)),
          weight: _weights[index],
        ),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.entry.size;

    return Positioned(
      left: widget.entry.position.dx - size * 0.5,
      top: widget.entry.position.dy - size,
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return Opacity(
            opacity: _opacity.value.clamp(0, 1),
            child: Transform(
              alignment: const Alignment(0, 0.24),
              transform: Matrix4.translationValues(0.0, _translationY.value, 0.0) *
                  Matrix4.rotationZ(_rotation.value * math.pi / 180) *
                  Matrix4.diagonal3Values(_scale.value, _scale.value, 1.0),
              child: child,
            ),
          );
        },
        child: _ReactionImage(assetName: widget.entry.assetName, style: _ReactionShadowStyle.main),
      ),
    );
  }
}

class _AuxiliaryReactionView extends StatefulWidget {
  const _AuxiliaryReactionView({super.key, required this.entry, required this.onCompleted});

  final _LikeEntry entry;
  final VoidCallback onCompleted;

  @override
  State<_AuxiliaryReactionView> createState() => _AuxiliaryReactionViewState();
}

class _AuxiliaryReactionViewState extends State<_AuxiliaryReactionView> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _translation;
  late final Animation<double> _opacity;

  static const List<double> _weights = <double>[34, 32, 12, 22];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.entry.duration, vsync: this);
    final double rise = widget.entry.rise;
    final List<double> offsets = widget.entry.offsets;
    final List<Offset> values = <Offset>[
      Offset.zero,
      Offset(offsets[0], -rise * 0.34),
      Offset(offsets[1], -rise * 0.66),
      Offset(offsets[2], -rise * 0.78),
      Offset(offsets[3], -rise),
    ];
    _translation = TweenSequence<Offset>(<TweenSequenceItem<Offset>>[
      for (int index = 0; index < _weights.length; index++)
        TweenSequenceItem<Offset>(
          tween: Tween<Offset>(begin: values[index], end: values[index + 1]),
          weight: _weights[index],
        ),
    ]).animate(_controller);
    _opacity = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(tween: ConstantTween<double>(0.38), weight: 78),
      TweenSequenceItem<double>(tween: Tween<double>(begin: 0.38, end: 0), weight: 22),
    ]).animate(_controller);
    _controller.forward().whenComplete(widget.onCompleted);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.entry.size;

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Positioned(
          left: widget.entry.position.dx - size * 0.5 + _translation.value.dx,
          top: widget.entry.position.dy - size * 0.5 + _translation.value.dy,
          width: size,
          height: size,
          child: Opacity(opacity: _opacity.value.clamp(0, 1), child: child),
        );
      },
      child: _ReactionImage(assetName: widget.entry.assetName, style: _ReactionShadowStyle.auxiliary),
    );
  }
}

class _ButtonReactionView extends StatefulWidget {
  const _ButtonReactionView({super.key, required this.entry, required this.onCompleted});

  final _LikeEntry entry;
  final VoidCallback onCompleted;

  @override
  State<_ButtonReactionView> createState() => _ButtonReactionViewState();
}

class _ButtonReactionViewState extends State<_ButtonReactionView> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _translation;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  static const List<double> _weights = <double>[12.5, 29.75, 28, 10.5, 19.25];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.entry.duration, vsync: this);
    final double rise = widget.entry.rise;
    final List<double> offsets = widget.entry.offsets;
    final List<Offset> translations = <Offset>[
      Offset.zero,
      const Offset(0, -70),
      Offset(offsets[0], -(70 + rise * 0.34)),
      Offset(offsets[1], -(70 + rise * 0.66)),
      Offset(offsets[2], -(70 + rise * 0.78)),
      Offset(offsets[3], -(70 + rise)),
    ];
    _translation = TweenSequence<Offset>(<TweenSequenceItem<Offset>>[
      TweenSequenceItem<Offset>(
        tween: Tween<Offset>(begin: translations[0], end: translations[1])
            .chain(CurveTween(curve: const Cubic(0.16, 0.78, 0.24, 1))),
        weight: _weights[0],
      ),
      for (int index = 1; index < _weights.length; index++)
        TweenSequenceItem<Offset>(
          tween: Tween<Offset>(begin: translations[index], end: translations[index + 1]),
          weight: _weights[index],
        ),
    ]).animate(_controller);
    _scale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.2, end: 1).chain(CurveTween(curve: const Cubic(0.16, 0.78, 0.24, 1))),
        weight: _weights[0],
      ),
      for (int index = 1; index < _weights.length; index++)
        TweenSequenceItem<double>(
          tween: ConstantTween<double>(1),
          weight: _weights[index],
        ),
    ]).animate(_controller);
    final List<double> opacities = <double>[1, 1, 0.66, 0.34, 0.22, 0];
    _opacity = TweenSequence<double>(<TweenSequenceItem<double>>[
      for (int index = 0; index < _weights.length; index++)
        TweenSequenceItem<double>(
          tween: Tween<double>(begin: opacities[index], end: opacities[index + 1]),
          weight: _weights[index],
        ),
    ]).animate(_controller);
    _controller.forward().whenComplete(widget.onCompleted);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.entry.size;

    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Positioned(
          left: widget.entry.position.dx - size * 0.5 + _translation.value.dx,
          top: widget.entry.position.dy - size * 0.5 + _translation.value.dy,
          width: size,
          height: size,
          child: Opacity(
            opacity: _opacity.value.clamp(0, 1),
            child: Transform.scale(scale: _scale.value, child: child),
          ),
        );
      },
      child: _ReactionImage(assetName: widget.entry.assetName, style: _ReactionShadowStyle.button),
    );
  }
}

enum _ReactionShadowStyle { main, auxiliary, button }

class _ReactionImage extends StatelessWidget {
  const _ReactionImage({required this.assetName, required this.style});

  final String assetName;
  final _ReactionShadowStyle style;

  double get _shadowOpacity {
    switch (style) {
      case _ReactionShadowStyle.main:
        return 0.3;
      case _ReactionShadowStyle.auxiliary:
        return 0.24;
      case _ReactionShadowStyle.button:
        return 0.28;
    }
  }

  Offset get _shadowOffset {
    switch (style) {
      case _ReactionShadowStyle.main:
        return const Offset(0, 5);
      case _ReactionShadowStyle.auxiliary:
      case _ReactionShadowStyle.button:
        return const Offset(0, 3);
    }
  }

  double get _shadowRadius {
    switch (style) {
      case _ReactionShadowStyle.main:
        return 7;
      case _ReactionShadowStyle.auxiliary:
      case _ReactionShadowStyle.button:
        return 5;
    }
  }

  @override
  Widget build(BuildContext context) {
    // UIKit 无 shadowPath 时阴影沿图片 alpha 轮廓；用染色、平移、模糊
    // 保持透明边界，代价是额外的离屏合成，不能替换为矩形 BoxShadow。
    final double sigma = Shadow.convertRadiusToSigma(_shadowRadius);

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: <Widget>[
        Transform.translate(
          offset: _shadowOffset,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Opacity(
              opacity: _shadowOpacity,
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(Color(0xFF000000), BlendMode.srcIn),
                child: _buildImage(),
              ),
            ),
          ),
        ),
        _buildImage(),
      ],
    );
  }

  Widget _buildImage() {
    return Image(
      image: LiveKitResources.image(assetName),
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
  }
}
