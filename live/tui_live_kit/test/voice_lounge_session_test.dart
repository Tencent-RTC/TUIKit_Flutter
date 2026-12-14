import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/voice_lounge_settings.dart';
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
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      permissions,
      (MethodCall call) async {
        if (call.method == 'checkPermissionStatus') {
          return 1;
        }
        if (call.method == 'requestPermissions') {
          return <int, int>{0: 1};
        }
        return null;
      },
    );
  });

  VoiceLoungeSession makeSession({
    bool isCreate = true,
    String liveID = 'voice_42',
    void Function()? onClose,
    void Function(String liveID)? onSwitchLive,
    DateTime Function()? now,
  }) {
    return VoiceLoungeSession(
      mode: isCreate
          ? VoiceLoungeMode.create(liveID)
          : VoiceLoungeMode.join(liveID),
      lounge: lounge,
      stores: stores,
      identity: const FakeIdentity(),
      onClose: onClose,
      onSwitchLive: onSwitchLive,
      now: now,
    );
  }

  test('listener is bound before create/join', () {
    final VoiceLoungeSession session = makeSession();
    expect(lounge.boundListener, isNotNull);
    expect(lounge.calls, <String>['addListener']);
    session.start();
    expect(lounge.calls, <String>['addListener', 'create']);
    session.dispose();
  });

  test('create passes Native metadata, seatCount and room name', () {
    final VoiceLoungeSession session = makeSession();
    session.updateConfig(VoiceLoungeConfig().copyWith(
      roomName: 'My Lounge',
      seatLayout: VoiceLoungeSeatLayout.twoV8,
    ));
    session.start();
    expect(lounge.lastCreateConfig, isNotNull);
    expect(lounge.lastCreateConfig!.liveID, 'voice_42');
    expect(lounge.lastCreateConfig!.liveName, 'My Lounge');
    expect(lounge.lastCreateConfig!.seatCount, 10);
    expect(lounge.lastCreateConfig!.metaData['vl_layout'], 'twoV8');
    expect(lounge.lastCreateConfig!.metaData['vl_skin'], 'blue');
    session.dispose();
  });

  test('join mode joins immediately and stays in living stage', () {
    final VoiceLoungeSession session = makeSession(isCreate: false);
    expect(session.stage, VoiceLoungeStage.living);
    session.start();
    expect(lounge.calls, contains('join:voice_42'));
    session.dispose();
  });

  test('next live skips the current room and rooms owned by the audience',
      () async {
    String? nextLiveID;
    final VoiceLoungeSession session = makeSession(
      isCreate: false,
      onSwitchLive: (liveID) => nextLiveID = liveID,
    );
    (stores.liveListStore.liveState as FakeLiveListState).liveList.value =
        <LiveInfo>[
      LiveInfo(liveID: 'voice_42'),
      LiveInfo(liveID: 'voice_mine', liveOwner: LiveUserInfo(userID: '42')),
      LiveInfo(liveID: 'live_other', liveOwner: LiveUserInfo(userID: 'other')),
    ];
    session.start();
    session.switchToNextLive();
    await Future<void>.delayed(Duration.zero);
    expect(nextLiveID, 'live_other');
    session.dispose();
  });

  test('connected state moves host from prepare to living and binds stores',
      () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    expect(session.stage, VoiceLoungeStage.prepare);
    lounge.emitConnected();
    expect(session.stage, VoiceLoungeStage.living);
    expect(session.connectState, ConnectState.connected);
    expect(stores.bindCount, 1);
    session.dispose();
  });

  test('first create failure returns to prepare and allows retry', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitError('create failed');
    expect(session.stage, VoiceLoungeStage.prepare);
    expect(session.toastMessage, 'create failed');
    expect(lounge.boundListener, isNotNull);
    session.start();
    expect(lounge.calls.where((String c) => c == 'create').length, 2);
    session.dispose();
  });

  test('running error only shows a toast', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    lounge.emitError('network flaky');
    expect(session.stage, VoiceLoungeStage.living);
    expect(session.toastMessage, 'network flaky');
    session.dispose();
  });

  test('config update writes metadata via setMetaData while living', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    session.updateConfig(session.config.copyWith(topic: 'new topic'));
    expect(lounge.lastMetaData['vl_topic'], 'new topic');
    expect(lounge.calls, contains('setMetaData'));
    expect(lounge.calls, contains('updateLoungeInfo'));
    session.dispose();
  });

  test('room metadata does not introduce an iOS-incompatible pause state', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    expect(session.config.metaData, isNot(contains('vl_paused')));
    session.dispose();
  });

  test('end snapshots summary before cleanup and is deduplicated', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    stores.summaryStore.liveSummaryState.summaryData.value.totalViewers = 7;
    session.end();
    expect(session.summaryData, isNotNull);
    expect(session.summaryData!.totalViewers, 7);
    expect(session.stage, VoiceLoungeStage.living);
    expect(session.isEnding, isTrue);
    stores.summaryStore.liveSummaryState.summaryData.value.totalViewers = 0;
    lounge.emitEnded();
    expect(session.stage, VoiceLoungeStage.summary);
    expect(session.summaryData!.totalViewers, 7);
    final int endCalls =
        lounge.calls.where((String c) => c == 'end:voice_42').length;
    session.end();
    expect(
        lounge.calls.where((String c) => c == 'end:voice_42').length, endCalls);
    session.dispose();
  });

  test('leave calls SDK leave, closes and releases stores', () {
    int closed = 0;
    final VoiceLoungeSession session = makeSession(onClose: () => closed++);
    session.start();
    session.leave();
    expect(lounge.calls, contains('leave'));
    expect(session.stage, VoiceLoungeStage.closed);
    expect(closed, 1);
    session.leave();
    expect(lounge.calls.where((String c) => c == 'leave').length, 1);
    session.dispose();
    expect(stores.releaseCount, 1);
    expect(lounge.boundListener, isNull);
  });

  test('loungeEnded routes host to summary and audience to end page', () {
    final VoiceLoungeSession host = makeSession();
    host.start();
    lounge.emitConnected();
    lounge.emitEnded();
    expect(host.stage, VoiceLoungeStage.summary);
    host.dispose();

    final VoiceLoungeSession audience = makeSession(isCreate: false);
    audience.start();
    lounge.emitEnded();
    expect(audience.stage, VoiceLoungeStage.audienceEnd);
    audience.dispose();
  });

  test('kickedOut routes audience to end page with message', () {
    final VoiceLoungeSession session = makeSession(isCreate: false);
    session.start();
    lounge.emitKickedOut('removed by admin');
    expect(session.stage, VoiceLoungeStage.audienceEnd);
    expect(session.toastMessage, 'removed by admin');
    session.dispose();
  });

  test('late callbacks are ignored after release', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    session.dispose();
    final int notificationsBefore = session.toastToken;
    lounge.emitError('late');
    expect(session.toastToken, notificationsBefore);
  });

  test('empty live id does not create a session', () {
    final VoiceLoungeSession session = makeSession(liveID: '');
    session.start();
    expect(lounge.calls, isNot(contains('create')));
    expect(session.toastMessage, isNotNull);
    session.dispose();
  });

  test('currentLounge metadata is applied to config', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.loungeState.currentLoungeValue.value = LoungeInfo(
      liveID: 'voice_42',
      liveName: 'From Server',
      metaData: <String, String>{'vl_skin': 'gold', 'vl_layout': 'duo'},
    );
    expect(session.config.skin, VoiceLoungeSkin.gold);
    expect(session.config.seatLayout, VoiceLoungeSeatLayout.duo);
    expect(session.displayRoomName, 'From Server');
    session.dispose();
  });

  test('end failure keeps room living and allows retry', () {
    final VoiceLoungeSession session = makeSession();
    session.start();
    lounge.emitConnected();
    session.end();
    lounge.boundListener?.loungeError
        ?.call(LoungeCode.errorEndFailed, 'end failed');
    expect(session.stage, VoiceLoungeStage.living);
    expect(session.isEnding, isFalse);
    expect(session.summaryData, isNull);
    session.end();
    expect(lounge.calls.where((value) => value == 'end:voice_42').length, 2);
    lounge.emitEnded();
    expect(session.stage, VoiceLoungeStage.summary);
    session.dispose();
  });

  test('connected host opens the microphone and summary freezes wall time',
      () async {
    DateTime now = DateTime(2026, 11, 28, 10);
    final VoiceLoungeSession session = makeSession(now: () => now);
    session.start();
    lounge.emitConnected();
    await Future<void>.delayed(Duration.zero);
    expect(stores.deviceStore.state.microphoneStatus.value, DeviceStatus.on);
    expect(stores.deviceStore.openCount, 1);
    now = now.add(const Duration(seconds: 10));
    lounge.emitEnded();
    expect(session.elapsedSeconds, 10);
    expect(session.summaryDuration, 10);
    now = now.add(const Duration(seconds: 10));
    expect(session.summaryDuration, 10);
    session.dispose();
  });

  test('caption compatibility settings never start the excluded SDK capability',
      () async {
    final VoiceLoungeSession session = makeSession();
    session.updateConfig(session.config.copyWith(isTranscriberEnabled: true));
    session.start();
    lounge.emitConnected();
    await Future<void>.delayed(Duration.zero);
    expect(stores.transcriberStore.calls, isEmpty);
    session.dispose();
    expect(stores.transcriberStore.calls, isEmpty);
  });

  for (final bool kickedOut in <bool>[false, true]) {
    test('audience ${kickedOut ? 'kicked out' : 'ended'} page closes once', () {
      int closed = 0;
      final VoiceLoungeSession session =
          makeSession(isCreate: false, onClose: () => closed++);
      addTearDown(session.dispose);
      session.start();
      if (kickedOut) {
        lounge.emitKickedOut();
      } else {
        lounge.emitEnded();
      }
      session.leave();
      session.leave();
      expect(session.stage, VoiceLoungeStage.closed);
      expect(closed, 1);
      expect(lounge.calls, isNot(contains('leave')));
    });
  }

  test('mute and unmute use the real seat controls', () async {
    final VoiceLoungeSession session = makeSession();
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await Future<void>.delayed(Duration.zero);
    session.setMuted(true);
    expect(stores.seatStore.muteCount, 1);
    expect(session.isMuted, isTrue);
    session.setMuted(false);
    await Future<void>.delayed(Duration.zero);
    expect(stores.seatStore.unmuteCount, 1);
    expect(session.isMuted, isFalse);
  });

  test('an ended room does not open the microphone after permission completes',
      () async {
    final Completer<int> permission = Completer<int>();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => permission.future,
    );
    final VoiceLoungeSession session = makeSession();
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    session.end();
    permission.complete(1);
    await Future<void>.delayed(Duration.zero);
    expect(stores.deviceStore.openCount, 0);
    expect(session.isEnding, isTrue);
  });

  test('end failure restores basic interactions without starting transcription',
      () async {
    final VoiceLoungeSession session = makeSession();
    addTearDown(session.dispose);
    session.updateConfig(session.config.copyWith(isTranscriberEnabled: true));
    session.start();
    lounge.emitConnected();
    session.end();
    lounge.boundListener?.loungeError
        ?.call(LoungeCode.errorEndFailed, 'end failed');
    await Future<void>.delayed(Duration.zero);
    expect(stores.transcriberStore.calls, isEmpty);
    expect(session.stage, VoiceLoungeStage.living);
    expect(await session.rejectSeatApplication('bob'), isTrue);
  });
}
