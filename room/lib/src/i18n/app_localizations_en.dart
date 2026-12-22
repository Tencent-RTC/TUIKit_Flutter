// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get roomCommonConfirm => 'Confirm';

  @override
  String get roomCommonCancel => 'Cancel';

  @override
  String get roomCommonGotIt => 'Got it';

  @override
  String get roomCommonNotification => 'Notification';

  @override
  String get roomCommonClose => 'Close';

  @override
  String get roomCommonPleaseSelect => 'Please select';

  @override
  String get roomCommonCopy => 'Copy';

  @override
  String get roomCommonCopied => 'Copied';

  @override
  String get roomCommonFailureCopy => 'Copy failed';

  @override
  String get roomInfoHost => 'Host';

  @override
  String get roomInfoInvitation => 'Copy invitation';

  @override
  String roomInfoInvitationRoomId(String id) {
    return 'Room ID: $id';
  }

  @override
  String roomInfoInvitationPassword(String password) {
    return 'Password: $password';
  }

  @override
  String roomInfoInvitationLink(String link) {
    return 'Link: $link';
  }

  @override
  String roomInfoNameYou(String name) {
    return '$name (Me)';
  }

  @override
  String get networkGood => 'Good';

  @override
  String get networkFair => 'Fair';

  @override
  String get networkWeak => 'Weak';

  @override
  String get networkDisconnected => 'Disconnected';

  @override
  String get networkLatency => 'Latency';

  @override
  String get networkPacketLoss => 'Packet loss';

  @override
  String get roomChatTitle => 'Chat';

  @override
  String get roomChatInputPlaceholder => 'Say something...';

  @override
  String get roomChatRecall => 'Recall';

  @override
  String get roomChatDelete => 'Delete';

  @override
  String get roomChatRecallSuccess => 'Recalled';

  @override
  String get roomChatDeleteSuccess => 'Deleted';

  @override
  String get roomChatFailureSend => 'Failed to send';

  @override
  String roomChatRecalled(String name) {
    return '$name recalled a message';
  }

  @override
  String get roomChatYouRecalled => 'You recalled a message';

  @override
  String get roomChatReedit => 'Re-edit';

  @override
  String get roomChatEmpty => 'No messages yet';

  @override
  String get roomChatEmptyHint => 'Chat with participants here';

  @override
  String get roomChatUnmutedToast => 'You can send messages now';

  @override
  String get roomChatMutedPlaceholder => 'You have been muted';

  @override
  String get roomChatMutedAllPlaceholder => 'Everyone is muted';

  @override
  String get roomChatDownloadSuccess => 'Downloaded';

  @override
  String get roomChatRetry => 'Resend';

  @override
  String get roomChatDownload => 'Download';

  @override
  String get roomChatFileFallback => 'File';

  @override
  String get roomChatImageAlt => 'Image';

  @override
  String get roomChatEmoji => 'Emoji';

  @override
  String get roomChatFile => 'File';

  @override
  String get roomChatImage => 'Image';

  @override
  String get roomChatVideo => 'Video';

  @override
  String get roomChatResendConfirmMessage => 'Resend this message?';

  @override
  String get roomChatAttachment => 'Attachment';

  @override
  String get roomChatResent => 'Message resent';

  @override
  String get roomChatSending => 'Sending…';

  @override
  String get participantsSearchPlaceholder => 'Search';

  @override
  String get participantsPanel => 'Participants';

  @override
  String get participantsContactInvited => 'Invited';

  @override
  String get participantsContactEmpty => 'No data';

  @override
  String get participantsNameSeparator => ', ';

  @override
  String participantsCallStarted(String name) {
    return 'Calling $name';
  }

  @override
  String get participantsAudioDisable => 'Turn off microphone';

  @override
  String get participantsAudioAllow => 'Ask to turn on microphone';

  @override
  String participantsUnmuteRequested(String name) {
    return 'Asked $name to turn on the microphone';
  }

  @override
  String get participantsVideoAllow => 'Ask to turn on camera';

  @override
  String participantsCamRequested(String name) {
    return 'Asked $name to turn on the camera';
  }

  @override
  String get participantsRenamePlaceholder => 'Enter a user name';

  @override
  String get participantsConfirm => 'Confirm';

  @override
  String get participantsInvite => 'Invite';

  @override
  String get participantsOwner => 'Host';

  @override
  String get participantsAdmin => 'Admin';

  @override
  String get participantsMe => 'Me';

  @override
  String get participantsMuteAll => 'Mute All';

  @override
  String get participantsUnmuteAll => 'Unmute All';

  @override
  String get participantsCamOffAll => 'Disable Videos';

  @override
  String get participantsCamOnAll => 'Enable Videos';

  @override
  String get participantsMuteAllDone => 'Everyone is muted';

  @override
  String get participantsUnmuteAllDone => 'Mute all is turned off';

  @override
  String get participantsCamOffAllDone => 'Video is stopped for everyone';

  @override
  String get participantsCamOnAllDone => 'Stop all video is turned off';

  @override
  String get participantsChatMute => 'Mute chat';

  @override
  String get participantsChatUnmute => 'Unmute chat';

  @override
  String get participantsKick => 'Remove from room';

  @override
  String get participantsTransferOwner => 'Transfer host';

  @override
  String get participantsSetAdmin => 'Make admin';

  @override
  String get participantsRevokeAdmin => 'Remove admin';

  @override
  String get participantsRename => 'Rename';

  @override
  String get participantsTransferOwnerConfirm => 'Transfer';

  @override
  String get participantsJoined => 'In meeting';

  @override
  String get participantsCall => 'Call';

  @override
  String get participantsCalling => 'Calling';

  @override
  String get participantsCallAll => 'Call all';

  @override
  String get participantsShareEveryone => 'All members can share screen';

  @override
  String get participantsShareOwnerOnly => 'Only host/admins can share screen';

  @override
  String participantsMuteDone(String name) {
    return 'Turned off the microphone of $name';
  }

  @override
  String participantsCamStopDone(String name) {
    return 'Turned off the camera of $name';
  }

  @override
  String participantsSetAdminDone(String name) {
    return 'Made $name an admin';
  }

  @override
  String participantsRevokeAdminDone(String name) {
    return 'The administrator status of $name has been withdrawn';
  }

  @override
  String get participantsFailureAdminLimit =>
      'Couldn\'t set as admin. The admin limit has been reached.';

  @override
  String participantsChatMuted(String name) {
    return 'Muted the chat of $name';
  }

  @override
  String participantsChatUnmuted(String name) {
    return 'Unmuted the chat of $name';
  }

  @override
  String participantsShareRequested(String name) {
    return 'Asked $name to share the screen';
  }

  @override
  String participantsShareStopped(String name) {
    return 'Stopped the screen sharing of $name';
  }

  @override
  String participantsTransferOwnerMessage(String name) {
    return 'Transfer the host role to $name? You become a regular member afterwards.';
  }

  @override
  String participantsKickMessage(String name) {
    return 'Remove $name from the room?';
  }

  @override
  String participantsTransferOwnerDone(String name) {
    return 'Transferred the host role to $name';
  }

  @override
  String participantsKickDone(String name) {
    return 'Removed $name from the room';
  }

  @override
  String get participantsRenameDone => 'Name updated';

  @override
  String get participantsSharing => 'Sharing';

  @override
  String get participantsPending => 'Not joined';

  @override
  String get participantsCallAllTip => 'Call every member that has not joined';

  @override
  String get participantsNoAnswer => 'No answer / declined';

  @override
  String get participantsMuteAllChat => 'Mute all chat';

  @override
  String get participantsUnmuteAllChat => 'Unmute all chat';

  @override
  String get participantsAllChatMuted => 'Chat is muted for everyone';

  @override
  String get participantsAllChatUnmuted => 'Chat is unmuted for everyone';

  @override
  String get participantsShareOwnerOnlyDone =>
      'Only the host and admins can share the screen now';

  @override
  String get participantsShareEveryoneDone =>
      'Everyone can share the screen now';

  @override
  String get participantsSearchEmpty => 'No matching participants';

  @override
  String get participantsClearSearch => 'Clear search';

  @override
  String get participantsMicClosed => 'Microphone off';

  @override
  String get participantsMicOpened => 'Microphone on';

  @override
  String get participantsCamOpened => 'Camera on';

  @override
  String get participantsCamClosed => 'Camera off';

  @override
  String get participantsRenameDesc =>
      'Other participants will see this display name';

  @override
  String participantsJoinedCount(String count) {
    return 'In meeting ($count)';
  }

  @override
  String participantsNotJoinedCount(String count) {
    return 'Not joined ($count)';
  }

  @override
  String participantsSearchEmptyDesc(String query) {
    return 'No one matches “$query”';
  }

  @override
  String get participantsWaitingEmpty => 'No one is waiting to join';

  @override
  String get participantsEmpty => 'No members';

  @override
  String get participantsInviteNoContacts => 'Select contacts to invite';

  @override
  String participantsPanelCount(String count) {
    return 'Participants ($count)';
  }

  @override
  String get participantsMicOpen => 'Turn on microphone';

  @override
  String get participantsMicClose => 'Turn off microphone';

  @override
  String get participantsCamOpen => 'Turn on camera';

  @override
  String get participantsCamClose => 'Turn off camera';

  @override
  String get participantsVideoDisable => 'Turn off camera';

  @override
  String get participantsKickConfirm => 'Remove';

  @override
  String get roomMiniSharing => 'Sharing screen';

  @override
  String get roomMiniRestore => 'Back to meeting';

  @override
  String get roomMore => 'More';

  @override
  String get roomPip => 'Pop-out window';

  @override
  String get roomFullscreen => 'Full screen';

  @override
  String get roomChatPanel => 'Meeting chat';

  @override
  String get roomLeave => 'Leave meeting';

  @override
  String get roomEnd => 'End meeting';

  @override
  String get roomEndHint => 'Everyone will leave';

  @override
  String get roomLeaveHint => 'Only you will leave';

  @override
  String get roomEndedDone => 'Meeting ended';

  @override
  String get roomRoomEnded => 'The host has ended the meeting';

  @override
  String get roomLeft => 'Left the meeting';

  @override
  String get roomMeetingInProgress => 'Meeting in progress';

  @override
  String get roomPipOff => 'Floating window off';

  @override
  String get roomPipOn => 'Floating window on';

  @override
  String get roomRejoin => 'Rejoin';

  @override
  String get roomViewSharingScreen => 'Sharing screen';

  @override
  String get roomViewPrevPage => 'Previous page';

  @override
  String get roomViewNextPage => 'Next page';

  @override
  String get roomViewSharePaused => 'Paused';

  @override
  String get roomViewAutoplayCta => 'Click anywhere to continue';

  @override
  String get roomViewAutoplayDesc =>
      'The browser needs a click before it can play video.';

  @override
  String get roomViewAutoplayHint =>
      'After you click, all participant videos will resume.';

  @override
  String get roomViewAutoplayTitle => 'Click to continue playback';

  @override
  String get roomNotificationsBecomeOwner => 'You have become the host';

  @override
  String get roomNotificationsBecomeAdmin => 'You have become administrator';

  @override
  String get roomNotificationsAdminRevoked =>
      'Your administrator status has been revoked';

  @override
  String get roomNotificationsKickedByAdmin =>
      'You have been removed from the room by the host';

  @override
  String get roomNotificationsReplacedByAnotherDevice =>
      'Your account has been logged in on another device';

  @override
  String get roomNotificationsKickedByServer =>
      'You have been removed from the room by the server';

  @override
  String get roomNotificationsConnectionTimeout =>
      'Connection timed out. You have left the meeting.';

  @override
  String get roomNotificationsInvalidStatusOnReconnect =>
      'The room has been disbanded or you have been removed while offline';

  @override
  String get roomNotificationsRoomLimitExceeded =>
      'Room limit exceeded. Unable to join';

  @override
  String get roomNotificationsDefaultKickedOut =>
      'You have been removed from the room';

  @override
  String roomNotificationsMicrophoneClosed(String operatorName) {
    return 'Your microphone has been disabled by $operatorName';
  }

  @override
  String roomNotificationsCameraClosed(String operatorName) {
    return 'Your camera has been disabled by $operatorName';
  }

  @override
  String roomNotificationsScreenShareClosed(String operatorName) {
    return 'Your screen sharing has been stopped by $operatorName';
  }

  @override
  String get roomNotificationsMessageMuted =>
      'You have been disabled from text chatting';

  @override
  String get roomNotificationsMessageUnmuted =>
      'You have been allowed to text chat';

  @override
  String get roomNotificationsAllMicrophonesDisabled =>
      'Participants muted. Mic access disabled.';

  @override
  String get roomNotificationsAllMicrophonesEnabled =>
      'Participants can now unmute themselves.';

  @override
  String get roomNotificationsAllCamerasDisabled =>
      'Participants\' video off. Camera access disabled.';

  @override
  String get roomNotificationsAllCamerasEnabled =>
      'Participants can now start video.';

  @override
  String get roomNotificationsAllScreenSharesDisabled =>
      'Screen sharing disabled for participants.';

  @override
  String get roomNotificationsAllScreenSharesEnabled =>
      'Screen sharing enabled for participants.';

  @override
  String get roomNotificationsAllMessagesDisabled =>
      'Chat disabled for participants.';

  @override
  String get roomNotificationsAllMessagesEnabled =>
      'Chat enabled for participants.';

  @override
  String roomNotificationsMicrophoneInvitationReceived(String senderName) {
    return '$senderName is inviting you to unmute your microphone';
  }

  @override
  String roomNotificationsCameraInvitationReceived(String senderName) {
    return '$senderName is inviting you to enable your camera';
  }

  @override
  String roomNotificationsScreenShareInvitationReceived(String senderName) {
    return '$senderName is inviting you to enable your screen sharing';
  }

  @override
  String get roomNotificationsOpenMicrophone => 'Unmute';

  @override
  String get roomNotificationsOpenCamera => 'Open Camera';

  @override
  String get roomNotificationsOpenScreenShare => 'Open Screen Share';

  @override
  String get roomNotificationsKeepMute => 'Keep Mute';

  @override
  String get roomNotificationsKeepOff => 'Keep Off';

  @override
  String get roomNotificationsMicrophone => 'Microphone';

  @override
  String get roomNotificationsCamera => 'Camera';

  @override
  String get roomNotificationsScreenShare => 'Screen Share';

  @override
  String roomNotificationsDeviceRequestRejected(String deviceType) {
    return 'Your $deviceType request has been rejected';
  }

  @override
  String get roomErrorFailureDefault =>
      'Something went wrong. Please try again later.';

  @override
  String get roomErrorFailureInvalidParameter =>
      'Invalid request. Please try again later.';

  @override
  String get roomErrorFailureServer => 'Server error. Please try again later.';

  @override
  String get roomErrorFailureTooFrequent =>
      'Too many requests. Please try again later.';

  @override
  String get roomErrorFailureNotLoggedIn =>
      'You are not logged in. Please log in first.';

  @override
  String get roomErrorFailurePackage => 'This feature isn\'t available.';

  @override
  String get layoutGrid => 'Grid';

  @override
  String get layoutGalleryRight => 'Gallery on right';

  @override
  String get layoutGalleryTop => 'Gallery at top';

  @override
  String get layoutTitle => 'Layout';

  @override
  String get screenShareShare => 'Share';

  @override
  String get screenShareStop => 'Stop sharing';

  @override
  String get screenShareSafetyTitle => 'Security reminder';

  @override
  String get screenShareSafetyMessage =>
      'Sharing your screen can expose verification codes, passwords, and other private information. Watch out for scams.';

  @override
  String get screenShareContinue => 'Continue sharing';

  @override
  String get screenShareSharingPhone => 'Sharing your phone screen';

  @override
  String get screenShareLive => 'Live';

  @override
  String get screenShareSharingPhoneHint =>
      'Everything on your phone is being shared with the other participants.';

  @override
  String get screenShareStartTitle => 'Start sharing';

  @override
  String get screenShareStartMessage =>
      'Start sharing your screen? Other participants will see your screen.';

  @override
  String get screenShareStartConfirm => 'Start sharing';

  @override
  String get screenShareStopTitle => 'Stop sharing';

  @override
  String get screenShareStopMessage =>
      'Stop sharing? Other participants will no longer see your screen.';

  @override
  String get screenShareStopConfirm => 'Stop sharing';

  @override
  String get screenShareStarted => 'Screen sharing started';

  @override
  String get screenShareStopped => 'You stopped sharing';

  @override
  String get screenShareSharing => 'Screen is being shared';

  @override
  String get screenShareFailureRemoteSharing =>
      'Someone else is already sharing the screen';

  @override
  String get screenShareFailureOwnerAdminOnly =>
      'Only the host and admins can share the screen';

  @override
  String get screenShareFailureFailed =>
      'Couldn\'t share the screen. Please try again later.';

  @override
  String get screenShareFailureUnsupported =>
      'Couldn\'t share the screen. This version doesn\'t support it.';

  @override
  String get screenSharePickTitle => 'Select content to share';

  @override
  String get screenShareScreen1 => 'Screen 1';

  @override
  String get screenShareScreen2 => 'Screen 2';

  @override
  String get screenShareAll => 'All';

  @override
  String get screenShareTabWhiteboard => 'Whiteboard';

  @override
  String get screenShareScreen => 'Screen';

  @override
  String get screenSharePaused => 'Share paused';

  @override
  String get screenShareResumed => 'Share resumed';

  @override
  String get screenShareNew => 'New share';

  @override
  String get screenShareGoShare => 'Return to screen share';

  @override
  String get screenSharePauseShare => 'Pause share';

  @override
  String get screenShareResumeShare => 'Resume share';

  @override
  String get screenShareVideoWindowCollapse => 'Collapse';

  @override
  String get screenShareVideoWindowExpand => 'Expand';

  @override
  String get cloudRecordingRecordLabel => 'Record';

  @override
  String get cloudRecordingRecordingLabel => 'Recording';

  @override
  String get cloudRecordingStartTitle => 'Start cloud recording?';

  @override
  String get cloudRecordingStartContent =>
      'Once enabled, the room\'s audio/video and shared screen content will be recorded to the cloud, and all participants will be notified.';

  @override
  String get cloudRecordingStartConfirm => 'Start Recording';

  @override
  String get cloudRecordingNotifyTitle => 'Cloud recording in progress';

  @override
  String cloudRecordingNotifyContent(String name) {
    return '$name started cloud recording. Audio, video, and shared screen content in the room will be recorded. By staying in the room, you consent to being recorded.';
  }

  @override
  String get cloudRecordingNotifyConfirm => 'Got it';

  @override
  String get cloudRecordingNotifyCancel => 'Leave Room';

  @override
  String get cloudRecordingStopTitle => 'Stop cloud recording?';

  @override
  String get cloudRecordingStopContent =>
      'Once stopped, audio/video and shared screen content will no longer be recorded. All participants will be notified.';

  @override
  String get cloudRecordingStopConfirm => 'Stop recording';

  @override
  String get cloudRecordingFailureNotEnabled =>
      'Couldn\'t start recording. Recording isn\'t enabled.';

  @override
  String get cloudRecordingEndTitle => 'Cloud recording ended';

  @override
  String get cloudRecordingStartedToast =>
      'Recording started and saved to the cloud';

  @override
  String get cloudRecordingStoppedToast => 'Recording stopped';

  @override
  String get deviceMicrophone => 'Microphone';

  @override
  String get deviceSpeaker => 'Speaker';

  @override
  String get deviceMute => 'Mute speaker';

  @override
  String get deviceSpeakerTest => 'Speaker test';

  @override
  String get deviceSpeakerTestHint => 'Play a test sound';

  @override
  String get deviceCamera => 'Camera';

  @override
  String get deviceResolution => 'Resolution';

  @override
  String get deviceMirror => 'Mirror video';

  @override
  String get deviceCamOpen => 'Turn on camera';

  @override
  String get deviceCamClose => 'Turn off camera';

  @override
  String get deviceAllCamDisabled =>
      'Video is disabled for everyone, so the camera cannot be turned on';

  @override
  String get deviceMicOpen => 'Turn on microphone';

  @override
  String get deviceMicClose => 'Turn off microphone';

  @override
  String get deviceAllMicDisabled =>
      'Everyone is muted, so the microphone cannot be turned on';

  @override
  String get deviceFaultOpenSystemSettings => 'Open system settings';

  @override
  String get deviceFaultGotIt => 'Got it';

  @override
  String get deviceFaultOpenSettingsToast =>
      'Allow access in system settings, then return.';

  @override
  String get deviceFaultNameCam => 'camera';

  @override
  String get deviceFaultNameMic => 'microphone';

  @override
  String deviceFaultNoDeviceTitle(String device) {
    return 'No $device found';
  }

  @override
  String deviceFaultStartFailedTitle(String device) {
    return 'The $device failed to start';
  }

  @override
  String get deviceAINoiseReduction => 'AI noise reduction';

  @override
  String get deviceAINoiseReductionHint =>
      'Off by default. Turn it on to reduce background noise';

  @override
  String get deviceEarpiece => 'Earpiece';

  @override
  String get deviceFlipCamera => 'Flip camera';

  @override
  String get deviceCameraFront => 'Switched to the front camera';

  @override
  String get deviceCameraBack => 'Switched to the back camera';

  @override
  String get devicePermissionHint => 'The browser will ask for device access.';

  @override
  String get devicePermissionJoinWithAudio => 'Turn on audio when joining';

  @override
  String get devicePermissionJoinWithVideo => 'Turn on video when joining';

  @override
  String get devicePermissionNotNow => 'Not now';

  @override
  String get devicePermissionPrivacy =>
      'Audio and video are only used in this meeting and are not stored.';

  @override
  String get devicePermissionTitle => 'Authorize camera and microphone';

  @override
  String get devicePermissionUseCamMic => 'Use camera and microphone';

  @override
  String get devicePermissionUseCamera => 'Use camera';

  @override
  String get devicePermissionUseMic => 'Use microphone';

  @override
  String deviceFaultMobileSystemTitle(String device) {
    return 'Can\'t use the $device';
  }

  @override
  String deviceFaultMobileSystemBody(String device) {
    return 'Allow this app to access the $device in system settings, then come back';
  }

  @override
  String deviceFaultMobileBusyTitle(String device) {
    return 'The $device is in use';
  }

  @override
  String deviceFaultMobileBusyBody(String device) {
    return 'End the call or close the app using the $device, then try again';
  }

  @override
  String get deviceFaultMobileFailBody => 'Try again in a moment';

  @override
  String get deviceFaultMobileFailRestartBody =>
      'Restart the app and try again';

  @override
  String get deviceFaultRetry => 'Try again';

  @override
  String get deviceFaultNotNow => 'Not now';

  @override
  String deviceFaultEnabled(String device) {
    return 'The $device is on';
  }

  @override
  String deviceFaultInterrupted(String device) {
    return 'On a call. The $device is paused';
  }

  @override
  String deviceFaultInterruptedBlocked(String device) {
    return 'On a call. Can\'t turn on the $device';
  }

  @override
  String deviceFaultResumed(String device) {
    return 'The $device is back on';
  }

  @override
  String get deviceFaultPaused => 'Paused';

  @override
  String deviceFaultPreHint(String device) {
    return 'No access to the $device';
  }

  @override
  String deviceFaultPreHintNone(String device) {
    return 'No $device found';
  }

  @override
  String get deviceFaultPreHintAction => 'Allow';

  @override
  String get deviceFaultHostMutedAll => 'The host muted everyone';

  @override
  String get deviceFaultHostUnmutedAll => 'The host allowed everyone to unmute';

  @override
  String get deviceFaultHostCamOffAll =>
      'The host turned off video for everyone';

  @override
  String get deviceFaultHostCamOnAll =>
      'The host allowed everyone to start video';

  @override
  String get deviceFaultHostChatMutedAll =>
      'The host disabled chat for everyone';

  @override
  String get deviceFaultHostChatUnmutedAll =>
      'The host enabled chat for everyone';

  @override
  String get deviceFaultHostShareOwnerOnly =>
      'The host allowed only the host and admins to share the screen';

  @override
  String get deviceFaultHostShareEveryone =>
      'The host allowed everyone to share the screen';

  @override
  String deviceFaultOccupiedTitle(String device) {
    return 'Another app is using the $device';
  }

  @override
  String deviceFaultDesktopSystemBody(String device) {
    return 'Allow this app to access the $device in system settings, then come back';
  }

  @override
  String deviceFaultDesktopBusyBody(String device) {
    return 'Close the app using the $device, then try again';
  }

  @override
  String deviceFaultDesktopNoDeviceBody(String device) {
    return 'Check that the $device is connected. This closes once it\'s plugged in';
  }

  @override
  String get deviceFaultDesktopFailRestartBody =>
      'Restart the app and try again';

  @override
  String get deviceFaultDesktopScreenTitle => 'Cannot share the screen';

  @override
  String get deviceFaultDesktopScreenBody =>
      'Allow this app to record the screen in system settings, then restart the app';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsOpen => 'Open settings';

  @override
  String get settingsTabAudio => 'Audio';

  @override
  String get settingsTabVideo => 'Video';

  @override
  String get settingsTabVideoEffect => 'Background & beauty';

  @override
  String get settingsTabShare => 'Sharing';

  @override
  String get settingsTabGeneral => 'General';

  @override
  String get settingsAudioTitle => 'Audio settings';

  @override
  String get settingsVideoTitle => 'Video settings';

  @override
  String get settingsVideoEffectTitle => 'Background & beauty';

  @override
  String get settingsShareTitle => 'Sharing settings';

  @override
  String get settingsGeneralTitle => 'General';

  @override
  String get settingsAudioInput => 'Input';

  @override
  String get settingsAudioOutput => 'Output';

  @override
  String get settingsMicrophone => 'Microphone';

  @override
  String get settingsMicLevel => 'Input level';

  @override
  String get settingsSpeaker => 'Speaker';

  @override
  String get settingsSpeakerTest => 'Speaker test';

  @override
  String get settingsSpeakerTestStart => 'Test';

  @override
  String get settingsSpeakerTestStop => 'Stop';

  @override
  String get settingsCamera => 'Camera';

  @override
  String get settingsResolution => 'Resolution';

  @override
  String get settingsResolutionDesc => 'Resolution you send';

  @override
  String get settingsQuality1080P => 'Super Definition';

  @override
  String get settingsQuality720P => 'High Definition';

  @override
  String get settingsQuality540P => 'Standard Definition';

  @override
  String get settingsQuality360P => 'Low Definition';

  @override
  String get settingsMirror => 'Mirror my video';

  @override
  String get settingsMirrorDesc =>
      'When on, both you and everyone else see a mirrored image';

  @override
  String get settingsShareSystemAudio => 'Share computer audio';

  @override
  String get settingsShareSystemAudioDesc =>
      'Send the sound your computer plays along with the shared screen';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageZhCN => '简体中文';

  @override
  String get settingsLanguageEnUS => 'English';

  @override
  String get settingsCameraPreviewUnavailable => 'Camera preview unavailable';

  @override
  String get settingsThemeToLight => 'Switch to light theme';

  @override
  String get settingsThemeToDark => 'Switch to dark theme';

  @override
  String get virtualBackgroundTitle => 'Virtual background';

  @override
  String get virtualBackgroundClose => 'None';

  @override
  String get virtualBackgroundBlurred => 'Blur';

  @override
  String get virtualBackgroundCustom => 'Custom';

  @override
  String get beautyTitle => 'Beauty';

  @override
  String get beautySmooth => 'Smooth';

  @override
  String get beautyWhitening => 'Whitening';

  @override
  String get beautyRuddy => 'Rosy';

  @override
  String get beautyReset => 'Reset';

  @override
  String get roomEntryJoining => 'Joining the meeting';

  @override
  String get roomEntryFailureJoin => 'Unable to join the meeting';

  @override
  String get roomEntryPasswordTitle => 'Enter the meeting password';

  @override
  String get roomEntryJoin => 'Join';

  @override
  String get roomEntryFailureWrongPassword =>
      'Incorrect password. Please try again.';

  @override
  String get roomEntryFailureInvalidRoomId =>
      'Invalid meeting ID. Check it and try again.';

  @override
  String get roomEntryFailureRoomNotFound =>
      'The meeting does not exist or has ended.';

  @override
  String get roomEntryFailureRoomFull =>
      'The meeting is full. Please try again later.';

  @override
  String get roomEntryFailureIllegalRoomId =>
      'Invalid meeting ID format. Check it and try again.';

  @override
  String get roomEntryFailureIllegalRoomName =>
      'Invalid meeting name. Change it and try again.';

  @override
  String get roomEntryFailureRoomExists =>
      'This room already exists. Please create a new one.';

  @override
  String get roomEntryFailureSensitiveWord =>
      'The content contains sensitive words. Change it and try again.';

  @override
  String get preRoomPreviewRegion => 'Local preview';

  @override
  String get preRoomCameraOff => 'Camera is off';

  @override
  String get preRoomCreateTitle => 'New meeting';

  @override
  String get preRoomCreateSub => 'Start now';

  @override
  String get preRoomScheduleTitle => 'Schedule';

  @override
  String get preRoomScheduleSub => 'Add to calendar';

  @override
  String get preRoomScheduleUnsupported => 'This feature is not supported yet.';

  @override
  String get preRoomOrJoin => 'Or join';

  @override
  String get preRoomRoomIdLabel => 'Meeting number';

  @override
  String get preRoomRoomIdPlaceholder => 'Enter a meeting number';

  @override
  String get preRoomJoin => 'Join the meeting';

  @override
  String get preRoomQuickMeeting => 'Quick meeting';

  @override
  String get preRoomEditMeetingInfo => 'Edit meeting';

  @override
  String get preRoomEditMeeting => 'Edit meeting';

  @override
  String get preRoomEditMeetingSuccess => 'Meeting updated';

  @override
  String get preRoomSaveMeeting => 'Save';

  @override
  String get preRoomCancelMeeting => 'Cancel meeting';

  @override
  String get preRoomAgenda => 'Schedule';

  @override
  String get preRoomMeetingName => 'Meeting name';

  @override
  String get preRoomEnableSpeaker => 'Turn on speaker';

  @override
  String get preRoomEnableVideo => 'Turn on video';

  @override
  String preRoomQuickMeetingName(String name) {
    return '$name\'s quick meeting';
  }

  @override
  String get preRoomBack => 'Back';

  @override
  String get preRoomCopyInvite => 'Copy invite';

  @override
  String get preRoomInviteCopied => 'Invitation copied';

  @override
  String get preRoomLabelSep => ': ';

  @override
  String get preRoomEntryPassword => 'Join password';

  @override
  String get preRoomAddMember => 'Add';

  @override
  String get preRoomJoinSub => 'Enter meeting ID';

  @override
  String get preRoomLogout => 'Log out';

  @override
  String get preRoomDeviceCheck => 'Device check';

  @override
  String get preRoomLoggedIn => 'Logged in';

  @override
  String get preRoomLoggedOut => 'Logged out';

  @override
  String get preRoomLogin => 'Log in';

  @override
  String get preRoomLoginSignUp => 'Log in / Sign up';

  @override
  String get preRoomLogoutConfirm =>
      'Are you sure you want to log out of the current account?';

  @override
  String get preRoomMyMeeting => 'My meeting';

  @override
  String get preRoomRecentMeetings => 'Recent meetings';

  @override
  String get preRoomEmptyRoomId => 'Enter a valid meeting number';

  @override
  String get calendarTitle => 'This week';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarTomorrow => 'Tomorrow';

  @override
  String get calendarSun => 'Sun';

  @override
  String get calendarMon => 'Mon';

  @override
  String get calendarTue => 'Tue';

  @override
  String get calendarWed => 'Wed';

  @override
  String get calendarThu => 'Thu';

  @override
  String get calendarFri => 'Fri';

  @override
  String get calendarSat => 'Sat';

  @override
  String calendarDateWk(String m, String d, String wk) {
    return '$m/$d $wk';
  }

  @override
  String get calendarOwner => 'Host';

  @override
  String get calendarJoin => 'Join';

  @override
  String get calendarEnter => 'Enter';

  @override
  String get calendarStatusLive => 'Live';

  @override
  String get calendarStatusUpcoming => 'To join';

  @override
  String get calendarEmptyDay => 'No meetings on this day';

  @override
  String get calendarLoading => 'Loading…';

  @override
  String get calendarStatusSoon => 'Upcoming';

  @override
  String get calendarEmptyRecent => 'No upcoming meetings';

  @override
  String get calendarMore => 'More';

  @override
  String get calendarShare => 'Share';

  @override
  String calendarDateFull(String y, String m, String d) {
    String _temp0 = intl.Intl.selectLogic(m, {
      '1': 'Jan',
      '2': 'Feb',
      '3': 'Mar',
      '4': 'Apr',
      '5': 'May',
      '6': 'Jun',
      '7': 'Jul',
      '8': 'Aug',
      '9': 'Sep',
      '10': 'Oct',
      '11': 'Nov',
      '12': 'Dec',
      'other': '$m',
    });
    return '$_temp0 $d, $y';
  }

  @override
  String get calendarLoginToView => 'Sign in to view';

  @override
  String calendarMonthFull(String y, String m) {
    String _temp0 = intl.Intl.selectLogic(m, {
      '1': 'January',
      '2': 'February',
      '3': 'March',
      '4': 'April',
      '5': 'May',
      '6': 'June',
      '7': 'July',
      '8': 'August',
      '9': 'September',
      '10': 'October',
      '11': 'November',
      '12': 'December',
      'other': '$m',
    });
    return '$_temp0 $y';
  }

  @override
  String get scheduleTitle => 'Schedule meeting';

  @override
  String get scheduleEditTitle => 'Edit room';

  @override
  String get scheduleTopic => 'Topic';

  @override
  String get scheduleTopicPlaceholder => 'Give the meeting a name…';

  @override
  String scheduleDefaultTopic(String name) {
    return '$name\'s temporary room';
  }

  @override
  String get scheduleStart => 'Start';

  @override
  String get scheduleStartTime => 'Start time';

  @override
  String get scheduleHourUnit => '';

  @override
  String get scheduleMinuteUnit => '';

  @override
  String get scheduleDuration => 'Duration';

  @override
  String scheduleDurationMinutes(String count) {
    return '$count min';
  }

  @override
  String scheduleDurationHour(String count) {
    return '$count hour';
  }

  @override
  String scheduleDurationHours(String count) {
    return '$count hours';
  }

  @override
  String get scheduleTimezone => 'Time zone';

  @override
  String get scheduleRemind => 'Reminder';

  @override
  String get scheduleRemindAtStart => 'When the meeting starts';

  @override
  String scheduleRemindBefore(String count) {
    return 'Minutes before start: $count';
  }

  @override
  String get scheduleParticipants => 'Participants';

  @override
  String scheduleMembersCount(String count) {
    return '$count people';
  }

  @override
  String scheduleMembersMore(String count) {
    return '$count people';
  }

  @override
  String scheduleParticipantsTitle(String count) {
    return 'Participants ($count)';
  }

  @override
  String get scheduleParticipantsPlaceholder => 'Enter a member name';

  @override
  String get schedulePickContacts => 'Choose contacts';

  @override
  String get scheduleClearInput => 'Clear';

  @override
  String get scheduleAttendeeSearch => 'Searching…';

  @override
  String get scheduleAttendeeEmpty => 'No matching contacts';

  @override
  String scheduleAttendeeCount(String count) {
    return '$count';
  }

  @override
  String get scheduleSecurity => 'Security';

  @override
  String get scheduleMembers => 'Member management';

  @override
  String get scheduleRoomPassword => 'Room password';

  @override
  String get schedulePasswordHint => 'Enter a 6-digit password';

  @override
  String get scheduleShowPassword => 'Show or hide password';

  @override
  String get schedulePassword => 'Meeting password';

  @override
  String get scheduleOptionMuteAll => 'Mute all';

  @override
  String get scheduleMuteVideo => 'Stop all video';

  @override
  String get scheduleCancel => 'Cancel';

  @override
  String get scheduleConfirm => 'Schedule';

  @override
  String get scheduleSave => 'Save';

  @override
  String get scheduleCalSun => 'Su';

  @override
  String get scheduleCalMon => 'Mo';

  @override
  String get scheduleCalTue => 'Tu';

  @override
  String get scheduleCalWed => 'We';

  @override
  String get scheduleCalThu => 'Th';

  @override
  String get scheduleCalFri => 'Fr';

  @override
  String get scheduleCalSat => 'Sa';

  @override
  String scheduleShareTitleInvite(String name) {
    return '$name invites you to a meeting';
  }

  @override
  String get scheduleShareTitleSuccess => 'Scheduled';

  @override
  String get scheduleShareTitleDetail => 'Meeting details';

  @override
  String get scheduleShareRoomName => 'Room name';

  @override
  String get scheduleShareRoomId => 'Room ID';

  @override
  String get scheduleShareAttendees => 'Participants';

  @override
  String get scheduleShareCopyAll => 'Copy invitation';

  @override
  String get scheduleCopyRoomId => 'Copy room ID';

  @override
  String get scheduleCopyPassword => 'Copy password';

  @override
  String get scheduleCopyLink => 'Copy link';

  @override
  String get scheduleViewDetail => 'View details';

  @override
  String get scheduleEditRoom => 'Edit room';

  @override
  String get scheduleCancelRoom => 'Cancel room';

  @override
  String get scheduleCancelRoomDesc =>
      'This reservation will be removed from the calendar, and participants will no longer be able to join.';

  @override
  String get scheduleCancelThink => 'Keep it';

  @override
  String get scheduleCancelConfirm => 'Cancel room';

  @override
  String get scheduleCancelled => 'Cancel room successfully';

  @override
  String get scheduleMeetingCancelled => 'Meeting cancelled successfully';

  @override
  String get scheduleUpdated => 'Room updated successfully';

  @override
  String get scheduleNameSep => ', ';

  @override
  String get scheduleTZUTCMinus1200 => 'UTC-12:00 (Baker Island)';

  @override
  String get scheduleTZUTCMinus1100 => 'UTC-11:00 (Samoa)';

  @override
  String get scheduleTZUTCMinus1000 => 'UTC-10:00 (Hawaii)';

  @override
  String get scheduleTZUTCMinus0900 => 'UTC-09:00 (Alaska)';

  @override
  String get scheduleTZUTCMinus0800 => 'UTC-08:00 (Los Angeles)';

  @override
  String get scheduleTZUTCMinus0700 => 'UTC-07:00 (Denver)';

  @override
  String get scheduleTZUTCMinus0600 => 'UTC-06:00 (Chicago)';

  @override
  String get scheduleTZUTCMinus0500 => 'UTC-05:00 (New York)';

  @override
  String get scheduleTZUTCMinus0400 => 'UTC-04:00 (Halifax)';

  @override
  String get scheduleTZUTCMinus0300 => 'UTC-03:00 (Buenos Aires)';

  @override
  String get scheduleTZUTCMinus0200 => 'UTC-02:00 (Mid-Atlantic)';

  @override
  String get scheduleTZUTCMinus0100 => 'UTC-01:00 (Azores)';

  @override
  String get scheduleTZUTCPlus0000 => 'UTC+00:00 (London)';

  @override
  String get scheduleTZUTCPlus0100 => 'UTC+01:00 (Berlin)';

  @override
  String get scheduleTZUTCPlus0200 => 'UTC+02:00 (Cairo)';

  @override
  String get scheduleTZUTCPlus0300 => 'UTC+03:00 (Moscow)';

  @override
  String get scheduleTZUTCPlus0400 => 'UTC+04:00 (Dubai)';

  @override
  String get scheduleTZUTCPlus0500 => 'UTC+05:00 (Karachi)';

  @override
  String get scheduleTZUTCPlus0530 => 'UTC+05:30 (Mumbai)';

  @override
  String get scheduleTZUTCPlus0600 => 'UTC+06:00 (Dhaka)';

  @override
  String get scheduleTZUTCPlus0700 => 'UTC+07:00 (Bangkok)';

  @override
  String get scheduleTZUTCPlus0800 => 'UTC+08:00 (Beijing)';

  @override
  String get scheduleTZUTCPlus0900 => 'UTC+09:00 (Tokyo)';

  @override
  String get scheduleTZUTCPlus1000 => 'UTC+10:00 (Sydney)';

  @override
  String get scheduleTZUTCPlus1100 => 'UTC+11:00 (Solomon Islands)';

  @override
  String get scheduleTZUTCPlus1200 => 'UTC+12:00 (Auckland)';

  @override
  String scheduleErrorTopic(String min, String max) {
    return 'The topic must be $min–$max characters.';
  }

  @override
  String scheduleErrorPassword(String length) {
    return 'The password must be $length digits.';
  }

  @override
  String get scheduleShareTitleInvitePlain => 'You are invited to a meeting';

  @override
  String get scheduleErrorStartTime => 'The start time must be later than now.';

  @override
  String get whiteboardAnnotation => 'Annotate';

  @override
  String get whiteboardCollapse => 'Collapse';

  @override
  String get whiteboardOpen => 'Whiteboard';

  @override
  String get whiteboardClose => 'Close whiteboard';

  @override
  String get whiteboardCloseScreenShareFirst => 'Stop screen sharing first';

  @override
  String get whiteboardToolSelect => 'Select';

  @override
  String get whiteboardToolPen => 'Pen';

  @override
  String get whiteboardToolLaser => 'Laser';

  @override
  String get whiteboardToolShape => 'Shape';

  @override
  String get whiteboardToolArrow => 'Arrow';

  @override
  String get whiteboardToolEraser => 'Eraser';

  @override
  String get whiteboardToolText => 'Text';

  @override
  String get whiteboardShapeRect => 'Rectangle';

  @override
  String get whiteboardShapeEllipse => 'Ellipse';

  @override
  String get whiteboardShapeLine => 'Line';

  @override
  String get whiteboardShapeTriangle => 'Triangle';

  @override
  String get whiteboardUndo => 'Undo';

  @override
  String get whiteboardRedo => 'Redo';

  @override
  String get whiteboardClear => 'Clear';

  @override
  String get whiteboardClearAllConfirmTitle => 'Clear all annotations?';

  @override
  String get whiteboardClearAllConfirmContent =>
      'Annotations from all participants will be permanently removed. Continue?';

  @override
  String get whiteboardCloseConfirmTitle => 'End whiteboard?';

  @override
  String get whiteboardCloseConfirmContent =>
      'The whiteboard content cannot be recovered after it ends. Continue?';

  @override
  String get whiteboardSave => 'Save';

  @override
  String get whiteboardOpened => 'Whiteboard opened';

  @override
  String get whiteboardPenSettings => 'Pen settings';

  @override
  String get whiteboardStrokeWidth => 'Stroke';

  @override
  String get whiteboardLineType => 'Line type';

  @override
  String get whiteboardColor => 'Color';

  @override
  String get whiteboardObjectEraser => 'Object eraser';

  @override
  String get whiteboardPixelEraser => 'Pixel eraser';

  @override
  String get whiteboardSolid => 'Solid';

  @override
  String get whiteboardDashed => 'Dashed';

  @override
  String get whiteboardEnterText => 'Enter text';

  @override
  String get userPickerPeopleUnit => 'people';

  @override
  String get userPickerTitle => 'Select contacts';

  @override
  String get userPickerInvite => 'Invite';

  @override
  String userPickerInviteCount(String count) {
    return 'Invite ($count)';
  }

  @override
  String userPickerSelectedCount(String count) {
    return '$count selected';
  }

  @override
  String get userPickerClear => 'Clear';

  @override
  String get userPickerRemove => 'Remove';

  @override
  String get userPickerBack => 'Back';

  @override
  String get userPickerPickedEmpty => 'Select contacts on the left';

  @override
  String get invitationRoomName => 'Meeting topic';

  @override
  String get invitationTime => 'Time';

  @override
  String get invitationRoomId => 'Meeting ID';

  @override
  String get invitationLink => 'Link';

  @override
  String get captionLanguageAuto => 'Auto-detect (Chinese/English)';

  @override
  String get captionLanguageZhHans => '简体中文(Chinese)';

  @override
  String get captionLanguageEn => 'English(English)';

  @override
  String get captionLanguageYue => '粵語(Cantonese)';

  @override
  String get captionLanguageVi => 'Tiếng Việt(Vietnamese)';

  @override
  String get captionLanguageJa => '日本語(Japanese)';

  @override
  String get captionLanguageKo => '한국어(Korean)';

  @override
  String get captionLanguageId => 'Bahasa Indonesia(Indonesian)';

  @override
  String get captionLanguageTh => 'ภาษาไทย(Thai)';

  @override
  String get captionLanguagePt => 'Português(Portuguese)';

  @override
  String get captionLanguageTr => 'Türkçe(Turkish)';

  @override
  String get captionLanguageAr => 'العربية(Arabic)';

  @override
  String get captionLanguageEs => 'Español(Spanish)';

  @override
  String get captionLanguageHi => 'हिन्दी(Hindi)';

  @override
  String get captionLanguageFr => 'Français(French)';

  @override
  String get captionLanguageMs => 'Bahasa Melayu(Malay)';

  @override
  String get captionLanguageFil => 'Filipino(Filipino)';

  @override
  String get captionLanguageDe => 'Deutsch(German)';

  @override
  String get captionLanguageIt => 'Italiano(Italian)';

  @override
  String get captionLanguageRu => 'Русский(Russian)';

  @override
  String get captionGroupTranscription => 'Transcription';

  @override
  String get captionGroupTranslation => 'Translation';

  @override
  String get captionGroupCaption => 'Captions';

  @override
  String get captionClose => 'Hide live captions';

  @override
  String get captionDragHint => 'Hold to drag. Double-click to reset.';

  @override
  String get captionFontLarge => 'L';

  @override
  String get captionFontMedium => 'M';

  @override
  String get captionFontSize => 'Font size';

  @override
  String get captionFontSmall => 'S';

  @override
  String get captionSettings => 'Caption and translation settings';

  @override
  String get captionShowBilingual => 'Show bilingual captions';

  @override
  String get captionShowFloating => 'Show live captions';

  @override
  String get captionSourceLanguage => 'Source language';

  @override
  String get captionTargetLanguage => 'Target language';

  @override
  String get captionTitle => 'Captions';

  @override
  String get captionLive => 'Live captions';

  @override
  String get captionLiveDesc => 'Only affects your view';

  @override
  String get loginAgreementPrefix => 'I have read and agree to the';

  @override
  String get loginAgreementRequired =>
      'Please check the Privacy Policy and User Agreement';

  @override
  String get loginAnd => 'and';

  @override
  String get loginBrandLine => 'Start a meeting, or join one';

  @override
  String get loginFailed => 'Unable to log in. Please try again.';

  @override
  String get loginExpiredDescription =>
      'Your login has expired. Please log in again to keep your account secure.';

  @override
  String get loginExpiredTitle => 'Login expired';

  @override
  String get loginKickedOfflineDescription =>
      'Your account was just used to log in on another device, so this device has been signed out. If this wasn\'t you, please review your account security.';

  @override
  String get loginKickedOfflineTitle => 'Signed out';

  @override
  String get loginLead => 'Continue with a phone number or UserID';

  @override
  String get loginCodePlaceholder => 'Please enter verification code';

  @override
  String get loginPhoneNumber => 'Phone number';

  @override
  String get loginPhoneNumberPlaceholder => 'Please enter phone number';

  @override
  String get loginPhoneVerification => 'Phone verification';

  @override
  String get loginPrivacyPolicy => 'Privacy Policy';

  @override
  String get loginSendCode => 'Send code';

  @override
  String get loginTermsOfService => 'Terms of Use';

  @override
  String get loginUserIdInvalid =>
      'UserID may contain only letters, numbers, underscores, and hyphens, and must not exceed 32 bytes';

  @override
  String get loginUserIdLead => 'Continue with UserID';

  @override
  String get loginUserIdPlaceholder => 'Please enter UserID';

  @override
  String get loginVerificationCode => 'Verification code';

  @override
  String get roomInviteAcceptJoin => 'Accept and join';

  @override
  String get roomInviteDecline => 'Not now';

  @override
  String get roomInviteInvitesYou => 'invites you to join the meeting';

  @override
  String get roomInviteTimedOut => 'Invite timed out';

  @override
  String get transcriptionClose => 'Hide transcript';

  @override
  String transcriptionCopiedAll(String count) {
    return 'Copied $count transcript entries';
  }

  @override
  String transcriptionCopiedResults(String count) {
    return 'Copied $count search results';
  }

  @override
  String get transcriptionCopyAll => 'Copy the full transcript';

  @override
  String get transcriptionCopyResults => 'Copy search results';

  @override
  String get transcriptionEmptyHint => 'Speech will appear here as people talk';

  @override
  String get transcriptionNoMatch => 'No matching transcript';

  @override
  String get transcriptionOff => 'Transcription is off for this room';

  @override
  String get transcriptionOnForRoom => 'Transcription is on for this room';

  @override
  String get transcriptionOpen => 'Show transcript';

  @override
  String get transcriptionSearch => 'Search';

  @override
  String get transcriptionSearchPlaceholder => 'Search transcript';

  @override
  String get transcriptionStart => 'Start transcription';

  @override
  String get transcriptionStartConfirm => 'Start';

  @override
  String get transcriptionStartContent =>
      'This applies to the whole room. Speech will be transcribed, and all participants can view live captions and the transcript.';

  @override
  String get transcriptionStartShowMine => 'Also show captions for me';

  @override
  String get transcriptionStartTitle => 'Start transcription?';

  @override
  String get transcriptionStop => 'Stop transcription';

  @override
  String get transcriptionStopConfirm => 'Stop';

  @override
  String get transcriptionStopContent =>
      'This applies to the whole room. Live captions will stop for all participants and the transcript will no longer update. Existing transcript stays available.';

  @override
  String get transcriptionStopTitle => 'Stop transcription?';

  @override
  String get transcriptionWaitHost =>
      'Available after the host starts transcription';

  @override
  String get transcriptionTitle => 'Transcript';

  @override
  String get transcriptionRoomTitle => 'Room transcription';

  @override
  String get transcriptionRoomDesc => 'Applies to everyone in the room';

  @override
  String get transcriptionViewDesc => 'See the full transcript';

  @override
  String get micSettings => 'Mic settings';

  @override
  String get cameraSettings => 'Camera settings';

  @override
  String get switchLanguage => 'Switch language';

  @override
  String get appTitle => 'RoomKit';

  @override
  String get notAvailableYet => 'Not available yet';

  @override
  String get roomChatImagePreview => 'Image preview';

  @override
  String get roomChatMediaUnavailable => 'Media is not ready yet';

  @override
  String get roomChatUnsupported => 'This message type can\'t be viewed yet';

  @override
  String get roomChatMutedSendFailed =>
      'You have been muted and cannot send messages';

  @override
  String get roomChatSensitiveWord => 'The message contains sensitive words';

  @override
  String get roomChatNotInGroup => 'You are no longer in the meeting chat';

  @override
  String get roomChatVideoSizeExceeded => 'The video is too large to send';
}
