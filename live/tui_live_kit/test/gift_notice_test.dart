import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tencent_live_uikit/src/common/barrage/barrage_gift_notice_view.dart';
import 'package:tencent_live_uikit/src/common/gift/display/gift_display_view.dart';

class _GiftSDK implements GiftStore {
  final listeners = <GiftListener>[];
  final languages = <String>[];

  @override
  void addGiftListener(GiftListener listener) => listeners.add(listener);

  @override
  void removeGiftListener(GiftListener listener) => listeners.remove(listener);

  @override
  void setLanguage(String language) => languages.add(language);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GiftDisplayItem gift(String id, int count) => GiftDisplayItem(
    giftID: id,
    name: 'Gift',
    iconURL: '',
    resourceURL: '',
    coins: 1,
    count: count,
    senderID: 'sender',
    senderName: 'Name',
    senderAvatarURL: '');

void main() {
  testWidgets(
      'two channels merge queued combos and reset cancels scheduled work',
      (tester) async {
    final controller = GiftNoticeController();
    await tester.pumpWidget(MaterialApp(
        home: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
                width: 234,
                child: BarrageGiftNoticeView(controller: controller)))));
    controller.enqueue(gift('a', 1));
    controller.enqueue(gift('b', 1));
    controller.enqueue(gift('c', 2));
    controller.enqueue(gift('c', 3));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    controller.enqueue(gift('a', 999999999));
    await tester.pump();
    expect(controller.activeEntries.first.count, 1000000000);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 320));
    expect(controller.activeEntries.last.gift.giftID, 'c');
    expect(controller.activeEntries.last.count, 5);
    controller.reset();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    controller.enqueue(gift('late', 1));
    expect(controller.activeEntries, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'gift store collection cancels stale work across suspension background and unbind',
      (tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final sdk = _GiftSDK();
    final controller = GiftNoticeController(giftStoreFactory: (liveID) {
      expect(liveID, 'room');
      return sdk;
    });
    addTearDown(() {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      controller.dispose();
    });
    controller.bind(
        liveID: 'room', hostUserID: 'host', usesGiftReceiverEvents: false);
    expect(sdk.listeners, hasLength(1));
    expect(sdk.languages, hasLength(1));
    final gift = Gift(giftID: 'g', name: 'Rose');
    final sender = LiveUserInfo(userID: 'u', userName: 'U');

    // ignore: deprecated_member_use
    sdk.listeners.single.onReceiveGift!('room', gift, 1, sender);
    expect(controller.activeEntries.single.count, 1);
    final suspendedListener = sdk.listeners.single;
    controller.setSuspended(true);
    expect(sdk.listeners, isEmpty);
    expect(controller.activeEntries, isEmpty);
    // ignore: deprecated_member_use
    suspendedListener.onReceiveGift!('room', gift, 9, sender);
    await tester.pump(const Duration(seconds: 3));
    expect(controller.activeEntries, isEmpty);

    controller.setSuspended(false);
    for (final lifecycle in [
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      final interruptedListener = sdk.listeners.single;
      // ignore: deprecated_member_use
      interruptedListener.onReceiveGift!('room', gift, 1, sender);
      expect(controller.activeEntries.single.count, 1);
      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      expect(sdk.listeners, isEmpty);
      expect(controller.activeEntries, isEmpty);
      // ignore: deprecated_member_use
      interruptedListener.onReceiveGift!('room', gift, 9, sender);
      await tester.pump(const Duration(seconds: 3));
      expect(controller.activeEntries, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(sdk.listeners.single, isNot(same(interruptedListener)));
      // ignore: deprecated_member_use
      interruptedListener.onReceiveGift!('room', gift, 9, sender);
      expect(controller.activeEntries, isEmpty);
      // ignore: deprecated_member_use
      sdk.listeners.single.onReceiveGift!('room', gift, 2, sender);
      expect(controller.activeEntries.single.count, 2);
      controller.reset();
    }

    final unboundListener = sdk.listeners.single;
    controller.unbind();
    expect(sdk.listeners, isEmpty);
    expect(controller.activeEntries, isEmpty);
    // ignore: deprecated_member_use
    unboundListener.onReceiveGift!('room', gift, 9, sender);
    await tester.pump(const Duration(seconds: 3));
    expect(controller.activeEntries, isEmpty);
  });
}
