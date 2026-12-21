import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:svgaplayer_flutter/svgaplayer_flutter.dart';
import 'package:tencent_live_uikit/src/common/gift/display/gift_display_view.dart';
import 'package:tencent_live_uikit/src/common/gift/display/playback/gift_resource_loader.dart';
import 'package:tencent_live_uikit/src/common/gift/display/gift_animation_view.dart';
import 'package:tencent_live_uikit/src/common/gift/display/playback/gift_player.dart';

class GiftSDK implements GiftStore {
  final listeners = <GiftListener>[];

  @override
  void addGiftListener(GiftListener listener) => listeners.add(listener);

  @override
  void removeGiftListener(GiftListener listener) => listeners.remove(listener);

  @override
  void setLanguage(String language) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _EffectProbe extends GiftAnimationController {
  final enqueued = <String>[];

  @override
  void enqueue(String resourceURL) => enqueued.add(resourceURL);
}

class _OverlayLoader extends GiftResourceLoader {
  int loads = 0;

  @override
  Future<String> load(String resourceURL) async {
    loads++;
    return '/overlay.svga';
  }
}

GiftDisplayItem _localGift(int count, {String senderID = 'u', String resourceURL = 'https://example.com/rose.svga'}) =>
    GiftDisplayItem(
      giftID: 'g',
      name: 'Rose',
      iconURL: '',
      resourceURL: resourceURL,
      coins: 1,
      count: count,
      senderID: senderID,
      senderName: 'Sender',
      senderAvatarURL: '',
    );

void _receive(GiftSDK sdk, int count, {String senderID = 'u', String room = 'r', GiftListener? listener}) {
  // ignore: deprecated_member_use
  (listener ?? sdk.listeners.single).onReceiveGift!(
    room,
    Gift(giftID: 'g', name: 'Rose', resourceURL: 'https://example.com/rose.svga'),
    count,
    LiveUserInfo(userID: senderID),
  );
}

Future<void> _mount(WidgetTester tester, GiftDisplayController controller) =>
    tester.pumpWidget(MaterialApp(home: GiftDisplayView(controller: controller)));

Future<void> _dispose(WidgetTester tester, GiftDisplayController controller) async {
  await tester.pumpWidget(const SizedBox());
  controller.dispose();
  expect(tester.takeException(), isNull);
}

void main() {
  tearDown(() => GiftDisplayConfig.isLandscapeGiftAnimationEnabled = false);

  testWidgets('disabled landscape suppresses effects and portrait accepts only new gifts', (tester) async {
    final sdk = GiftSDK();
    final effects = _EffectProbe();
    final controller = GiftDisplayController(liveID: 'r', giftStore: sdk, animationController: effects);
    controller.setLandscapeMode(true);
    await _mount(tester, controller);
    expect(sdk.listeners, isEmpty);
    controller.show(_localGift(1, resourceURL: 'https://example.com/rose.mp4'));
    expect(effects.enqueued, isEmpty);
    controller.setLandscapeMode(false);
    expect(sdk.listeners, hasLength(1));
    controller.show(_localGift(1));
    controller.show(_localGift(1, resourceURL: ''));
    expect(effects.enqueued, ['https://example.com/rose.svga']);
    await _dispose(tester, controller);
  });

  testWidgets('landscape configuration gates svga or mp4 without replay', (tester) async {
    GiftDisplayConfig.isLandscapeGiftAnimationEnabled = true;
    final sdk = GiftSDK();
    final effects = _EffectProbe();
    final controller = GiftDisplayController(liveID: 'r', giftStore: sdk, animationController: effects);
    controller.setLandscapeMode(true);
    await _mount(tester, controller);
    controller.show(_localGift(1));
    controller.show(_localGift(1, resourceURL: 'https://example.com/rose.mp4'));
    expect(effects.enqueued, ['https://example.com/rose.svga', 'https://example.com/rose.mp4']);
    final listener = sdk.listeners.single;
    GiftDisplayConfig.isLandscapeGiftAnimationEnabled = false;
    expect(sdk.listeners, isEmpty);
    _receive(sdk, 1, listener: listener);
    expect(effects.enqueued.length, 2);
    GiftDisplayConfig.isLandscapeGiftAnimationEnabled = true;
    expect(sdk.listeners, hasLength(1));
    expect(effects.enqueued.length, 2);
    _receive(sdk, 1);
    expect(effects.enqueued.length, 3);
    await _dispose(tester, controller);
  });

  testWidgets('entering disabled landscape stops the current gift and clears queued effects', (tester) async {
    final loader = _OverlayLoader();
    final player = GiftPlayer(
      loader: loader,
      decodeSVGA: (_) async => MovieEntity(
        params: MovieParams(viewBoxWidth: 100, viewBoxHeight: 200, fps: 30, frames: 60),
      ),
    );
    final controller = GiftDisplayController(liveID: '', animationController: GiftAnimationController(player: player));
    await _mount(tester, controller);
    controller.show(_localGift(1));
    controller.show(_localGift(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(player.currentLocalPath, '/overlay.svga');
    final loads = loader.loads;
    controller.setLandscapeMode(true);
    await tester.pump();
    expect(player.currentLocalPath, isNull);
    expect(find.byType(SVGAImage), findsNothing);
    GiftDisplayConfig.isLandscapeGiftAnimationEnabled = true;
    await tester.pump();
    expect(player.currentLocalPath, isNull);
    expect(loader.loads, loads);
    controller.show(_localGift(1));
    await tester.pump();
    await tester.pump();
    expect(player.currentLocalPath, '/overlay.svga');
    await _dispose(tester, controller);
  });

  testWidgets('mounting in any background state drops gifts until resume', (tester) async {
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    for (final lifecycle in [
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      final sdk = GiftSDK();
      final effects = _EffectProbe();
      final controller = GiftDisplayController(liveID: 'r', giftStore: sdk, animationController: effects);
      await _mount(tester, controller);
      tester.binding.scheduleForcedFrame();
      await tester.pump();
      expect(sdk.listeners, isEmpty);
      expect(effects.enqueued, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final listener = sdk.listeners.single;
      _receive(sdk, 1);
      expect(effects.enqueued.length, 1);
      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      expect(sdk.listeners, isEmpty);
      _receive(sdk, 1, listener: listener);
      expect(effects.enqueued.length, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _dispose(tester, controller);
    }
  });

  testWidgets('subscription follows overlay mounting and drops late events', (tester) async {
    final sdk = GiftSDK();
    final effects = _EffectProbe();
    final controller = GiftDisplayController(liveID: 'r', giftStore: sdk, animationController: effects);
    expect(sdk.listeners, isEmpty);
    await _mount(tester, controller);
    final listener = sdk.listeners.single;
    _receive(sdk, 1);
    expect(effects.enqueued.length, 1);
    controller.setSuspended(true);
    expect(sdk.listeners, isEmpty);
    _receive(sdk, 5, listener: listener);
    expect(effects.enqueued.length, 1);
    await tester.pumpWidget(const SizedBox());
    expect(sdk.listeners, isEmpty);
    // ignore: deprecated_member_use
    listener.onReceiveGift!('r', Gift(giftID: 'g', resourceURL: 'r'), 3, LiveUserInfo(userID: 'u'));
    expect(effects.enqueued.length, 1);
    controller.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('video and voice scenes each consume only their selected gift event', (tester) async {
    final videoSDK = GiftSDK();
    final videoEffects = _EffectProbe();
    final video = GiftDisplayController(liveID: 'r', giftStore: videoSDK, animationController: videoEffects);
    await _mount(tester, video);
    final gift = Gift(giftID: 'g', name: 'Rose', resourceURL: 'advanced');
    final sender = LiveUserInfo(userID: 'sender');
    final receiver = LiveUserInfo(userID: 'guest');
    videoSDK.listeners.single.onReceiveGiftWithReceiver!('r', gift, 1, sender, receiver);
    expect(videoEffects.enqueued, isEmpty);
    // ignore: deprecated_member_use
    videoSDK.listeners.single.onReceiveGift!('r', gift, 1, sender);
    expect(videoEffects.enqueued, ['advanced']);
    await _dispose(tester, video);

    final voiceSDK = GiftSDK();
    final voiceEffects = _EffectProbe();
    final voice = GiftDisplayController(
      liveID: 'r',
      giftStore: voiceSDK,
      animationController: voiceEffects,
      usesGiftReceiverEvents: true,
    )..hostUserID = 'host';
    await _mount(tester, voice);
    // ignore: deprecated_member_use
    voiceSDK.listeners.single.onReceiveGift!('r', gift, 1, sender);
    expect(voiceEffects.enqueued, isEmpty);
    voiceSDK.listeners.single.onReceiveGiftWithReceiver!('r', gift, 1, sender, receiver);
    expect(voiceEffects.enqueued, ['advanced']);
    await _dispose(tester, voice);
  });

  testWidgets('gift name filtering applies before creating an advanced player', (tester) async {
    final controller = GiftDisplayController(liveID: '')..giftNameFilter = (name) => name != 'Rose';
    await _mount(tester, controller);
    controller.show(_localGift(1));
    await tester.pump();
    expect(find.byType(GiftAnimationView), findsNothing);
    await _dispose(tester, controller);
  });

  testWidgets('interruption discards the current advanced gift and accepts only new gifts', (tester) async {
    final loader = _OverlayLoader();
    var decodes = 0;
    final player = GiftPlayer(
      loader: loader,
      decodeSVGA: (_) async {
        decodes++;
        return MovieEntity(
          params: MovieParams(viewBoxWidth: 100, viewBoxHeight: 200, fps: 30, frames: 60),
        );
      },
    );
    final effects = GiftAnimationController(player: player);
    final controller = GiftDisplayController(liveID: '', animationController: effects);
    await _mount(tester, controller);
    controller.show(_localGift(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(player.currentLocalPath, '/overlay.svga');
    controller.setSuspended(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 40));
    expect(player.currentLocalPath, isNull);
    expect(find.byType(SVGAImage), findsNothing);
    controller.setSuspended(false);
    await tester.pump();
    expect(player.currentLocalPath, isNull);
    expect(loader.loads, 1);
    expect(decodes, 1);
    controller.show(_localGift(1));
    await tester.pump();
    await tester.pump();
    expect(player.currentLocalPath, '/overlay.svga');
    expect(loader.loads, 2);
    expect(decodes, 2);
    await _dispose(tester, controller);
  });
}
