import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/tencent_chat_uikit.dart' as chat;
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../common/app_strings.dart';
import '../debug/generate_test_user_sig.dart';
import 'dialog/room_dialog.dart';
import 'dialog/room_password_dialog.dart';
import 'home/room_home_desktop.dart';
import 'home/room_home_mobile.dart';
import 'theme/room_theme.dart';

class RoomHomeView extends StatefulWidget {
  const RoomHomeView({
    super.key,
    required this.onRoomChanged,
    required this.onEnteringChanged,
    this.onThemeChanged,
    this.locale,
    this.onLogout,
  });

  final ValueChanged<bool> onRoomChanged;
  final ValueChanged<bool> onEnteringChanged;
  final ValueChanged<bool>? onThemeChanged;
  final chat.LocaleProvider? locale;
  final Future<void> Function()? onLogout;

  @override
  State<RoomHomeView> createState() => _RoomHomeViewState();
}

class _RoomHomeViewState extends State<RoomHomeView> {
  static const int _errRoomIdOccupied = 100003;
  static const int _errRoomNotFound = 100004;
  static const int _errRoomFull = 100008;
  static const int _errPasswordRequired = 100018;
  static const int _errWrongPassword = 100019;

  final _currentRoom = RoomStore.shared.state.currentRoom;
  RoomKitManager? _roomKit;

  bool _inRoom = false;
  bool _isRoomOwner = false;
  bool _busy = false;
  bool _scheduling = false;
  bool _isLightTheme = true;
  bool _microphoneOn = true;
  bool _speakerOn = true;
  bool _cameraOn = true;
  String? _syncedLanguage;

  bool get _isDesktop =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows);

  RoomPreTheme get _theme => RoomPreTheme(isLight: _isLightTheme);

  String get _displayName {
    final user = LoginStore.shared.loginState.loginUserInfo;
    final nickname = user?.nickname?.trim() ?? '';
    return nickname.isEmpty ? user?.userID ?? '' : nickname;
  }

  @override
  void initState() {
    super.initState();
    _syncRoomOwnership();
    _inRoom = _currentRoom.value?.roomID.isNotEmpty ?? false;
    if (!_inRoom) {
      DeviceStore.shared.closeLocalMicrophone();
      DeviceStore.shared.closeLocalCamera();
    }
    final manager = _roomKitManager();
    if (manager != null) {
      _isLightTheme = manager.uiConfig.value.theme != RoomKitTheme.dark;
    }
    _currentRoom.addListener(_onRoomChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onRoomChanged(_inRoom);
      widget.onThemeChanged?.call(!_isLightTheme);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languageCode = Localizations.localeOf(context).languageCode;
    if (languageCode != _syncedLanguage) {
      _syncedLanguage = languageCode;
      _roomKitManager()?.setUIConfig(
        RoomKitUIConfig(language: languageCode == 'zh' ? RoomKitLanguage.zhCN : RoomKitLanguage.enUS),
      );
    }
  }

  @override
  void dispose() {
    _currentRoom.removeListener(_onRoomChanged);
    _roomKit?.unsubscribeEvent(RoomKitEvent.onRoomExited, _onRoomExited);
    _roomKit?.uiConfig.removeListener(_onUIConfigChanged);
    _roomKit = null;
    super.dispose();
  }

  RoomKitManager? _roomKitManager() {
    final userID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    if (userID.isEmpty) return null;
    final sdkAppID = LoginStore.shared.sdkAppID > 0 ? LoginStore.shared.sdkAppID : GenerateTestUserSig.sdkAppId;
    final manager = RoomKitManager.getInstance(
      RoomKitCredentials(
        sdkAppID: sdkAppID,
        userID: userID,
        userSig: GenerateTestUserSig.genTestUserSig(identifier: userID),
      ),
    );
    if (!identical(_roomKit, manager)) {
      _roomKit?.unsubscribeEvent(RoomKitEvent.onRoomExited, _onRoomExited);
      _roomKit?.uiConfig.removeListener(_onUIConfigChanged);
      _roomKit = manager;
      manager.subscribeEvent(RoomKitEvent.onRoomExited, _onRoomExited);
      manager.uiConfig.addListener(_onUIConfigChanged);
    }
    return manager;
  }

  void _onUIConfigChanged() {
    final config = _roomKit?.uiConfig.value;
    if (!mounted || config == null) return;
    if (config.theme != null) {
      final nextLight = config.theme != RoomKitTheme.dark;
      if (nextLight != _isLightTheme) {
        setState(() => _isLightTheme = nextLight);
        widget.onThemeChanged?.call(!nextLight);
      }
    }
    final nextLang = switch (config.language) {
      RoomKitLanguage.zhCN => 'zh',
      RoomKitLanguage.enUS => 'en',
      null => null,
    };
    if (nextLang != null && nextLang != _syncedLanguage) {
      _syncedLanguage = nextLang;
      unawaited(widget.locale?.changeLanguage(nextLang));
    }
  }

  void _syncRoomOwnership() {
    final room = _currentRoom.value;
    if (room == null || room.roomID.isEmpty) return;
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    _isRoomOwner = selfID.isNotEmpty && room.roomOwner.userID == selfID;
  }

  void _onRoomChanged() {
    _syncRoomOwnership();
    final hasRoom = _currentRoom.value?.roomID.isNotEmpty ?? false;
    if (!mounted || hasRoom == _inRoom) return;
    _setInRoom(hasRoom);
  }

  void _setInRoom(bool hasRoom) {
    if (!mounted || hasRoom == _inRoom) return;
    if (!hasRoom) {
      DeviceStore.shared.closeLocalMicrophone();
      DeviceStore.shared.closeLocalCamera();
    }
    setState(() {
      _inRoom = hasRoom;
      if (!hasRoom) {
        _microphoneOn = true;
        _speakerOn = true;
        _cameraOn = true;
      }
    });
    widget.onRoomChanged(_inRoom);
  }

  void _onRoomExited(RoomKitExitedPayload payload) {
    final messageKey = _exitMessageKey(payload.reason);
    _isRoomOwner = false;
    _setInRoom(false);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = AppStrings.of(context, messageKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  String _exitMessageKey(RoomKitExitReason reason) {
    return switch (reason) {
      RoomKitExitReason.roomLeave => 'roomLeft',
      RoomKitExitReason.roomDismiss => _isRoomOwner ? 'roomEndedDone' : 'roomEndedByHost',
      RoomKitExitReason.kickedOut => 'roomKickedOut',
      RoomKitExitReason.kickedOffline => 'roomKickedOffline',
      RoomKitExitReason.userSigExpired => 'roomUserSigExpired',
    };
  }

  void _setBusy(bool value) {
    if (!mounted || _busy == value) return;
    setState(() => _busy = value);
    widget.onEnteringChanged(value);
  }

  void _setEntryLoading(bool value, ValueChanged<bool>? onLoadingChanged) {
    if (onLoadingChanged != null) {
      onLoadingChanged(value);
      widget.onEnteringChanged(value);
    } else {
      _setBusy(value);
    }
  }

  void _toggleTheme() {
    setState(() => _isLightTheme = !_isLightTheme);
    _roomKitManager()?.setUIConfig(
      RoomKitUIConfig(theme: _isLightTheme ? RoomKitTheme.light : RoomKitTheme.dark),
    );
  }

  Future<void> _selectLanguage(String code) async {
    _syncedLanguage = code;
    _roomKitManager()?.setUIConfig(
      RoomKitUIConfig(language: code == 'zh' ? RoomKitLanguage.zhCN : RoomKitLanguage.enUS),
    );
    await widget.locale?.changeLanguage(code);
  }

  Future<bool> _createMeeting({
    String? roomName,
    required bool microphoneOn,
    required bool cameraOn,
    bool? speakerOn,
    ValueChanged<bool>? onLoadingChanged,
  }) async {
    if (_busy || _inRoom) return false;
    final roomKit = _roomKitManager();
    if (roomKit == null) return false;
    _setEntryLoading(true, onLoadingChanged);
    RoomKitException? failure;
    var entered = false;
    try {
      final roomID = await _availableRoomID();
      if (roomID != null && mounted) {
        final resolvedName = roomName == null ? _defaultRoomName(roomID) : _fitRoomName(roomName, roomID);
        await roomKit.createAndJoin(
          roomID,
          RoomKitCreateOptions(
            container: RoomKitContainer.page(context),
            roomName: resolvedName,
            autoOpenMicrophone: microphoneOn,
            autoOpenCamera: cameraOn,
          ),
        );
        _setInRoom(true);
        if (speakerOn != null && !_isDesktop) {
          // DeviceStore retains setAudioRoute for the mobile earpiece/speaker pair.
          // ignore: deprecated_member_use
          DeviceStore.shared.setAudioRoute(speakerOn ? AudioRoute.speakerphone : AudioRoute.earpiece);
        }
        entered = true;
      }
    } on RoomKitException catch (error) {
      failure = error;
    } finally {
      _setEntryLoading(false, onLoadingChanged);
    }
    if (failure != null && mounted) {
      _handleRoomKitException(failure);
    }
    return entered;
  }

  Future<RoomKitException?> _tryJoinRoom(
    RoomKitManager roomKit,
    String roomID, {
    String? password,
    required bool microphoneOn,
    required bool cameraOn,
    bool? speakerOn,
  }) async {
    try {
      await roomKit.join(
        roomID,
        RoomKitJoinOptions(
          container: RoomKitContainer.page(context),
          password: password,
          autoOpenMicrophone: microphoneOn,
          autoOpenCamera: cameraOn,
        ),
      );
      _setInRoom(true);
      if (speakerOn != null && !_isDesktop) {
        // DeviceStore retains setAudioRoute for the mobile earpiece/speaker pair.
        // ignore: deprecated_member_use
        DeviceStore.shared.setAudioRoute(speakerOn ? AudioRoute.speakerphone : AudioRoute.earpiece);
      }
      return null;
    } on RoomKitException catch (error) {
      return error;
    }
  }

  Future<bool> _joinMeeting(
    String rawRoomID, {
    required bool microphoneOn,
    required bool cameraOn,
    bool? speakerOn,
    ValueChanged<bool>? onLoadingChanged,
  }) async {
    if (_busy || _inRoom) return false;
    final roomKit = _roomKitManager();
    if (roomKit == null) return false;
    final id = rawRoomID.trim();
    if (id.isEmpty) {
      _showMessage(AppStrings.of(context, 'roomEmptyRoomId'));
      return false;
    }
    if (!_isValidRoomID(id)) {
      _showMessage(AppStrings.of(context, 'roomIllegalRoomId'));
      return false;
    }

    _setEntryLoading(true, onLoadingChanged);
    final RoomKitException? error;
    try {
      error = await _tryJoinRoom(
        roomKit,
        id,
        microphoneOn: microphoneOn,
        cameraOn: cameraOn,
        speakerOn: speakerOn,
      );
    } finally {
      _setEntryLoading(false, onLoadingChanged);
    }
    if (error == null) return true;
    if (!mounted) return false;

    if (error.code == _errPasswordRequired || error.code == _errWrongPassword) {
      return _promptPassword(
        roomKit,
        id,
        microphoneOn: microphoneOn,
        cameraOn: cameraOn,
        speakerOn: speakerOn,
      );
    }
    _handleRoomKitException(error);
    return false;
  }

  Future<bool> _promptPassword(
    RoomKitManager roomKit,
    String roomID, {
    required bool microphoneOn,
    required bool cameraOn,
    bool? speakerOn,
  }) async {
    var entered = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: _theme.overlay,
      builder: (dialogContext) => RoomPasswordDialog(
        theme: _theme,
        onSubmit: (password) async {
          widget.onEnteringChanged(true);
          final RoomKitException? error;
          try {
            error = await _tryJoinRoom(
              roomKit,
              roomID,
              password: password,
              microphoneOn: microphoneOn,
              cameraOn: cameraOn,
              speakerOn: speakerOn,
            );
          } finally {
            widget.onEnteringChanged(false);
          }
          if (error == null) {
            entered = true;
            if (dialogContext.mounted) _closeDialogRoute(dialogContext);
            return null;
          }
          if (error.code == _errWrongPassword) {
            return mounted ? AppStrings.of(context, 'roomPasswordWrong') : null;
          }
          if (dialogContext.mounted) _closeDialogRoute(dialogContext);
          if (mounted) _handleRoomKitException(error);
          return null;
        },
      ),
    );
    return entered;
  }

  void _closeDialogRoute(BuildContext dialogContext) {
    final route = ModalRoute.of(dialogContext);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.of(dialogContext).pop();
    } else {
      Navigator.of(dialogContext).removeRoute(route);
    }
  }

  Future<void> _scheduleMeeting() async {
    if (_scheduling || _busy || _inRoom) return;
    final roomKit = _roomKitManager();
    if (roomKit == null) return;
    _scheduling = true;
    try {
      final roomID = await _availableRoomID();
      if (roomID == null || !mounted || _busy || _inRoom) return;
      await roomKit.schedule(roomID, RoomKitScheduleOptions(container: RoomKitContainer.page(context)));
    } on RoomKitException catch (error) {
      if (mounted) _handleRoomKitException(error);
    } finally {
      _scheduling = false;
    }
  }

  Future<void> _logout() async {
    final logout = widget.onLogout;
    if (logout == null || _busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: _theme.overlay,
      builder: (dialogContext) => RoomDialog(
        theme: _theme,
        title: AppStrings.of(context, 'logout'),
        body: Text(AppStrings.of(context, 'logoutConfirm')),
        cancelText: AppStrings.of(context, 'cancel'),
        onCancel: () => Navigator.of(dialogContext).pop(false),
        confirmText: AppStrings.of(context, 'logout'),
        onConfirm: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (confirmed != true || !mounted) return;
    await logout();
  }

  Future<void> _openMobileEntry(RoomMobileEntryMode mode) async {
    if (_busy || _inRoom) return;
    final defaultName = AppStrings.of(context, 'roomQuickMeetingName').replaceAll('{name}', _displayName);
    await pushRoomMobileEntryPage(
      context: context,
      theme: _theme,
      mode: mode,
      defaultMeetingName: defaultName,
      initialMicrophoneOn: _microphoneOn,
      initialSpeakerOn: _speakerOn,
      initialCameraOn: _cameraOn,
      onSubmit: ({
        required input,
        required microphoneOn,
        required speakerOn,
        required cameraOn,
        required onLoadingChanged,
      }) {
        _microphoneOn = microphoneOn;
        _speakerOn = speakerOn;
        _cameraOn = cameraOn;
        if (mode == RoomMobileEntryMode.create) {
          return _createMeeting(
            roomName: input,
            microphoneOn: microphoneOn,
            cameraOn: cameraOn,
            speakerOn: speakerOn,
            onLoadingChanged: onLoadingChanged,
          );
        }
        return _joinMeeting(
          input,
          microphoneOn: microphoneOn,
          cameraOn: cameraOn,
          speakerOn: speakerOn,
          onLoadingChanged: onLoadingChanged,
        );
      },
    );
  }

  void _handleRoomKitException(RoomKitException error) {
    if (error.code == _errRoomNotFound || error.code == _errRoomFull) {
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          barrierColor: _theme.overlay,
          builder: (dialogContext) => RoomDialog(
            theme: _theme,
            title: AppStrings.of(context, 'roomJoinFailed'),
            closable: false,
            body: Text(AppStrings.of(context, error.code == _errRoomNotFound ? 'roomNotFound' : 'roomFull')),
            confirmText: AppStrings.of(context, 'roomGotIt'),
            onConfirm: () => Navigator.of(dialogContext).pop(),
          ),
        ),
      );
      return;
    }
    if (error.code == _errRoomIdOccupied) {
      _showMessage(AppStrings.of(context, 'roomRoomIdOccupied'));
      return;
    }
    _showMessage(_exceptionMessage(error));
  }

  Future<String?> _availableRoomID() async {
    var roomID = '';
    for (var attempt = 0; attempt < 5; attempt++) {
      roomID = '${100000 + math.Random().nextInt(900000)}';
      final result = await RoomStore.shared.getRoomInfo(roomID);
      if (result.errorCode == _errRoomNotFound) return roomID;
      if (!result.isSuccess) {
        if (mounted) _showMessage(_errorMessage(result));
        return null;
      }
    }
    return '$roomID-${DateTime.now().millisecondsSinceEpoch.toString().substring(0, 6)}';
  }

  static bool _isValidRoomID(String roomID) {
    if (roomID.isEmpty || roomID.length > 48) return false;
    return roomID.codeUnits.every((unit) => unit >= 0x20 && unit <= 0x7E);
  }

  String _defaultRoomName(String roomID) {
    final template = AppStrings.of(context, 'roomMeetingName');
    final baseName = _displayName.isEmpty ? roomID : _displayName;
    final roomName = template.replaceAll('{name}', baseName);
    return utf8.encode(roomName).length <= 30 ? roomName : template.replaceAll('{name}', roomID);
  }

  String _fitRoomName(String rawName, String fallbackRoomID) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return _defaultRoomName(fallbackRoomID);
    if (utf8.encode(trimmed).length <= 30) return trimmed;
    final runes = trimmed.runes.toList();
    for (var length = runes.length; length > 0; length--) {
      final candidate = String.fromCharCodes(runes.take(length));
      if (utf8.encode(candidate).length <= 30) return candidate;
    }
    return _defaultRoomName(fallbackRoomID);
  }

  String _errorMessage(CompletionHandler result) {
    final message = result.errorMessage?.trim() ?? '';
    return message.isEmpty ? '${result.errorCode}' : message;
  }

  String _exceptionMessage(RoomKitException error) {
    final message = error.message.trim();
    return message.isEmpty ? '${error.code}' : message;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LoginStore.shared,
      builder: (context, _) {
        final avatarURL = LoginStore.shared.loginState.loginUserInfo?.avatarURL;
        final home = _isDesktop
            ? RoomHomeDesktop(
                theme: _theme,
                userName: _displayName,
                avatarURL: avatarURL,
                busy: _busy,
                microphoneOn: _microphoneOn,
                cameraOn: _cameraOn,
                previewTestsActive: !_inRoom,
                currentLanguageCode: Localizations.localeOf(context).languageCode,
                onMicrophoneChanged: (on) => setState(() => _microphoneOn = on),
                onCameraChanged: (on) => setState(() => _cameraOn = on),
                onToggleTheme: _toggleTheme,
                onSelectLanguage: (code) => unawaited(_selectLanguage(code)),
                onCreate: () => unawaited(_createMeeting(microphoneOn: _microphoneOn, cameraOn: _cameraOn)),
                onSchedule: () => unawaited(_scheduleMeeting()),
                onJoin: (roomID) => unawaited(_joinMeeting(roomID, microphoneOn: _microphoneOn, cameraOn: _cameraOn)),
                onLogout: widget.onLogout == null ? null : () => unawaited(_logout()),
              )
            : RoomHomeMobile(
                theme: _theme,
                userName: _displayName,
                avatarURL: avatarURL,
                busy: _busy,
                onOpenCreate: () => unawaited(_openMobileEntry(RoomMobileEntryMode.create)),
                onOpenJoin: () => unawaited(_openMobileEntry(RoomMobileEntryMode.join)),
                onSchedule: () => unawaited(_scheduleMeeting()),
                onJoinFromSchedule: (roomID) => unawaited(
                  _joinMeeting(roomID, microphoneOn: _microphoneOn, cameraOn: _cameraOn, speakerOn: _speakerOn),
                ),
              );
        return Stack(
          fit: StackFit.expand,
          children: [
            home,
            if (_busy) _JoinLoadingOverlay(theme: _theme),
          ],
        );
      },
    );
  }
}

class _JoinLoadingOverlay extends StatelessWidget {
  const _JoinLoadingOverlay({required this.theme});

  final RoomPreTheme theme;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: AbsorbPointer(
        child: ColoredBox(
          color: theme.overlay,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(minWidth: 200, maxWidth: 360),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: theme.isLight ? 0.12 : 0.55),
                    offset: const Offset(0, 8),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                      strokeWidth: 3.5,
                      backgroundColor: RoomPreTheme.accent.withValues(alpha: 0.18),
                      valueColor: const AlwaysStoppedAnimation<Color>(RoomPreTheme.accent),
                    ),
                  ),
                  Text(
                    AppStrings.of(context, 'roomJoining'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: theme.foregroundPrimary,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
