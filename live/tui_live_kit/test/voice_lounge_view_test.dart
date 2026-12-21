import 'package:tencent_live_uikit/src/voicelounge/living/confirm/voice_lounge_confirmation.dart';
import 'dart:io';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/aitranscriber/voice_lounge_ai_transcriber_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/audioeffect/voice_lounge_audio_effect_panel.dart';
import 'package:tencent_live_uikit/src/common/ui/voice_lounge_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_live_uikit/src/common/theme/bottom_sheet_background_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/bottombar/voice_lounge_bottom_bar.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/bottombar/voice_lounge_living_more_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/end/voice_lounge_audience_end_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/music/voice_lounge_music_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/topbar/voice_lounge_top_bar.dart';
import 'package:tencent_live_uikit/src/voicelounge/prepare/voice_lounge_prepare_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/prepare/voice_lounge_seat_preview_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_session.dart';
import 'package:tencent_live_uikit/src/voicelounge/summary/voice_lounge_summary_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/theme/voice_lounge_background_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/voice_lounge_settings.dart';
import 'package:tencent_live_uikit/src/common/live_kit_resources.dart';
import 'package:tencent_live_uikit/src/common/like/like_animation_view.dart';
import 'package:tencent_live_uikit/src/voicelounge/living/like/voice_lounge_like_button.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/theme/voice_lounge_theme_select_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/settings/seatlayout/voice_lounge_seat_layout_panel.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_view.dart';
import 'support/voice_lounge_fakes.dart';

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    const MethodChannel permissions =
        MethodChannel('flutter.baseflow.com/permissions/methods');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      permissions,
      (MethodCall call) async {
        if (call.method == 'checkPermissionStatus') {
          return 1;
        }
        return <int, int>{0: 1};
      },
    );
  });

  VoiceLoungeSession makeSession(FakeVoiceLounge lounge,
      {bool isCreate = true,
      FakeStoreBinding? stores,
      DateTime Function()? now}) {
    return VoiceLoungeSession(
      liveID: 'voice_42',
      role: isCreate ? VoiceLoungeRole.host : VoiceLoungeRole.audience,
      lounge: lounge,
      stores: stores ?? FakeStoreBinding(),
      identity: const FakeIdentity(),
      now: now,
    );
  }

  testWidgets('create mode opens on prepare with start action', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final VoiceLoungeSession session = makeSession(lounge);

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceLoungeView(
          liveID: 'voice_42',
          role: VoiceLoungeRole.host,
          session: session,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(VoiceLoungePrepareView), findsOneWidget);
    expect(
        find.text(vl('tuilivekit.voicelounge.prepare.start')), findsOneWidget);
    expect(find.byType(VoiceLoungeSummaryView), findsNothing);
    session.dispose();
  });

  testWidgets('connected state switches prepare to living', (tester) async {
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final VoiceLoungeSession session = makeSession(lounge);
    session.start();

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceLoungeView(
          liveID: 'voice_42',
          role: VoiceLoungeRole.host,
          session: session,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(VoiceLoungePrepareView), findsOneWidget);

    lounge.emitConnected();
    await tester.pump();
    expect(session.stage, VoiceLoungeStage.living);
    expect(find.byType(VoiceLoungePrepareView), findsNothing);
    session.dispose();
  });

  testWidgets('host end event switches to summary', (tester) async {
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final VoiceLoungeSession session = makeSession(lounge);
    session.start();
    lounge.emitConnected();

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceLoungeView(
          liveID: 'voice_42',
          role: VoiceLoungeRole.host,
          session: session,
        ),
      ),
    );
    await tester.pump();
    lounge.emitEnded();
    await tester.pump();
    expect(find.byType(VoiceLoungeSummaryView), findsOneWidget);
    session.dispose();
  });

  testWidgets('summary freezes Native wall time when SDK duration is empty',
      (tester) async {
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    DateTime now = DateTime(2026, 11, 28, 10);
    final VoiceLoungeSession session = makeSession(lounge, now: () => now);
    session.start();
    lounge.emitConnected();
    now = now.add(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceLoungeView(
          liveID: 'voice_42',
          role: VoiceLoungeRole.host,
          session: session,
        ),
      ),
    );
    await tester.pump();
    lounge.emitEnded();
    await tester.pump();

    expect(find.byType(VoiceLoungeSummaryView), findsOneWidget);
    expect(find.text('00:00:05'), findsOneWidget);
    now = now.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('00:00:05'), findsOneWidget);
    expect(session.summaryDuration, 5);
    session.dispose();
  });

  testWidgets('audience end event shows audience end page', (tester) async {
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final VoiceLoungeSession session = makeSession(lounge, isCreate: false);
    session.start();

    await tester.pumpWidget(
      MaterialApp(
        home: VoiceLoungeView(
          liveID: 'voice_42',
          role: VoiceLoungeRole.audience,
          session: session,
        ),
      ),
    );
    await tester.pump();
    lounge.emitEnded();
    await tester.pump();
    expect(find.byType(VoiceLoungeAudienceEndView), findsOneWidget);
    expect(
      find.text(vl('tuilivekit.voicelounge.audience_end.title')),
      findsOneWidget,
    );
    session.dispose();
  });

  for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) {
    for (final Size size in <Size>[
      const Size(320, 640),
      const Size(390, 844)
    ]) {
      testWidgets('prepare ${layout.rawValue} fits ${size.width} wide screen',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
        session.updateConfig(session.config.copyWith(seatLayout: layout));
        await tester.pumpWidget(MaterialApp(
            home: VoiceLoungeView(
                liveID: 'voice_42',
                role: VoiceLoungeRole.host,
                session: session)));
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
        final Finder preview = find.byType(VoiceLoungeSeatPreviewView);
        expect(preview, findsOneWidget);
        final Finder microphones =
            find.descendant(of: preview, matching: find.byType(Image));
        expect(
            microphones,
            layout == VoiceLoungeSeatLayout.duo
                ? findsNothing
                : findsNWidgets(8));
        for (final Image image in tester.widgetList<Image>(microphones)) {
          expect((image.image as AssetImage).assetName,
              'assets/livekit_voiceprepare_seat_mic.png');
          expect(image.width, 16);
          expect(image.height, 16);
          expect(image.color, const Color(0x66FFFFFF));
        }
        if (layout != VoiceLoungeSeatLayout.duo) {
          final int start = layout == VoiceLoungeSeatLayout.twoV8 ? 2 : 1;
          for (int index = start; index < start + 8; index++) {
            final Finder label = find.descendant(
                of: preview,
                matching: find.text(vlFormat(
                    'tuilivekit.voicelounge.prepare.seat_label',
                    <String>['$index'])));
            expect(label, findsOneWidget);
            expect(tester.widget<Text>(label).style!.fontSize, 12);
          }
        }
        expect(find.text(vl('tuilivekit.voicelounge.prepare.background')),
            findsOneWidget);
        expect(find.text(vl('tuilivekit.voicelounge.common.more')),
            findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      });
    }
  }

  testWidgets('background sheet updates the original session and actual asset',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeView(
            liveID: 'voice_42',
            role: VoiceLoungeRole.host,
            session: session)));
    await tester.pump();
    await tester
        .tap(find.text(vl('tuilivekit.voicelounge.prepare.background')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(VoiceLoungeThemeSelectPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
    final Finder selected =
        find.byKey(const ValueKey<String>('voice_lounge_background_cyberpunk'));
    await tester.ensureVisible(selected);
    await tester.tap(selected);
    await tester.pump(const Duration(milliseconds: 100));
    expect(session.config.background, VoiceLoungeBackground.cyberpunk);
    expect(find.byType(VoiceLoungeBackgroundView), findsOneWidget);
    expect(
        tester
            .widget<VoiceLoungeBackgroundView>(
                find.byType(VoiceLoungeBackgroundView))
            .background,
        VoiceLoungeBackground.cyberpunk);
    Navigator.of(tester.element(find.byType(VoiceLoungeThemeSelectPanel)))
        .pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });

  testWidgets(
      'more opens layout sheet and applies layout without confirm button',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeView(
            liveID: 'voice_42',
            role: VoiceLoungeRole.host,
            session: session)));
    await tester.pump();
    await tester.tap(find.text(vl('tuilivekit.voicelounge.common.more')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(vl('tuilivekit.voicelounge.prepare.more_layout')),
        findsOneWidget);
    expect(find.text(vl('tuilivekit.voicelounge.prepare.more_caption')),
        findsNothing);
    expect(find.text(vl('tuilivekit.voicelounge.prepare.more_audio')),
        findsOneWidget);
    expect(find.text(vl('tuilivekit.voicelounge.living.bgm')), findsNothing);
    expect(
        find.byKey(
            const ValueKey<String>('tuilivekit.voicelounge.audio.changer')),
        findsNothing);
    await tester
        .tap(find.text(vl('tuilivekit.voicelounge.prepare.more_layout')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(VoiceLoungeSeatLayoutPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester
        .tap(find.byKey(const ValueKey<String>('voice_lounge_layout_duo')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(session.config.seatLayout, VoiceLoungeSeatLayout.duo);
    expect(find.byType(VoiceLoungeSeatLayoutPanel), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_seat_2')),
        findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });

  testWidgets('audience like sends once and floats from the button',
      (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session =
        makeSession(lounge, isCreate: false, stores: stores);
    session.start();
    lounge.emitConnected();
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeView(
            liveID: 'voice_42',
            role: VoiceLoungeRole.audience,
            session: session)));
    await tester.pump();

    final Finder reactions = find.descendant(
        of: find.byType(LikeAnimationView), matching: find.byType(Image));
    final Finder likeButton = find.byType(VoiceLoungeLikeButton);
    expect(likeButton, findsOneWidget);
    expect(
        find.descendant(
            of: likeButton,
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).gradient
                    is RadialGradient)),
        findsWidgets);
    expect(
        find.descendant(
            of: likeButton,
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'assets/livekit_voicelounge_like_thumb.png')),
        findsOneWidget);
    expect(reactions, findsNothing);
    await tester.tap(find.byType(VoiceLoungeLikeButton));
    await tester.pump();
    expect(stores.likeStore.sentCounts, <int>[1]);
    expect(reactions, findsWidgets);
    final Image image = tester.widget<Image>(reactions.first);
    expect(
        LikeAnimationController.likeDrawables.any((name) =>
            (image.image as AssetImage).assetName == 'assets/$name.png'),
        isTrue);
    final Positioned reaction = tester.widget<Positioned>(find.descendant(
        of: find.byType(LikeAnimationView),
        matching: find.byWidgetPredicate((widget) =>
            widget is Positioned &&
            widget.width == LikeAnimationController.buttonClickIconSize)));
    final Offset origin = tester.getCenter(find.byType(VoiceLoungeLikeButton)) -
        tester.getTopLeft(find.byType(LikeAnimationView));
    expect(reaction.left! + LikeAnimationController.buttonClickIconSize / 2,
        closeTo(origin.dx, 5.1));
    expect(reaction.top! + LikeAnimationController.buttonClickIconSize / 2,
        closeTo(origin.dy, 0.1));
    await tester.pump(const Duration(seconds: 2));
    expect(reactions, findsNothing);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'audience top bar nests follow in host capsule and stacks avatars',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session =
        makeSession(lounge, isCreate: false, stores: stores);
    addTearDown(session.dispose);
    lounge.loungeState.currentLoungeValue.value = LoungeInfo(
        liveID: 'voice_42',
        ownerInfo: LiveUserInfo(userID: 'host_9', userName: 'Janny'));
    stores.audienceStore.liveAudienceState.audienceList.value = <LiveUserInfo>[
      LiveUserInfo(userID: 'a'),
      LiveUserInfo(userID: 'b'),
      LiveUserInfo(userID: 'c'),
    ];
    int audienceTaps = 0;
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeScope(
            session: session,
            child: Scaffold(
                body: VoiceLoungeTopBar(
                    onLeave: () {}, onAudienceTap: () => audienceTaps++)))));
    await tester.pump();

    final Finder follow =
        find.byKey(const ValueKey<String>('voice_lounge_follow_host_9'));
    expect(follow, findsOneWidget);
    final Iterable<Container> capsuleAncestors = tester.widgetList<Container>(
        find.ancestor(of: follow, matching: find.byType(Container)));
    expect(
        capsuleAncestors.any((Container container) =>
            container.decoration is BoxDecoration &&
            (container.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(23)),
        isTrue);

    final Finder audience =
        find.byKey(const ValueKey<String>('voice_lounge_audience_list'));
    expect(audience, findsOneWidget);
    final List<double> lefts = tester
        .widgetList<Positioned>(
            find.descendant(of: audience, matching: find.byType(Positioned)))
        .map((Positioned widget) => widget.left!)
        .toList()
      ..sort();
    expect(lefts, <double>[0, 17, 34]);
    expect(
        tester.getSize(
            find.descendant(of: audience, matching: find.byType(Stack))),
        const Size(60, 26));
    expect(
        find.descendant(
            of: audience,
            matching: find.byWidgetPredicate((widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
                (widget.decoration as BoxDecoration).border != null)),
        findsNWidgets(3));
    expect(find.descendant(of: audience, matching: find.text('0')),
        findsOneWidget);
    await tester.tap(audience);
    await tester.pump();
    expect(audienceTaps, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('host top bar keeps the audience count pill', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, stores: stores);
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeScope(
            session: session,
            child: Scaffold(
                body:
                    VoiceLoungeTopBar(onLeave: () {}, onAudienceTap: () {})))));
    await tester.pump();
    final Finder audience =
        find.byKey(const ValueKey<String>('voice_lounge_audience_list'));
    expect(find.descendant(of: audience, matching: find.text('0')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('voice_lounge_follow_42')),
        findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('host and audience capsules keep the same gap to audience entry',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<double> gap(bool isHost) async {
      final FakeVoiceLounge lounge = FakeVoiceLounge();
      final FakeStoreBinding stores = FakeStoreBinding();
      final VoiceLoungeSession session =
          makeSession(lounge, isCreate: isHost, stores: stores);
      addTearDown(session.dispose);
      lounge.loungeState.currentLoungeValue.value = LoungeInfo(
          liveID: 'voice_42',
          ownerInfo: LiveUserInfo(userID: 'host_9', userName: 'Janny'));
      stores.audienceStore.liveAudienceState.audienceList.value =
          <LiveUserInfo>[
        LiveUserInfo(userID: 'a'),
        LiveUserInfo(userID: 'b'),
        LiveUserInfo(userID: 'c'),
      ];
      await tester.pumpWidget(MaterialApp(
          home: VoiceLoungeScope(
              session: session,
              child: Scaffold(
                  body: VoiceLoungeTopBar(
                      onLeave: () {}, onAudienceTap: () {})))));
      await tester.pump();
      final Finder capsule = find.byWidgetPredicate((Widget widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).borderRadius ==
              BorderRadius.circular(23));
      final Finder audience =
          find.byKey(const ValueKey<String>('voice_lounge_audience_list'));
      return tester.getTopLeft(audience).dx -
          tester.getTopRight(capsule.first).dx;
    }

    final double hostGap = await gap(true);
    await tester.pumpWidget(const SizedBox.shrink());
    final double audienceGap = await gap(false);
    expect((hostGap - audienceGap).abs(), lessThan(6));
    expect(hostGap, lessThan(20));
    expect(audienceGap, lessThan(20));
    expect(tester.takeException(), isNull);
  });

  for (final bool isHost in <bool>[true, false]) {
    for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) {
      testWidgets(
          'living ${layout.rawValue} ${isHost ? 'host' : 'audience'} fits narrow screen',
          (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final FakeVoiceLounge lounge = FakeVoiceLounge();
        final VoiceLoungeSession session =
            makeSession(lounge, isCreate: isHost);
        session.updateConfig(session.config.copyWith(seatLayout: layout));
        session.start();
        lounge.emitConnected();
        await tester.pumpWidget(MaterialApp(
            home: VoiceLoungeView(
                liveID: 'voice_42',
                role: isHost
                    ? VoiceLoungeRole.host
                    : VoiceLoungeRole.audience,
                session: session)));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('HiFi'), findsNothing);
        expect(
            find.text(vl('tuilivekit.voicelounge.living.bgm')), findsNothing);
        expect(find.text(vl('tuilivekit.voicelounge.prepare.more_audio')),
            findsNothing);
        expect(
            find.byKey(
                const ValueKey<String>('tuilivekit.voicelounge.audio.changer')),
            findsOneWidget);
        expect(find.text(vl('tuilivekit.voicelounge.audio.changer')),
            isHost ? findsOneWidget : findsNothing);
        expect(find.text(vl('tuilivekit.voicelounge.common.more')),
            isHost ? findsOneWidget : findsNothing);
        if (isHost) {
          final Finder comic =
              find.byKey(const ValueKey<String>('voice_lounge_host_comic'));
          expect(
              find.descendant(
                  of: comic,
                  matching:
                      find.text(vl('tuilivekit.voicelounge.coguest.title'))),
              findsOneWidget);
          expect(
              find.descendant(
                  of: comic,
                  matching: find.byWidgetPredicate((widget) =>
                      widget is Container &&
                      widget.decoration is BoxDecoration &&
                      (widget.decoration as BoxDecoration).shape ==
                          BoxShape.circle)),
              findsNothing);
          final Finder bar = find.byType(VoiceLoungeBottomBar);
          expect(find.descendant(of: bar, matching: find.byType(ShaderMask)),
              findsNWidgets(2));
          final Finder changer = find.byKey(
              const ValueKey<String>('tuilivekit.voicelounge.audio.changer'));
          expect(
              find.descendant(of: changer, matching: find.byType(CustomPaint)),
              findsOneWidget);
          expect(find.descendant(of: changer, matching: find.byType(Image)),
              findsNothing);
          expect(
              find.descendant(
                  of: changer,
                  matching: find.byWidgetPredicate((widget) =>
                      widget is Container &&
                      widget.decoration is BoxDecoration &&
                      (widget.decoration as BoxDecoration).color ==
                          const Color(0xFFFF536F))),
              findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      });
    }
  }

  for (final Size size in <Size>[const Size(320, 640), const Size(390, 844)]) {
    testWidgets(
        'living host more routes audio, music, layout and comment at ${size.width}',
        (tester) async {
      tester.view.physicalSize = size;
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
          home: VoiceLoungeView(
              liveID: 'voice_42',
              role: VoiceLoungeRole.host,
              session: session)));
      await tester.pump();

      Future<void> openMore() async {
        await tester.tap(find.text(vl('tuilivekit.voicelounge.common.more')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(VoiceLoungeLivingMorePanel), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      Future<void> closeSheet() async {
        await tester.tapAt(const Offset(8, 8));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(BottomSheetBackgroundView), findsNothing);
      }

      await openMore();
      final Finder more = find.byType(VoiceLoungeLivingMorePanel);
      final List<String> labels = tester
          .widgetList<Text>(
              find.descendant(of: more, matching: find.byType(Text)))
          .map((text) => text.data!)
          .toList();
      expect(labels, <String>[
        vl('tuilivekit.voicelounge.living.sound_settings'),
        vl('tuilivekit.voicelounge.living.bgm'),
        vl('tuilivekit.voicelounge.living.audio_setting'),
        vl('tuilivekit.voicelounge.living.interaction_features'),
        vl('tuilivekit.voicelounge.living.layout_setting'),
        vl('tuilivekit.voicelounge.living.comment'),
      ]);
      final Finder musicItem =
          find.byKey(const ValueKey<String>('voice_lounge_more_music'));
      final Finder audioItem =
          find.byKey(const ValueKey<String>('voice_lounge_more_audio'));
      final Finder layoutItem =
          find.byKey(const ValueKey<String>('voice_lounge_more_layout'));
      final Finder commentItem =
          find.byKey(const ValueKey<String>('voice_lounge_more_comment'));
      expect(find.byKey(const ValueKey<String>('voice_lounge_more_caption')),
          findsNothing);
      expect(find.descendant(of: audioItem, matching: find.byType(CustomPaint)),
          findsOneWidget);
      expect(find.descendant(of: audioItem, matching: find.byType(Image)),
          findsNothing);
      expect(tester.getTopLeft(musicItem).dx, tester.getTopLeft(layoutItem).dx);
      expect(
          tester.getTopLeft(audioItem).dx, tester.getTopLeft(commentItem).dx);
      expect(tester.getTopLeft(layoutItem).dy,
          greaterThan(tester.getBottomLeft(musicItem).dy));
      final Finder plates = find.descendant(
          of: more,
          matching: find.byWidgetPredicate((widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle));
      expect(plates, findsNWidgets(4));
      for (final Element plate in plates.evaluate()) {
        expect(tester.getSize(find.byWidget(plate.widget)), const Size(58, 58));
      }
      expect(
          find.descendant(
              of: more, matching: find.byType(VoiceLoungeSheetHeader)),
          findsNothing);
      expect(
          find.descendant(
              of: more,
              matching: find.text(vl('tuilivekit.voicelounge.living.pause'))),
          findsNothing);
      await tester
          .tap(find.text(vl('tuilivekit.voicelounge.living.layout_setting')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeLivingMorePanel), findsNothing);
      expect(find.byType(VoiceLoungeSeatLayoutPanel), findsOneWidget);
      expect(
          VoiceLoungeScope.of(
              tester.element(find.byType(VoiceLoungeSeatLayoutPanel))),
          same(session));
      await closeSheet();

      await openMore();
      await tester
          .tap(find.text(vl('tuilivekit.voicelounge.living.audio_setting')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeLivingMorePanel), findsNothing);
      expect(find.byType(VoiceLoungeAudioEffectPanel), findsOneWidget);
      expect(
          tester
              .widget<VoiceLoungeSheetHeader>(
                  find.byType(VoiceLoungeSheetHeader))
              .title,
          vl('tuilivekit.voicelounge.living.audio_setting'));
      expect(
          VoiceLoungeScope.of(
              tester.element(find.byType(VoiceLoungeAudioEffectPanel))),
          same(session));
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_effect_r_ktv')));
      await tester.pump();
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')));
      await tester.pump();
      expect(stores.audioEffectStore.calls,
          containsAll(<String>['reverb:ktv', 'ear:true']));
      await closeSheet();

      await tester.tap(find.byKey(
          const ValueKey<String>('tuilivekit.voicelounge.audio.changer')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeAudioEffectPanel), findsOneWidget);
      expect(
          tester
              .widget<VoiceLoungeSheetHeader>(
                  find.byType(VoiceLoungeSheetHeader))
              .title,
          vl('tuilivekit.voicelounge.living.audio_setting'));
      expect(find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('voice_lounge_effect_r_ktv')),
          findsOneWidget);
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_effect_v_kid')));
      await tester.pump();
      expect(stores.audioEffectStore.calls.last, 'changer:child');
      expect(stores.audioEffectStore.audioEffectState.audioReverbType.value,
          AudioReverbType.ktv);
      expect(stores.audioEffectStore.audioEffectState.isEarMonitorOpened.value,
          isTrue);
      await closeSheet();

      await openMore();
      await tester
          .tap(find.text(vl('tuilivekit.voicelounge.living.audio_setting')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
          find.byKey(const ValueKey<String>('voice_lounge_effect_check_v_kid')),
          findsOneWidget);
      await closeSheet();

      await openMore();
      expect(find.byKey(const ValueKey<String>('voice_lounge_more_caption')),
          findsNothing);
      expect(stores.transcriberStore.calls, isEmpty);
      expect(stores.audioEffectStore.audioEffectState.audioChangerType.value,
          AudioChangerType.child);
      expect(stores.audioEffectStore.audioEffectState.audioReverbType.value,
          AudioReverbType.ktv);
      expect(stores.audioEffectStore.audioEffectState.isEarMonitorOpened.value,
          isTrue);
      await tester.tap(find.text(vl('tuilivekit.voicelounge.living.bgm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeLivingMorePanel), findsNothing);
      expect(find.byType(VoiceLoungeMusicView), findsOneWidget);
      expect(
          VoiceLoungeScope.of(
              tester.element(find.byType(VoiceLoungeMusicView))),
          same(session));
      final FakeMusicState music = stores.musicStore.musicState;
      music.musicVolume.value = 74;
      music.playStatus.value = MusicPlayStatus.paused;
      await tester.pump();
      expect(tester.widget<Slider>(find.byType(Slider)).value, 74);
      expect(
          find.descendant(
              of: find.byKey(
                  const ValueKey<String>('voice_lounge_music_track_0')),
              matching: find.byWidgetPredicate((Widget widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName ==
                      'assets/livekit_voicebgm_play.png')),
          findsOneWidget);
      await closeSheet();

      await openMore();
      await tester.tap(find.text(vl('tuilivekit.voicelounge.living.comment')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeLivingMorePanel), findsNothing);
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.tap(find.text(vl('tuilivekit.voicelounge.living.send')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(stores.barrageStore.sentMessages, <String>['Hello']);
      expect(find.byType(BottomSheetBackgroundView), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.release();
    });

    testWidgets(
        'living audience keeps voice changer without exposing host music at ${size.width}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final FakeVoiceLounge lounge = FakeVoiceLounge();
      final FakeStoreBinding stores = FakeStoreBinding();
      final VoiceLoungeSession session =
          makeSession(lounge, stores: stores, isCreate: false);
      addTearDown(session.dispose);
      session.start();
      lounge.emitConnected();
      await tester.pumpWidget(MaterialApp(
          home: VoiceLoungeView(
              liveID: 'voice_42',
              role: VoiceLoungeRole.audience,
              session: session)));
      await tester.pump();
      final Finder bar = find.byType(VoiceLoungeBottomBar);
      final Finder changer = find.byKey(
          const ValueKey<String>('tuilivekit.voicelounge.audio.changer'));
      expect(find.descendant(of: changer, matching: find.byType(CustomPaint)),
          findsOneWidget);
      expect(find.descendant(of: changer, matching: find.byType(Image)),
          findsNothing);
      expect(find.descendant(of: changer, matching: find.byType(ShaderMask)),
          findsOneWidget);
      expect(
          tester.getSize(
              find.descendant(of: changer, matching: find.byType(CustomPaint))),
          const Size(20, 20));
      expect(
          find.descendant(
              of: bar,
              matching: find.text(vl('tuilivekit.voicelounge.common.more'))),
          findsNothing);
      expect(
          find.descendant(
              of: bar,
              matching: find.text(vl('tuilivekit.voicelounge.living.bgm'))),
          findsNothing);
      await tester.tap(changer);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(VoiceLoungeAudioEffectPanel), findsOneWidget);
      expect(
          tester
              .widget<VoiceLoungeSheetHeader>(
                  find.byType(VoiceLoungeSheetHeader))
              .title,
          vl('tuilivekit.voicelounge.living.audio_setting'));
      expect(find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')),
          findsOneWidget);
      expect(find.byKey(const ValueKey<String>('voice_lounge_effect_r_ktv')),
          findsOneWidget);
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_effect_v_kid')));
      await tester.pump();
      expect(stores.audioEffectStore.calls, <String>['changer:child']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.release();
    });
  }

  for (final Size size in <Size>[const Size(320, 640), const Size(390, 844)]) {
    for (final bool audio in <bool>[false, true]) {
      testWidgets(
          '${audio ? 'audio' : 'caption'} sheet reuses Live gradient at ${size.width}',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final FakeStoreBinding stores = FakeStoreBinding();
        final VoiceLoungeSession session =
            makeSession(FakeVoiceLounge(), stores: stores);
        await tester.pumpWidget(MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                      body: TextButton(
                        onPressed: () => showVoiceLoungeSheet<void>(
                            context: context,
                            session: session,
                            builder: (context) => audio
                                ? const VoiceLoungeAudioEffectPanel()
                                : const VoiceLoungeAITranscriberPanel()),
                        child: const Text('Open sheet'),
                      ),
                    ))));
        await tester.tap(find.text('Open sheet'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final Finder background = find.byType(BottomSheetBackgroundView);
        expect(background, findsOneWidget);
        expect(BottomSheetTheme.isEnabled(tester.element(background)), isTrue);
        final Rect bounds = tester.getRect(background);
        expect(bounds.bottom, closeTo(size.height, 1));
        expect(bounds.height, lessThan(size.height));
        expect(bounds.width, closeTo(size.width, 1));
        expect(tester.takeException(), isNull);
        if (audio) {
          await tester.tap(
              find.byKey(const ValueKey<String>('voice_lounge_effect_r_ktv')));
          await tester.pump();
          expect(stores.audioEffectStore.calls, contains('reverb:ktv'));
          await tester.tap(
              find.byKey(const ValueKey<String>('voice_lounge_ear_monitor')));
          await tester.pump();
          expect(stores.audioEffectStore.calls, contains('ear:true'));
        } else {
          await tester.tap(find
              .byKey(const ValueKey<String>('voice_lounge_caption_original')));
          await tester.pump();
          expect(session.config.transcriberShowOriginal, isTrue);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        session.dispose();
      });
    }
  }

  for (final Size size in <Size>[const Size(320, 640), const Size(390, 844)]) {
    testWidgets(
        'music sizes to its tracks and audio keeps independently scrollable content at ${size.width}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      final double originalAudioHeight =
          VoiceLoungeAudioEffectPanel.panelHeight;
      addTearDown(() {
        VoiceLoungeAudioEffectPanel.panelHeight = originalAudioHeight;
      });
      final FakeVoiceLounge lounge = FakeVoiceLounge();
      final FakeStoreBinding stores = FakeStoreBinding();
      final VoiceLoungeSession session = makeSession(lounge, stores: stores);
      addTearDown(session.dispose);
      session.start();
      lounge.emitConnected();
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                    body: Column(children: <Widget>[
                      TextButton(
                          onPressed: () => showVoiceLoungeSheet<void>(
                              context: context,
                              session: session,
                              builder: (context) =>
                                  const VoiceLoungeMusicView()),
                          child: const Text('Music')),
                      TextButton(
                          onPressed: () => showVoiceLoungeSheet<void>(
                              context: context,
                              session: session,
                              builder: (context) =>
                                  const VoiceLoungeAudioEffectPanel()),
                          child: const Text('Audio')),
                    ]),
                  ))));
      Future<void> open(String label) async {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> close() async {
        await tester.tapAt(const Offset(8, 8));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await open('Music');
      final Finder musicPanel =
          find.byKey(const ValueKey<String>('voice_lounge_music_fixed_height'));
      expect(tester.getSize(musicPanel).height, 364);
      expect(VoiceLoungeMusicView.panelHeight, 364);
      expect(VoiceLoungeAudioEffectPanel.panelHeight, 440);
      expect(
          find.descendant(of: musicPanel, matching: find.byIcon(Icons.close)),
          findsNothing);
      final Finder musicHeader =
          find.byKey(const ValueKey<String>('voice_lounge_music_header'));
      final Rect originalHeader = tester.getRect(musicHeader);
      stores.musicStore.musicState.playURL.value =
          'https://dldir1.qq.com/hudongzhibo/TUIKit/resource/music/WonderWorld.mp3';
      stores.musicStore.musicState.playStatus.value = MusicPlayStatus.loading;
      stores.musicStore.musicState.musicVolume.value = 74;
      await tester.pump();
      expect(tester.getSize(musicPanel).height, 364);
      expect(tester.getRect(musicHeader), originalHeader);
      expect(tester.widget<Slider>(find.byType(Slider)).value, 74);
      final Finder current =
          find.byKey(const ValueKey<String>('voice_lounge_music_track_2'));
      expect(
          find.descendant(
              of: current,
              matching: find.byWidgetPredicate((Widget widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName ==
                      'assets/livekit_voicebgm_pause.png')),
          findsOneWidget);
      for (int index = 0; index < 4; index++) {
        expect(find.byKey(ValueKey<String>('voice_lounge_music_track_$index')),
            findsOneWidget);
      }
      await close();
      await open('Music');
      expect(tester.getSize(musicPanel).height, 364);
      final Rect header = tester.getRect(musicHeader);
      final Rect toolbar = tester.getRect(
          find.byKey(const ValueKey<String>('voice_lounge_music_toolbar')));
      final Finder list =
          find.byKey(const ValueKey<String>('voice_lounge_music_list'));
      await tester.drag(list, const Offset(0, -170));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
          tester
              .state<ScrollableState>(
                  find.descendant(of: list, matching: find.byType(Scrollable)))
              .position
              .pixels,
          0);
      expect(tester.getRect(musicHeader), header);
      expect(
          tester.getRect(
              find.byKey(const ValueKey<String>('voice_lounge_music_toolbar'))),
          toolbar);
      expect(tester.getSize(musicPanel).height, 364);
      await close();
      await open('Audio');
      final Finder audioPanel =
          find.byKey(const ValueKey<String>('voice_lounge_audio_fixed_height'));
      final Finder audioHeader =
          find.byKey(const ValueKey<String>('voice_lounge_audio_header'));
      final Rect fixedHeader = tester.getRect(audioHeader);
      expect(tester.getSize(audioPanel).height, 440);
      expect(
          find.descendant(of: audioPanel, matching: find.byIcon(Icons.close)),
          findsNothing);
      final Finder scroll =
          find.byKey(const ValueKey<String>('voice_lounge_audio_scroll'));
      final Finder card = find
          .byKey(const ValueKey<String>('voice_lounge_audio_settings_card'));
      final double originalTop = tester.getTopLeft(card).dy;
      await tester.drag(scroll, const Offset(0, -170));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getTopLeft(card).dy, originalTop);
      expect(tester.getRect(audioHeader), fixedHeader);
      expect(tester.getSize(audioPanel).height, 440);
      expect(
          tester
              .state<ScrollableState>(find
                  .descendant(of: scroll, matching: find.byType(Scrollable))
                  .first)
              .position
              .pixels,
          0);
      await close();
      VoiceLoungeAudioEffectPanel.panelHeight = 320;
      await open('Audio');
      final Rect reducedHeader = tester.getRect(audioHeader);
      final double reducedTop = tester.getTopLeft(card).dy;
      await tester.drag(scroll, const Offset(0, -170));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.getTopLeft(card).dy, lessThan(reducedTop));
      expect(tester.getRect(audioHeader), reducedHeader);
      expect(tester.getSize(audioPanel).height, 320);
      expect(VoiceLoungeMusicView.panelHeight, 364);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.release();
    });
  }

  testWidgets(
      'music list controls select tracks, react to SDK state and respect playback modes',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final Directory cache = (await tester.runAsync(() async {
      final Directory directory =
          await Directory.systemTemp.createTemp('voice-lounge-modes-');
      await File('${directory.path}/livekit_voicebgm_rain.mp3')
          .writeAsString('fake-music');
      return directory;
    }))!;
    const MethodChannel provider =
        MethodChannel('plugins.flutter.io/path_provider');
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(provider, (_) async => cache.path);
    addTearDown(() async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(provider, null);
      await cache.delete(recursive: true);
    });
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, stores: stores);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () => showVoiceLoungeSheet<void>(
                      context: context,
                      session: session,
                      builder: (context) => const VoiceLoungeMusicView()),
                  child: const Text('Open music'),
                )))));
    Future<void> open() async {
      await tester.tap(find.text('Open music'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    await open();
    final FakeMusicStore music = stores.musicStore;
    final Finder first =
        find.byKey(const ValueKey<String>('voice_lounge_music_track_0'));
    await tester.tap(first);
    await tester.pump();
    expect(music.started.single.path, endsWith('PositiveHappyAdvertising.mp3'));
    expect(music.started.single.loopCount, 0);
    expect(
        find.descendant(
            of: first,
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'assets/livekit_voicebgm_pause.png')),
        findsOneWidget);
    await tester.tap(first);
    await tester.pump();
    expect(music.calls.last, 'pause');
    expect(
        find.descendant(
            of: first,
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'assets/livekit_voicebgm_play.png')),
        findsOneWidget);
    await tester.tap(first);
    await tester.pump();
    expect(music.calls.last, 'resume');
    await tester
        .tap(find.byKey(const ValueKey<String>('voice_lounge_music_next')));
    await tester.pump();
    expect(music.started.last.path, endsWith('SadCinematicPiano.mp3'));
    await tester
        .tap(find.byKey(const ValueKey<String>('voice_lounge_music_previous')));
    await tester.pump();
    expect(music.started.last.path, endsWith('PositiveHappyAdvertising.mp3'));
    final Finder mode =
        find.byKey(const ValueKey<String>('voice_lounge_music_mode'));
    await tester.tap(mode);
    await tester.pump();
    expect(
        find.descendant(
            of: mode,
            matching: find.text(vl('tuilivekit.voicelounge.bgm.mode_single'))),
        findsOneWidget);
    final String? original = music.started.last.path;
    final int count = music.started.length;
    music.complete();
    await tester.pump();
    expect(music.started.length, count + 1);
    expect(music.started.last.path, original);
    await tester.tap(mode);
    await tester.pump();
    final int beforeShuffle = music.started.length;
    await tester.runAsync(() async {
      await tester
          .tap(find.byKey(const ValueKey<String>('voice_lounge_music_next')));
      for (int attempt = 0;
          attempt < 20 && music.started.length == beforeShuffle;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pump();
    expect(music.started.length, beforeShuffle + 1);
    expect(music.started.last.path, isNot(original));
    await tester
        .tap(find.byKey(const ValueKey<String>('voice_lounge_music_previous')));
    await tester.pump();
    expect(music.started.last.path, original);
    await tester.tap(mode);
    await tester.pump();
    music.complete();
    await tester.pump();
    expect(music.started.last.path, endsWith('SadCinematicPiano.mp3'));
    tester.widget<Slider>(find.byType(Slider)).onChanged!(81);
    await tester.pump();
    expect(music.calls.last, 'volume:81');
    final int stopCount = music.calls.where((call) => call == 'stop').length;
    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(music.listeners, hasLength(1));
    expect(music.calls.where((call) => call == 'stop').length, stopCount);
    await open();
    expect(
        find.descendant(
            of: find
                .byKey(const ValueKey<String>('voice_lounge_music_track_1')),
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'assets/livekit_voicebgm_pause.png')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    music.complete();
    await tester.pump();
    expect(music.started.last.path, endsWith('WonderWorld.mp3'));
    session.musicPlayback?.setSuspended(true);
    expect(music.musicState.playStatus.value, MusicPlayStatus.paused);
    session.musicPlayback?.setSuspended(false);
    expect(music.musicState.playStatus.value, MusicPlayStatus.playing);
    await tester.pumpWidget(const SizedBox());
    session.release();
    expect(music.listeners, isEmpty);
    expect(music.musicState.playStatus.value, MusicPlayStatus.idle);
  });

  testWidgets(
      'bundled rain is passed to MusicStore as an existing native file path',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final Directory directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('voice-lounge-rain-')))!;
    const MethodChannel provider =
        MethodChannel('plugins.flutter.io/path_provider');
    binding.defaultBinaryMessenger
        .setMockMethodCallHandler(provider, (_) async => directory.path);
    addTearDown(() async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(provider, null);
      await directory.delete(recursive: true);
    });
    final FakeVoiceLounge lounge = FakeVoiceLounge();
    final FakeStoreBinding stores = FakeStoreBinding();
    final VoiceLoungeSession session = makeSession(lounge, stores: stores);
    addTearDown(session.dispose);
    session.start();
    lounge.emitConnected();
    await tester.pumpWidget(MaterialApp(
        home: VoiceLoungeScope(
            session: session,
            child: const Scaffold(body: VoiceLoungeMusicView()))));
    await tester.runAsync(() async {
      await tester.tap(
          find.byKey(const ValueKey<String>('voice_lounge_music_track_3')));
      for (int attempt = 0;
          attempt < 20 && stores.musicStore.started.isEmpty;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(stores.musicStore.started, hasLength(1));
      final File file = File(stores.musicStore.started.single.path!);
      expect(await file.exists(), isTrue);
      expect(await file.length(), greaterThan(1000000));
      expect(file.path, '${directory.path}/livekit_voicebgm_rain.mp3');
    });
    await tester.pump();
    expect(
        find.descendant(
            of: find
                .byKey(const ValueKey<String>('voice_lounge_music_track_3')),
            matching: find.byWidgetPredicate((Widget widget) =>
                widget is Image &&
                widget.image is AssetImage &&
                (widget.image as AssetImage).assetName ==
                    'assets/livekit_voicebgm_pause.png')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    session.release();
  });

  testWidgets(
      'nested caption language sheet keeps Live gradient and parent state',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final VoiceLoungeSession session = makeSession(FakeVoiceLounge());
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showVoiceLoungeSheet<void>(
                        context: context,
                        session: session,
                        builder: (context) =>
                            const VoiceLoungeAITranscriberPanel()),
                    child: const Text('Open caption'),
                  ),
                ))));
    await tester.tap(find.text('Open caption'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(
        find.byKey(const ValueKey<String>('voice_lounge_caption_language')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheetBackgroundView, skipOffstage: false),
        findsNWidgets(2));
    final Finder japanese =
        find.byKey(const ValueKey<String>('voice_lounge_language_japanese'));
    await tester.ensureVisible(japanese);
    await tester.tap(japanese);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(session.config.transcriberLanguage, TranslationLanguage.japanese);
    expect(find.byType(VoiceLoungeAITranscriberPanel), findsOneWidget);
    expect(find.byType(BottomSheetBackgroundView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });
}
