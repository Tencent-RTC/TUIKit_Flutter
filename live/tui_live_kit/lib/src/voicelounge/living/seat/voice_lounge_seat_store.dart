library;

import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import '../../voice_lounge_session.dart';

enum VoiceLoungeSeatRole { host, cohost, guest }

enum VoiceLoungeSeatState { empty, occupied, locked }

class VoiceLoungeSeat {
  const VoiceLoungeSeat({
    required this.sdkSeat,
    required this.role,
    required this.state,
    this.isMuted = false,
    this.isSpeaking = false,
    this.isAdmin = false,
  });

  final SeatInfo sdkSeat;
  final VoiceLoungeSeatRole role;
  final VoiceLoungeSeatState state;
  final bool isMuted;
  final bool isSpeaking;
  final bool isAdmin;

  int get index => sdkSeat.index;
  String get userID => sdkSeat.userInfo.userID;
  String get name {
    final String name = sdkSeat.userInfo.userName;
    return name.isEmpty ? userID : name;
  }

  String get avatarURL => sdkSeat.userInfo.avatarURL;
}

class VoiceLoungeSeatMuteCache extends ChangeNotifier {
  final Map<String, bool> _values = <String, bool>{};

  bool effectiveMuted(SeatInfo seat) =>
      _values[seat.userInfo.userID] ??
      (!seat.userInfo.allowOpenMicrophone || seat.userInfo.microphoneStatus != DeviceStatus.on);

  void set(bool muted, String userID) {
    if (userID.isEmpty || _values[userID] == muted) return;
    _values[userID] = muted;
    notifyListeners();
  }

  void reconcile(List<SeatInfo> seats) {
    final Map<String, SeatInfo> users = <String, SeatInfo>{
      for (final SeatInfo seat in seats)
        if (seat.userInfo.userID.isNotEmpty) seat.userInfo.userID: seat,
    };
    _values.removeWhere((userID, muted) {
      final SeatInfo? seat = users[userID];
      if (seat == null) return true;
      final bool actual = !seat.userInfo.allowOpenMicrophone || seat.userInfo.microphoneStatus != DeviceStatus.on;
      return muted == actual;
    });
  }
}

class VoiceLoungeSeatStore extends ChangeNotifier {
  VoiceLoungeSeatStore({required this.session}) {
    session.addListener(_onSessionChanged);
    muteCache.addListener(_refresh);
    _bind();
    _refresh();
  }

  final VoiceLoungeSession session;
  final VoiceLoungeSeatMuteCache muteCache = VoiceLoungeSeatMuteCache();
  VoiceLoungeStoreBinding? _binding;
  final List<Listenable> _subscriptions = <Listenable>[];
  List<VoiceLoungeSeat> _seats = const <VoiceLoungeSeat>[];
  bool _disposed = false;

  List<VoiceLoungeSeat> get seats => _seats;
  List<SeatInfo> get seatList =>
      List<SeatInfo>.unmodifiable(_binding?.seat.liveSeatState.seatList.value ?? const <SeatInfo>[]);
  bool get canInteract =>
      !_disposed &&
      _binding != null &&
      session.connectState == ConnectState.connected &&
      session.stage == VoiceLoungeStage.living &&
      !session.isEnding;
  bool get isGuestOnSeat =>
      !session.isHost &&
      (session.isGuestOnSeat ||
          seatList.any((seat) => seat.userInfo.userID == session.selfUserID && session.selfUserID.isNotEmpty) ||
          (_binding?.coGuest.coGuestState.connected.value
                  .any((user) => user.userID == session.selfUserID && session.selfUserID.isNotEmpty) ??
              false));

  VoiceLoungeSeat? seatAt(int index) {
    for (final VoiceLoungeSeat seat in _seats) {
      if (seat.index == index) return seat;
    }
    return null;
  }

  VoiceLoungeSeat? seatForUser(String userID) {
    if (userID.isEmpty) return null;
    for (final VoiceLoungeSeat seat in _seats) {
      if (seat.userID == userID) return seat;
    }
    return null;
  }

  void _bind() {
    final VoiceLoungeStoreBinding? next = session.stores;
    if (identical(next, _binding)) return;
    for (final Listenable source in _subscriptions) {
      source.removeListener(_onSdkChanged);
    }
    _subscriptions.clear();
    _binding = next;
    if (next == null) return;
    _subscriptions.addAll(<Listenable>[
      next.seat.liveSeatState.seatList,
      next.seat.liveSeatState.speakingUsers,
      next.audience.liveAudienceState.adminList,
      next.coGuest.coGuestState.connected,
      next.device.state.microphoneInputLevel,
      next.device.state.microphoneStatus,
    ]);
    for (final Listenable source in _subscriptions) {
      source.addListener(_onSdkChanged);
    }
  }

  void _onSessionChanged() {
    if (_disposed) return;
    _bind();
    _refresh();
  }

  void _onSdkChanged() {
    if (_disposed) return;
    muteCache.reconcile(seatList);
    _refresh();
  }

  void _refresh() {
    if (_disposed) return;
    final List<SeatInfo> sdkSeats = seatList;
    final int count = session.config.seatLayout.seatCount;
    final Map<int, SeatInfo> byIndex = <int, SeatInfo>{
      for (final SeatInfo seat in sdkSeats)
        if (seat.index >= 0 && seat.index < count) seat.index: seat,
    };
    if (byIndex[0]?.userInfo.userID.isEmpty != false && session.hostUserID.isNotEmpty) {
      byIndex[0] = SeatInfo(
          index: 0,
          userInfo: SeatUserInfo(
            userID: session.hostUserID,
            userName: session.hostName,
            avatarURL: session.hostAvatarURL,
            microphoneStatus:
                session.isHost ? _binding?.device.state.microphoneStatus.value ?? DeviceStatus.off : DeviceStatus.off,
          ));
    }
    final Set<String> admins =
        _binding?.audience.liveAudienceState.adminList.value.map((user) => user.userID).toSet() ?? <String>{};
    final Map<String, int> speaking = _binding?.seat.liveSeatState.speakingUsers.value ?? <String, int>{};
    _seats = List<VoiceLoungeSeat>.unmodifiable(<VoiceLoungeSeat>[
      for (int index = 0; index < count; index++) _project(byIndex[index] ?? SeatInfo(index: index), admins, speaking),
    ]);
    notifyListeners();
  }

  VoiceLoungeSeat _project(SeatInfo sdkSeat, Set<String> admins, Map<String, int> speaking) {
    final bool occupied = sdkSeat.userInfo.userID.isNotEmpty;
    final bool mine = occupied && sdkSeat.userInfo.userID == session.selfUserID;
    final bool muted = occupied &&
        (mine
            ? session.isMuted ||
                !sdkSeat.userInfo.allowOpenMicrophone ||
                _binding?.device.state.microphoneStatus.value != DeviceStatus.on
            : muteCache.effectiveMuted(sdkSeat));
    int level = speaking[sdkSeat.userInfo.userID] ?? 0;
    if (mine) {
      level = math.max(level, _binding?.device.state.microphoneInputLevel.value ?? 0);
    }
    return VoiceLoungeSeat(
      sdkSeat: sdkSeat,
      role: sdkSeat.index == 0
          ? VoiceLoungeSeatRole.host
          : sdkSeat.index == 1 && session.config.seatLayout.hasCohost
              ? VoiceLoungeSeatRole.cohost
              : VoiceLoungeSeatRole.guest,
      state: occupied
          ? VoiceLoungeSeatState.occupied
          : sdkSeat.isLocked
              ? VoiceLoungeSeatState.locked
              : VoiceLoungeSeatState.empty,
      isMuted: muted,
      isSpeaking: occupied && !muted && level > 5,
      isAdmin: occupied && (admins.contains(sdkSeat.userInfo.userID) || sdkSeat.userInfo.role == Role.admin),
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    session.removeListener(_onSessionChanged);
    for (final Listenable source in _subscriptions) {
      source.removeListener(_onSdkChanged);
    }
    _subscriptions.clear();
    muteCache.removeListener(_refresh);
    muteCache.dispose();
    super.dispose();
  }
}
