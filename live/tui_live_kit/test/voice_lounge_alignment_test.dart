library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_live_uikit/src/common/barrage/barrage_stream_view.dart';
import 'package:tencent_live_uikit/src/common/theme/bottom_sheet_background_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/aitranscriber/voice_lounge_ai_transcriber_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/voice_lounge_living_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/seat/voice_lounge_seat_invite_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/seat/voice_lounge_seat_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/voice_lounge_settings.dart';
import 'package:tencent_live_uikit/src/common/live_kit_resources.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/seat/voice_lounge_seat_area_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_session.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_view.dart';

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
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async =>
          call.method == 'requestPermissions' ? <int, int>{7: 1} : 1,
    );
  });

  VoiceLoungeSession sessionFor({bool host = true}) => VoiceLoungeSession(
        liveID: 'voice_42',
        role: host ? VoiceLoungeRole.host : VoiceLoungeRole.audience,
        lounge: lounge,
        stores: stores,
        identity: const FakeIdentity(),
      );

  Future<void> withRoom(WidgetTester tester, VoiceLoungeSession session,
      Future<void> Function() assertions,
      {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    try {
      await tester.pumpWidget(MaterialApp(
          home: VoiceLoungeView(
              liveID: session.liveID, role: session.role, session: session)));
      await tester.pump();
      await assertions();
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      session.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }
  }

  void putSeats(
      {List<int> locked = const <int>[],
      Map<int, SeatUserInfo> users = const <int, SeatUserInfo>{}}) {
    stores.seatStore.liveSeatState.seatList.value = <SeatInfo>[
      for (int index = 0; index < 9; index++)
        SeatInfo(
            index: index,
            isLocked: locked.contains(index),
            userInfo: users[index] ?? SeatUserInfo()),
    ];
  }

  test('opening tips are local, ordered and not repeated after reconnect', () {
    final VoiceLoungeSession session = sessionFor();
    addTearDown(session.dispose);
    session.start();
    expect(stores.barrageStore.barrageState.messageList.value, isEmpty);
    lounge.emitConnected();
    final List<Barrage> tips =
        stores.barrageStore.barrageState.messageList.value;
    expect(tips.map((item) => item.textContent), <String>[
      vl('tuilivekit.voicelounge.notice.civility'),
      vl('tuilivekit.voicelounge.notice.no_ads'),
      session.config.topic,
    ]);
    expect(tips.every((item) => item.sender.userID == '42'), isTrue);
    expect(tips.map((item) => item.sequence).toSet().length, 3);
    expect(stores.barrageStore.sentMessages, isEmpty);
    lounge.loungeState.connectStateValue.value = ConnectState.connecting;
    lounge.emitConnected();
    expect(stores.barrageStore.barrageState.messageList.value.length, 3);
  });

  test('empty room topic does not produce a fake topic announcement', () {
    final VoiceLoungeSession session = sessionFor();
    addTearDown(session.dispose);
    session.updateConfig(session.config.copyWith(topic: ''));
    session.start();
    lounge.emitConnected();
    expect(stores.barrageStore.barrageState.messageList.value.length, 2);
  });

  test('audience waits for the actual room owner before showing opening tips',
      () {
    final VoiceLoungeSession session = sessionFor(host: false);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    expect(stores.barrageStore.barrageState.messageList.value, isEmpty);
    lounge.loungeState.currentLoungeValue.value = LoungeInfo(
        liveID: 'voice_other', ownerInfo: LiveUserInfo(userID: 'wrong'));
    expect(stores.barrageStore.barrageState.messageList.value, isEmpty);
    lounge.loungeState.currentLoungeValue.value = LoungeInfo(
        liveID: 'voice_42',
        ownerInfo: LiveUserInfo(userID: 'owner', userName: 'Owner'),
        metaData: <String, String>{voiceLoungeMetaTopic: 'Real topic'});
    final List<Barrage> tips =
        stores.barrageStore.barrageState.messageList.value;
    expect(tips.length, 3);
    expect(tips.every((item) => item.sender.userID == 'owner'), isTrue);
    expect(
        tips.last.textContent,
        vlFormat(
            'tuilivekit.voicelounge.notice.topic', <String>['Real topic']));
    expect(stores.barrageStore.sentMessages, isEmpty);
  });

  test('invite retains selected seat and deduplicates in-flight requests',
      () async {
    final VoiceLoungeSession session = sessionFor();
    addTearDown(session.dispose);
    putSeats();
    session.start();
    lounge.emitConnected();
    final Completer<CompletionHandler> response =
        Completer<CompletionHandler>();
    stores.coGuestStore.nextResponse = response.future;
    final LiveUserInfo user = LiveUserInfo(userID: 'guest', userName: 'Guest');
    final Future<bool> first = session.inviteToSeat(user, 3);
    expect(await session.inviteToSeat(user, 3), isFalse);
    expect(session.pendingCoGuestUsers, contains('guest'));
    response.complete(CompletionHandler());
    expect(await first, isTrue);
    expect(stores.coGuestStore.calls, <String>['invite:guest:3:30']);
    expect(session.invitedSeatIndices['guest'], 3);
    expect(await session.cancelSeatInvitation('guest'), isTrue);
    expect(session.invitedSeatIndices, isEmpty);
    expect(stores.coGuestStore.coGuestState.invitees.value, isEmpty);
  });

  test('failed invite does not create an invitation ghost', () async {
    final VoiceLoungeSession session = sessionFor();
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    stores.coGuestStore.nextResult = CompletionHandler()
      ..errorCode = -1
      ..errorMessage = ('Invite failed');
    expect(
        await session.inviteToSeat(LiveUserInfo(userID: 'guest'), 2), isFalse);
    expect(session.invitedSeatIndices, isEmpty);
    expect(session.pendingCoGuestUsers, isEmpty);
    expect(stores.coGuestStore.coGuestState.invitees.value, isEmpty);
    expect(session.toastMessage, 'Invite failed');
  });

  test('host cannot invite self, occupied users or locked seats', () async {
    final VoiceLoungeSession session = sessionFor();
    addTearDown(session.dispose);
    putSeats(
        locked: <int>[2],
        users: <int, SeatUserInfo>{3: SeatUserInfo(userID: 'seated')});
    session.start();
    lounge.emitConnected();
    expect(await session.inviteToSeat(LiveUserInfo(userID: '42'), 1), isFalse);
    expect(
        await session.inviteToSeat(LiveUserInfo(userID: 'seated'), 1), isFalse);
    expect(
        await session.inviteToSeat(LiveUserInfo(userID: 'guest'), 2), isFalse);
    expect(
        await session.inviteToSeat(LiveUserInfo(userID: 'guest'), 3), isFalse);
    expect(stores.coGuestStore.calls, isEmpty);
  });

  test(
      'accepted application opens the microphone without calling takeSeat again',
      () async {
    final VoiceLoungeSession session = sessionFor(host: false);
    addTearDown(session.dispose);
    putSeats();
    session.start();
    lounge.emitConnected();
    expect(await session.applyForSeat(4), isTrue);
    stores.coGuestStore.guestListeners.single.onGuestApplicationResponded
        ?.call(true, LiveUserInfo(userID: 'owner'));
    await Future<void>.delayed(Duration.zero);
    expect(stores.seatStore.calls, isEmpty);
    expect(stores.deviceStore.openCount, 1);
    putSeats(users: <int, SeatUserInfo>{
      4: SeatUserInfo(userID: '42', microphoneStatus: DeviceStatus.on)
    });
    await Future<void>.delayed(Duration.zero);
    expect(stores.deviceStore.openCount, 1);
    expect(stores.seatStore.calls, isEmpty);
    expect(await session.leaveGuestSeat(), isTrue);
    expect(stores.coGuestStore.calls.last, 'disconnect');
    expect(stores.seatStore.calls, isEmpty);
  });

  test('switching pending application cancels before requesting another seat',
      () async {
    final VoiceLoungeSession session = sessionFor(host: false);
    addTearDown(session.dispose);
    putSeats();
    session.start();
    lounge.emitConnected();
    expect(await session.applyForSeat(-1), isTrue);
    expect(await session.switchSeatApplication(5), isTrue);
    expect(stores.coGuestStore.calls,
        <String>['apply:-1:60', 'cancelApply', 'apply:5:60']);
    expect(session.requestedSeatIndex, 5);
    expect(stores.coGuestStore.lastExtraInfo, '{"mediaType":"audio"}');
  });

  test('failed cancellation retains pending application and does not reapply',
      () async {
    final VoiceLoungeSession session = sessionFor(host: false);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await session.applyForSeat(2);
    stores.coGuestStore.nextResult = CompletionHandler()
      ..errorCode = -1
      ..errorMessage = ('Cancel failed');
    expect(await session.switchSeatApplication(3), isFalse);
    expect(session.isApplyingForSeat, isTrue);
    expect(session.requestedSeatIndex, 2);
    expect(stores.coGuestStore.calls, <String>['apply:2:60', 'cancelApply']);
  });

  test('host co-guest listeners are unbound with the session', () {
    final VoiceLoungeSession session = sessionFor();
    session.start();
    lounge.emitConnected();
    expect(stores.coGuestStore.hostListeners.length, 1);
    expect(stores.coGuestStore.guestListeners, isEmpty);
    session.dispose();
    expect(stores.coGuestStore.hostListeners, isEmpty);
  });

  testWidgets(
      'empty seat opens Native invitation panel with real eligible viewers',
      (tester) async {
    final VoiceLoungeSession session = sessionFor();
    putSeats(users: <int, SeatUserInfo>{2: SeatUserInfo(userID: 'seated')});
    stores.audienceStore.liveAudienceState.audienceList.value = <LiveUserInfo>[
      LiveUserInfo(userID: '42', userName: 'Self'),
      LiveUserInfo(userID: 'seated', userName: 'Seated'),
      LiveUserInfo(userID: 'bob', userName: 'Bob'),
      LiveUserInfo(userID: 'bob', userName: 'Duplicate'),
    ];
    session.start();
    lounge.emitConnected();
    await withRoom(tester, session, () async {
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_seat_3')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeSeatInvitePanel), findsOneWidget);
      expect(find.byType(BottomSheetBackgroundView), findsOneWidget);
      expect(
          find.text(
              vlFormat('tuilivekit.voicelounge.seat.invitable', <String>['1'])),
          findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Duplicate'), findsNothing);
      expect(find.text('Seated'), findsNothing);
      expect(stores.audienceStore.fetchCount, 1);
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_invite_bob')));
      await tester.pump();
      expect(stores.coGuestStore.calls, <String>['invite:bob:3:30']);
      expect(find.text(vl('tuilivekit.voicelounge.coguest.cancel_invite')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('locked seat hides invitees and unlocking reveals the real list',
      (tester) async {
    final VoiceLoungeSession session = sessionFor();
    putSeats(locked: <int>[1]);
    stores.audienceStore.liveAudienceState.audienceList.value = <LiveUserInfo>[
      LiveUserInfo(userID: 'bob', userName: 'Bob')
    ];
    session.start();
    lounge.emitConnected();
    await withRoom(tester, session, () async {
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_seat_1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeSeatInvitePanel), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('voice_lounge_invite_bob')),
          findsNothing);
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_invite_lock')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(stores.seatStore.calls, <String>['unlock:1']);
      expect(find.byKey(const ValueKey<String>('voice_lounge_invite_bob')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  for (final bool host in <bool>[true, false]) {
    for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) {
      testWidgets(
          '${layout.rawValue} ${host ? 'host' : 'audience'} empty seats match Native labels and icons',
          (tester) async {
        final VoiceLoungeSession session = sessionFor(host: host);
        session.updateConfig(session.config.copyWith(seatLayout: layout));
        putSeats(users: <int, SeatUserInfo>{
          if (!host) 1: SeatUserInfo(userID: '42', userName: 'Self'),
        });
        session.start();
        lounge.emitConnected();
        await withRoom(tester, session, () async {
          putSeats();
          await tester.pump();
          for (int index = 1; index < layout.seatCount; index++) {
            final Finder seat =
                find.byKey(ValueKey<String>('voice_lounge_seat_$index'));
            final Finder mic =
                find.descendant(of: seat, matching: find.byType(Image));
            expect(mic, findsOneWidget);
            final Image image = tester.widget<Image>(mic);
            expect((image.image as AssetImage).assetName,
                'assets/voice_livekit_coguest_seat_mic.png');
            final VoiceLoungeSeatView view = tester.widget<VoiceLoungeSeatView>(
                find.descendant(
                    of: seat, matching: find.byType(VoiceLoungeSeatView)));
            expect(image.width, view.avatarSize * 0.5);
            expect(image.height, view.avatarSize * 0.5);
            expect(image.color, const Color(0xB3FFFFFF));
            final Finder ring = find.descendant(
                of: seat,
                matching: find.byWidgetPredicate((widget) =>
                    widget is Container &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).shape ==
                        BoxShape.circle));
            expect(ring, findsOneWidget);
            final BoxDecoration decoration =
                tester.widget<Container>(ring).decoration! as BoxDecoration;
            expect(
                decoration.color,
                Color(view.isHost || view.isCohost || view.isDuo
                    ? 0x33FFFFFF
                    : 0x24FFFFFF));
            expect((decoration.border! as Border).top.color,
                const Color(0x73FFFFFF));
            expect((tester.getCenter(mic) - tester.getCenter(ring)).distance,
                lessThan(0.001));
            final String label = index == 1 && layout.hasCohost
                ? vl('tuilivekit.voicelounge.layout.cohost')
                : vl(host
                    ? 'tuilivekit.voicelounge.seat.invite'
                    : 'tuilivekit.voicelounge.seat.join');
            expect(find.descendant(of: seat, matching: find.text(label)),
                findsOneWidget);
          }
          final int guestIndex = layout.hasCohost ? 2 : 1;
          final Finder guest =
              find.byKey(ValueKey<String>('voice_lounge_seat_$guestIndex'));
          putSeats(locked: <int>[guestIndex]);
          await tester.pump();
          expect(find.descendant(of: guest, matching: find.byType(Image)),
              findsOneWidget);
          expect(
              find.descendant(
                  of: guest, matching: find.byIcon(Icons.lock_outline)),
              findsNothing);
          expect(find.descendant(of: guest, matching: find.text('')),
              findsOneWidget);
          putSeats(locked: <int>[
            guestIndex
          ], users: <int, SeatUserInfo>{
            guestIndex: SeatUserInfo(
                userID: 'bob',
                userName: 'Bob',
                microphoneStatus: DeviceStatus.on),
          });
          await tester.pump();
          expect(find.descendant(of: guest, matching: find.text('Bob')),
              findsOneWidget);
          expect(find.descendant(of: guest, matching: find.byType(Image)),
              findsNothing);
          expect(find.descendant(of: guest, matching: find.byType(Icon)),
              findsNothing);
          expect(tester.takeException(), isNull);
        });
      });
    }
  }

  testWidgets('opening tips render using shared host-badge barrage bubbles',
      (tester) async {
    final VoiceLoungeSession session = sessionFor();
    session.start();
    lounge.emitConnected();
    await withRoom(tester, session, () async {
      final BarrageStreamView stream =
          tester.widget<BarrageStreamView>(find.byType(BarrageStreamView));
      expect(stream.messages.length, 3);
      expect(stream.messages.every((item) => item.isHost), isTrue);
      expect(find.byType(VoiceLoungeLivingView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets(
      'pending invite previews its target and speech reacts to real volume',
      (tester) async {
    final VoiceLoungeSession session = sessionFor();
    putSeats();
    session.start();
    lounge.emitConnected();
    await session.inviteToSeat(LiveUserInfo(userID: 'bob', userName: 'Bob'), 4);
    await withRoom(tester, session, () async {
      final Finder pending = find.descendant(
          of: find.byKey(const ValueKey<String>('voice_lounge_seat_4')),
          matching: find.byType(VoiceLoungeSeatView));
      expect(tester.widget<VoiceLoungeSeatView>(pending).pendingLabel,
          vl('tuilivekit.voicelounge.seat.pending_invitation'));
      stores.deviceStore.state.microphoneInputLevel.value = 4;
      await tester.pump();
      Finder halo = find.descendant(
          of: find.byKey(const ValueKey<String>('voice_lounge_seat_0')),
          matching: find.byType(VoiceLoungeSeatHalo));
      expect(tester.widget<VoiceLoungeSeatHalo>(halo).active, isFalse);
      stores.deviceStore.state.microphoneInputLevel.value = 8;
      await tester.pump();
      expect(tester.widget<VoiceLoungeSeatHalo>(halo).active, isTrue);
      expect(tester.widget<VoiceLoungeSeatHalo>(halo).particles, isFalse);
      session.setMuted(true);
      await tester.pump();
      expect(tester.widget<VoiceLoungeSeatHalo>(halo).active, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) {
    testWidgets('${layout.rawValue} uses Native non-caption seat geometry',
        (tester) async {
      final VoiceLoungeSession session = sessionFor();
      session.updateConfig(session.config
          .copyWith(seatLayout: layout, isTranscriberEnabled: true));
      session.start();
      lounge.emitConnected();
      await withRoom(tester, session, () async {
        final Rect area =
            tester.getRect(find.byType(VoiceLoungeSeatLayoutView));
        final Rect host = tester
            .getRect(find.byKey(const ValueKey<String>('voice_lounge_seat_0')));
        expect(find.byType(VoiceLoungeCaptionView), findsNothing);
        expect(area.top, 106);
        switch (layout) {
          case VoiceLoungeSeatLayout.oneV8:
            expect(host.top - area.top, 23);
            expect(host.center.dx, area.center.dx);
          case VoiceLoungeSeatLayout.twoV8:
            expect(host.top - area.top, 23);
            expect(host.left - area.left, 6);
          case VoiceLoungeSeatLayout.oneV8x:
            expect(host.top - area.top, 100);
            expect(
                find.byKey(const ValueKey<String>('voice_lounge_seat_column')),
                findsOneWidget);
          case VoiceLoungeSeatLayout.duo:
            expect(host.top - area.top, 36);
            expect(area.height, 144);
        }
        expect(tester.takeException(), isNull);
      });
    });
  }
}
