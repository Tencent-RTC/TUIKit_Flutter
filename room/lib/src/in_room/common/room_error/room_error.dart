import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

abstract final class RoomErrorCode {
  static const failed = -1;
  static const tooFrequent = -2;
  static const invalidParameter = -1001;
  static const notLoggedIn = -1002;
  static const cameraStartFailed = -1301;
  static const cameraNotAuthorized = -1314;
  static const cameraSetParamFailed = -1315;
  static const cameraOccupied = -1316;
  static const microphoneStartFailed = -1302;
  static const microphoneNotAuthorized = -1317;
  static const microphoneOccupied = -1319;
  static const microphoneStopFailed = -1320;
  static const screenShareNotAuthorized = -1108;
  static const screenShareStartFailed = -1109;
  static const audioCaptureInterrupted = -1110;
  static const illegalRoomId = -2105;
  static const illegalRoomName = -2107;
  static const allMicrophoneDisabled = -2361;
  static const allCameraDisabled = -2371;
  static const allScreenShareDisabled = -2373;
  static const chatVideoSizeExceeded = 2351;
  static const chatNotInGroup = 10007;
  static const chatSenderMuted = 10017;
  static const chatSensitiveWord = 80001;
  static const serverError = 100001;
  static const invalidRequest = 100002;
  static const roomIdOccupied = 100003;
  static const roomNotFound = 100004;
  static const noPermission = 100006;
  static const packageRequired = 100007;
  static const roomFull = 100008;
  static const roomIdOccupiedByIM = 100011;
  static const requestRateLimited = 100012;
  static const messageDisabled = 100017;
  static const passwordRequired = 100018;
  static const wrongPassword = 100019;
  static const adminLimitReached = 100020;
  static const roomNameSensitiveWord = 100026;
  static const operationInProgress = 100100;
  static const recordingNotEnabled = 101072;
  static const screenShareExtensionMissing = 12061;
}

abstract final class RoomError {
  static String? messageOf(AppLocalizations l10n, int errorCode) {
    return switch (errorCode) {
      RoomErrorCode.failed ||
      RoomErrorCode.invalidRequest => l10n.roomErrorFailureDefault,
      RoomErrorCode.tooFrequent ||
      RoomErrorCode.requestRateLimited => l10n.roomErrorFailureTooFrequent,
      RoomErrorCode.invalidParameter => l10n.roomErrorFailureInvalidParameter,
      RoomErrorCode.notLoggedIn => l10n.roomErrorFailureNotLoggedIn,
      RoomErrorCode.serverError => l10n.roomErrorFailureServer,
      RoomErrorCode.packageRequired => l10n.roomErrorFailurePackage,
      RoomErrorCode.cameraNotAuthorized => l10n.deviceFaultDesktopSystemBody(
        l10n.deviceFaultNameCam,
      ),
      RoomErrorCode.microphoneNotAuthorized =>
        l10n.deviceFaultDesktopSystemBody(l10n.deviceFaultNameMic),
      RoomErrorCode.screenShareNotAuthorized =>
        l10n.deviceFaultDesktopScreenBody,
      RoomErrorCode.screenShareStartFailed => l10n.screenShareFailureFailed,
      RoomErrorCode.illegalRoomId => l10n.roomEntryFailureIllegalRoomId,
      RoomErrorCode.illegalRoomName => l10n.roomEntryFailureIllegalRoomName,
      RoomErrorCode.allMicrophoneDisabled => l10n.deviceAllMicDisabled,
      RoomErrorCode.allCameraDisabled => l10n.deviceAllCamDisabled,
      RoomErrorCode.allScreenShareDisabled =>
        l10n.screenShareFailureOwnerAdminOnly,
      RoomErrorCode.messageDisabled => l10n.roomChatMutedPlaceholder,
      RoomErrorCode.roomIdOccupied ||
      RoomErrorCode.roomIdOccupiedByIM => l10n.roomEntryFailureRoomExists,
      RoomErrorCode.adminLimitReached => l10n.participantsFailureAdminLimit,
      RoomErrorCode.roomNameSensitiveWord => l10n.roomEntryFailureSensitiveWord,
      RoomErrorCode.recordingNotEnabled => l10n.cloudRecordingFailureNotEnabled,
      RoomErrorCode.screenShareExtensionMissing =>
        l10n.screenShareFailureUnsupported,
      _ => null,
    };
  }

  static String chatSendMessageOf(AppLocalizations l10n, int errorCode) {
    return switch (errorCode) {
      RoomErrorCode.chatSenderMuted => l10n.roomChatMutedSendFailed,
      RoomErrorCode.chatSensitiveWord => l10n.roomChatSensitiveWord,
      RoomErrorCode.chatNotInGroup => l10n.roomChatNotInGroup,
      RoomErrorCode.chatVideoSizeExceeded => l10n.roomChatVideoSizeExceeded,
      _ => l10n.roomChatFailureSend,
    };
  }

  static void showToast(BuildContext context, CompletionHandler result) {
    final message = messageOf(AppLocalizations.of(context), result.errorCode);
    if (message != null) {
      RoomKitToast.show(
        context,
        message: message,
        type: RoomKitToastType.error,
      );
    }
  }
}
