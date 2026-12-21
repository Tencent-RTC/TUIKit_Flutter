import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_live_uikit/src/common/live_kit_resources.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/confirm/voice_lounge_confirmation.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/like/voice_lounge_like_button.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/music/voice_lounge_music_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/audioeffect/voice_lounge_audio_effect_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/audioeffect/voice_lounge_voice_tuner.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/seatlayout/voice_lounge_seat_layout_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/topic/voice_lounge_topic_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_session.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_view.dart';

import 'support/voice_lounge_fakes.dart';

class _FakeTrtcClient implements VoiceLoungeTrtcClient {
  int earCalls = 0;

  @override
  Future<void> enableEarMonitoringEffect() async => earCalls++;

  void clear() => earCalls = 0;
}

void main() {
  final TestWidgetsFlutterBinding binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeTrtcClient client;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const MethodChannel permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(permissions, (MethodCall call) async {
      if (call.method == 'checkPermissionStatus') {
        return 1;
      }
      if (call.method == 'requestPermissions') {
        return <int, int>{0: 1};
      }
      return null;
    });
    client = _FakeTrtcClient();
    VoiceLoungeVoiceTuner.client = client;
    client.clear();
  });

  VoiceLoungeSession makeSession(FakeVoiceLounge lounge,
      {bool isCreate = true, FakeStoreBinding? stores}) {
    return VoiceLoungeSession(
      liveID: 'voice_42',
      role: isCreate ? VoiceLoungeRole.host : VoiceLoungeRole.audience,
      lounge: lounge,
      stores: stores ?? FakeStoreBinding(),
      identity: const FakeIdentity(),
    );
  }

  testWidgets('topic panel matches native layout, counter and limit', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
    addTearDown(session.dispose);
    session.updateConfig(session.config.copyWith(topic: ''));

    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showVoiceLoungeSheet<void>(
                        context: context, session: session, builder: (_) => const VoiceLoungeTopicPanel()),
                    child: const Text('Open topic'),
                  ),
                ))));
    await tester.tap(find.text('Open topic'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final Finder panel = find.byKey(const ValueKey<String>('voice_lounge_topic_fixed_height'));
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).height, 560);
    expect(find.byKey(const ValueKey<String>('voice_lounge_topic_list')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_topic_row_tea')), findsOneWidget);
    expect(find.text('0/40'), findsNothing);

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(find.text('3/40'), findsOneWidget);

    final String preset = vl('tuilivekit.voicelounge.topic.preset_tea');
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_topic_row_tea')));
    await tester.pump();
    expect(find.text('${preset.characters.length}/40'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey<String>('voice_lounge_topic_row_tea')),
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName == 'assets/livekit_summary_done.png')),
        findsOneWidget);

    await tester.enterText(find.byType(TextField), 'a' * 41);
    await tester.pump();
    expect(find.text('41/40'), findsOneWidget);
    expect(find.text(vl('tuilivekit.voicelounge.topic.over_limit')), findsOneWidget);
    expect(find.text(vlFormat('tuilivekit.voicelounge.topic.over_limit_hint', <String>['40'])), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_topic_confirm')));
    await tester.pump();
    expect(session.config.topic, '');

    await tester.enterText(find.byType(TextField), '  Hello topic  ');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_topic_confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(session.config.topic, 'Hello topic');
  });

  testWidgets('layout default checkbox follows the saved preference', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
    addTearDown(session.dispose);

    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showVoiceLoungeSheet<void>(
                        context: context, session: session, builder: (_) => const VoiceLoungeSeatLayoutPanel()),
                    child: const Text('Open layout'),
                  ),
                ))));

    Future<void> open() async {
      await tester.tap(find.text('Open layout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> close() async {
      await tester.tapAt(const Offset(8, 8));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Finder checked() => find.descendant(
        of: find.byKey(const ValueKey<String>('voice_lounge_layout_default')),
        matching: find.byWidgetPredicate((Widget widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/livekit_voicelounge_check.png'));

    await open();
    expect(find.byType(VoiceLoungeSeatLayoutPanel), findsOneWidget);
    expect(checked(), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_layout_default')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(checked(), findsOneWidget);
    await close();

    await open();
    expect(checked(), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_layout_default')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(checked(), findsNothing);
    await close();

    await open();
    expect(checked(), findsNothing);
    await close();
  });

  testWidgets('rapid likes merge into one send inside the six second window', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, isCreate: false, stores: stores);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeView(
            liveID: 'voice_42', role: VoiceLoungeRole.audience, session: session)));
    await tester.pump();

    expect(find.byType(VoiceLoungeLikeButton), findsOneWidget);
    await tester.tap(find.byType(VoiceLoungeLikeButton));
    await tester.pump();
    expect(stores.likeStore.sentCounts, <int>[1]);

    await tester.tap(find.byType(VoiceLoungeLikeButton));
    await tester.pump();
    await tester.tap(find.byType(VoiceLoungeLikeButton));
    await tester.pump();
    expect(stores.likeStore.sentCounts, <int>[1]);

    await tester.pump(const Duration(seconds: 6));
    expect(stores.likeStore.sentCounts, <int>[1, 2]);

    await tester.pumpWidget(const SizedBox());
    session.release();
  });

  testWidgets('current track shows an equalizer that only animates while playing', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, stores: stores);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeScope(
            session: session, child: const Scaffold(body: VoiceLoungeMusicView()))));
    await tester.pump();

    final Finder equalizer = find.byKey(const ValueKey<String>('voice_lounge_music_equalizer'));
    expect(equalizer, findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    stores.musicStore.musicState.playURL.value =
        'https://dldir1.qq.com/hudongzhibo/TUIKit/resource/music/SadCinematicPiano.mp3';
    stores.musicStore.musicState.playStatus.value = MusicPlayStatus.playing;
    await tester.pump();
    expect(equalizer, findsOneWidget);
    expect(find.text('02'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);

    stores.musicStore.musicState.playStatus.value = MusicPlayStatus.paused;
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 400));
    expect(equalizer, findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(const SizedBox());
    session.release();
  });

  testWidgets('audio effect view has no coordinate pad and drives the ear monitor effect', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeStoreBinding stores = FakeStoreBinding();
    final ValueNotifier<int> captureVolume = ValueNotifier<int>(60);
    addTearDown(captureVolume.dispose);

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: VoiceLoungeAudioEffectView(
      audioEffectStore: stores.audioEffectStore,
      captureVolume: captureVolume,
      onSetCaptureVolume: (_) {},
      color: const Color(0xFF4A9EFF),
    ))));
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('voice_lounge_formant_pad')), findsNothing);
    expect(find.byKey(const ValueKey<String>('voice_lounge_formant_hint')), findsNothing);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_custom')), findsNothing);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_none')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_kid')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_loli')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_uncle')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_effect_v_ethereal')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_effect_v_kid')));
    await tester.pump();
    expect(stores.audioEffectStore.calls.last, 'changer:child');

    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_effect_r_ktv')));
    await tester.pump();
    expect(stores.audioEffectStore.calls.last, 'reverb:ktv');

    client.clear();
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')));
    await tester.pump();
    expect(stores.audioEffectStore.calls, contains('ear:true'));
    expect(client.earCalls, 1);

    client.clear();
    await tester.tap(find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')));
    await tester.pump();
    expect(stores.audioEffectStore.calls.last, 'ear:false');
    expect(client.earCalls, 0);
  });

  testWidgets('host microphone open reapplies saved effects', (tester) async {
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, stores: stores);
    session.start();
    lounge.emitConnected();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(stores.deviceStore.openCount, 1);
    expect(stores.audioEffectStore.calls, contains('changer:none'));
    expect(stores.audioEffectStore.calls, contains('reverb:none'));
    expect(stores.audioEffectStore.calls, contains('ear:false'));
    expect(client.earCalls, 0);

    session.release();
    await tester.pump();
  });
}
