import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/giftrank/voice_lounge_gift_rank_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_session.dart';
import 'support/voice_lounge_fakes.dart';

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVoiceLounge lounge;
  late FakeStoreBinding stores;

  setUp(() {
    lounge = FakeVoiceLounge();
    stores = FakeStoreBinding();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const MethodChannel permissions =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(permissions,
        (MethodCall call) async {
      if (call.method == 'checkPermissionStatus') {
        return 1;
      }
      if (call.method == 'requestPermissions') {
        return <int, int>{0: 1};
      }
      return null;
    });
  });

  VoiceLoungeSession makeSession(
      {bool isCreate = true, String liveID = 'voice_42'}) {
    return VoiceLoungeSession(
      mode: isCreate
          ? VoiceLoungeMode.create(liveID)
          : VoiceLoungeMode.join(liveID),
      lounge: lounge,
      stores: stores,
      identity: const FakeIdentity(),
    );
  }

  group('seat application intent signaling matches Native vl_seat_apply', () {
    test('audience announces the requested seat after a successful application',
        () async {
      final VoiceLoungeSession session = makeSession(isCreate: false);
      session.start();
      lounge.emitConnected();
      final bool applied = await session.applyForSeat(3);
      expect(applied, isTrue);
      expect(stores.barrageStore.customMessages,
          <(String, String)>[('vl_seat_apply', '{"seat":3}')]);
      session.dispose();
    });

    test(
        'host maps custom vl_seat_apply onto the applicant seat preview and prunes by applicants',
        () {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      stores.barrageStore.emitCustom(Barrage(
          businessID: 'vl_seat_apply',
          data: '{"seat":4}',
          sender: LiveUserInfo(userID: 'bob', userName: 'Bob')));
      expect(session.applicantSeatIndices, <String, int>{'bob': 4});
      stores.coGuestStore.coGuestState.applicants.value = <LiveUserInfo>[];
      stores.barrageStore.emitCustom(Barrage(
          businessID: 'vl_seat_apply',
          data: '{"seat":-1}',
          sender: LiveUserInfo(userID: 'carol', userName: 'Carol')));
      expect(session.applicantSeatIndices, <String, int>{});
      session.dispose();
    });
  });

  group('microphone unlock signaling matches Native vl_mic_open', () {
    test('unlock only allows the member to manually unmute', () async {
      final VoiceLoungeSession session = makeSession(isCreate: false);
      addTearDown(session.dispose);
      session.start();
      lounge.emitConnected();
      stores.seatStore.liveSeatState.seatList.value = <SeatInfo>[
        SeatInfo(index: 1, userInfo: SeatUserInfo(userID: '42')),
      ];
      await Future<void>.delayed(Duration.zero);
      stores.seatStore.seatListeners.single.onLocalMicrophoneClosedByAdmin
          ?.call();
      stores.seatStore.seatListeners.single.onLocalMicrophoneOpenedByAdmin
          ?.call(DeviceControlPolicy.unlockOnly);
      await Future<void>.delayed(Duration.zero);
      expect(stores.seatStore.unmuteCount, 0);
      session.setMuted(false);
      await Future<void>.delayed(Duration.zero);
      expect(stores.seatStore.unmuteCount, 1);
    });

    test('host requests the guest to unmute over custom barrage', () {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      session.requestOpenMicrophone('bob');
      expect(stores.barrageStore.customMessages,
          <(String, String)>[('vl_mic_open', '{"user":"bob"}')]);
      session.dispose();
    });
  });

  group('seat management actions', () {
    test('host rejects an application through CoGuestStore', () async {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      expect(await session.rejectSeatApplication('bob'), isTrue);
      expect(stores.coGuestStore.calls, contains('rejectApply:bob'));
      session.dispose();
    });

    test('session forwards room metadata writes to VoiceLounge', () {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      session.updateRoomMetaData(<String, String>{'vl_gift_count': '5'});
      expect(lounge.lastMetaData, <String, String>{'vl_gift_count': '5'});
      session.dispose();
    });
  });

  group(
      'gift rank aggregation and metadata follow Native VoiceLoungeGiftRankStore',
      () {
    testWidgets(
        'host aggregates coins by sender, publishes vl_rank and vl_gift_count after debounce',
        (tester) async {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      final VoiceLoungeGiftRankController controller =
          VoiceLoungeGiftRankController(
              session: session, giftStore: stores.giftStore);
      stores.giftStore.emitReceive(
          'voice_42',
          Gift(giftID: 'gift_a', coins: 100),
          2,
          LiveUserInfo(userID: 'alice', userName: 'Alice'),
          LiveUserInfo(userID: '42', userName: 'Alice'));
      stores.giftStore.emitReceive(
          'voice_42',
          Gift(giftID: 'gift_b', coins: 50),
          1,
          LiveUserInfo(userID: 'bob', userName: 'Bob'),
          null);
      expect(controller.ranking, hasLength(2));
      expect(controller.ranking.first.userID, 'alice');
      expect(controller.ranking.first.coins, 200);
      expect(controller.ranking.last.coins, 50);
      expect(controller.giftCount, 3);
      expect(lounge.lastMetaData, isEmpty);
      await tester.pump(const Duration(milliseconds: 1100));
      final Map<String, String> metaData = lounge.lastMetaData;
      expect(metaData[VoiceLoungeGiftRankController.countMetaKey], '3');
      expect(metaData[VoiceLoungeGiftRankController.rankMetaKey],
          contains('"u":"alice"'));
      expect(metaData[VoiceLoungeGiftRankController.rankMetaKey],
          contains('"c":200'));
      controller.dispose();
      session.dispose();
    });

    test('audience refreshes the ranking from room metadata', () {
      final VoiceLoungeSession session = makeSession(isCreate: false);
      session.start();
      lounge.emitConnected();
      lounge.loungeState.currentLoungeValue.value = LoungeInfo(
          liveID: 'voice_42',
          ownerInfo: LiveUserInfo(userID: 'host_1', userName: 'Host'),
          metaData: <String, String>{
            VoiceLoungeGiftRankController.rankMetaKey:
                '[{"u":"zed","n":"Zed","a":"","c":99},{"u":"amy","n":"Amy","a":"","c":12}]',
            VoiceLoungeGiftRankController.countMetaKey: '4',
          });
      final VoiceLoungeGiftRankController controller =
          VoiceLoungeGiftRankController(
              session: session, giftStore: stores.giftStore);
      controller.refresh();
      expect(controller.ranking, hasLength(2));
      expect(controller.ranking.first.userID, 'zed');
      expect(controller.giftCount, 4);
      controller.dispose();
      session.dispose();
    });

    test('gifts for other receivers are ignored', () {
      final VoiceLoungeSession session = makeSession();
      session.start();
      lounge.emitConnected();
      final VoiceLoungeGiftRankController controller =
          VoiceLoungeGiftRankController(
              session: session, giftStore: stores.giftStore);
      stores.giftStore.emitReceive(
          'voice_42',
          Gift(giftID: 'gift_a', coins: 100),
          2,
          LiveUserInfo(userID: 'alice', userName: 'Alice'),
          LiveUserInfo(userID: 'bob', userName: 'Bob'));
      expect(controller.ranking, isEmpty);
      expect(controller.giftCount, 0);
      controller.dispose();
      session.dispose();
    });
  });
}
