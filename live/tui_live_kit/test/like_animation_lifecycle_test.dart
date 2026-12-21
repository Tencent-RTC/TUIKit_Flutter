import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tencent_live_uikit/src/common/like/like_animation_view.dart';
import 'package:tencent_live_uikit/src/common/theme/live_seat.dart';

void main() {
  _testSeatWaveLifecycle();
  _testLikeSending();
  testWidgets('replacement controller starts its own animation timeline', (tester) async {
    final first = LikeAnimationController();
    final second = LikeAnimationController();
    Widget view(LikeAnimationController controller) => MaterialApp(home: LikeAnimationView(controller: controller));
    await tester.pumpWidget(view(first));
    first.showStageLike(point: const Offset(80, 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    second.showStageLike(point: const Offset(80, 100));
    await tester.pumpWidget(view(second));
    await tester.pump(const Duration(milliseconds: 180));
    final mainImage =
        find.byWidgetPredicate((widget) => widget is Positioned && widget.width == 40 && widget.height == 40);
    expect(mainImage, findsWidgets);
    await tester.pump(const Duration(milliseconds: 500));
    expect(mainImage, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    first.dispose();
    second.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('remount does not resume reactions queued before removal', (tester) async {
    final controller = LikeAnimationController();
    Widget view() => MaterialApp(home: LikeAnimationView(controller: controller));
    await tester.pumpWidget(view());
    controller.handleReceiveLikesMessage(6);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Image), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });

  testWidgets('unbind cancels the previous pending burst and rebind starts a new one', (tester) async {
    final controller = LikeAnimationController(storeFactory: (String liveID) => _FakeLikeStore(liveID));
    Widget view() => MaterialApp(home: LikeAnimationView(controller: controller));
    await tester.pumpWidget(view());
    controller.bind('room-a');
    controller.handleReceiveLikesMessage(6);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Image), findsWidgets);
    controller.unbind();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(Image), findsNothing);
    controller.bind('room-b');
    controller.handleReceiveLikesMessage(1);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Image), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Clearing likes cancels delayed reactions before and during burst', (tester) async {
    final controller = LikeAnimationController();
    await tester.pumpWidget(MaterialApp(home: LikeAnimationView(controller: controller)));
    controller.handleReceiveLikesMessage(6);
    controller.removeAllAnimations();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Image), findsNothing);
    controller.handleReceiveLikesMessage(6);
    await tester.pump(const Duration(milliseconds: 1));
    expect(find.byType(Image), findsWidgets);
    controller.removeAllAnimations();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Image), findsNothing);
    controller.showStageLike(point: const Offset(100, 100));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    expect(tester.takeException(), isNull);
  });
}

class _ScheduledTimer implements Timer {
  _ScheduledTimer(this.deadline, this.callback);
  final Duration deadline;
  final void Function() callback;
  @override
  bool isActive = true;
  @override
  int tick = 0;
  @override
  void cancel() => isActive = false;

  // A platform callback may already be queued when cancellation happens.
  void deliver() {
    isActive = false;
    tick++;
    callback();
  }
}

class _Clock {
  Duration now = Duration.zero;
  final timers = <_ScheduledTimer>[];
  final stores = <String, _FakeLikeStore>{};
  LikeAnimationController controller() => LikeAnimationController(
        now: () => now,
        storeFactory: (String liveID) => stores.putIfAbsent(liveID, () => _FakeLikeStore(liveID)),
      );
  void run(void Function() body) =>
      runZoned(body, zoneSpecification: ZoneSpecification(createTimer: (self, parent, zone, delay, callback) {
        final timer = _ScheduledTimer(now + delay, callback);
        timers.add(timer);
        return timer;
      }));
}

class _FakeLikeState extends LikeState {
  @override
  ValueListenable<int> get totalLikeCount => _totalLikeCount;
  final ValueNotifier<int> _totalLikeCount = ValueNotifier<int>(0);
}

class _FakeLikeStore extends LikeStore {
  _FakeLikeStore(this.liveID);

  final String liveID;
  final List<int> sent = <int>[];
  final Set<LikeListener> listeners = <LikeListener>{};
  final LikeState _state = _FakeLikeState();

  @override
  LikeState get likeState => _state;

  @override
  Future<CompletionHandler> sendLike(int count) async {
    sent.add(count);
    return CompletionHandler();
  }

  @override
  void addLikeListener(LikeListener listener) {
    listeners.add(listener);
  }

  @override
  void removeLikeListener(LikeListener listener) {
    listeners.remove(listener);
  }
}

void _testLikeSending() {
  test('first send is immediate; bursts share the original six-second deadline', () {
    final clock = _Clock();
    clock.run(() {
      final controller = clock.controller()..bind('room-a');
      final sent = clock.stores['room-a']!.sent;
      controller.sendLike();
      expect(sent, [1]);
      clock.now = const Duration(seconds: 1);
      controller.sendLike();
      clock.now = const Duration(seconds: 5);
      controller.sendLike();
      expect(clock.timers, hasLength(1));
      expect(clock.timers.single.deadline, const Duration(seconds: 6));
      clock.now = const Duration(seconds: 6);
      clock.timers.single.deliver();
      expect(sent, [1, 2]);
      controller.unbind();
      controller.dispose();
    });
  });

  test('exact boundary sends immediately and invalidates a queued timer in the same activation', () {
    final clock = _Clock();
    clock.run(() {
      final controller = clock.controller()..bind('room-a');
      final sent = clock.stores['room-a']!.sent;
      controller.sendLike();
      clock.now = const Duration(seconds: 1);
      controller.sendLike();
      final queued = clock.timers.single;
      clock.now = const Duration(seconds: 6);
      controller.sendLike();
      expect(sent, [1, 2]);
      controller.sendLike();
      queued.deliver();
      expect(sent, [1, 2]);
      expect(clock.timers.last.deadline, const Duration(seconds: 12));
      clock.now = const Duration(seconds: 12);
      clock.timers.last.deliver();
      expect(sent, [1, 2, 1]);
      controller.unbind();
      controller.dispose();
    });
  });

  test('switching rooms discards the window remainder and removes the old listener', () {
    final clock = _Clock();
    clock.run(() {
      final controller = clock.controller()..bind('room-a');
      final oldRoom = clock.stores['room-a']!;
      controller.sendLike();
      clock.now = const Duration(seconds: 1);
      controller.sendLike();
      controller.bind('room-b');
      final newRoom = clock.stores['room-b']!;
      expect(oldRoom.listeners, isEmpty);
      expect(newRoom.listeners, hasLength(1));
      controller.sendLike();
      controller.sendLike();
      clock.now = const Duration(seconds: 7);
      for (final timer in clock.timers) {
        timer.deliver();
      }
      expect(oldRoom.sent, [1]);
      expect(newRoom.sent, [1, 1]);
      controller.unbind();
      controller.dispose();
    });
  });

  test('unbind discards pending likes and stale callbacks cannot affect rebinding', () {
    final clock = _Clock();
    clock.run(() {
      final controller = clock.controller()..bind('room-a');
      final sent = clock.stores['room-a']!.sent;
      controller.sendLike();
      clock.now = const Duration(seconds: 1);
      controller.sendLike();
      final oldTask = clock.timers.single;
      controller.unbind();
      controller.bind('room-a');
      controller.sendLike();
      controller.sendLike();
      oldTask.deliver();
      expect(sent, [1, 1]);
      clock.now = const Duration(seconds: 7);
      clock.timers.last.deliver();
      expect(sent, [1, 1, 1]);
      controller.unbind();
      controller.dispose();
    });
  });

  test('Pusher and Player instances have independent counts and windows', () {
    final clock = _Clock();
    clock.run(() {
      final host = clock.controller()..bind('room-a');
      final viewer = clock.controller()..bind('room-b');
      host.sendLike();
      clock.now = const Duration(seconds: 1);
      host.sendLike();
      clock.now = const Duration(seconds: 2);
      viewer.sendLike();
      viewer.sendLike();
      expect(clock.timers.map((timer) => timer.deadline), [const Duration(seconds: 6), const Duration(seconds: 8)]);
      host.unbind();
      viewer.unbind();
      expect(clock.stores['room-a']!.sent, [1]);
      expect(clock.stores['room-b']!.sent, [1]);
      host.dispose();
      viewer.dispose();
    });
  });
}

void _testSeatWaveLifecycle() {
  Widget seat({required int volume, bool mic = true, bool reduce = false, bool empty = false, bool video = false}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Center(
            child: SizedBox(
              width: 130,
              height: 120,
              child: LiveSeat(
                emptyTitle: 'invite',
                isEmpty: empty,
                showsNoVideo: !video,
                microphoneOn: mic,
                volume: volume,
              ),
            ),
          ),
        ),
      );
  Finder rings() => find.byWidgetPredicate((widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
      (widget.decoration as BoxDecoration).border != null);

  testWidgets('seat waves are absent at initial silence and while muted with stale volume', (tester) async {
    await tester.pumpWidget(seat(volume: 0));
    expect(rings(), findsNothing);
    await tester.pumpWidget(seat(volume: 50, mic: false));
    expect(rings(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('seat initially speaking mounts then clears waves on zero and mute', (tester) async {
    await tester.pumpWidget(seat(volume: 50));
    expect(tester.takeException(), isNull);
    expect(rings(), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(seat(volume: 0));
    expect(rings(), findsNothing);
    await tester.pumpWidget(seat(volume: 50));
    expect(rings(), findsNWidgets(2));
    await tester.pumpWidget(seat(volume: 50, mic: false));
    expect(rings(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('seat waves follow reduced motion changes without leaving a static mute border', (tester) async {
    await tester.pumpWidget(seat(volume: 50));
    expect(rings(), findsNWidgets(2));
    await tester.pumpWidget(seat(volume: 50, reduce: true));
    expect(rings(), findsOneWidget);
    await tester.pumpWidget(seat(volume: 50, reduce: true, mic: false));
    expect(rings(), findsNothing);
    await tester.pumpWidget(seat(volume: 50));
    expect(rings(), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('seat clearing and camera activation remove waves and silent reuse has no border', (tester) async {
    await tester.pumpWidget(seat(volume: 50));
    expect(rings(), findsNWidgets(2));
    await tester.pumpWidget(seat(volume: 50, empty: true));
    expect(rings(), findsNothing);
    await tester.pumpWidget(seat(volume: 50, video: true));
    expect(rings(), findsNothing);
    await tester.pumpWidget(seat(volume: 0));
    expect(rings(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
