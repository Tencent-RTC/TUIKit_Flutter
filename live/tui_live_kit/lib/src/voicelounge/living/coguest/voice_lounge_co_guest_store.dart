library;

import 'dart:async';
import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';

enum VoiceLoungeGuestStatus { idle, applying, onSeat }

enum VoiceLoungeCoGuestBannerKind { invitation, requesting, leaving }

class VoiceLoungeCoGuestStore extends ChangeNotifier {
  VoiceLoungeCoGuestStore({
    required this.liveID,
    required this.isHost,
    required String Function() selfUserID,
    required String Function() hostUserID,
    required int Function() seatCount,
    required bool Function() isConnected,
    required bool Function() isMuted,
    required ValueChanged<String> onToast,
    DateTime Function()? now,
  })  : _selfUserID = selfUserID,
        _hostUserID = hostUserID,
        _seatCount = seatCount,
        _isConnected = isConnected,
        _isMuted = isMuted,
        _onToast = onToast,
        _now = now ?? DateTime.now;

  static const String micOpenBusinessID = 'vl_mic_open';
  static const int applyTimeout = 60;
  static const int inviteTimeout = 30;

  final String liveID;
  final bool isHost;
  final String Function() _selfUserID;
  final String Function() _hostUserID;
  final int Function() _seatCount;
  final bool Function() _isConnected;
  final bool Function() _isMuted;
  final ValueChanged<String> _onToast;
  final DateTime Function() _now;
  VoiceLoungeStoreBinding? _stores;
  VoiceLoungeGuestStatus _guestStatus = VoiceLoungeGuestStatus.idle;
  final Set<String> _pendingUserIDs = <String>{};
  final Map<String, int> _invitedSeatIndices = <String, int>{};
  List<LiveUserInfo> _applicants = <LiveUserInfo>[];
  List<LiveUserInfo> _invitees = <LiveUserInfo>[];
  List<SeatUserInfo> _connectedUsers = <SeatUserInfo>[];
  int? _requestedSeatIndex;
  LiveUserInfo? _pendingHostInvitation;
  DateTime? _invitationDeadline;
  Timer? _invitationTimer;
  bool _invitationPromptVisible = false;
  bool _applicationPromptVisible = false;
  bool _leavePromptVisible = false;
  bool _seatConfirmed = false;
  bool _microphoneOpening = false;
  bool _microphoneBlocked = false;
  bool _enabled = true;
  bool _disposed = false;
  int _generation = 0;
  int _microphoneGeneration = 0;

  late final HostListener _hostListener = HostListener(
    onHostInvitationResponded: (accepted, user) {
      if (!_available) return;
      if (!accepted) {
        _onToast(vlFormat('tuilivekit.voicelounge.coguest.invite_rejected', <String>[_displayName(user)]));
      }
    },
    onHostInvitationNoResponse: (user, reason) {
      if (!_available) return;
      _invitedSeatIndices.remove(user.userID);
      _onToast(vlFormat('tuilivekit.voicelounge.coguest.invite_timeout', <String>[_displayName(user)]));
      notifyListeners();
    },
  );

  late final GuestListener _guestListener = GuestListener(
    onHostInvitationReceived: _onHostInvitationReceived,
    onHostInvitationCancelled: (host) {
      if (_disposed || _pendingHostInvitation?.userID != host.userID) return;
      _clearInvitation();
      notifyListeners();
    },
    onGuestApplicationResponded: _onApplicationResponded,
    onGuestApplicationNoResponse: (reason) {
      if (!_available || _guestStatus != VoiceLoungeGuestStatus.applying) {
        return;
      }
      _clearApplication();
      _onToast(vl(reason == NoResponseReason.alreadySeated
          ? 'tuilivekit.voicelounge.coguest.error_already_on_seat'
          : 'tuilivekit.voicelounge.coguest.error_timeout'));
      notifyListeners();
    },
    onKickedOffSeat: (_, __) => _onKickedOffSeat(),
  );

  late final BarrageListener _barrageListener = BarrageListener(onCustomMessageReceived: _onCustomMessage);
  late final LiveSeatListener _seatListener = LiveSeatListener(
    onLocalMicrophoneOpenedByAdmin: (_) => _notifyIfActive(),
    onLocalMicrophoneClosedByAdmin: _notifyIfActive,
  );

  VoiceLoungeGuestStatus get guestStatus => _guestStatus;
  bool get isGuestOnSeat => !isHost && _guestStatus == VoiceLoungeGuestStatus.onSeat;
  bool get isApplyingForSeat => _guestStatus == VoiceLoungeGuestStatus.applying;
  bool get isLeaveSeatPromptVisible => _leavePromptVisible && isGuestOnSeat;
  int? get requestedSeatIndex => _requestedSeatIndex;
  Set<String> get pendingUserIDs => Set<String>.unmodifiable(_pendingUserIDs);
  List<LiveUserInfo> get applicants => List<LiveUserInfo>.unmodifiable(_applicants);
  List<LiveUserInfo> get invitees => List<LiveUserInfo>.unmodifiable(_invitees);
  Set<String> get inviteeIDs => _invitees.map((user) => user.userID).toSet();
  List<SeatUserInfo> get connectedUsers => List<SeatUserInfo>.unmodifiable(_connectedUsers);
  Map<String, int> get invitedSeatIndices => Map<String, int>.unmodifiable(_invitedSeatIndices);

  bool get hasPendingInvitation =>
      !isHost &&
      !isGuestOnSeat &&
      _pendingHostInvitation != null &&
      _invitationDeadline != null &&
      _now().isBefore(_invitationDeadline!);

  LiveUserInfo? get pendingHostInvitation => hasPendingInvitation ? _pendingHostInvitation : null;

  VoiceLoungeCoGuestBannerKind? get bannerKind {
    if (isHost || !_available) return null;
    if (_invitationPromptVisible && hasPendingInvitation) {
      return VoiceLoungeCoGuestBannerKind.invitation;
    }
    if (isLeaveSeatPromptVisible) return VoiceLoungeCoGuestBannerKind.leaving;
    if (_applicationPromptVisible && isApplyingForSeat) {
      return VoiceLoungeCoGuestBannerKind.requesting;
    }
    return null;
  }

  bool get _available => !_disposed && _enabled && _stores != null && _isConnected();

  bool get hasFreeGuestSeat {
    final List<SeatInfo> seats = _stores?.seat.liveSeatState.seatList.value ?? <SeatInfo>[];
    for (int index = 1; index < _seatCount(); index++) {
      if (!seats.any((seat) => seat.index == index && (seat.isLocked || seat.userInfo.userID.isNotEmpty))) {
        return true;
      }
    }
    return false;
  }

  void activate(VoiceLoungeStoreBinding stores) {
    if (_disposed) return;
    _enabled = true;
    if (identical(_stores, stores)) {
      _syncState();
      return;
    }
    _detach();
    _stores = stores;
    stores.coGuest.coGuestState.connected.addListener(_syncState);
    stores.coGuest.coGuestState.invitees.addListener(_syncState);
    stores.coGuest.coGuestState.applicants.addListener(_syncState);
    stores.seat.liveSeatState.seatList.addListener(_syncState);
    stores.barrage.addBarrageListener(_barrageListener);
    stores.seat.addLiveSeatEventListener(_seatListener);
    if (isHost) {
      stores.coGuest.addHostListener(_hostListener);
    } else {
      stores.coGuest.addGuestListener(_guestListener);
    }
    _syncState();
  }

  void invalidate() {
    _generation++;
    _microphoneGeneration++;
    _enabled = false;
    _pendingUserIDs.clear();
    _leavePromptVisible = false;
  }

  Future<bool> _perform(String userID, Future<CompletionHandler> Function() action) async {
    if (!_available || userID.isEmpty || !_pendingUserIDs.add(userID)) {
      return false;
    }
    final int generation = _generation;
    notifyListeners();
    try {
      final CompletionHandler result = await action();
      if (!_available || generation != _generation) return false;
      if (!result.isSuccess) {
        _onToast(result.errorMessage?.isNotEmpty == true
            ? result.errorMessage!
            : vl('tuilivekit.voicelounge.error.generic'));
      }
      return result.isSuccess;
    } on Exception {
      if (_available && generation == _generation) {
        _onToast(vl('tuilivekit.voicelounge.error.generic'));
      }
      return false;
    } finally {
      if (!_disposed && generation == _generation) {
        _pendingUserIDs.remove(userID);
        notifyListeners();
      }
    }
  }

  Future<bool> inviteToSeat(LiveUserInfo user, int seatIndex) async {
    if (!isHost ||
        !_available ||
        user.userID.isEmpty ||
        user.userID == _selfUserID() ||
        seatIndex <= 0 ||
        seatIndex >= _seatCount()) {
      return false;
    }
    final List<SeatInfo> seats = _stores!.seat.liveSeatState.seatList.value;
    if (seats.any((seat) =>
            seat.userInfo.userID == user.userID ||
            seat.index == seatIndex && (seat.isLocked || seat.userInfo.userID.isNotEmpty)) ||
        _pendingUserIDs.contains(user.userID) ||
        _invitees.any((item) => item.userID == user.userID) ||
        _applicants.any((item) => item.userID == user.userID)) {
      return false;
    }
    _invitedSeatIndices[user.userID] = seatIndex;
    final bool success = await _perform(
        user.userID,
        () => _stores!.coGuest
            .inviteToSeat(inviteeID: user.userID, seatIndex: seatIndex, timeout: inviteTimeout, extraInfo: ''));
    if (!success && !_disposed) _invitedSeatIndices.remove(user.userID);
    return success;
  }

  Future<bool> cancelSeatInvitation(String userID) async {
    if (!isHost || !_available) return false;
    final bool success = await _perform(userID, () => _stores!.coGuest.cancelInvitation(userID));
    if (success) {
      _invitedSeatIndices.remove(userID);
      notifyListeners();
    }
    return success;
  }

  Future<bool> acceptSeatApplication(String userID) async {
    if (!isHost || !_available || !hasFreeGuestSeat) return false;
    return _perform(userID, () => _stores!.coGuest.acceptApplication(userID));
  }

  Future<bool> rejectSeatApplication(String userID) async {
    if (!isHost || !_available) return false;
    return _perform(userID, () => _stores!.coGuest.rejectApplication(userID));
  }

  Future<bool> kickGuestOffSeat(String userID) async {
    if (!isHost || !_available || userID == _selfUserID()) return false;
    return _perform(userID, () => _stores!.seat.kickUserOutOfSeat(userID));
  }

  Future<bool> applyForSeat(int seatIndex) async {
    if (isHost || !_available || isApplyingForSeat || isGuestOnSeat || _pendingUserIDs.contains(_selfUserID())) {
      return false;
    }
    if (promptPendingInvitation()) return false;
    if (seatIndex < -1 ||
        seatIndex == 0 ||
        seatIndex >= _seatCount() ||
        !hasFreeGuestSeat ||
        _stores!.seat.liveSeatState.seatList.value
            .any((seat) => seat.index == seatIndex && (seat.isLocked || seat.userInfo.userID.isNotEmpty))) {
      return false;
    }
    _requestedSeatIndex = seatIndex;
    _guestStatus = VoiceLoungeGuestStatus.applying;
    _applicationPromptVisible = true;
    final int generation = _generation;
    final bool success = await _perform(
        _selfUserID(),
        () => _stores!.coGuest
            .applyForSeat(seatIndex: seatIndex, timeout: applyTimeout, extraInfo: '{"mediaType":"audio"}'));
    if (_disposed || generation != _generation) return false;
    if (!success) {
      _clearApplication();
      notifyListeners();
    }
    return success;
  }

  Future<bool> cancelSeatApplication() async {
    if (isHost || !_available || !isApplyingForSeat) return false;
    final bool success = await _perform(_selfUserID(), () => _stores!.coGuest.cancelApplication());
    if (success) {
      _microphoneGeneration++;
      _clearApplication();
      notifyListeners();
    }
    return success;
  }

  Future<bool> switchSeatApplication(int seatIndex) async {
    if (!isApplyingForSeat) return false;
    final int generation = _generation;
    if (!await cancelSeatApplication() || !_available || generation != _generation) {
      return false;
    }
    return applyForSeat(seatIndex);
  }

  void promptSeatApplication() {
    if (!_available || !isApplyingForSeat) return;
    _applicationPromptVisible = true;
    notifyListeners();
  }

  bool promptPendingInvitation() {
    if (!_available || !hasPendingInvitation) return false;
    _invitationPromptVisible = true;
    notifyListeners();
    return true;
  }

  void promptLeaveSeat() {
    if (!_available || !isGuestOnSeat) return;
    _leavePromptVisible = true;
    notifyListeners();
  }

  void dismissLeaveSeatPrompt() {
    if (_disposed || !_leavePromptVisible) return;
    _leavePromptVisible = false;
    notifyListeners();
  }

  Future<bool> leaveGuestSeat() async {
    if (!_available || !isGuestOnSeat) return false;
    final bool success = await _perform(_selfUserID(), () => _stores!.coGuest.disconnect());
    if (!success) return false;
    _microphoneGeneration++;
    _microphoneBlocked = true;
    _seatConfirmed = false;
    _guestStatus = VoiceLoungeGuestStatus.idle;
    _leavePromptVisible = false;
    _stores?.device.closeLocalMicrophone();
    notifyListeners();
    return true;
  }

  Future<bool> respondToSeatInvitation(bool accept) async {
    final LiveUserInfo? host = pendingHostInvitation;
    if (isHost || !_available || host == null) return false;
    final int generation = _generation;
    if (accept && isApplyingForSeat && !await cancelSeatApplication()) {
      return false;
    }
    if (!_available || generation != _generation || _pendingHostInvitation?.userID != host.userID) {
      return false;
    }
    final bool success = await _perform(_selfUserID(),
        () => accept ? _stores!.coGuest.acceptInvitation(host.userID) : _stores!.coGuest.rejectInvitation(host.userID));
    if (!success || !_available || generation != _generation) return false;
    _clearInvitation();
    if (accept) {
      _confirmAcceptedSeat();
    } else {
      notifyListeners();
    }
    return true;
  }

  void requestOpenMicrophone(String userID) {
    if (!isHost || !_available || userID.isEmpty) return;
    unawaited(_sendCustomMessage(micOpenBusinessID, <String, Object>{'user': userID}));
  }

  Future<void> _sendCustomMessage(String businessID, Map<String, Object> payload) async {
    final BarrageStore? barrage = _stores?.barrage;
    if (!_available || barrage == null) return;
    try {
      await barrage.sendCustomMessage(businessID: businessID, data: jsonEncode(payload));
    } on Exception {
      if (_available) _onToast(vl('tuilivekit.voicelounge.error.generic'));
    }
  }

  void _onCustomMessage(Barrage barrage) {
    if (!_available || barrage.liveID.isNotEmpty && barrage.liveID != liveID || barrage.sender.userID.isEmpty) {
      return;
    }
    Map<String, dynamic> data;
    try {
      final dynamic decoded = jsonDecode(barrage.data);
      if (decoded is! Map<String, dynamic>) return;
      data = decoded;
    } on FormatException {
      return;
    }
    if (!isHost &&
        barrage.businessID == micOpenBusinessID &&
        barrage.sender.userID == _hostUserID() &&
        isGuestOnSeat &&
        data['user'] == _selfUserID()) {
      unawaited(_openGuestMicrophone());
    }
  }

  void _onHostInvitationReceived(LiveUserInfo host) {
    if (!_available ||
        isHost ||
        isGuestOnSeat ||
        host.userID.isEmpty ||
        _hostUserID().isNotEmpty && host.userID != _hostUserID()) {
      return;
    }
    _pendingHostInvitation = host;
    _invitationDeadline = _now().add(const Duration(seconds: inviteTimeout));
    _invitationPromptVisible = true;
    _invitationTimer?.cancel();
    _invitationTimer = Timer(const Duration(seconds: inviteTimeout), () {
      if (_disposed) return;
      _clearInvitation();
      notifyListeners();
    });
    notifyListeners();
  }

  void _clearInvitation() {
    _invitationTimer?.cancel();
    _invitationTimer = null;
    _pendingHostInvitation = null;
    _invitationDeadline = null;
    _invitationPromptVisible = false;
  }

  void _clearApplication() {
    if (isApplyingForSeat) _guestStatus = VoiceLoungeGuestStatus.idle;
    _requestedSeatIndex = null;
    _applicationPromptVisible = false;
  }

  void _onApplicationResponded(bool accept, LiveUserInfo host) {
    if (!_available || isHost || !isApplyingForSeat) return;
    if (accept) {
      _confirmAcceptedSeat();
    } else {
      _clearApplication();
      _onToast(vl('tuilivekit.voicelounge.coguest.error_rejected'));
      notifyListeners();
    }
  }

  void _confirmAcceptedSeat() {
    _clearApplication();
    _clearInvitation();
    _guestStatus = VoiceLoungeGuestStatus.onSeat;
    _microphoneBlocked = false;
    _microphoneGeneration++;
    unawaited(_openGuestMicrophone());
    notifyListeners();
  }

  void _onKickedOffSeat() {
    if (!_available || isHost) return;
    _microphoneGeneration++;
    _microphoneBlocked = true;
    _seatConfirmed = false;
    _clearApplication();
    _clearInvitation();
    _guestStatus = VoiceLoungeGuestStatus.idle;
    _leavePromptVisible = false;
    _stores?.device.closeLocalMicrophone();
    notifyListeners();
  }

  List<LiveUserInfo> _uniqueUsers(List<LiveUserInfo> users) {
    final Set<String> seen = <String>{};
    return users
        .where((user) => user.userID.isNotEmpty && user.userID != _selfUserID() && seen.add(user.userID))
        .toList(growable: false);
  }

  void _syncState() {
    if (_disposed || _stores == null) return;
    final CoGuestState state = _stores!.coGuest.coGuestState;
    _applicants = _uniqueUsers(state.applicants.value);
    _invitees = _uniqueUsers(state.invitees.value);
    final Set<String> inviteeIDs = _invitees.map((user) => user.userID).toSet();
    _invitedSeatIndices.removeWhere((userID, _) => !inviteeIDs.contains(userID) && !_pendingUserIDs.contains(userID));
    final Set<String> connectedIDs = <String>{};
    _connectedUsers = state.connected.value
        .where((user) =>
            user.userID.isNotEmpty &&
            user.userID != _selfUserID() &&
            user.userID != _hostUserID() &&
            connectedIDs.add(user.userID))
        .toList(growable: false);
    if (!isHost && _selfUserID().isNotEmpty) {
      final bool onSeat = state.connected.value.any((user) => user.userID == _selfUserID()) ||
          _stores!.seat.liveSeatState.seatList.value.any((seat) => seat.userInfo.userID == _selfUserID());
      if (!onSeat) _microphoneBlocked = false;
      if (onSeat && !_microphoneBlocked) {
        _seatConfirmed = true;
        if (!isGuestOnSeat) {
          _guestStatus = VoiceLoungeGuestStatus.onSeat;
          _microphoneGeneration++;
          unawaited(_openGuestMicrophone());
        }
        _clearApplication();
        _clearInvitation();
      } else if (!onSeat && _seatConfirmed) {
        _seatConfirmed = false;
        _guestStatus = VoiceLoungeGuestStatus.idle;
        _microphoneGeneration++;
        _leavePromptVisible = false;
        _stores?.device.closeLocalMicrophone();
      }
    }
    notifyListeners();
  }

  bool _canOpenMicrophone(int generation, int microphoneGeneration) =>
      _available &&
      isGuestOnSeat &&
      !_microphoneBlocked &&
      generation == _generation &&
      microphoneGeneration == _microphoneGeneration;

  Future<void> _openGuestMicrophone() async {
    final int generation = _generation;
    final int microphoneGeneration = _microphoneGeneration;
    if (_microphoneOpening ||
        !_canOpenMicrophone(generation, microphoneGeneration) ||
        _stores?.device.state.microphoneStatus.value == DeviceStatus.on) {
      return;
    }
    _microphoneOpening = true;
    try {
      final PermissionStatus status = await Permission.microphone.status;
      final bool granted = status.isGranted || status.isLimited || (await Permission.microphone.request()).isGranted;
      if (!_canOpenMicrophone(generation, microphoneGeneration)) return;
      if (!granted) {
        _onToast(vl('tuilivekit.voicelounge.error.permission_microphone'));
        return;
      }
      final DeviceStore? device = _stores?.device;
      if (device == null) return;
      final CompletionHandler result = await device.openLocalMicrophone();
      if (!_canOpenMicrophone(generation, microphoneGeneration)) {
        if (result.isSuccess) device.closeLocalMicrophone();
        return;
      }
      if (!result.isSuccess) {
        _onToast(result.errorMessage ?? vl('tuilivekit.voicelounge.error.generic'));
      } else if (_isMuted()) {
        _stores?.seat.muteMicrophone();
      }
    } on Exception {
      if (_canOpenMicrophone(generation, microphoneGeneration)) {
        _onToast(vl('tuilivekit.voicelounge.error.generic'));
      }
    } finally {
      _microphoneOpening = false;
      if (microphoneGeneration != _microphoneGeneration && _canOpenMicrophone(_generation, _microphoneGeneration)) {
        unawaited(_openGuestMicrophone());
      }
    }
  }

  void _notifyIfActive() {
    if (!_disposed) notifyListeners();
  }

  static String _displayName(LiveUserInfo user) => user.userName.isEmpty ? user.userID : user.userName;

  void _detach() {
    final VoiceLoungeStoreBinding? stores = _stores;
    if (stores == null) return;
    stores.coGuest.coGuestState.connected.removeListener(_syncState);
    stores.coGuest.coGuestState.invitees.removeListener(_syncState);
    stores.coGuest.coGuestState.applicants.removeListener(_syncState);
    stores.seat.liveSeatState.seatList.removeListener(_syncState);
    stores.barrage.removeBarrageListener(_barrageListener);
    stores.seat.removeLiveSeatEventListener(_seatListener);
    if (isHost) {
      stores.coGuest.removeHostListener(_hostListener);
    } else {
      stores.coGuest.removeGuestListener(_guestListener);
    }
    _stores = null;
  }

  @override
  void dispose() {
    if (_disposed) return;
    final VoiceLoungeStoreBinding? stores = _stores;
    _disposed = true;
    invalidate();
    _clearInvitation();
    _detach();
    if (!isHost && stores != null) {
      if (isApplyingForSeat) unawaited(stores.coGuest.cancelApplication());
      if (isGuestOnSeat) {
        unawaited(stores.coGuest.disconnect());
        stores.device.closeLocalMicrophone();
      }
    }
    super.dispose();
  }
}
