library;

import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../confirm/voice_lounge_confirmation.dart';
import '../../settings/topic/voice_lounge_topic_panel.dart';
import '../../settings/voice_lounge_settings.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import 'voice_lounge_seat_store.dart';
import 'voice_lounge_seat_tap_handler.dart';
import 'voice_lounge_seat_view.dart';

class VoiceLoungeSeatArea extends StatefulWidget {
  const VoiceLoungeSeatArea(
      {super.key, this.store, this.tapHandler, this.onSeatTap, this.onSendGift, this.caption, this.columnMaxHeight});

  final VoiceLoungeSeatStore? store;
  final VoiceLoungeSeatTapHandler? tapHandler;
  final void Function(SeatInfo seat, bool isMine)? onSeatTap;
  final void Function(String userID, String nickname)? onSendGift;
  final Widget? caption;
  final double? columnMaxHeight;

  @override
  State<VoiceLoungeSeatArea> createState() => _VoiceLoungeSeatAreaState();
}

class _VoiceLoungeSeatAreaState extends State<VoiceLoungeSeatArea> {
  VoiceLoungeSeatStore? _store;
  VoiceLoungeSeatTapHandler? _tapHandler;
  bool _ownsStore = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindStore();
  }

  @override
  void didUpdateWidget(covariant VoiceLoungeSeatArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.store, oldWidget.store) || !identical(widget.tapHandler, oldWidget.tapHandler)) {
      _bindStore();
    }
  }

  void _bindStore() {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (_store == null ||
        !identical(_store!.session, session) ||
        (widget.store != null && !identical(widget.store, _store))) {
      _releaseStore();
      _ownsStore = widget.store == null;
      _store = widget.store ?? VoiceLoungeSeatStore(session: session);
    }
    _tapHandler = widget.tapHandler ??
        VoiceLoungeSeatTapHandler(
            store: _store!,
            onSendGift: (userID, nickname) {
              if (widget.onSendGift != null) {
                widget.onSendGift!(userID, nickname);
              } else {
                final VoiceLoungeSeat? seat = _store?.seatForUser(userID);
                if (seat != null) widget.onSeatTap?.call(seat.sdkSeat, false);
              }
            });
  }

  void _releaseStore() {
    if (_ownsStore) _store?.dispose();
    _ownsStore = false;
    _store = null;
    _tapHandler = null;
  }

  @override
  void dispose() {
    _releaseStore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSeatStore? store = _store;
    if (store == null) return const SizedBox.shrink();
    return ListenableBuilder(listenable: store, builder: (context, _) => _buildSeats(context, store));
  }

  Widget _buildSeats(BuildContext context, VoiceLoungeSeatStore store) {
    final VoiceLoungeSession session = store.session;
    return VoiceLoungeSeatLayoutView(
      layout: session.config.seatLayout,
      columnMaxHeight: widget.columnMaxHeight,
      duoConnection: session.config.seatLayout == VoiceLoungeSeatLayout.duo ? const _DuoConnection() : null,
      welcome: GestureDetector(
        onTap: session.isHost && store.canInteract
            ? () =>
                unawaited(showVoiceLoungeSheet<void>(context: context, builder: (_) => const VoiceLoungeTopicPanel()))
            : null,
        child: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: const Color(0x12FFFFFF), borderRadius: BorderRadius.circular(14)),
          child: Text(
              session.config.topic.isEmpty
                  ? vl('tuilivekit.voicelounge.living.welcome')
                  : vlFormat('tuilivekit.voicelounge.living.welcome_topic', <String>[session.config.topic]),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.1)),
        ),
      ),
      seatBuilder: (index, size) {
        final VoiceLoungeSeat? seat = store.seatAt(index);
        if (seat == null) return const SizedBox.shrink();
        return KeyedSubtree(
          key: ValueKey<String>('voice_lounge_seat_$index'),
          child: VoiceLoungeSeatView(
            seat: seat.sdkSeat,
            isSpeaking: seat.isSpeaking,
            isMuted: seat.isMuted,
            isMine: seat.userID == session.selfUserID,
            avatarSize: size,
            isHost: seat.role == VoiceLoungeSeatRole.host,
            isCohost: seat.role == VoiceLoungeSeatRole.cohost,
            isAdmin: seat.isAdmin,
            accentColor: VoiceLoungeTheme(session.config.skin).mid,
            isDuo: session.config.seatLayout == VoiceLoungeSeatLayout.duo,
            emptyLabel: vl(session.isHost ? 'tuilivekit.voicelounge.seat.invite' : 'tuilivekit.voicelounge.seat.join'),
            onTap: !store.canInteract || (session.isHost && index == 0)
                ? null
                : () => unawaited(_tapHandler!.handleTap(context, index)),
          ),
        );
      },
    );
  }
}

class VoiceLoungeSeatLayoutView extends StatelessWidget {
  const VoiceLoungeSeatLayoutView(
      {super.key,
      required this.layout,
      required this.seatBuilder,
      this.welcome,
      this.duoConnection,
      this.caption,
      this.prepare = false,
      this.columnMaxHeight});

  final VoiceLoungeSeatLayout layout;
  final Widget Function(int index, double avatarSize) seatBuilder;
  final Widget? welcome;
  final Widget? duoConnection;
  final Widget? caption;
  final bool prepare;
  final double? columnMaxHeight;

  static double livingHeight(VoiceLoungeSeatLayout layout) => switch (layout) {
        VoiceLoungeSeatLayout.oneV8x => 576,
        VoiceLoungeSeatLayout.duo => 144,
        _ => 388,
      };

  static double barrageTopOffset(VoiceLoungeSeatLayout layout) =>
      layout == VoiceLoungeSeatLayout.oneV8x ? 200 : livingHeight(layout);

  Widget _grid(int startIndex) => Column(children: <Widget>[
        for (int row = 0; row < 2; row++) ...<Widget>[
          if (row > 0) const SizedBox(height: 10),
          Row(children: <Widget>[
            for (int column = 0; column < 4; column++)
              Expanded(child: SizedBox(height: 88, child: seatBuilder(startIndex + row * 4 + column, 52))),
          ]),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case VoiceLoungeSeatLayout.duo:
        return SizedBox(
          height: 144,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(clipBehavior: Clip.none, children: <Widget>[
              Positioned(top: -4, left: 0, right: 0, height: 160, child: IgnorePointer(child: duoConnection)),
              Positioned(
                  top: 36, left: constraints.maxWidth / 2 - 158, width: 96, height: 108, child: seatBuilder(0, 72)),
              Positioned(
                  top: 36, left: constraints.maxWidth / 2 + 62, width: 96, height: 108, child: seatBuilder(1, 72)),
            ]),
          ),
        );
      case VoiceLoungeSeatLayout.oneV8x:
        return LayoutBuilder(builder: (context, constraints) {
          final double bound = math.min(columnMaxHeight?.isFinite == true ? columnMaxHeight! : double.infinity,
              constraints.hasBoundedHeight ? constraints.maxHeight : double.infinity);
          const double cellHeight = 72;
          const double fullHeight = cellHeight * 8;
          final double height = bound.isFinite ? math.max(0, math.min(bound, fullHeight)) : fullHeight;
          return SizedBox(
            height: height,
            child: Stack(clipBehavior: Clip.none, children: <Widget>[
              Positioned(
                left: 0,
                right: 60,
                top: 100,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: 104, height: 100, child: seatBuilder(0, 64)),
                ),
              ),
              Positioned(
                top: 0,
                right: -4,
                width: 64,
                bottom: 0,
                child: ClipRect(
                    key: const ValueKey<String>('voice_lounge_seat_column'),
                    child: SingleChildScrollView(
                      physics: height + 0.5 < fullHeight
                          ? const ClampingScrollPhysics()
                          : const NeverScrollableScrollPhysics(),
                      child: Column(children: <Widget>[
                        for (int index = 1; index < 9; index++)
                          SizedBox(height: cellHeight, child: seatBuilder(index, 40)),
                      ]),
                    )),
              ),
            ]),
          );
        });
      case VoiceLoungeSeatLayout.oneV8:
      case VoiceLoungeSeatLayout.twoV8:
        return Column(children: <Widget>[
          SizedBox(
            height: 146,
            child: layout == VoiceLoungeSeatLayout.oneV8
                ? Center(child: SizedBox(width: 80, height: 100, child: seatBuilder(0, 64)))
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(children: <Widget>[
                      SizedBox(width: 80, height: 100, child: seatBuilder(0, 64)),
                      const Spacer(),
                      SizedBox(width: 80, height: 100, child: seatBuilder(1, 64)),
                    ]),
                  ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(constraints: const BoxConstraints(minHeight: 30), child: welcome ?? const SizedBox.shrink()),
          const SizedBox(height: 14),
          _grid(layout == VoiceLoungeSeatLayout.oneV8 ? 1 : 2),
        ]);
    }
  }
}

class _DuoConnection extends StatefulWidget {
  const _DuoConnection();

  @override
  State<_DuoConnection> createState() => _DuoConnectionState();
}

class _DuoConnectionState extends State<_DuoConnection> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _animation = AnimationController(
      vsync: this,
      duration: Duration(
          microseconds: (_DuoLinePainter.pathFor(const Size(128, 160)).computeMetrics().first.length /
                  120 *
                  Duration.microsecondsPerSecond)
              .round()));
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _appActive =
        state != AppLifecycleState.paused && state != AppLifecycleState.hidden && state != AppLifecycleState.detached;
    WidgetsBinding.instance.addObserver(this);
  }

  void _updateAnimation() {
    if (_appActive && TickerMode.of(context) && !MediaQuery.disableAnimationsOf(context)) {
      if (!_animation.isAnimating) _animation.repeat();
    } else {
      _animation.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    _updateAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _animation, builder: (context, child) => CustomPaint(painter: _DuoLinePainter(_animation.value)));
}

class _DuoLinePainter extends CustomPainter {
  const _DuoLinePainter(this.phase);

  final double phase;

  static Path pathFor(Size size) {
    final Path path = Path();
    const List<Offset> vertices = <Offset>[
      Offset(0, 0),
      Offset(0.15, 0),
      Offset(0.18, -0.15),
      Offset(0.22, 0),
      Offset(0.30, 0),
      Offset(0.315, 0.14),
      Offset(0.389, -1),
      Offset(0.438, 0.72),
      Offset(0.475, 0),
      Offset(0.61, 0),
      Offset(0.655, -0.19),
      Offset(0.70, 0),
      Offset(0.855, -0.22),
      Offset(0.89, 0),
      Offset(1, 0),
    ];
    for (int index = 0; index < vertices.length; index++) {
      final Offset point =
          Offset(size.width / 2 - 64 + vertices[index].dx * 128, size.height / 2 + vertices[index].dy * 24);
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = pathFor(size);
    final metric = path.computeMetrics().first;
    final double total = metric.length;
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..color = const Color(0x80CCA1F2);
    canvas.drawPath(path, paint);
    paint.strokeCap = StrokeCap.round;
    paint.strokeJoin = StrokeJoin.round;
    final double head = phase * total;
    final double piece = total * 0.3 / 24;
    for (int index = 0; index < 24; index++) {
      final double start = (head - piece * (24 - index) + total) % total;
      final double end = start + piece;
      final double alpha = math.min(1, (index + 1) / (24 * 0.4));
      final Color color =
          Color.lerp(const Color(0xFFFF86D3), const Color(0xFFA98BFF), ((start + piece / 2) % total) / total)!;
      final Path trail = metric.extractPath(start, math.min(end, total));
      if (end > total) {
        trail.addPath(metric.extractPath(0, end - total), Offset.zero);
      }
      for (final (double, double) glow in const <(double, double)>[(6, 0.10), (4.2, 0.20), (2.8, 0.45), (2, 1)]) {
        paint.strokeWidth = glow.$1;
        paint.color = color.withAlpha((alpha * glow.$2 * 255).round());
        canvas.drawPath(trail, paint);
      }
      paint.strokeWidth = 0.9;
      paint.color = Color.lerp(color, Colors.white, 0.5)!.withAlpha((alpha * 255).round());
      canvas.drawPath(trail, paint);
    }
  }

  @override
  bool shouldRepaint(_DuoLinePainter oldDelegate) => oldDelegate.phase != phase;
}
