import 'dart:async';
import 'support/listener_probe.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tencent_live_uikit/src/common/live_kit_resources.dart';
import 'package:tencent_live_uikit/src/common/barrage/barrage_ui_store.dart';

class _Barrage extends ChangeNotifier implements BarrageStore, BarrageState {
  @override
  BarrageState get barrageState => this;
  @override
  final ValueProbe<List<Barrage>> messageList = ValueProbe<List<Barrage>>([]);
  final sends = <Completer<CompletionHandler>>[];
  @override
  Future<CompletionHandler> sendTextMessage(
      {required String text, Map<String, String>? extensionInfo}) {
    final result = Completer<CompletionHandler>();
    sends.add(result);
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GiftSDK implements GiftStore {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'deduplicates pending sends and ignores errors from a previous activation',
      () async {
    final sdk = _Barrage();
    final store =
        BarrageUIStore(storeFactory: (_) => sdk, isMessageBanned: () => false);
    final errors = <String>[];
    store.onSendError = errors.add;
    store.bind(liveID: 'room', hostUserID: 'host');
    final first = store.sendComment(' hello ');
    await store.sendComment('hello');
    expect(sdk.sends, hasLength(1));
    store.unbind();
    store.bind(liveID: 'room', hostUserID: 'host');
    final next = store.sendComment('hello');
    sdk.sends.first.complete(CompletionHandler()
      ..errorCode = 10017
      ..errorMessage = 'raw error');
    await first;
    expect(errors, isEmpty);
    sdk.sends.last.complete(CompletionHandler()
      ..errorCode = 7015
      ..errorMessage = 'raw error');
    await next;
    expect(errors, [
      LiveKitResources.localizedString('tuilivekit.comment.content_rejected')
    ]);
    store.unbind();
    expect(sdk.messageList.isObserved, isFalse);
  });
  test('muted sender gets localized feedback without sending', () async {
    final sdk = _Barrage();
    final store =
        BarrageUIStore(storeFactory: (_) => sdk, isMessageBanned: () => true);
    final errors = <String>[];
    store.onSendError = errors.add;
    store.bind(liveID: 'room', hostUserID: 'host');
    await store.sendComment('blocked');
    expect(sdk.sends, isEmpty);
    expect(
        errors, [LiveKitResources.localizedString('tuilivekit.comment.muted')]);
    store.unbind();
  });

  test('a platform failure uses generic feedback and releases the send lock',
      () async {
    final sdk = _Barrage();
    final store =
        BarrageUIStore(storeFactory: (_) => sdk, isMessageBanned: () => false);
    final errors = <String>[];
    store.onSendError = errors.add;
    store.bind(liveID: 'room', hostUserID: 'host');
    final failed = store.sendComment('hello');
    sdk.sends.single.completeError(StateError('native failure'));
    await failed;
    expect(errors, [BarrageUIStore.sendErrorMessage(-1)]);
    final retry = store.sendComment('hello');
    expect(sdk.sends, hasLength(2));
    sdk.sends.last.complete(CompletionHandler());
    await retry;
    expect(errors, hasLength(1));
    store.unbind();
  });

  test('shared timeline preserves SDK levels and merges each local gift once',
      () {
    final sdk = _Barrage();
    final store = BarrageUIStore(storeFactory: (_) => sdk);
    store.bind(liveID: 'room', hostUserID: 'host');
    sdk.messageList.value = [
      Barrage(
          sender: LiveUserInfo(userID: 'host', level: 0),
          sequence: 1,
          timestampInSecond: 1,
          textContent: 'Host'),
      Barrage(
          sender: LiveUserInfo(userID: 'guest', level: 25),
          sequence: 2,
          timestampInSecond: 2,
          textContent: 'Guest'),
    ];
    final gift = LiveGiftBarrage(
        id: 'settled',
        giftID: 'gift',
        giftName: 'Gift',
        giftIconURL: '',
        count: 2,
        senderID: 'guest',
        senderName: '',
        senderLevel: null);
    store.appendGiftComment(gift);
    store.appendGiftComment(gift);
    expect(store.comments, hasLength(3));
    expect(store.comments.map((comment) => comment.level), [0, 25, null]);
    expect(
        store.comments.map((comment) => comment.isHost), [true, false, false]);
    expect(store.comments.last.gift, same(gift));
    expect(store.comments.last.userName, 'guest');
    expect(sdk.sends, isEmpty);
    store.unbind();
    expect(store.comments, isEmpty);
    expect(sdk.messageList.isObserved, isFalse);
    store.bind(liveID: 'room', hostUserID: 'host');
    expect(store.comments, hasLength(2));
    store.unbind();
  });

  test('merged timeline keeps the newest 100 entries across both sources', () {
    final sdk = _Barrage();
    final store = BarrageUIStore(storeFactory: (_) => sdk);
    store.bind(liveID: 'room', hostUserID: 'host');
    sdk.messageList.value = List.generate(
        105,
        (index) => Barrage(
            sequence: index,
            timestampInSecond: index,
            textContent: 'comment $index'));
    store.appendGiftComment(LiveGiftBarrage(
        id: 'latest',
        giftID: 'gift',
        giftName: 'Gift',
        giftIconURL: '',
        count: 1,
        senderID: 'guest',
        senderName: 'Guest',
        senderLevel: 25));
    expect(store.comments, hasLength(100));
    expect(store.comments.first.content, 'comment 6');
    expect(store.comments.last.id, 'gift-latest');
    store.unbind();
  });

  test(
      'known network errors are classified without treating unknown as network',
      () {
    expect(BarrageUIStore.sendErrorMessage(9508),
        LiveKitResources.localizedString('tuilivekit.comment.network_error'));
    expect(BarrageUIStore.sendErrorMessage(9519),
        LiveKitResources.localizedString('tuilivekit.comment.timeout'));
    expect(
        BarrageUIStore.sendErrorMessage(80001),
        LiveKitResources.localizedString(
            'tuilivekit.comment.content_rejected'));
    expect(BarrageUIStore.sendErrorMessage(123456),
        LiveKitResources.localizedString('tuilivekit.comment.send_failed'));
  });

  testWidgets(
      'gift combos settle after two seconds and interruptions accept only new events',
      (tester) async {
    final sdk = _GiftSDK();
    final store = BarrageUIStore(
        storeFactory: (_) => _Barrage(), giftStoreFactory: (_) => sdk)
      ..bind(liveID: 'room', hostUserID: 'host')
      ..bindGiftBarrage();
    final gift = Gift(giftID: 'g', name: 'Rose', coins: 5);
    final user = LiveUserInfo(userID: 'u', userName: 'U', level: 25);
    void receive(int count) {
      // ignore: deprecated_member_use
      sdk.listeners.single.onReceiveGift!('room', gift, count, user);
    }

    receive(1);
    await tester.pump(const Duration(seconds: 1));
    receive(2);
    await tester.pump(const Duration(milliseconds: 1999));
    expect(store.comments, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(store.comments.single.gift!.count, 3);
    expect(store.comments.single.gift!.senderLevel, 25);

    receive(1);
    store.setGiftBarrageSuspended(true);
    expect(sdk.listeners, isEmpty);
    await tester.pump(const Duration(seconds: 3));
    expect(store.comments, hasLength(1));
    store.setGiftBarrageSuspended(false);
    receive(1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 3));
    expect(store.comments, hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    receive(1);
    final oldListener = sdk.listeners.single;
    store.unbind();
    // ignore: deprecated_member_use
    oldListener.onReceiveGift!('room', gift, 9, user);
    await tester.pump(const Duration(seconds: 3));
    expect(store.comments, isEmpty);
    expect(sdk.listeners, isEmpty);
  });

  testWidgets(
      'all background states gate initial gift collection and accept only new events on resume',
      (tester) async {
    addTearDown(() => tester.binding
        .handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    for (final lifecycle in [
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      final sdk = _GiftSDK();
      final store = BarrageUIStore(
          storeFactory: (_) => _Barrage(), giftStoreFactory: (_) => sdk)
        ..bind(liveID: 'room', hostUserID: 'host')
        ..bindGiftBarrage();
      final gift = Gift(giftID: 'g', name: 'Rose');
      final sender = LiveUserInfo(userID: 'u', userName: 'U');
      expect(sdk.listeners, isEmpty);
      expect(store.comments, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final interruptedListener = sdk.listeners.single;
      // ignore: deprecated_member_use
      interruptedListener.onReceiveGift!('room', gift, 1, sender);
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      expect(sdk.listeners, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      expect(store.comments, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      // ignore: deprecated_member_use
      interruptedListener.onReceiveGift!('room', gift, 9, sender);
      await tester.pump(const Duration(seconds: 2));
      expect(store.comments, isEmpty);
      // ignore: deprecated_member_use
      sdk.listeners.single.onReceiveGift!('room', gift, 1, sender);
      await tester.pump(const Duration(seconds: 2));
      expect(store.comments.single.gift!.count, 1);
      store.unbind();
      expect(sdk.listeners, isEmpty);
      expect(store.comments, isEmpty);
    }
  });

  testWidgets(
      'receiver dimension and overflow are preserved without rebinding on host updates',
      (tester) async {
    final sdk = _GiftSDK();
    final barrage = _Barrage();
    final store = BarrageUIStore(
        storeFactory: (_) => barrage, giftStoreFactory: (_) => sdk)
      ..bind(liveID: 'room', hostUserID: 'host', usesGiftReceiverEvents: true)
      ..bindGiftBarrage();
    final listener = sdk.listeners.single;
    final gift = Gift(giftID: 'g', name: 'Rose');
    final sender = LiveUserInfo(userID: 'sender');
    const maxInt = 0x7FFFFFFFFFFFFFFF;
    listener.onReceiveGiftWithReceiver!('room', gift, maxInt, sender,
        LiveUserInfo(userID: 'guest', userName: 'Guest'));
    listener.onReceiveGiftWithReceiver!('room', gift, 2, sender,
        LiveUserInfo(userID: 'guest', userName: 'Guest'));
    listener.onReceiveGiftWithReceiver!('room', gift, 1, sender,
        LiveUserInfo(userID: 'other', userName: 'Other'));
    store.bind(
        liveID: 'room', hostUserID: 'new-host', usesGiftReceiverEvents: true);
    expect(sdk.listeners.single, same(listener));
    expect(barrage.messageList.isObserved, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(store.comments.map((comment) => comment.gift!.count), [maxInt, 1]);
    expect(store.comments.map((comment) => comment.gift!.receiverID),
        ['guest', 'other']);
    store.unbind();
  });
}
