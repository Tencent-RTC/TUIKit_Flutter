library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:tencent_live_uikit/src/voicelounge/voice_lounge_session.dart';

class FakeVoiceLoungeState implements LoungeState {
  final ValueNotifier<LoungeInfo> currentLoungeValue =
      ValueNotifier<LoungeInfo>(LoungeInfo());
  final ValueNotifier<ConnectState> connectStateValue =
      ValueNotifier<ConnectState>(ConnectState.disconnected);

  @override
  ValueListenable<LoungeInfo> get currentLounge => currentLoungeValue;

  @override
  ValueListenable<ConnectState> get connectState => connectStateValue;
}

class FakeVoiceLounge implements VoiceLounge {
  final FakeVoiceLoungeState loungeState = FakeVoiceLoungeState();
  final List<String> calls = <String>[];
  LoungeListener? boundListener;
  LoungeInfo? lastCreateConfig;
  Map<String, String> lastMetaData = <String, String>{};
  List<String> lastDeletedKeys = <String>[];

  @override
  LoungeState get state => loungeState;

  @override
  void addListener(LoungeListener? listener) {
    boundListener = listener;
    calls.add('addListener');
  }

  @override
  void removeListener(LoungeListener? listener) {
    if (boundListener == listener) {
      boundListener = null;
    }
    calls.add('removeListener');
  }

  @override
  void create(LoungeInfo config) {
    calls.add('create');
    lastCreateConfig = config;
  }

  @override
  void end(String liveID) => calls.add('end:$liveID');

  @override
  void join(String liveID) => calls.add('join:$liveID');

  @override
  void leave() => calls.add('leave');

  @override
  void updateLoungeInfo(
    LoungeInfo config,
    List<LoungeInfoModifyFlag> modifyFlagList,
  ) {
    calls.add('updateLoungeInfo');
  }

  @override
  void setMetaData(Map<String, String> metaData) {
    calls.add('setMetaData');
    lastMetaData = Map<String, String>.from(metaData);
  }

  @override
  void deleteMetaData(List<String> keys) {
    calls.add('deleteMetaData');
    lastDeletedKeys = List<String>.from(keys);
  }

  @override
  void enableAdvancedFeature(String key, Object value) {
    calls.add('enableAdvancedFeature');
  }

  void emitConnected() {
    loungeState.connectStateValue.value = ConnectState.connected;
  }

  void emitError([String message = 'boom']) {
    boundListener?.loungeError?.call(LoungeCode.errorCreateFailed, message);
  }

  void emitEnded() {
    boundListener?.onLoungeEnded?.call(LoungeEndedReason.endedByHost, null);
  }

  void emitKickedOut([String message = 'kicked']) {
    boundListener?.onKickedOut?.call(LoungeKickedOutReason.byAdmin, message);
  }
}

class FakeIdentity implements VoiceLoungeIdentity {
  const FakeIdentity();

  @override
  String get selfUserID => '42';

  @override
  String get nickname => 'Alice';

  @override
  String get avatarURL => '';

  @override
  int get sdkAppID => 1400000001;
}

class FakeSummaryState implements LiveSummaryState {
  @override
  final ValueNotifier<LiveSummaryData> summaryData =
      ValueNotifier<LiveSummaryData>(LiveSummaryData());
}

class FakeSummaryStore implements LiveSummaryStore {
  @override
  final LiveSummaryState liveSummaryState = FakeSummaryState();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeAudienceState implements LiveAudienceState {
  @override
  final ValueNotifier<List<LiveUserInfo>> audienceList =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);

  @override
  final ValueNotifier<int> audienceCount = ValueNotifier<int>(0);

  @override
  final ValueNotifier<List<LiveUserInfo>> adminList =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);

  @override
  final ValueNotifier<List<LiveUserInfo>> messageBannedUserList =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);
}

class FakeAudienceStore implements LiveAudienceStore {
  @override
  final FakeAudienceState liveAudienceState = FakeAudienceState();

  int fetchCount = 0;
  CompletionHandler fetchResult = CompletionHandler();

  @override
  Future<CompletionHandler> fetchAudienceList() async {
    fetchCount++;
    return fetchResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeSeatState implements LiveSeatState {
  @override
  final ValueNotifier<List<SeatInfo>> seatList =
      ValueNotifier<List<SeatInfo>>(<SeatInfo>[]);

  @override
  final ValueNotifier<LiveCanvas> canvas =
      ValueNotifier<LiveCanvas>(LiveCanvas());

  @override
  final ValueNotifier<Map<String, int>> speakingUsers =
      ValueNotifier<Map<String, int>>(<String, int>{});

  @override
  final ValueNotifier<List<AVStatistics>> avStatistics =
      ValueNotifier<List<AVStatistics>>(<AVStatistics>[]);

  @override
  final ValueNotifier<SeatMode> seatMode =
      ValueNotifier<SeatMode>(SeatMode.free);
}

class FakeSeatStore implements LiveSeatStore {
  @override
  final FakeSeatState liveSeatState = FakeSeatState();

  int muteCount = 0;
  int unmuteCount = 0;
  final List<String> calls = <String>[];
  final List<LiveSeatListener> seatListeners = <LiveSeatListener>[];
  CompletionHandler nextResult = CompletionHandler();

  @override
  void addLiveSeatEventListener(LiveSeatListener listener) =>
      seatListeners.add(listener);

  @override
  void removeLiveSeatEventListener(LiveSeatListener listener) =>
      seatListeners.remove(listener);

  @override
  Future<CompletionHandler> lockSeat(int index) async {
    calls.add('lock:$index');
    if (nextResult.isSuccess) {
      liveSeatState.seatList.value = <SeatInfo>[
        for (final SeatInfo seat in liveSeatState.seatList.value)
          if (seat.index == index)
            SeatInfo(index: index, isLocked: true, userInfo: seat.userInfo)
          else
            seat,
      ];
    }
    return nextResult;
  }

  @override
  Future<CompletionHandler> unlockSeat(int index) async {
    calls.add('unlock:$index');
    if (nextResult.isSuccess) {
      liveSeatState.seatList.value = <SeatInfo>[
        for (final SeatInfo seat in liveSeatState.seatList.value)
          if (seat.index == index)
            SeatInfo(index: index, isLocked: false, userInfo: seat.userInfo)
          else
            seat,
      ];
    }
    return nextResult;
  }

  @override
  Future<CompletionHandler> takeSeat(int index) async {
    calls.add('take:$index');
    return nextResult;
  }

  @override
  Future<CompletionHandler> leaveSeat() async {
    calls.add('leave');
    return nextResult;
  }

  @override
  Future<CompletionHandler> kickUserOutOfSeat(String userID) async {
    calls.add('kick:$userID');
    return nextResult;
  }

  @override
  Future<CompletionHandler> unmuteMicrophone() async {
    unmuteCount++;
    return CompletionHandler();
  }

  @override
  void muteMicrophone() => muteCount++;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeBarrageState implements BarrageState {
  @override
  final ValueNotifier<List<Barrage>> messageList =
      ValueNotifier<List<Barrage>>(<Barrage>[]);

  @override
  final ValueNotifier<bool> isMessageDisable = ValueNotifier<bool>(false);
}

class FakeBarrageStore implements BarrageStore {
  @override
  final FakeBarrageState barrageState = FakeBarrageState();

  final List<String> sentMessages = <String>[];

  @override
  void appendLocalTip(Barrage tip) {
    barrageState.messageList.value = <Barrage>[
      ...barrageState.messageList.value,
      tip
    ];
  }

  @override
  Future<CompletionHandler> sendTextMessage({
    required String text,
    Map<String, String>? extensionInfo,
  }) async {
    sentMessages.add(text);
    return CompletionHandler();
  }

  final List<(String, String)> customMessages = <(String, String)>[];

  @override
  Future<CompletionHandler> sendCustomMessage({
    required String businessID,
    required String data,
  }) async {
    customMessages.add((businessID, data));
    return CompletionHandler();
  }

  final List<BarrageListener> barrageListeners = <BarrageListener>[];

  @override
  void addBarrageListener(BarrageListener listener) =>
      barrageListeners.add(listener);

  @override
  void removeBarrageListener(BarrageListener listener) =>
      barrageListeners.remove(listener);

  void emitCustom(Barrage barrage) {
    for (final BarrageListener listener in barrageListeners.toList()) {
      listener.onCustomMessageReceived?.call(barrage);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeGiftState implements GiftState {
  @override
  final ValueNotifier<List<GiftCategory>> usableGifts =
      ValueNotifier<List<GiftCategory>>(<GiftCategory>[]);

  @override
  final ValueNotifier<bool> isGiftEnabled = ValueNotifier<bool>(true);

  @override
  final ValueNotifier<List<GiftStatisticInfo>> userGiftStatisticsList =
      ValueNotifier<List<GiftStatisticInfo>>(<GiftStatisticInfo>[]);
}

class FakeGiftStore implements GiftStore {
  @override
  final GiftState giftState = FakeGiftState();

  final List<GiftListener> giftListeners = <GiftListener>[];

  @override
  void addGiftListener(GiftListener listener) => giftListeners.add(listener);

  @override
  void removeGiftListener(GiftListener listener) =>
      giftListeners.remove(listener);

  void emitReceive(String liveID, Gift gift, int count, LiveUserInfo sender,
      LiveUserInfo? receiver) {
    for (final GiftListener listener in giftListeners.toList()) {
      listener.onReceiveGiftWithReceiver
          ?.call(liveID, gift, count, sender, receiver);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeLikeState implements LikeState {
  @override
  final ValueNotifier<int> totalLikeCount = ValueNotifier<int>(0);
}

class FakeLikeStore implements LikeStore {
  @override
  final LikeState likeState = FakeLikeState();

  final List<int> sentCounts = <int>[];

  @override
  Future<CompletionHandler> sendLike(int count) async {
    sentCounts.add(count);
    return CompletionHandler();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeMusicState implements MusicState {
  @override
  final ValueNotifier<String?> playURL = ValueNotifier<String?>(null);

  @override
  final ValueNotifier<MusicPlayStatus> playStatus =
      ValueNotifier<MusicPlayStatus>(MusicPlayStatus.idle);

  @override
  final ValueNotifier<int> playProgress = ValueNotifier<int>(0);

  @override
  final ValueNotifier<int> totalDuration = ValueNotifier<int>(0);

  @override
  final ValueNotifier<int> musicVolume = ValueNotifier<int>(60);
}

class FakeMusicStore implements MusicStore {
  @override
  final FakeMusicState musicState = FakeMusicState();

  final List<String> calls = <String>[];
  final List<AudioMusicParam> started = <AudioMusicParam>[];
  final Set<MusicListener> listeners = <MusicListener>{};

  @override
  void addMusicListener(MusicListener listener) => listeners.add(listener);

  @override
  void removeMusicListener(MusicListener listener) =>
      listeners.remove(listener);

  @override
  Future<CompletionHandler> startPlay(AudioMusicParam param) async {
    calls.add('start:${param.path}');
    started.add(param);
    musicState.playURL.value = param.path;
    musicState.playProgress.value = 0;
    musicState.playStatus.value = MusicPlayStatus.playing;
    return CompletionHandler();
  }

  @override
  void pausePlay() {
    calls.add('pause');
    musicState.playStatus.value = MusicPlayStatus.paused;
  }

  @override
  void resumePlay() {
    calls.add('resume');
    musicState.playStatus.value = MusicPlayStatus.playing;
  }

  @override
  void stopPlay() {
    calls.add('stop');
    musicState.playStatus.value = MusicPlayStatus.idle;
    musicState.playURL.value = null;
  }

  @override
  void setMusicVolume(int volume) {
    calls.add('volume:$volume');
    musicState.musicVolume.value = volume;
  }

  void complete() {
    final String url = musicState.playURL.value ?? '';
    musicState.playStatus.value = MusicPlayStatus.idle;
    for (final MusicListener listener in listeners.toList()) {
      listener.onPlayCompleted(url);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeTranscriberState implements TranscriberState {
  @override
  final ValueNotifier<SourceLanguage> selfLanguage =
      ValueNotifier<SourceLanguage>(SourceLanguage.chineseEnglish);

  @override
  final ValueNotifier<List<TranscriberMessage>> realtimeMessageList =
      ValueNotifier<List<TranscriberMessage>>(<TranscriberMessage>[]);

  @override
  final ValueNotifier<bool> isTranscriptionRunning = ValueNotifier<bool>(false);

  @override
  final ValueNotifier<TranscriptionConfig> transcriptionConfig =
      ValueNotifier<TranscriptionConfig>(TranscriptionConfig());

  @override
  final ValueNotifier<bool> isInterpretationRunning =
      ValueNotifier<bool>(false);

  @override
  final ValueNotifier<InterpretationConfig> interpretationConfig =
      ValueNotifier<InterpretationConfig>(InterpretationConfig());

  @override
  final ValueNotifier<int> interpretationVolume = ValueNotifier<int>(0);
}

class FakeTranscriberStore implements AITranscriberStore {
  @override
  final FakeTranscriberState transcriberState = FakeTranscriberState();

  final List<String> calls = <String>[];
  CompletionHandler? nextResult;
  Future<CompletionHandler>? nextResponse;

  @override
  Future<CompletionHandler> startTranscription(SourceLanguage language,
      {TranscriptionConfig? config}) async {
    calls.add('start');
    return _result(true, language, config);
  }

  @override
  Future<CompletionHandler> updateTranscription(SourceLanguage language,
      {TranscriptionConfig? config}) async {
    calls.add('update');
    return _result(true, language, config);
  }

  @override
  Future<CompletionHandler> stopTranscription() async {
    calls.add('stop');
    return _result(false, transcriberState.selfLanguage.value, null);
  }

  Future<CompletionHandler> _result(bool running, SourceLanguage language,
      TranscriptionConfig? config) async {
    final Future<CompletionHandler>? response = nextResponse;
    nextResponse = null;
    final CompletionHandler result =
        response == null ? nextResult ?? CompletionHandler() : await response;
    nextResult = null;
    if (result.isSuccess) {
      transcriberState.isTranscriptionRunning.value = running;
      transcriberState.selfLanguage.value = language;
      if (config != null) transcriberState.transcriptionConfig.value = config;
    }
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeCoGuestState implements CoGuestState {
  @override
  final ValueNotifier<List<SeatUserInfo>> connected =
      ValueNotifier<List<SeatUserInfo>>(<SeatUserInfo>[]);

  @override
  final ValueNotifier<List<LiveUserInfo>> invitees =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);

  @override
  final ValueNotifier<List<LiveUserInfo>> applicants =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);

  @override
  final ValueNotifier<List<LiveUserInfo>> candidates =
      ValueNotifier<List<LiveUserInfo>>(<LiveUserInfo>[]);
}

class FakeCoGuestStore implements CoGuestStore {
  @override
  final FakeCoGuestState coGuestState = FakeCoGuestState();

  final List<String> calls = <String>[];
  final List<GuestListener> guestListeners = <GuestListener>[];
  final List<HostListener> hostListeners = <HostListener>[];
  CompletionHandler nextResult = CompletionHandler();
  Future<CompletionHandler>? nextResponse;
  String? lastExtraInfo;

  Future<CompletionHandler> _result(String call) async {
    calls.add(call);
    final Future<CompletionHandler>? response = nextResponse;
    nextResponse = null;
    return response == null ? nextResult : await response;
  }

  @override
  Future<CompletionHandler> inviteToSeat(
      {required String inviteeID,
      required int seatIndex,
      required int timeout,
      String? extraInfo}) async {
    lastExtraInfo = extraInfo;
    final CompletionHandler result =
        await _result('invite:$inviteeID:$seatIndex:$timeout');
    if (result.isSuccess) {
      coGuestState.invitees.value = <LiveUserInfo>[
        ...coGuestState.invitees.value,
        LiveUserInfo(userID: inviteeID, userName: inviteeID),
      ];
    }
    return result;
  }

  @override
  Future<CompletionHandler> cancelInvitation(String userID) async {
    final CompletionHandler result = await _result('cancelInvite:$userID');
    if (result.isSuccess) {
      coGuestState.invitees.value = coGuestState.invitees.value
          .where((user) => user.userID != userID)
          .toList();
    }
    return result;
  }

  @override
  Future<CompletionHandler> applyForSeat(
      {required int seatIndex, required int timeout, String? extraInfo}) {
    lastExtraInfo = extraInfo;
    return _result('apply:$seatIndex:$timeout');
  }

  @override
  Future<CompletionHandler> cancelApplication() => _result('cancelApply');

  @override
  Future<CompletionHandler> acceptApplication(String userID) =>
      _result('acceptApply:$userID');

  @override
  Future<CompletionHandler> rejectApplication(String userID) =>
      _result('rejectApply:$userID');

  @override
  Future<CompletionHandler> acceptInvitation(String userID) =>
      _result('acceptInvite:$userID');

  @override
  Future<CompletionHandler> rejectInvitation(String userID) =>
      _result('rejectInvite:$userID');

  @override
  Future<CompletionHandler> disconnect() => _result('disconnect');

  @override
  void addHostListener(HostListener listener) => hostListeners.add(listener);

  @override
  void removeHostListener(HostListener listener) =>
      hostListeners.remove(listener);

  @override
  void addGuestListener(GuestListener listener) => guestListeners.add(listener);

  @override
  void removeGuestListener(GuestListener listener) =>
      guestListeners.remove(listener);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeDeviceState implements DeviceState {
  @override
  final ValueNotifier<int> microphoneVolume = ValueNotifier<int>(60);

  @override
  final ValueNotifier<int> microphoneInputLevel = ValueNotifier<int>(0);

  @override
  final ValueNotifier<DeviceStatus> microphoneStatus =
      ValueNotifier<DeviceStatus>(DeviceStatus.off);

  @override
  dynamic noSuchMethod(Invocation invocation) => ValueNotifier<int>(0);
}

class FakeDeviceStore implements DeviceStore {
  @override
  final FakeDeviceState state = FakeDeviceState();

  int openCount = 0;
  int closeCount = 0;

  @override
  Future<CompletionHandler> openLocalMicrophone() async {
    openCount++;
    state.microphoneStatus.value = DeviceStatus.on;
    return CompletionHandler();
  }

  @override
  void closeLocalMicrophone() {
    closeCount++;
    state.microphoneStatus.value = DeviceStatus.off;
  }

  @override
  void setMicrophoneVolume(int volume) => state.microphoneVolume.value = volume;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeAudioEffectState implements AudioEffectState {
  @override
  final ValueNotifier<AudioChangerType> audioChangerType =
      ValueNotifier<AudioChangerType>(AudioChangerType.none);

  @override
  final ValueNotifier<AudioReverbType> audioReverbType =
      ValueNotifier<AudioReverbType>(AudioReverbType.none);

  @override
  final ValueNotifier<bool> isEarMonitorOpened = ValueNotifier<bool>(false);

  @override
  final ValueNotifier<int> earMonitorVolume = ValueNotifier<int>(60);
}

class FakeAudioEffectStore implements AudioEffectStore {
  @override
  final FakeAudioEffectState audioEffectState = FakeAudioEffectState();

  final List<String> calls = <String>[];

  @override
  void setAudioChangerType(AudioChangerType type) {
    calls.add('changer:${type.name}');
    audioEffectState.audioChangerType.value = type;
  }

  @override
  void setAudioReverbType(AudioReverbType type) {
    calls.add('reverb:${type.name}');
    audioEffectState.audioReverbType.value = type;
  }

  @override
  void setVoiceEarMonitorEnable(bool enabled) {
    calls.add('ear:$enabled');
    audioEffectState.isEarMonitorOpened.value = enabled;
  }

  @override
  void setVoiceEarMonitorVolume(int volume) {
    calls.add('volume:$volume');
    audioEffectState.earMonitorVolume.value = volume;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeLiveListState implements LiveListState {
  @override
  final ValueNotifier<List<LiveInfo>> liveList =
      ValueNotifier<List<LiveInfo>>(<LiveInfo>[]);

  @override
  final ValueNotifier<String> liveListCursor = ValueNotifier<String>('');

  @override
  final ValueNotifier<LiveInfo> currentLive =
      ValueNotifier<LiveInfo>(LiveInfo());
}

class FakeLiveListStore implements LiveListStore {
  @override
  final LiveListState liveState = FakeLiveListState();

  @override
  Future<CompletionHandler> fetchLiveList(
          {required String cursor, required int count}) async =>
      CompletionHandler();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class FakeStoreBinding implements VoiceLoungeStoreBinding {
  int bindCount = 0;
  int releaseCount = 0;

  final FakeSeatStore seatStore = FakeSeatStore();
  final FakeAudienceStore audienceStore = FakeAudienceStore();
  final FakeCoGuestStore coGuestStore = FakeCoGuestStore();
  final FakeBarrageStore barrageStore = FakeBarrageStore();
  final FakeGiftStore giftStore = FakeGiftStore();
  final FakeLikeStore likeStore = FakeLikeStore();
  final FakeSummaryStore summaryStore = FakeSummaryStore();
  final FakeMusicStore musicStore = FakeMusicStore();
  final FakeTranscriberStore transcriberStore = FakeTranscriberStore();
  final FakeDeviceStore deviceStore = FakeDeviceStore();
  final FakeAudioEffectStore audioEffectStore = FakeAudioEffectStore();
  final FakeLiveListStore liveListStore = FakeLiveListStore();

  @override
  LiveSeatStore get seat => seatStore;

  @override
  LiveAudienceStore get audience => audienceStore;

  @override
  CoGuestStore get coGuest => coGuestStore;

  @override
  BarrageStore get barrage => barrageStore;

  @override
  GiftStore get gift => giftStore;

  @override
  LikeStore get like => likeStore;

  @override
  LiveSummaryStore get summary => summaryStore;

  @override
  MusicStore get music => musicStore;

  @override
  AITranscriberStore get transcriber => transcriberStore;

  @override
  DeviceStore get device => deviceStore;

  @override
  AudioEffectStore get audioEffect => audioEffectStore;

  @override
  LiveListStore get liveList => liveListStore;

  @override
  bool get isBound => bindCount > releaseCount;

  @override
  void bind() {
    if (!isBound) {
      bindCount++;
    }
  }

  @override
  void unbind() {}

  @override
  void release() => releaseCount++;
}
