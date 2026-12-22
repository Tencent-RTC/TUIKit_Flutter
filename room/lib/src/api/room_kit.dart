library;

import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/config/room_kit_config.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart'
    as theme;
import 'package:tencent_conference_uikit/src/i18n/roomkit_locale.dart'
    as locale;
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_info/leave_room_button/leave_room_button.dart';
import 'package:tencent_conference_uikit/src/in_room/views/conference_view/conference_view.dart';
import 'package:tencent_conference_uikit/src/pre_room/schedule/schedule_form.dart';

/// The account credentials used to log in before entering a room.
@immutable
class RoomKitCredentials {
  /// Creates credentials for one account.
  const RoomKitCredentials({
    required this.sdkAppID,
    required this.userID,
    required this.userSig,
    this.userName,
    this.avatarUrl,
  });

  /// The SDKAppID of your Tencent RTC application.
  final int sdkAppID;

  /// The user ID of the account.
  final String userID;

  /// The UserSig issued for [userID] by your server.
  final String userSig;

  /// The display name shown in rooms.
  final String? userName;

  /// The avatar URL shown in rooms.
  final String? avatarUrl;
}

/// Where the room page is pushed from.
@immutable
final class RoomKitContainer {
  /// Creates a container that pushes the room page from [context].
  const RoomKitContainer.page(this.context);

  /// A mounted context used to find the navigator.
  final BuildContext context;
}

/// Options for joining an existing room.
@immutable
class RoomKitJoinOptions {
  /// Creates join options.
  const RoomKitJoinOptions({
    required this.container,
    this.password,
    this.autoOpenMicrophone = false,
    this.autoOpenCamera = false,
  });

  /// Where the room page is pushed from.
  final RoomKitContainer container;

  /// The room password, or `null` when the room has none.
  final String? password;

  /// Whether to open the microphone when entering the room.
  final bool autoOpenMicrophone;

  /// Whether to open the camera when entering the room.
  final bool autoOpenCamera;
}

/// Options for creating a room and joining it.
@immutable
class RoomKitCreateOptions extends RoomKitJoinOptions {
  /// Creates room options.
  const RoomKitCreateOptions({
    required super.container,
    super.password,
    this.roomName,
    super.autoOpenMicrophone,
    super.autoOpenCamera,
    this.isAllMicrophoneDisabled = false,
    this.isAllCameraDisabled = false,
    this.isAllScreenShareDisabled = false,
    this.isAllMessageDisabled = false,
  });

  /// The display name of the room. Defaults to the room ID.
  final String? roomName;

  /// Whether members cannot turn on their microphones.
  final bool isAllMicrophoneDisabled;

  /// Whether members cannot turn on their cameras.
  final bool isAllCameraDisabled;

  /// Whether members cannot start screen sharing.
  final bool isAllScreenShareDisabled;

  /// Whether members cannot send chat messages.
  final bool isAllMessageDisabled;
}

@immutable
class RoomKitScheduleOptions {
  const RoomKitScheduleOptions({required this.container, this.defaultRoomName});

  final RoomKitContainer container;
  final String? defaultRoomName;
}

/// Why the user left a room.
enum RoomKitExitReason {
  /// The user left the room.
  roomLeave('roomLeave'),

  /// The owner ended the room for everyone.
  roomDismiss('roomDismiss'),

  /// The user was removed from the room.
  kickedOut('kickedOut'),

  /// The account signed in on another device.
  kickedOffline('kickedOffline'),

  /// The UserSig expired.
  userSigExpired('userSigExpired');

  /// Creates an exit reason with its wire value.
  const RoomKitExitReason(this.value);

  /// The value reported by the SDK.
  final String value;
}

/// Describes an exit event delivered to [RoomKitManager.subscribeEvent] callbacks.
@immutable
class RoomKitExitedPayload {
  /// Creates an exit payload.
  const RoomKitExitedPayload({required this.roomID, required this.reason});

  /// The ID of the room that was exited.
  final String roomID;

  /// Why the room was exited.
  final RoomKitExitReason reason;
}

/// Events reported by [RoomKitManager].
enum RoomKitEvent {
  /// Fired when the user leaves a room or is removed from it.
  onRoomExited('onRoomExited');

  /// Creates an event with its wire value.
  const RoomKitEvent(this.value);

  /// The value of this event.
  final String value;
}

/// The callback type of [RoomKitManager.subscribeEvent].
typedef RoomKitEventCallback = void Function(RoomKitExitedPayload payload);

/// Actions that can be intercepted before they run.
enum RoomKitInterceptorAction {
  /// Checked before screen sharing starts.
  startScreenShare('startScreenShare');

  /// Creates an action with its wire value.
  const RoomKitInterceptorAction(this.value);

  /// The value of this action.
  final String value;
}

/// Returns `false` to block the action, or `true` / `null` to allow it.
typedef RoomKitInterceptorHandler = FutureOr<bool?> Function();

/// The color theme of the RoomKit UI.
enum RoomKitTheme {
  /// Follow the system theme.
  auto('auto'),

  /// Always use the light theme.
  light('light'),

  /// Always use the dark theme.
  dark('dark');

  /// Creates a theme with its wire value.
  const RoomKitTheme(this.value);

  /// The value of this theme.
  final String value;
}

/// A contact shown in participant pickers.
@immutable
class RoomKitContact {
  /// Creates a contact.
  const RoomKitContact({required this.userID, this.userName, this.avatarUrl});

  /// The user ID of the contact.
  final String userID;

  /// The display name of the contact.
  final String? userName;

  /// The avatar URL of the contact.
  final String? avatarUrl;
}

/// The share link of a room, as a fixed URL or built per room.
@immutable
sealed class RoomKitShareLink {
  /// Creates a share link.
  const RoomKitShareLink();

  /// Uses the same URL for every room.
  const factory RoomKitShareLink.url(String value) = RoomKitShareLinkUrl;

  /// Builds the URL for each room from its room ID.
  const factory RoomKitShareLink.builder(String Function(String roomID) build) =
      RoomKitShareLinkBuilder;
}

/// A fixed room share link.
final class RoomKitShareLinkUrl extends RoomKitShareLink {
  /// Creates a fixed share link.
  const RoomKitShareLinkUrl(this.value);

  /// The URL of the shared room.
  final String value;
}

/// A room share link built for each room.
final class RoomKitShareLinkBuilder extends RoomKitShareLink {
  /// Creates a share link builder.
  const RoomKitShareLinkBuilder(this.build);

  /// Builds the URL for the given room ID.
  final String Function(String roomID) build;
}

/// The display language of the RoomKit UI.
enum RoomKitLanguage {
  /// Simplified Chinese.
  zhCN('zh-CN'),

  /// English.
  enUS('en-US');

  /// Creates a language with its wire value.
  const RoomKitLanguage(this.value);

  /// The value of this language.
  final String value;
}

/// UI options configured through [RoomKitManager.setUIConfig].
@immutable
class RoomKitUIConfig {
  /// Creates UI options. Null fields keep the current value.
  const RoomKitUIConfig({
    this.theme,
    this.language,
    this.fontFamily,
    this.shareLink,
  });

  /// The color theme.
  final RoomKitTheme? theme;

  /// The display language.
  final RoomKitLanguage? language;

  /// The font family used by the UI.
  final String? fontFamily;

  /// The share link of a room.
  final RoomKitShareLink? shareLink;
}

/// An error thrown by [RoomKitManager].
class RoomKitException implements Exception {
  /// Creates an exception with an SDK error code and message.
  const RoomKitException(this.code, this.message);

  /// The SDK error code.
  final int code;

  /// The error message.
  final String message;

  /// Returns a readable description of this exception.
  @override
  String toString() => 'RoomKitException($code): $message';
}

/// Entry point of the RoomKit UI integration.
///
/// ```dart
/// final kit = RoomKitManager.getInstance(credentials);
/// kit.setUIConfig(const RoomKitUIConfig(theme: RoomKitTheme.auto));
/// await kit.join(
///   roomID,
///   RoomKitJoinOptions(container: RoomKitContainer.page(context)),
/// );
/// ```
final class RoomKitManager {
  RoomKitManager._() {
    theme.RoomKitTheme.listenable.addListener(_syncUIConfig);
    locale.RoomKitLocale.listenable.addListener(_syncUIConfig);
  }

  static RoomKitManager? _instance;

  RoomKitCredentials? _credentials;
  RoomKitShareLink? _shareLink;
  late final ValueNotifier<RoomKitUIConfig> _uiConfig = ValueNotifier(
    _snapshotUIConfig(),
  );
  bool _isProfileSynced = false;
  bool _isEntering = false;
  bool _isScheduling = false;

  StreamSubscription<LoginEvent>? _loginEvents;

  final Set<RoomKitEventCallback> _exitCallbacks = {};
  String _roomID = '';
  bool _exitNotified = false;
  RoomListener? _roomListener;
  RoomParticipantStore? _participantStore;
  RoomParticipantListener? _participantListener;
  Route<void>? _roomRoute;
  VoidCallback? _closePage;

  /// Returns the manager for [credentials], creating it on first use.
  ///
  /// Calling it again with different credentials replaces the stored account.
  static RoomKitManager getInstance(RoomKitCredentials credentials) {
    final instance = _instance ?? RoomKitManager._();
    instance._useCredentials(credentials);
    _instance = instance;
    return instance;
  }

  /// Releases the manager, leaves any active room and cancels listeners.
  ///
  /// Call it when the account logs out.
  static Future<void> destroyInstance() async {
    final instance = _instance;
    if (instance == null) {
      return;
    }
    _instance = null;
    await instance._destroy();
  }

  /// Logs the account in with the stored credentials.
  ///
  /// Throws [RoomKitException] when login fails. Optional before
  /// [createAndJoin] or [join], which log in automatically.
  Future<void> login() => _ensureLogin();

  /// Creates the room [roomID] and joins it, then pushes the room page.
  ///
  /// Throws [RoomKitException] when the room ID is empty, another room session
  /// is active, the SDK call fails, or the room ID belongs to another owner.
  Future<void> createAndJoin(
    String roomID,
    RoomKitCreateOptions options,
  ) async {
    _checkRoomID(roomID);
    _checkNoRoom();
    await _enterRoom(() async {
      await _ensureLogin();
      final result = await RoomStore.shared.createAndJoinRoom(
        roomID: roomID,
        roomType: RoomType.standard,
        options: CreateRoomOptions(
          roomName: options.roomName ?? roomID,
          password: options.password ?? '',
          isAllMicrophoneDisabled: options.isAllMicrophoneDisabled,
          isAllCameraDisabled: options.isAllCameraDisabled,
          isAllScreenShareDisabled: options.isAllScreenShareDisabled,
          isAllMessageDisabled: options.isAllMessageDisabled,
        ),
      );
      if (!result.isSuccess) {
        throw _toException(result);
      }
      final room = RoomStore.shared.state.currentRoom.value;
      final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
      if (room != null &&
          room.roomOwner.userID.isNotEmpty &&
          room.roomOwner.userID != selfID) {
        await RoomStore.shared.leaveRoom();
        throw const RoomKitException(
          RoomErrorCode.roomIdOccupied,
          'The room ID is already in use by another owner.',
        );
      }
      _openRoom(
        roomID: roomID,
        container: options.container,
        microphoneOn: options.autoOpenMicrophone,
        cameraOn: options.autoOpenCamera,
      );
    });
  }

  /// Joins the room [roomID], then pushes the room page.
  ///
  /// Throws [RoomKitException] when the room ID is empty, another room session
  /// is active, or the SDK call fails (for example, a wrong password).
  Future<void> join(String roomID, RoomKitJoinOptions options) async {
    _checkRoomID(roomID);
    _checkNoRoom();
    await _enterRoom(() async {
      await _ensureLogin();
      final result = await RoomStore.shared.joinRoom(
        roomID: roomID,
        roomType: RoomType.standard,
        password: options.password ?? '',
      );
      if (!result.isSuccess) {
        throw _toException(result);
      }
      _openRoom(
        roomID: roomID,
        container: options.container,
        microphoneOn: options.autoOpenMicrophone,
        cameraOn: options.autoOpenCamera,
      );
    });
  }

  /// Opens the schedule form.
  Future<void> schedule(String roomID, RoomKitScheduleOptions options) async {
    _checkRoomID(roomID);
    if (_isScheduling) {
      return;
    }
    _isScheduling = true;
    String? roomIDToJoin;
    String? passwordToJoin;
    try {
      await _ensureLogin();
      final context = options.container.context;
      if (!context.mounted) {
        throw const RoomKitException(
          RoomErrorCode.failed,
          'The container context is no longer mounted.',
        );
      }
      final created = await ScheduleForm.show(
        context,
        roomID: roomID.trim(),
        defaultRoomName: options.defaultRoomName,
        onJoin: (id) => roomIDToJoin = id,
      );
      passwordToJoin = created?.password;
    } finally {
      _isScheduling = false;
    }
    final targetRoomID = roomIDToJoin;
    if (targetRoomID != null && options.container.context.mounted) {
      await join(
        targetRoomID,
        RoomKitJoinOptions(
          container: options.container,
          password: passwordToJoin,
          autoOpenMicrophone: true,
          autoOpenCamera: false,
        ),
      );
    }
  }

  /// Leaves the current room.
  ///
  /// Does nothing when no room session is active. Throws [RoomKitException]
  /// when the SDK call fails.
  Future<void> leave() async {
    if (_roomID.isEmpty) {
      return;
    }
    final result = await exitRoom(RoomExitKind.self);
    if (!result.isSuccess) {
      throw _toException(result);
    }
    _notifyExit(RoomKitExitReason.roomLeave);
  }

  /// Ends the current room for everyone.
  ///
  /// Does nothing when no room session is active. Throws [RoomKitException]
  /// when the SDK call fails.
  Future<void> end() async {
    if (_roomID.isEmpty) {
      return;
    }
    final result = await exitRoom(RoomExitKind.all);
    if (!result.isSuccess) {
      throw _toException(result);
    }
    _notifyExit(RoomKitExitReason.roomDismiss);
  }

  /// The current UI configuration, updated both by [setUIConfig] and by
  /// in-component theme or language controls.
  ValueListenable<RoomKitUIConfig> get uiConfig => _uiConfig;

  /// Applies the theme, language, font family and share link.
  ///
  /// Null fields in [options] leave the current value unchanged.
  void setUIConfig(RoomKitUIConfig options) {
    theme.RoomKitTheme.update(
      themeMode: switch (options.theme) {
        RoomKitTheme.auto => theme.RoomKitThemeMode.system,
        RoomKitTheme.light => theme.RoomKitThemeMode.light,
        RoomKitTheme.dark => theme.RoomKitThemeMode.dark,
        null => null,
      },
      fontFamily: options.fontFamily,
    );

    final language = switch (options.language) {
      RoomKitLanguage.zhCN => locale.RoomKitLanguage.zh,
      RoomKitLanguage.enUS => locale.RoomKitLanguage.en,
      null => null,
    };
    if (language != null) {
      locale.RoomKitLocale.update(language);
    }

    switch (options.shareLink) {
      case RoomKitShareLinkUrl(:final value):
        _shareLink = options.shareLink;
        RoomKitConfig.setShareLink(url: value);
      case RoomKitShareLinkBuilder(:final build):
        _shareLink = options.shareLink;
        RoomKitConfig.setShareLink(builder: build);
      case null:
        break;
    }
    _syncUIConfig();
  }

  RoomKitUIConfig _snapshotUIConfig() {
    final tokens = theme.RoomKitTheme.tokens;
    return RoomKitUIConfig(
      theme: tokens.isLight ? RoomKitTheme.light : RoomKitTheme.dark,
      language: switch (locale.RoomKitLocale.language) {
        locale.RoomKitLanguage.zh => RoomKitLanguage.zhCN,
        locale.RoomKitLanguage.en => RoomKitLanguage.enUS,
      },
      fontFamily: tokens.fontFamily,
      shareLink: _shareLink,
    );
  }

  void _syncUIConfig() {
    final next = _snapshotUIConfig();
    final current = _uiConfig.value;
    if (current.theme == next.theme &&
        current.language == next.language &&
        current.fontFamily == next.fontFamily &&
        identical(current.shareLink, next.shareLink)) {
      return;
    }
    _uiConfig.value = next;
  }

  /// Sets the contacts offered in participant pickers.
  void setContactList(List<RoomKitContact> contactList) {
    RoomKitConfig.setContacts([
      for (final contact in contactList)
        ContactInfo(
          userID: contact.userID,
          nickname: contact.userName,
          avatarURL: contact.avatarUrl,
          isFriend: true,
        ),
    ]);
  }

  /// Adds [callback] for [event].
  void subscribeEvent(RoomKitEvent event, RoomKitEventCallback callback) {
    if (event == RoomKitEvent.onRoomExited) {
      _exitCallbacks.add(callback);
    }
  }

  /// Removes [callback] previously added for [event].
  void unsubscribeEvent(RoomKitEvent event, RoomKitEventCallback callback) {
    if (event == RoomKitEvent.onRoomExited) {
      _exitCallbacks.remove(callback);
    }
  }

  /// Registers [handler] to run before [action], and returns a callback that
  /// removes it.
  ///
  /// Return `false` from [handler] to block the action.
  VoidCallback onWill(
    RoomKitInterceptorAction action,
    RoomKitInterceptorHandler handler,
  ) {
    return switch (action) {
      RoomKitInterceptorAction.startScreenShare => RoomKitConfig.addShareCheck(
        handler,
      ),
    };
  }

  void _useCredentials(RoomKitCredentials credentials) {
    final previous = _credentials;
    _credentials = credentials;
    _loginEvents ??= LoginStore.shared.loginEventStream.listen(_onLoginEvent);
    if (previous?.userID != credentials.userID ||
        previous?.sdkAppID != credentials.sdkAppID) {
      _isProfileSynced = false;
    }
  }

  void _onLoginEvent(LoginEvent event) {
    if (_roomID.isEmpty) {
      return;
    }
    _notifyExit(switch (event) {
      LoginEvent.kickedOffline => RoomKitExitReason.kickedOffline,
      LoginEvent.loginExpired => RoomKitExitReason.userSigExpired,
    });
  }

  Future<void> _ensureLogin() async {
    final credentials = _credentials;
    if (credentials == null) {
      throw const RoomKitException(
        RoomErrorCode.notLoggedIn,
        'Call RoomKitManager.getInstance before entering a room.',
      );
    }
    final state = LoginStore.shared.loginState;
    final isSameUser =
        state.loginStatus == LoginStatus.logined &&
        state.loginUserInfo?.userID == credentials.userID &&
        LoginStore.shared.sdkAppID == credentials.sdkAppID;
    if (!isSameUser) {
      final result = await LoginStore.shared.login(
        sdkAppID: credentials.sdkAppID,
        userID: credentials.userID,
        userSig: credentials.userSig,
      );
      if (!result.isSuccess) {
        throw _toException(result);
      }
      _isProfileSynced = false;
    }
    await _syncProfile(credentials);
  }

  Future<void> _syncProfile(RoomKitCredentials credentials) async {
    final userName = credentials.userName;
    final avatarUrl = credentials.avatarUrl;
    if (_isProfileSynced || (userName == null && avatarUrl == null)) {
      return;
    }
    final result = await LoginStore.shared.setSelfInfo(
      userInfo: UserProfile(
        userID: credentials.userID,
        nickname: userName,
        avatarURL: avatarUrl,
      ),
    );
    _isProfileSynced = result.isSuccess;
    if (!result.isSuccess) {
      throw _toException(result);
    }
  }

  Future<void> _enterRoom(Future<void> Function() enter) async {
    if (_isEntering) {
      return;
    }
    _isEntering = true;
    try {
      await enter();
    } finally {
      _isEntering = false;
    }
  }

  void _checkRoomID(String roomID) {
    if (roomID.trim().isEmpty) {
      throw const RoomKitException(
        RoomErrorCode.illegalRoomId,
        'The room ID must not be empty.',
      );
    }
  }

  void _checkNoRoom() {
    if (_roomID.isNotEmpty) {
      throw const RoomKitException(
        RoomErrorCode.operationInProgress,
        'Another room session is still active. Call leave or end first.',
      );
    }
  }

  void _openRoom({
    required String roomID,
    required RoomKitContainer container,
    required bool microphoneOn,
    required bool cameraOn,
  }) {
    if (!container.context.mounted) {
      throw const RoomKitException(
        RoomErrorCode.failed,
        'The container context is no longer mounted.',
      );
    }
    final navigator = Navigator.of(container.context, rootNavigator: true);
    _roomID = roomID;
    _exitNotified = false;
    _startWatchingRoom(roomID);
    final route = MaterialPageRoute<void>(
      builder: (_) => _RoomKitPage(
        microphoneOn: microphoneOn,
        cameraOn: cameraOn,
        onExited: _onPageExited,
        onReady: _attachClose,
      ),
    );
    _roomRoute = route;
    unawaited(navigator.push(route).then((_) => _onPageClosed(route)));
  }

  void _attachClose(VoidCallback close) {
    _closePage = close;
    if (_exitNotified) {
      close();
    }
  }

  Future<void> _onPageClosed(Route<void> route) async {
    if (!identical(_roomRoute, route)) {
      return;
    }
    _roomRoute = null;
    _closePage = null;
    if (_exitNotified) {
      return;
    }
    try {
      await leave();
    } on RoomKitException {
      _notifyExit(RoomKitExitReason.roomLeave);
    }
  }

  void _onPageExited(RoomExitKind kind) {
    _notifyExit(
      kind == RoomExitKind.all
          ? RoomKitExitReason.roomDismiss
          : RoomKitExitReason.roomLeave,
    );
  }

  void _startWatchingRoom(String roomID) {
    final listener = RoomListener(
      onRoomEnded: (room) {
        if (room.roomID == _roomID) {
          _notifyExit(RoomKitExitReason.roomDismiss);
        }
      },
    );
    RoomStore.shared.addRoomListener(listener);
    _roomListener = listener;

    final store = RoomParticipantStore.create(roomID);
    final participantListener = RoomParticipantListener(
      onKickedFromRoom: (_, _) => _notifyExit(RoomKitExitReason.kickedOut),
    );
    store.addRoomParticipantListener(participantListener);
    _participantStore = store;
    _participantListener = participantListener;
  }

  void _stopWatchingRoom() {
    final listener = _roomListener;
    if (listener != null) {
      RoomStore.shared.removeRoomListener(listener);
      _roomListener = null;
    }
    final participantListener = _participantListener;
    if (participantListener != null) {
      _participantStore?.removeRoomParticipantListener(participantListener);
      _participantListener = null;
    }
    _participantStore = null;
  }

  void _notifyExit(RoomKitExitReason reason) {
    if (_exitNotified || _roomID.isEmpty) {
      return;
    }
    _exitNotified = true;
    final roomID = _roomID;
    final close = _closePage;
    _stopWatchingRoom();
    _roomID = '';
    _closePage = null;
    _roomRoute = null;
    close?.call();
    final payload = RoomKitExitedPayload(roomID: roomID, reason: reason);
    for (final callback in List.of(_exitCallbacks)) {
      callback(payload);
    }
  }

  Future<void> _destroy() async {
    theme.RoomKitTheme.listenable.removeListener(_syncUIConfig);
    locale.RoomKitLocale.listenable.removeListener(_syncUIConfig);
    _uiConfig.dispose();
    await _loginEvents?.cancel();
    _loginEvents = null;
    _stopWatchingRoom();
    if (_roomID.isNotEmpty) {
      _exitNotified = true;
      try {
        await exitRoom(RoomExitKind.self);
      } on Exception {
        // The room is already gone or the SDK rejected the call; nothing left to clean up.
      }
      _closePage?.call();
    }
    _exitNotified = false;
    _roomID = '';
    _roomRoute = null;
    _closePage = null;
    _exitCallbacks.clear();
    RoomKitConfig.clearShareChecks();
    _credentials = null;
    _shareLink = null;
    _isProfileSynced = false;
  }

  RoomKitException _toException(CompletionHandler result) {
    return RoomKitException(
      result.errorCode,
      result.errorMessage ??
          'RoomKit operation failed with code ${result.errorCode}.',
    );
  }
}

class _RoomKitPage extends StatefulWidget {
  const _RoomKitPage({
    required this.microphoneOn,
    required this.cameraOn,
    required this.onExited,
    required this.onReady,
  });

  final bool microphoneOn;
  final bool cameraOn;
  final ValueChanged<RoomExitKind> onExited;
  final ValueChanged<VoidCallback> onReady;

  @override
  State<_RoomKitPage> createState() => _RoomKitPageState();
}

class _RoomKitPageState extends State<_RoomKitPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onReady(_close);
      }
    });
  }

  void _close() {
    if (!mounted) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) {
      return;
    }
    final navigator = Navigator.of(context);
    navigator.popUntil((item) => item == route);
    if (route.isCurrent) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConferenceView(
      microphoneOn: widget.microphoneOn,
      cameraOn: widget.cameraOn,
      onExited: widget.onExited,
    );
  }
}
