library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:atomic_x_core/impl/common/store_factory.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import 'settings/theme/voice_lounge_theme.dart';
import 'living/coguest/voice_lounge_co_guest_store.dart';
import 'living/barrage/voice_lounge_notice_store.dart';
import 'settings/audioeffect/voice_lounge_voice_tuner.dart';
import 'settings/voice_lounge_settings.dart';
import '../common/live_kit_resources.dart';

abstract class VoiceLoungeMusicPlayback {
  void activate();
  void deactivate();
  void setSuspended(bool suspended);
  void dispose();
}

class VoiceLoungeSession extends ChangeNotifier {
  VoiceLoungeSession({
    required this.liveID,
    required VoiceLoungeRole role,
    VoiceLounge? lounge,
    VoiceLoungeStoreBinding? stores,
    VoiceLoungeIdentity? identity,
    DateTime Function()? now,
    this.onClose,
    this.onSwitchLive,
    this.onError,
  })  : _lounge = lounge ?? VoiceLounge(),
        _stores = stores,
        _identity = identity ?? SdkVoiceLoungeIdentity(),
        _now = now ?? DateTime.now,
        _role = role,
        _stage = role == VoiceLoungeRole.host
            ? VoiceLoungeStage.prepare
            : VoiceLoungeStage.living {
    _lounge.addListener(_listener);
    _lounge.state.currentLounge.addListener(_onCurrentLoungeChanged);
    _lounge.state.connectState.addListener(_onConnectStateChanged);
  }

  final String liveID;
  final VoiceLounge _lounge;
  final VoiceLoungeIdentity _identity;
  final DateTime Function() _now;
  final void Function()? onClose;
  final void Function(String liveID)? onSwitchLive;
  final void Function(String message)? onError;

  final VoiceLoungeRole _role;
  VoiceLoungeStoreBinding? _stores;
  VoiceLoungeStage _stage;
  VoiceLoungeConfig _config = VoiceLoungeConfig();
  LoungeInfo _currentLounge = LoungeInfo();
  ConnectState _connectState = ConnectState.disconnected;
  LiveSummaryData? _summaryData;
  VoiceLoungeMusicPlayback? musicPlayback;
  String? _toastMessage;
  String? _audienceEndReason;
  int _toastToken = 0;
  int _sessionToken = 0;
  bool _isEnding = false;
  bool _isReleased = false;
  bool _isMuted = false;
  bool _hasStarted = false;
  bool _endRequested = false;
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _activeSegmentStarted;
  Duration _activeDuration = Duration.zero;
  Timer? _clockTimer;
  int _elapsedSeconds = 0;
  bool _interactionListenersBound = false;

  late final VoiceLoungeCoGuestStore coGuest = VoiceLoungeCoGuestStore(
    liveID: liveID,
    isHost: isHost,
    selfUserID: () => selfUserID,
    hostUserID: () => hostUserID,
    seatCount: () => _config.seatLayout.seatCount,
    isConnected: () => !_isReleased && !_isEnding && _connectState == ConnectState.connected,
    isMuted: () => _isMuted,
    onToast: showToast,
    now: _now,
  );

  late final VoiceLoungeNoticeStore _notices = VoiceLoungeNoticeStore(
    liveID: liveID,
    isHost: isHost,
    hostSender: _noticeHostSender,
    now: _now,
  );

  late final LoungeListener _listener = LoungeListener(
    loungeError: _onLoungeError,
    onLoungeEnded: _onLoungeEnded,
    onKickedOut: _onKickedOut,
  );

  VoiceLoungeRole get role => _role;

  bool get isHost => _role == VoiceLoungeRole.host;

  VoiceLoungeStage get stage => _stage;

  VoiceLoungeConfig get config => _config;

  LoungeInfo get currentLounge => _currentLounge;

  ConnectState get connectState => _connectState;

  LiveSummaryData? get summaryData => _summaryData;

  String? get toastMessage => _toastMessage;
  String? get audienceEndReason => _audienceEndReason;

  int get toastToken => _toastToken;

  bool get isEnding => _isEnding;

  bool get isMuted => _isMuted;

  int get elapsedSeconds => _elapsedSeconds;

  DateTime? get startedAt => _startedAt;

  DateTime? get endedAt => _endedAt;

  int get summaryDuration => _startedAt == null || _endedAt == null
      ? _summaryData?.totalDuration ?? _elapsedSeconds
      : _endedAt!.difference(_startedAt!).inSeconds.clamp(0, 2147483647);

  VoiceLoungeStoreBinding? get stores => _stores;

  VoiceLoungeStoreBinding get prepareStores {
    _stores ??= SdkVoiceLoungeStoreBinding(liveID);
    _stores!.bind();
    return _stores!;
  }

  VoiceLoungeIdentity get identity => _identity;

  bool get isApplyingForSeat => coGuest.isApplyingForSeat;

  bool get isGuestOnSeat => coGuest.isGuestOnSeat;

  bool get isLeaveSeatPromptVisible => coGuest.isLeaveSeatPromptVisible;

  int? get requestedSeatIndex => coGuest.requestedSeatIndex;

  LiveUserInfo? get pendingHostInvitation => coGuest.pendingHostInvitation;

  Set<String> get pendingCoGuestUsers => coGuest.pendingUserIDs;

  Map<String, int> get invitedSeatIndices => coGuest.invitedSeatIndices;

  VoiceLoungeCoGuestBannerKind? get coGuestBannerKind => coGuest.bannerKind;

  String get hostUserID {
    if (isHost) return selfUserID;
    if (_currentLounge.ownerInfo.userID.isNotEmpty) {
      return _currentLounge.ownerInfo.userID;
    }
    final LiveInfo? live = _stores?.liveList.liveState.currentLive.value;
    return live?.liveID == liveID ? live!.liveOwner.userID : '';
  }

  String get selfUserID => _identity.selfUserID;

  String get hostName {
    final String ownerName = _currentLounge.ownerInfo.userName;
    if (ownerName.isNotEmpty) {
      return ownerName;
    }
    return _identity.nickname.isNotEmpty ? _identity.nickname : selfUserID;
  }

  String get hostAvatarURL {
    final String ownerAvatar = _currentLounge.ownerInfo.avatarURL;
    return ownerAvatar.isNotEmpty ? ownerAvatar : _identity.avatarURL;
  }

  String get displayRoomName {
    final String liveName = _currentLounge.liveName;
    if (liveName.isNotEmpty) {
      return liveName;
    }
    return _config.displayRoomName(hostName);
  }

  void start() {
    if (_isReleased || _hasStarted) {
      return;
    }
    if (liveID.isEmpty) {
      _showToast(vl('tuilivekit.voicelounge.error.empty_live_id'));
      return;
    }
    _hasStarted = true;
    _activateStores();
    if (isHost) {
      _lounge.create(_buildCreateInfo());
    } else {
      _lounge.join(liveID);
    }
  }

  LoungeInfo _buildCreateInfo() {
    return LoungeInfo(
      liveID: liveID,
      liveName: _config.displayRoomName(hostName),
      coverURL: _config.coverURL,
      backgroundURL: _currentLounge.backgroundURL,
      notice: _config.topic,
      metaData: _config.metaData,
      seatCount: _config.seatLayout.seatCount,
    );
  }

  void updateConfig(VoiceLoungeConfig config) {
    if (_isReleased || _isEnding) {
      return;
    }
    final String previousTopic = _config.topic;
    _config = config;
    if (previousTopic != config.topic && isHost && _connectState == ConnectState.connected) {
      _notices.updateTopic(config.topic);
    }
    notifyListeners();
    if (_stage == VoiceLoungeStage.living && isHost && _connectState == ConnectState.connected) {
      _lounge.setMetaData(config.metaData);
      final LoungeInfo info = LoungeInfo(
        liveID: liveID,
        liveName: config.displayRoomName(hostName),
        coverURL: config.coverURL,
        backgroundURL: _currentLounge.backgroundURL,
        notice: config.topic,
        metaData: config.metaData,
        seatCount: config.seatLayout.seatCount,
      );
      _lounge.updateLoungeInfo(
        info,
        <LoungeInfoModifyFlag>[
          LoungeInfoModifyFlag.name,
          LoungeInfoModifyFlag.coverURL,
          if (previousTopic != config.topic) LoungeInfoModifyFlag.notice,
        ],
      );
      if (previousTopic != config.topic) {
        unawaited(_stores?.barrage
            .sendTextMessage(
              text: config.topic.isEmpty
                  ? vl('tuilivekit.voicelounge.topic.cleared')
                  : vlFormat('tuilivekit.voicelounge.topic.changed', <String>[config.topic]),
            )
            .then(reportOperationResult));
      }
    }
  }

  void setMuted(bool muted) {
    if (_isReleased || _stores == null) {
      return;
    }
    _isMuted = muted;
    if (muted) {
      _stores!.seat.muteMicrophone();
    } else {
      unawaited(_stores!.seat.unmuteMicrophone());
    }
    notifyListeners();
  }

  void end() {
    if (_isReleased || _isEnding || !isHost || _stage != VoiceLoungeStage.living) {
      return;
    }
    _isEnding = true;
    _endRequested = true;
    _snapshotSummary();
    _bumpSessionToken();
    _stopClock();
    notifyListeners();
    _lounge.end(liveID);
  }

  void leave() {
    if (_isReleased || _stage == VoiceLoungeStage.closed) {
      return;
    }
    if (_stage == VoiceLoungeStage.summary || _stage == VoiceLoungeStage.audienceEnd) {
      closeSummary();
      return;
    }
    if (_isEnding) {
      return;
    }
    _isEnding = true;
    _bumpSessionToken();
    _stopClock();
    _lounge.leave();
    _stage = VoiceLoungeStage.closed;
    notifyListeners();
    onClose?.call();
  }

  void closeSummary() {
    if (_isReleased || (_stage != VoiceLoungeStage.summary && _stage != VoiceLoungeStage.audienceEnd)) {
      return;
    }
    _stage = VoiceLoungeStage.closed;
    notifyListeners();
    onClose?.call();
  }

  void switchToNextLive() {
    if (_isReleased) {
      return;
    }
    unawaited(_fetchNextLive(_sessionToken));
  }

  Future<void> _fetchNextLive(int token) async {
    await _stores?.liveList.fetchLiveList(cursor: '', count: 20);
    if (_isReleased || token != _sessionToken) {
      return;
    }
    final List<LiveInfo> rooms = _stores?.liveList.liveState.liveList.value ?? <LiveInfo>[];
    for (final LiveInfo room in rooms) {
      if (room.liveID.isNotEmpty && room.liveID != liveID && room.liveOwner.userID != selfUserID) {
        onSwitchLive?.call(room.liveID);
        return;
      }
    }
    _showToast(vl('tuilivekit.voicelounge.audience_end.no_more'));
  }

  void _activateStores() {
    if (liveID.isEmpty || _isReleased || _isEnding) return;
    _stores ??= SdkVoiceLoungeStoreBinding(liveID);
    _stores!.bind();
    if (!_interactionListenersBound) {
      _interactionListenersBound = true;
      _stores!.liveList.liveState.currentLive.addListener(_flushNotices);
      _stores!.device.state.microphoneStatus.addListener(_onMicrophoneStatusChanged);
      coGuest.addListener(_onInteractionChanged);
    }
    if (_hasStarted && _connectState == ConnectState.connected) {
      coGuest.activate(_stores!);
      musicPlayback?.activate();
      _notices.activate(_stores!.barrage, _config.topic);
      _notices.flushPending();
    }
  }

  void _onInteractionChanged() {
    if (!_isReleased) notifyListeners();
  }

  void _flushNotices() {
    if (!_isReleased && !_isEnding && _hasStarted && _connectState == ConnectState.connected) {
      _notices.flushPending();
    }
  }

  LiveUserInfo? _noticeHostSender() {
    if (isHost && selfUserID.isNotEmpty) {
      return LiveUserInfo(userID: selfUserID, userName: hostName, avatarURL: hostAvatarURL);
    }
    if (_currentLounge.ownerInfo.userID.isNotEmpty) {
      return _currentLounge.ownerInfo;
    }
    final LiveInfo? live = _stores?.liveList.liveState.currentLive.value;
    return live?.liveID == liveID && live!.liveOwner.userID.isNotEmpty ? live.liveOwner : null;
  }

  void requestOpenMicrophone(String userID) => coGuest.requestOpenMicrophone(userID);

  Future<bool> rejectSeatApplication(String userID) => coGuest.rejectSeatApplication(userID);

  bool get hasFreeGuestSeat => coGuest.hasFreeGuestSeat;

  void reportOperationResult(CompletionHandler result) {
    if (!_isReleased && !result.isSuccess) {
      _showToast(
          result.errorMessage?.isNotEmpty == true ? result.errorMessage! : vl('tuilivekit.voicelounge.error.generic'));
    }
  }

  void showToast(String message) {
    if (!_isReleased) {
      _showToast(message);
    }
  }

  void updateRoomMetaData(Map<String, String> metaData) {
    if (!_isReleased && metaData.isNotEmpty) {
      _lounge.setMetaData(metaData);
    }
  }

  Future<bool> inviteToSeat(LiveUserInfo user, int seatIndex) => coGuest.inviteToSeat(user, seatIndex);

  Future<bool> cancelSeatInvitation(String userID) => coGuest.cancelSeatInvitation(userID);

  Future<bool> acceptSeatApplication(String userID) => coGuest.acceptSeatApplication(userID);

  Future<bool> applyForSeat(int seatIndex) => coGuest.applyForSeat(seatIndex);

  Future<bool> cancelSeatApplication() => coGuest.cancelSeatApplication();

  Future<bool> switchSeatApplication(int seatIndex) => coGuest.switchSeatApplication(seatIndex);

  void promptSeatApplication() => coGuest.promptSeatApplication();

  bool promptPendingInvitation() => coGuest.promptPendingInvitation();

  void promptLeaveSeat() => coGuest.promptLeaveSeat();

  void dismissLeaveSeatPrompt() => coGuest.dismissLeaveSeatPrompt();

  Future<bool> leaveGuestSeat() => coGuest.leaveGuestSeat();

  Future<bool> kickGuestOffSeat(String userID) => coGuest.kickGuestOffSeat(userID);

  Future<bool> respondToSeatInvitation(bool accept) => coGuest.respondToSeatInvitation(accept);

  void _onCurrentLoungeChanged() {
    if (_isReleased) {
      return;
    }
    final LoungeInfo info = _lounge.state.currentLounge.value;
    if ((info.liveID.isNotEmpty && info.liveID != liveID) || (_isEnding && info.liveID.isEmpty)) {
      return;
    }
    final String previousTopic = _config.topic;
    _currentLounge = info;
    if (VoiceLoungeConfig.hasMeta(info.metaData)) {
      _config = _config.applyingMeta(info.metaData);
    }
    if (_hasStarted && _connectState == ConnectState.connected && !_isEnding) {
      if (previousTopic != _config.topic) _notices.updateTopic(_config.topic);
      if (info.liveID == liveID) _notices.showOpeningTopic();
      _notices.flushPending();
    }
    notifyListeners();
  }

  void _onConnectStateChanged() {
    if (_isReleased) {
      return;
    }
    final ConnectState state = _lounge.state.connectState.value;
    _connectState = state;
    if (state == ConnectState.connected && !_isEnding) {
      _activateStores();
      _startedAt ??= _now();
      _resumeClock();
      if (_stage == VoiceLoungeStage.prepare) {
        _stage = VoiceLoungeStage.living;
      }
      if (isHost && !_isMuted) {
        unawaited(_openHostMicrophone(_sessionToken));
      }
      if (_currentLounge.liveID == liveID) _notices.showOpeningTopic();
      _notices.flushPending();
    }
    notifyListeners();
  }

  bool _canOpenHostMicrophone(int token) =>
      !_isReleased && !_isEnding && isHost && token == _sessionToken && _connectState == ConnectState.connected;

  Future<void> _openHostMicrophone(int token) async {
    if (!_canOpenHostMicrophone(token)) {
      return;
    }
    final PermissionStatus status = await Permission.microphone.status;
    final bool granted = status.isGranted || status.isLimited || (await Permission.microphone.request()).isGranted;
    if (!_canOpenHostMicrophone(token)) {
      return;
    }
    if (!granted) {
      _showToast(vl('tuilivekit.voicelounge.error.permission_microphone'));
      return;
    }
    final DeviceStore? device = _stores?.device;
    if (device == null) {
      return;
    }
    if (device.state.microphoneStatus.value == DeviceStatus.on) {
      if (!_isMuted) {
        unawaited(_stores!.seat.unmuteMicrophone());
      }
      _reapplySavedAudioEffects();
      return;
    }
    final CompletionHandler handler = await device.openLocalMicrophone();
    if (!_canOpenHostMicrophone(token)) {
      if (handler.isSuccess) {
        device.closeLocalMicrophone();
      }
      return;
    }
    if (!handler.isSuccess) {
      _showToast(handler.errorMessage ?? vl('tuilivekit.voicelounge.error.generic'));
    } else {
      _reapplySavedAudioEffects();
      if (_isMuted) {
        _stores?.seat.muteMicrophone();
      }
    }
  }

  void _reapplySavedAudioEffects() {
    final VoiceLoungeStoreBinding? binding = _stores;
    if (binding == null) {
      return;
    }
    final AudioEffectState state = binding.audioEffect.audioEffectState;
    binding.audioEffect.setAudioChangerType(state.audioChangerType.value);
    binding.audioEffect.setAudioReverbType(state.audioReverbType.value);
    binding.audioEffect.setVoiceEarMonitorVolume(state.earMonitorVolume.value);
    VoiceLoungeVoiceTuner.setVoiceEarMonitorEnable(binding.audioEffect, state.isEarMonitorOpened.value);
    binding.device.setMicrophoneVolume(binding.device.state.microphoneVolume.value);
  }

  void _onMicrophoneStatusChanged() {
    if (_isReleased || _isEnding || isHost) {
      return;
    }
    final VoiceLoungeStoreBinding? binding = _stores;
    if (binding == null) {
      return;
    }
    if (binding.device.state.microphoneStatus.value != DeviceStatus.on || !coGuest.isGuestOnSeat) {
      return;
    }
    _reapplySavedAudioEffects();
  }

  void _onLoungeError(LoungeCode code, String message) {
    if (_isReleased) {
      return;
    }
    if (_endRequested && code == LoungeCode.errorEndFailed) {
      _endRequested = false;
      _isEnding = false;
      _summaryData = null;
      _activateStores();
      _resumeClock();
    } else if (_stage == VoiceLoungeStage.prepare && isHost) {
      _hasStarted = false;
      _bumpSessionToken();
    }
    _showToast(message.isNotEmpty ? message : vl('tuilivekit.voicelounge.error.generic'));
  }

  void _onLoungeEnded(LoungeEndedReason reason, LoungeSummary? summary) {
    if (_isReleased || (_isEnding && !_endRequested)) {
      return;
    }
    _endRequested = false;
    _isEnding = true;
    _endedAt ??= _now();
    _snapshotSummary();
    _bumpSessionToken();
    _stopClock();
    _stage = isHost ? VoiceLoungeStage.summary : VoiceLoungeStage.audienceEnd;
    notifyListeners();
  }

  void _onKickedOut(LoungeKickedOutReason reason, String message) {
    if (_isReleased || (_isEnding && !_endRequested)) {
      return;
    }
    _endRequested = false;
    _isEnding = true;
    _endedAt ??= _now();
    _snapshotSummary();
    _bumpSessionToken();
    _stopClock();
    _stage = isHost ? VoiceLoungeStage.summary : VoiceLoungeStage.audienceEnd;
    if (isHost) {
      if (message.isNotEmpty) _showToast(message);
    } else {
      _audienceEndReason = vl(switch (reason) {
        LoungeKickedOutReason.byAdmin => 'tuilivekit.player.interruption.removed',
        LoungeKickedOutReason.byLoggedOnOtherDevice => 'tuilivekit.player.interruption.other_device',
        LoungeKickedOutReason.byServer => 'tuilivekit.player.interruption.server',
        LoungeKickedOutReason.forNetworkDisconnected => 'tuilivekit.player.interruption.network',
        LoungeKickedOutReason.forLoungeChannelExpired => 'tuilivekit.player.interruption.expired',
      });
    }
    notifyListeners();
  }

  void _snapshotSummary() {
    if (_summaryData != null) {
      return;
    }
    final LiveSummaryData? source = _stores?.summary.liveSummaryState.summaryData.value;
    if (source == null) {
      return;
    }
    _summaryData = LiveSummaryData(
      totalDuration: source.totalDuration,
      totalViewers: source.totalViewers,
      totalGiftsSent: source.totalGiftsSent,
      totalGiftUniqueSenders: source.totalGiftUniqueSenders,
      totalGiftCoins: source.totalGiftCoins,
      totalLikesReceived: source.totalLikesReceived,
      totalMessageSent: source.totalMessageSent,
    );
  }

  void _showToast(String message) {
    _toastMessage = message;
    _toastToken++;
    onError?.call(message);
    notifyListeners();
  }

  void _bumpSessionToken() {
    _sessionToken++;
    coGuest.invalidate();
    musicPlayback?.deactivate();
  }

  void _resumeClock() {
    if (_clockTimer != null || _isReleased || _isEnding || _connectState != ConnectState.connected) {
      return;
    }
    _activeSegmentStarted = _now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isReleased) {
        timer.cancel();
        return;
      }
      _elapsedSeconds = (_activeDuration + _now().difference(_activeSegmentStarted!)).inSeconds.clamp(0, 2147483647);
      notifyListeners();
    });
  }

  void _stopClock() {
    if (_activeSegmentStarted != null) {
      _activeDuration += _now().difference(_activeSegmentStarted!);
      _activeSegmentStarted = null;
      _elapsedSeconds = _activeDuration.inSeconds.clamp(0, 2147483647);
    }
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void release() {
    if (_isReleased) {
      return;
    }
    _isReleased = true;
    _bumpSessionToken();
    _stopClock();
    _lounge.removeListener(_listener);
    _lounge.state.currentLounge.removeListener(_onCurrentLoungeChanged);
    _lounge.state.connectState.removeListener(_onConnectStateChanged);
    if (_interactionListenersBound && _stores != null) {
      _stores!.liveList.liveState.currentLive.removeListener(_flushNotices);
      _stores!.device.state.microphoneStatus.removeListener(_onMicrophoneStatusChanged);
      coGuest.removeListener(_onInteractionChanged);
      _interactionListenersBound = false;
    }
    coGuest.dispose();
    _notices.deactivate();
    musicPlayback?.dispose();
    musicPlayback = null;
    _stores?.release();
    _stores = null;
  }

  @override
  void dispose() {
    release();
    super.dispose();
  }
}

abstract class VoiceLoungeIdentity {
  String get selfUserID;
  String get nickname;
  String get avatarURL;
  int get sdkAppID;
}

class SdkVoiceLoungeIdentity implements VoiceLoungeIdentity {
  @override
  String get selfUserID => LoginStore.shared.loginState.loginUserInfo?.userID ?? '';

  @override
  String get nickname => LoginStore.shared.loginState.loginUserInfo?.nickname ?? '';

  @override
  String get avatarURL => LoginStore.shared.loginState.loginUserInfo?.avatarURL ?? '';

  @override
  int get sdkAppID => LoginStore.shared.sdkAppID;
}

abstract class VoiceLoungeStoreBinding {
  LiveSeatStore get seat;
  LiveAudienceStore get audience;
  CoGuestStore get coGuest;
  BarrageStore get barrage;
  GiftStore get gift;
  LikeStore get like;
  LiveSummaryStore get summary;
  MusicStore get music;
  AITranscriberStore get transcriber;
  DeviceStore get device;
  AudioEffectStore get audioEffect;
  LiveListStore get liveList;

  bool get isBound;

  void bind();

  void unbind();

  void release();
}

class SdkVoiceLoungeStoreBinding implements VoiceLoungeStoreBinding {
  SdkVoiceLoungeStoreBinding(this.liveID)
      : seat = LiveSeatStore.create(liveID),
        audience = LiveAudienceStore.create(liveID),
        coGuest = CoGuestStore.create(liveID),
        barrage = BarrageStore.create(liveID),
        gift = GiftStore.create(liveID),
        like = LikeStore.create(liveID),
        summary = LiveSummaryStore.create(liveID),
        music = MusicStore.create(liveID: liveID),
        transcriber = AITranscriberStore.create(liveID);

  final String liveID;

  @override
  final LiveSeatStore seat;

  @override
  final LiveAudienceStore audience;

  @override
  final CoGuestStore coGuest;

  @override
  final BarrageStore barrage;

  @override
  final GiftStore gift;

  @override
  final LikeStore like;

  @override
  final LiveSummaryStore summary;

  @override
  final MusicStore music;

  @override
  final AITranscriberStore transcriber;

  @override
  DeviceStore get device => DeviceStore.shared;

  @override
  AudioEffectStore get audioEffect => AudioEffectStore.shared;

  @override
  LiveListStore get liveList => LiveListStore.shared;

  final List<VoidCallback> _disposers = <VoidCallback>[];

  bool _isBound = false;

  @override
  bool get isBound => _isBound;

  @override
  void bind() {
    if (_isBound) {
      return;
    }
    _isBound = true;

    final LiveSeatListener seatListener = LiveSeatListener();
    seat.addLiveSeatEventListener(seatListener);
    _disposers.add(() => seat.removeLiveSeatEventListener(seatListener));

    final LiveAudienceListener audienceListener = LiveAudienceListener();
    audience.addLiveAudienceListener(audienceListener);
    _disposers.add(() => audience.removeLiveAudienceListener(audienceListener));

    final HostListener hostListener = HostListener();
    coGuest.addHostListener(hostListener);
    _disposers.add(() => coGuest.removeHostListener(hostListener));

    final GuestListener guestListener = GuestListener();
    coGuest.addGuestListener(guestListener);
    _disposers.add(() => coGuest.removeGuestListener(guestListener));

    final BarrageListener barrageListener = BarrageListener();
    barrage.addBarrageListener(barrageListener);
    _disposers.add(() => barrage.removeBarrageListener(barrageListener));

    final GiftListener giftListener = GiftListener();
    gift.addGiftListener(giftListener);
    _disposers.add(() => gift.removeGiftListener(giftListener));

    final LikeListener likeListener = LikeListener();
    like.addLikeListener(likeListener);
    _disposers.add(() => like.removeLikeListener(likeListener));
  }

  @override
  void unbind() {
    for (final VoidCallback disposer in _disposers.reversed) {
      disposer();
    }
    _disposers.clear();
    _isBound = false;
  }

  @override
  void release() {
    unbind();
    StoreFactory.shared.removeStores(liveID);
  }
}

enum VoiceLoungeStage { prepare, living, summary, audienceEnd, closed }

enum VoiceLoungeRole { host, audience }

class VoiceLoungeActions {
  const VoiceLoungeActions({
    this.onClose,
    this.onSwitchLive,
    this.onError,
    this.prepareTitle,
    this.prepareAccessoryView,
  });

  final void Function()? onClose;
  final void Function(String liveID)? onSwitchLive;
  final void Function(String message)? onError;
  final String? prepareTitle;
  final Widget? prepareAccessoryView;
}

class VoiceLoungeScope extends InheritedNotifier<VoiceLoungeSession> {
  const VoiceLoungeScope({
    super.key,
    required VoiceLoungeSession session,
    required super.child,
  }) : super(notifier: session);

  static VoiceLoungeSession of(BuildContext context) {
    final VoiceLoungeScope? scope = context.dependOnInheritedWidgetOfExactType<VoiceLoungeScope>();
    assert(scope != null, 'VoiceLoungeScope is missing above this widget');
    return scope!.notifier!;
  }

  VoiceLoungeTheme get theme => VoiceLoungeTheme(notifier!.config.skin);
}

String formatVoiceLoungeDuration(int seconds) {
  final int hours = seconds ~/ 3600;
  final int minutes = (seconds % 3600) ~/ 60;
  final int secs = seconds % 60;
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  if (hours > 0) {
    return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(secs)}';
  }
  return '${twoDigits(minutes)}:${twoDigits(secs)}';
}
