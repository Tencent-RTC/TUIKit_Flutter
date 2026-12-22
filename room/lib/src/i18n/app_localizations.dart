import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'i18n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @roomCommonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get roomCommonConfirm;

  /// No description provided for @roomCommonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get roomCommonCancel;

  /// No description provided for @roomCommonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get roomCommonGotIt;

  /// No description provided for @roomCommonNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get roomCommonNotification;

  /// No description provided for @roomCommonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get roomCommonClose;

  /// No description provided for @roomCommonPleaseSelect.
  ///
  /// In en, this message translates to:
  /// **'Please select'**
  String get roomCommonPleaseSelect;

  /// No description provided for @roomCommonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get roomCommonCopy;

  /// No description provided for @roomCommonCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get roomCommonCopied;

  /// No description provided for @roomCommonFailureCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy failed'**
  String get roomCommonFailureCopy;

  /// No description provided for @roomInfoHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get roomInfoHost;

  /// No description provided for @roomInfoInvitation.
  ///
  /// In en, this message translates to:
  /// **'Copy invitation'**
  String get roomInfoInvitation;

  /// No description provided for @roomInfoInvitationRoomId.
  ///
  /// In en, this message translates to:
  /// **'Room ID: {id}'**
  String roomInfoInvitationRoomId(String id);

  /// No description provided for @roomInfoInvitationPassword.
  ///
  /// In en, this message translates to:
  /// **'Password: {password}'**
  String roomInfoInvitationPassword(String password);

  /// No description provided for @roomInfoInvitationLink.
  ///
  /// In en, this message translates to:
  /// **'Link: {link}'**
  String roomInfoInvitationLink(String link);

  /// No description provided for @roomInfoNameYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (Me)'**
  String roomInfoNameYou(String name);

  /// No description provided for @networkGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get networkGood;

  /// No description provided for @networkFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get networkFair;

  /// No description provided for @networkWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get networkWeak;

  /// No description provided for @networkDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get networkDisconnected;

  /// No description provided for @networkLatency.
  ///
  /// In en, this message translates to:
  /// **'Latency'**
  String get networkLatency;

  /// No description provided for @networkPacketLoss.
  ///
  /// In en, this message translates to:
  /// **'Packet loss'**
  String get networkPacketLoss;

  /// No description provided for @roomChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get roomChatTitle;

  /// No description provided for @roomChatInputPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Say something...'**
  String get roomChatInputPlaceholder;

  /// No description provided for @roomChatRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get roomChatRecall;

  /// No description provided for @roomChatDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get roomChatDelete;

  /// No description provided for @roomChatRecallSuccess.
  ///
  /// In en, this message translates to:
  /// **'Recalled'**
  String get roomChatRecallSuccess;

  /// No description provided for @roomChatDeleteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get roomChatDeleteSuccess;

  /// No description provided for @roomChatFailureSend.
  ///
  /// In en, this message translates to:
  /// **'Failed to send'**
  String get roomChatFailureSend;

  /// No description provided for @roomChatRecalled.
  ///
  /// In en, this message translates to:
  /// **'{name} recalled a message'**
  String roomChatRecalled(String name);

  /// No description provided for @roomChatYouRecalled.
  ///
  /// In en, this message translates to:
  /// **'You recalled a message'**
  String get roomChatYouRecalled;

  /// No description provided for @roomChatReedit.
  ///
  /// In en, this message translates to:
  /// **'Re-edit'**
  String get roomChatReedit;

  /// No description provided for @roomChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get roomChatEmpty;

  /// No description provided for @roomChatEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Chat with participants here'**
  String get roomChatEmptyHint;

  /// No description provided for @roomChatUnmutedToast.
  ///
  /// In en, this message translates to:
  /// **'You can send messages now'**
  String get roomChatUnmutedToast;

  /// No description provided for @roomChatMutedPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'You have been muted'**
  String get roomChatMutedPlaceholder;

  /// No description provided for @roomChatMutedAllPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Everyone is muted'**
  String get roomChatMutedAllPlaceholder;

  /// No description provided for @roomChatDownloadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get roomChatDownloadSuccess;

  /// No description provided for @roomChatRetry.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get roomChatRetry;

  /// No description provided for @roomChatDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get roomChatDownload;

  /// No description provided for @roomChatFileFallback.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get roomChatFileFallback;

  /// No description provided for @roomChatImageAlt.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get roomChatImageAlt;

  /// No description provided for @roomChatEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get roomChatEmoji;

  /// No description provided for @roomChatFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get roomChatFile;

  /// No description provided for @roomChatImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get roomChatImage;

  /// No description provided for @roomChatVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get roomChatVideo;

  /// No description provided for @roomChatResendConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Resend this message?'**
  String get roomChatResendConfirmMessage;

  /// No description provided for @roomChatAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get roomChatAttachment;

  /// No description provided for @roomChatResent.
  ///
  /// In en, this message translates to:
  /// **'Message resent'**
  String get roomChatResent;

  /// No description provided for @roomChatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get roomChatSending;

  /// No description provided for @participantsSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get participantsSearchPlaceholder;

  /// No description provided for @participantsPanel.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get participantsPanel;

  /// No description provided for @participantsContactInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get participantsContactInvited;

  /// No description provided for @participantsContactEmpty.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get participantsContactEmpty;

  /// No description provided for @participantsNameSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get participantsNameSeparator;

  /// No description provided for @participantsCallStarted.
  ///
  /// In en, this message translates to:
  /// **'Calling {name}'**
  String participantsCallStarted(String name);

  /// No description provided for @participantsAudioDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off microphone'**
  String get participantsAudioDisable;

  /// No description provided for @participantsAudioAllow.
  ///
  /// In en, this message translates to:
  /// **'Ask to turn on microphone'**
  String get participantsAudioAllow;

  /// No description provided for @participantsUnmuteRequested.
  ///
  /// In en, this message translates to:
  /// **'Asked {name} to turn on the microphone'**
  String participantsUnmuteRequested(String name);

  /// No description provided for @participantsVideoAllow.
  ///
  /// In en, this message translates to:
  /// **'Ask to turn on camera'**
  String get participantsVideoAllow;

  /// No description provided for @participantsCamRequested.
  ///
  /// In en, this message translates to:
  /// **'Asked {name} to turn on the camera'**
  String participantsCamRequested(String name);

  /// No description provided for @participantsRenamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter a user name'**
  String get participantsRenamePlaceholder;

  /// No description provided for @participantsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get participantsConfirm;

  /// No description provided for @participantsInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get participantsInvite;

  /// No description provided for @participantsOwner.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get participantsOwner;

  /// No description provided for @participantsAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get participantsAdmin;

  /// No description provided for @participantsMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get participantsMe;

  /// No description provided for @participantsMuteAll.
  ///
  /// In en, this message translates to:
  /// **'Mute All'**
  String get participantsMuteAll;

  /// No description provided for @participantsUnmuteAll.
  ///
  /// In en, this message translates to:
  /// **'Unmute All'**
  String get participantsUnmuteAll;

  /// No description provided for @participantsCamOffAll.
  ///
  /// In en, this message translates to:
  /// **'Disable Videos'**
  String get participantsCamOffAll;

  /// No description provided for @participantsCamOnAll.
  ///
  /// In en, this message translates to:
  /// **'Enable Videos'**
  String get participantsCamOnAll;

  /// No description provided for @participantsMuteAllDone.
  ///
  /// In en, this message translates to:
  /// **'Everyone is muted'**
  String get participantsMuteAllDone;

  /// No description provided for @participantsUnmuteAllDone.
  ///
  /// In en, this message translates to:
  /// **'Mute all is turned off'**
  String get participantsUnmuteAllDone;

  /// No description provided for @participantsCamOffAllDone.
  ///
  /// In en, this message translates to:
  /// **'Video is stopped for everyone'**
  String get participantsCamOffAllDone;

  /// No description provided for @participantsCamOnAllDone.
  ///
  /// In en, this message translates to:
  /// **'Stop all video is turned off'**
  String get participantsCamOnAllDone;

  /// No description provided for @participantsChatMute.
  ///
  /// In en, this message translates to:
  /// **'Mute chat'**
  String get participantsChatMute;

  /// No description provided for @participantsChatUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute chat'**
  String get participantsChatUnmute;

  /// No description provided for @participantsKick.
  ///
  /// In en, this message translates to:
  /// **'Remove from room'**
  String get participantsKick;

  /// No description provided for @participantsTransferOwner.
  ///
  /// In en, this message translates to:
  /// **'Transfer host'**
  String get participantsTransferOwner;

  /// No description provided for @participantsSetAdmin.
  ///
  /// In en, this message translates to:
  /// **'Make admin'**
  String get participantsSetAdmin;

  /// No description provided for @participantsRevokeAdmin.
  ///
  /// In en, this message translates to:
  /// **'Remove admin'**
  String get participantsRevokeAdmin;

  /// No description provided for @participantsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get participantsRename;

  /// No description provided for @participantsTransferOwnerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get participantsTransferOwnerConfirm;

  /// No description provided for @participantsJoined.
  ///
  /// In en, this message translates to:
  /// **'In meeting'**
  String get participantsJoined;

  /// No description provided for @participantsCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get participantsCall;

  /// No description provided for @participantsCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling'**
  String get participantsCalling;

  /// No description provided for @participantsCallAll.
  ///
  /// In en, this message translates to:
  /// **'Call all'**
  String get participantsCallAll;

  /// No description provided for @participantsShareEveryone.
  ///
  /// In en, this message translates to:
  /// **'All members can share screen'**
  String get participantsShareEveryone;

  /// No description provided for @participantsShareOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'Only host/admins can share screen'**
  String get participantsShareOwnerOnly;

  /// No description provided for @participantsMuteDone.
  ///
  /// In en, this message translates to:
  /// **'Turned off the microphone of {name}'**
  String participantsMuteDone(String name);

  /// No description provided for @participantsCamStopDone.
  ///
  /// In en, this message translates to:
  /// **'Turned off the camera of {name}'**
  String participantsCamStopDone(String name);

  /// No description provided for @participantsSetAdminDone.
  ///
  /// In en, this message translates to:
  /// **'Made {name} an admin'**
  String participantsSetAdminDone(String name);

  /// No description provided for @participantsRevokeAdminDone.
  ///
  /// In en, this message translates to:
  /// **'The administrator status of {name} has been withdrawn'**
  String participantsRevokeAdminDone(String name);

  /// No description provided for @participantsFailureAdminLimit.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t set as admin. The admin limit has been reached.'**
  String get participantsFailureAdminLimit;

  /// No description provided for @participantsChatMuted.
  ///
  /// In en, this message translates to:
  /// **'Muted the chat of {name}'**
  String participantsChatMuted(String name);

  /// No description provided for @participantsChatUnmuted.
  ///
  /// In en, this message translates to:
  /// **'Unmuted the chat of {name}'**
  String participantsChatUnmuted(String name);

  /// No description provided for @participantsShareRequested.
  ///
  /// In en, this message translates to:
  /// **'Asked {name} to share the screen'**
  String participantsShareRequested(String name);

  /// No description provided for @participantsShareStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped the screen sharing of {name}'**
  String participantsShareStopped(String name);

  /// No description provided for @participantsTransferOwnerMessage.
  ///
  /// In en, this message translates to:
  /// **'Transfer the host role to {name}? You become a regular member afterwards.'**
  String participantsTransferOwnerMessage(String name);

  /// No description provided for @participantsKickMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the room?'**
  String participantsKickMessage(String name);

  /// No description provided for @participantsTransferOwnerDone.
  ///
  /// In en, this message translates to:
  /// **'Transferred the host role to {name}'**
  String participantsTransferOwnerDone(String name);

  /// No description provided for @participantsKickDone.
  ///
  /// In en, this message translates to:
  /// **'Removed {name} from the room'**
  String participantsKickDone(String name);

  /// No description provided for @participantsRenameDone.
  ///
  /// In en, this message translates to:
  /// **'Name updated'**
  String get participantsRenameDone;

  /// No description provided for @participantsSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get participantsSharing;

  /// No description provided for @participantsPending.
  ///
  /// In en, this message translates to:
  /// **'Not joined'**
  String get participantsPending;

  /// No description provided for @participantsCallAllTip.
  ///
  /// In en, this message translates to:
  /// **'Call every member that has not joined'**
  String get participantsCallAllTip;

  /// No description provided for @participantsNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer / declined'**
  String get participantsNoAnswer;

  /// No description provided for @participantsMuteAllChat.
  ///
  /// In en, this message translates to:
  /// **'Mute all chat'**
  String get participantsMuteAllChat;

  /// No description provided for @participantsUnmuteAllChat.
  ///
  /// In en, this message translates to:
  /// **'Unmute all chat'**
  String get participantsUnmuteAllChat;

  /// No description provided for @participantsAllChatMuted.
  ///
  /// In en, this message translates to:
  /// **'Chat is muted for everyone'**
  String get participantsAllChatMuted;

  /// No description provided for @participantsAllChatUnmuted.
  ///
  /// In en, this message translates to:
  /// **'Chat is unmuted for everyone'**
  String get participantsAllChatUnmuted;

  /// No description provided for @participantsShareOwnerOnlyDone.
  ///
  /// In en, this message translates to:
  /// **'Only the host and admins can share the screen now'**
  String get participantsShareOwnerOnlyDone;

  /// No description provided for @participantsShareEveryoneDone.
  ///
  /// In en, this message translates to:
  /// **'Everyone can share the screen now'**
  String get participantsShareEveryoneDone;

  /// No description provided for @participantsSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching participants'**
  String get participantsSearchEmpty;

  /// No description provided for @participantsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get participantsClearSearch;

  /// No description provided for @participantsMicClosed.
  ///
  /// In en, this message translates to:
  /// **'Microphone off'**
  String get participantsMicClosed;

  /// No description provided for @participantsMicOpened.
  ///
  /// In en, this message translates to:
  /// **'Microphone on'**
  String get participantsMicOpened;

  /// No description provided for @participantsCamOpened.
  ///
  /// In en, this message translates to:
  /// **'Camera on'**
  String get participantsCamOpened;

  /// No description provided for @participantsCamClosed.
  ///
  /// In en, this message translates to:
  /// **'Camera off'**
  String get participantsCamClosed;

  /// No description provided for @participantsRenameDesc.
  ///
  /// In en, this message translates to:
  /// **'Other participants will see this display name'**
  String get participantsRenameDesc;

  /// No description provided for @participantsJoinedCount.
  ///
  /// In en, this message translates to:
  /// **'In meeting ({count})'**
  String participantsJoinedCount(String count);

  /// No description provided for @participantsNotJoinedCount.
  ///
  /// In en, this message translates to:
  /// **'Not joined ({count})'**
  String participantsNotJoinedCount(String count);

  /// No description provided for @participantsSearchEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'No one matches “{query}”'**
  String participantsSearchEmptyDesc(String query);

  /// No description provided for @participantsWaitingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one is waiting to join'**
  String get participantsWaitingEmpty;

  /// No description provided for @participantsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No members'**
  String get participantsEmpty;

  /// No description provided for @participantsInviteNoContacts.
  ///
  /// In en, this message translates to:
  /// **'Select contacts to invite'**
  String get participantsInviteNoContacts;

  /// No description provided for @participantsPanelCount.
  ///
  /// In en, this message translates to:
  /// **'Participants ({count})'**
  String participantsPanelCount(String count);

  /// No description provided for @participantsMicOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn on microphone'**
  String get participantsMicOpen;

  /// No description provided for @participantsMicClose.
  ///
  /// In en, this message translates to:
  /// **'Turn off microphone'**
  String get participantsMicClose;

  /// No description provided for @participantsCamOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn on camera'**
  String get participantsCamOpen;

  /// No description provided for @participantsCamClose.
  ///
  /// In en, this message translates to:
  /// **'Turn off camera'**
  String get participantsCamClose;

  /// No description provided for @participantsVideoDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off camera'**
  String get participantsVideoDisable;

  /// No description provided for @participantsKickConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get participantsKickConfirm;

  /// No description provided for @roomMiniSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing screen'**
  String get roomMiniSharing;

  /// No description provided for @roomMiniRestore.
  ///
  /// In en, this message translates to:
  /// **'Back to meeting'**
  String get roomMiniRestore;

  /// No description provided for @roomMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get roomMore;

  /// No description provided for @roomPip.
  ///
  /// In en, this message translates to:
  /// **'Pop-out window'**
  String get roomPip;

  /// No description provided for @roomFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get roomFullscreen;

  /// No description provided for @roomChatPanel.
  ///
  /// In en, this message translates to:
  /// **'Meeting chat'**
  String get roomChatPanel;

  /// No description provided for @roomLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave meeting'**
  String get roomLeave;

  /// No description provided for @roomEnd.
  ///
  /// In en, this message translates to:
  /// **'End meeting'**
  String get roomEnd;

  /// No description provided for @roomEndHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone will leave'**
  String get roomEndHint;

  /// No description provided for @roomLeaveHint.
  ///
  /// In en, this message translates to:
  /// **'Only you will leave'**
  String get roomLeaveHint;

  /// No description provided for @roomEndedDone.
  ///
  /// In en, this message translates to:
  /// **'Meeting ended'**
  String get roomEndedDone;

  /// No description provided for @roomRoomEnded.
  ///
  /// In en, this message translates to:
  /// **'The host has ended the meeting'**
  String get roomRoomEnded;

  /// No description provided for @roomLeft.
  ///
  /// In en, this message translates to:
  /// **'Left the meeting'**
  String get roomLeft;

  /// No description provided for @roomMeetingInProgress.
  ///
  /// In en, this message translates to:
  /// **'Meeting in progress'**
  String get roomMeetingInProgress;

  /// No description provided for @roomPipOff.
  ///
  /// In en, this message translates to:
  /// **'Floating window off'**
  String get roomPipOff;

  /// No description provided for @roomPipOn.
  ///
  /// In en, this message translates to:
  /// **'Floating window on'**
  String get roomPipOn;

  /// No description provided for @roomRejoin.
  ///
  /// In en, this message translates to:
  /// **'Rejoin'**
  String get roomRejoin;

  /// No description provided for @roomViewSharingScreen.
  ///
  /// In en, this message translates to:
  /// **'Sharing screen'**
  String get roomViewSharingScreen;

  /// No description provided for @roomViewPrevPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get roomViewPrevPage;

  /// No description provided for @roomViewNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get roomViewNextPage;

  /// No description provided for @roomViewSharePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get roomViewSharePaused;

  /// No description provided for @roomViewAutoplayCta.
  ///
  /// In en, this message translates to:
  /// **'Click anywhere to continue'**
  String get roomViewAutoplayCta;

  /// No description provided for @roomViewAutoplayDesc.
  ///
  /// In en, this message translates to:
  /// **'The browser needs a click before it can play video.'**
  String get roomViewAutoplayDesc;

  /// No description provided for @roomViewAutoplayHint.
  ///
  /// In en, this message translates to:
  /// **'After you click, all participant videos will resume.'**
  String get roomViewAutoplayHint;

  /// No description provided for @roomViewAutoplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Click to continue playback'**
  String get roomViewAutoplayTitle;

  /// No description provided for @roomNotificationsBecomeOwner.
  ///
  /// In en, this message translates to:
  /// **'You have become the host'**
  String get roomNotificationsBecomeOwner;

  /// No description provided for @roomNotificationsBecomeAdmin.
  ///
  /// In en, this message translates to:
  /// **'You have become administrator'**
  String get roomNotificationsBecomeAdmin;

  /// No description provided for @roomNotificationsAdminRevoked.
  ///
  /// In en, this message translates to:
  /// **'Your administrator status has been revoked'**
  String get roomNotificationsAdminRevoked;

  /// No description provided for @roomNotificationsKickedByAdmin.
  ///
  /// In en, this message translates to:
  /// **'You have been removed from the room by the host'**
  String get roomNotificationsKickedByAdmin;

  /// No description provided for @roomNotificationsReplacedByAnotherDevice.
  ///
  /// In en, this message translates to:
  /// **'Your account has been logged in on another device'**
  String get roomNotificationsReplacedByAnotherDevice;

  /// No description provided for @roomNotificationsKickedByServer.
  ///
  /// In en, this message translates to:
  /// **'You have been removed from the room by the server'**
  String get roomNotificationsKickedByServer;

  /// No description provided for @roomNotificationsConnectionTimeout.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out. You have left the meeting.'**
  String get roomNotificationsConnectionTimeout;

  /// No description provided for @roomNotificationsInvalidStatusOnReconnect.
  ///
  /// In en, this message translates to:
  /// **'The room has been disbanded or you have been removed while offline'**
  String get roomNotificationsInvalidStatusOnReconnect;

  /// No description provided for @roomNotificationsRoomLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'Room limit exceeded. Unable to join'**
  String get roomNotificationsRoomLimitExceeded;

  /// No description provided for @roomNotificationsDefaultKickedOut.
  ///
  /// In en, this message translates to:
  /// **'You have been removed from the room'**
  String get roomNotificationsDefaultKickedOut;

  /// No description provided for @roomNotificationsMicrophoneClosed.
  ///
  /// In en, this message translates to:
  /// **'Your microphone has been disabled by {operatorName}'**
  String roomNotificationsMicrophoneClosed(String operatorName);

  /// No description provided for @roomNotificationsCameraClosed.
  ///
  /// In en, this message translates to:
  /// **'Your camera has been disabled by {operatorName}'**
  String roomNotificationsCameraClosed(String operatorName);

  /// No description provided for @roomNotificationsScreenShareClosed.
  ///
  /// In en, this message translates to:
  /// **'Your screen sharing has been stopped by {operatorName}'**
  String roomNotificationsScreenShareClosed(String operatorName);

  /// No description provided for @roomNotificationsMessageMuted.
  ///
  /// In en, this message translates to:
  /// **'You have been disabled from text chatting'**
  String get roomNotificationsMessageMuted;

  /// No description provided for @roomNotificationsMessageUnmuted.
  ///
  /// In en, this message translates to:
  /// **'You have been allowed to text chat'**
  String get roomNotificationsMessageUnmuted;

  /// No description provided for @roomNotificationsAllMicrophonesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Participants muted. Mic access disabled.'**
  String get roomNotificationsAllMicrophonesDisabled;

  /// No description provided for @roomNotificationsAllMicrophonesEnabled.
  ///
  /// In en, this message translates to:
  /// **'Participants can now unmute themselves.'**
  String get roomNotificationsAllMicrophonesEnabled;

  /// No description provided for @roomNotificationsAllCamerasDisabled.
  ///
  /// In en, this message translates to:
  /// **'Participants\' video off. Camera access disabled.'**
  String get roomNotificationsAllCamerasDisabled;

  /// No description provided for @roomNotificationsAllCamerasEnabled.
  ///
  /// In en, this message translates to:
  /// **'Participants can now start video.'**
  String get roomNotificationsAllCamerasEnabled;

  /// No description provided for @roomNotificationsAllScreenSharesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Screen sharing disabled for participants.'**
  String get roomNotificationsAllScreenSharesDisabled;

  /// No description provided for @roomNotificationsAllScreenSharesEnabled.
  ///
  /// In en, this message translates to:
  /// **'Screen sharing enabled for participants.'**
  String get roomNotificationsAllScreenSharesEnabled;

  /// No description provided for @roomNotificationsAllMessagesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Chat disabled for participants.'**
  String get roomNotificationsAllMessagesDisabled;

  /// No description provided for @roomNotificationsAllMessagesEnabled.
  ///
  /// In en, this message translates to:
  /// **'Chat enabled for participants.'**
  String get roomNotificationsAllMessagesEnabled;

  /// No description provided for @roomNotificationsMicrophoneInvitationReceived.
  ///
  /// In en, this message translates to:
  /// **'{senderName} is inviting you to unmute your microphone'**
  String roomNotificationsMicrophoneInvitationReceived(String senderName);

  /// No description provided for @roomNotificationsCameraInvitationReceived.
  ///
  /// In en, this message translates to:
  /// **'{senderName} is inviting you to enable your camera'**
  String roomNotificationsCameraInvitationReceived(String senderName);

  /// No description provided for @roomNotificationsScreenShareInvitationReceived.
  ///
  /// In en, this message translates to:
  /// **'{senderName} is inviting you to enable your screen sharing'**
  String roomNotificationsScreenShareInvitationReceived(String senderName);

  /// No description provided for @roomNotificationsOpenMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get roomNotificationsOpenMicrophone;

  /// No description provided for @roomNotificationsOpenCamera.
  ///
  /// In en, this message translates to:
  /// **'Open Camera'**
  String get roomNotificationsOpenCamera;

  /// No description provided for @roomNotificationsOpenScreenShare.
  ///
  /// In en, this message translates to:
  /// **'Open Screen Share'**
  String get roomNotificationsOpenScreenShare;

  /// No description provided for @roomNotificationsKeepMute.
  ///
  /// In en, this message translates to:
  /// **'Keep Mute'**
  String get roomNotificationsKeepMute;

  /// No description provided for @roomNotificationsKeepOff.
  ///
  /// In en, this message translates to:
  /// **'Keep Off'**
  String get roomNotificationsKeepOff;

  /// No description provided for @roomNotificationsMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get roomNotificationsMicrophone;

  /// No description provided for @roomNotificationsCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get roomNotificationsCamera;

  /// No description provided for @roomNotificationsScreenShare.
  ///
  /// In en, this message translates to:
  /// **'Screen Share'**
  String get roomNotificationsScreenShare;

  /// No description provided for @roomNotificationsDeviceRequestRejected.
  ///
  /// In en, this message translates to:
  /// **'Your {deviceType} request has been rejected'**
  String roomNotificationsDeviceRequestRejected(String deviceType);

  /// No description provided for @roomErrorFailureDefault.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again later.'**
  String get roomErrorFailureDefault;

  /// No description provided for @roomErrorFailureInvalidParameter.
  ///
  /// In en, this message translates to:
  /// **'Invalid request. Please try again later.'**
  String get roomErrorFailureInvalidParameter;

  /// No description provided for @roomErrorFailureServer.
  ///
  /// In en, this message translates to:
  /// **'Server error. Please try again later.'**
  String get roomErrorFailureServer;

  /// No description provided for @roomErrorFailureTooFrequent.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please try again later.'**
  String get roomErrorFailureTooFrequent;

  /// No description provided for @roomErrorFailureNotLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'You are not logged in. Please log in first.'**
  String get roomErrorFailureNotLoggedIn;

  /// No description provided for @roomErrorFailurePackage.
  ///
  /// In en, this message translates to:
  /// **'This feature isn\'t available.'**
  String get roomErrorFailurePackage;

  /// No description provided for @layoutGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get layoutGrid;

  /// No description provided for @layoutGalleryRight.
  ///
  /// In en, this message translates to:
  /// **'Gallery on right'**
  String get layoutGalleryRight;

  /// No description provided for @layoutGalleryTop.
  ///
  /// In en, this message translates to:
  /// **'Gallery at top'**
  String get layoutGalleryTop;

  /// No description provided for @layoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get layoutTitle;

  /// No description provided for @screenShareShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get screenShareShare;

  /// No description provided for @screenShareStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get screenShareStop;

  /// No description provided for @screenShareSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Security reminder'**
  String get screenShareSafetyTitle;

  /// No description provided for @screenShareSafetyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sharing your screen can expose verification codes, passwords, and other private information. Watch out for scams.'**
  String get screenShareSafetyMessage;

  /// No description provided for @screenShareContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue sharing'**
  String get screenShareContinue;

  /// No description provided for @screenShareSharingPhone.
  ///
  /// In en, this message translates to:
  /// **'Sharing your phone screen'**
  String get screenShareSharingPhone;

  /// No description provided for @screenShareLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get screenShareLive;

  /// No description provided for @screenShareSharingPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Everything on your phone is being shared with the other participants.'**
  String get screenShareSharingPhoneHint;

  /// No description provided for @screenShareStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start sharing'**
  String get screenShareStartTitle;

  /// No description provided for @screenShareStartMessage.
  ///
  /// In en, this message translates to:
  /// **'Start sharing your screen? Other participants will see your screen.'**
  String get screenShareStartMessage;

  /// No description provided for @screenShareStartConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start sharing'**
  String get screenShareStartConfirm;

  /// No description provided for @screenShareStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get screenShareStopTitle;

  /// No description provided for @screenShareStopMessage.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing? Other participants will no longer see your screen.'**
  String get screenShareStopMessage;

  /// No description provided for @screenShareStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get screenShareStopConfirm;

  /// No description provided for @screenShareStarted.
  ///
  /// In en, this message translates to:
  /// **'Screen sharing started'**
  String get screenShareStarted;

  /// No description provided for @screenShareStopped.
  ///
  /// In en, this message translates to:
  /// **'You stopped sharing'**
  String get screenShareStopped;

  /// No description provided for @screenShareSharing.
  ///
  /// In en, this message translates to:
  /// **'Screen is being shared'**
  String get screenShareSharing;

  /// No description provided for @screenShareFailureRemoteSharing.
  ///
  /// In en, this message translates to:
  /// **'Someone else is already sharing the screen'**
  String get screenShareFailureRemoteSharing;

  /// No description provided for @screenShareFailureOwnerAdminOnly.
  ///
  /// In en, this message translates to:
  /// **'Only the host and admins can share the screen'**
  String get screenShareFailureOwnerAdminOnly;

  /// No description provided for @screenShareFailureFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the screen. Please try again later.'**
  String get screenShareFailureFailed;

  /// No description provided for @screenShareFailureUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the screen. This version doesn\'t support it.'**
  String get screenShareFailureUnsupported;

  /// No description provided for @screenSharePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Select content to share'**
  String get screenSharePickTitle;

  /// No description provided for @screenShareScreen1.
  ///
  /// In en, this message translates to:
  /// **'Screen 1'**
  String get screenShareScreen1;

  /// No description provided for @screenShareScreen2.
  ///
  /// In en, this message translates to:
  /// **'Screen 2'**
  String get screenShareScreen2;

  /// No description provided for @screenShareAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get screenShareAll;

  /// No description provided for @screenShareTabWhiteboard.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get screenShareTabWhiteboard;

  /// No description provided for @screenShareScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get screenShareScreen;

  /// No description provided for @screenSharePaused.
  ///
  /// In en, this message translates to:
  /// **'Share paused'**
  String get screenSharePaused;

  /// No description provided for @screenShareResumed.
  ///
  /// In en, this message translates to:
  /// **'Share resumed'**
  String get screenShareResumed;

  /// No description provided for @screenShareNew.
  ///
  /// In en, this message translates to:
  /// **'New share'**
  String get screenShareNew;

  /// No description provided for @screenShareGoShare.
  ///
  /// In en, this message translates to:
  /// **'Return to screen share'**
  String get screenShareGoShare;

  /// No description provided for @screenSharePauseShare.
  ///
  /// In en, this message translates to:
  /// **'Pause share'**
  String get screenSharePauseShare;

  /// No description provided for @screenShareResumeShare.
  ///
  /// In en, this message translates to:
  /// **'Resume share'**
  String get screenShareResumeShare;

  /// No description provided for @screenShareVideoWindowCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get screenShareVideoWindowCollapse;

  /// No description provided for @screenShareVideoWindowExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get screenShareVideoWindowExpand;

  /// No description provided for @cloudRecordingRecordLabel.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get cloudRecordingRecordLabel;

  /// No description provided for @cloudRecordingRecordingLabel.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get cloudRecordingRecordingLabel;

  /// No description provided for @cloudRecordingStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start cloud recording?'**
  String get cloudRecordingStartTitle;

  /// No description provided for @cloudRecordingStartContent.
  ///
  /// In en, this message translates to:
  /// **'Once enabled, the room\'s audio/video and shared screen content will be recorded to the cloud, and all participants will be notified.'**
  String get cloudRecordingStartContent;

  /// No description provided for @cloudRecordingStartConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start Recording'**
  String get cloudRecordingStartConfirm;

  /// No description provided for @cloudRecordingNotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud recording in progress'**
  String get cloudRecordingNotifyTitle;

  /// No description provided for @cloudRecordingNotifyContent.
  ///
  /// In en, this message translates to:
  /// **'{name} started cloud recording. Audio, video, and shared screen content in the room will be recorded. By staying in the room, you consent to being recorded.'**
  String cloudRecordingNotifyContent(String name);

  /// No description provided for @cloudRecordingNotifyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get cloudRecordingNotifyConfirm;

  /// No description provided for @cloudRecordingNotifyCancel.
  ///
  /// In en, this message translates to:
  /// **'Leave Room'**
  String get cloudRecordingNotifyCancel;

  /// No description provided for @cloudRecordingStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop cloud recording?'**
  String get cloudRecordingStopTitle;

  /// No description provided for @cloudRecordingStopContent.
  ///
  /// In en, this message translates to:
  /// **'Once stopped, audio/video and shared screen content will no longer be recorded. All participants will be notified.'**
  String get cloudRecordingStopContent;

  /// No description provided for @cloudRecordingStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get cloudRecordingStopConfirm;

  /// No description provided for @cloudRecordingFailureNotEnabled.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start recording. Recording isn\'t enabled.'**
  String get cloudRecordingFailureNotEnabled;

  /// No description provided for @cloudRecordingEndTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud recording ended'**
  String get cloudRecordingEndTitle;

  /// No description provided for @cloudRecordingStartedToast.
  ///
  /// In en, this message translates to:
  /// **'Recording started and saved to the cloud'**
  String get cloudRecordingStartedToast;

  /// No description provided for @cloudRecordingStoppedToast.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped'**
  String get cloudRecordingStoppedToast;

  /// No description provided for @deviceMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get deviceMicrophone;

  /// No description provided for @deviceSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get deviceSpeaker;

  /// No description provided for @deviceMute.
  ///
  /// In en, this message translates to:
  /// **'Mute speaker'**
  String get deviceMute;

  /// No description provided for @deviceSpeakerTest.
  ///
  /// In en, this message translates to:
  /// **'Speaker test'**
  String get deviceSpeakerTest;

  /// No description provided for @deviceSpeakerTestHint.
  ///
  /// In en, this message translates to:
  /// **'Play a test sound'**
  String get deviceSpeakerTestHint;

  /// No description provided for @deviceCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get deviceCamera;

  /// No description provided for @deviceResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get deviceResolution;

  /// No description provided for @deviceMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror video'**
  String get deviceMirror;

  /// No description provided for @deviceCamOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn on camera'**
  String get deviceCamOpen;

  /// No description provided for @deviceCamClose.
  ///
  /// In en, this message translates to:
  /// **'Turn off camera'**
  String get deviceCamClose;

  /// No description provided for @deviceAllCamDisabled.
  ///
  /// In en, this message translates to:
  /// **'Video is disabled for everyone, so the camera cannot be turned on'**
  String get deviceAllCamDisabled;

  /// No description provided for @deviceMicOpen.
  ///
  /// In en, this message translates to:
  /// **'Turn on microphone'**
  String get deviceMicOpen;

  /// No description provided for @deviceMicClose.
  ///
  /// In en, this message translates to:
  /// **'Turn off microphone'**
  String get deviceMicClose;

  /// No description provided for @deviceAllMicDisabled.
  ///
  /// In en, this message translates to:
  /// **'Everyone is muted, so the microphone cannot be turned on'**
  String get deviceAllMicDisabled;

  /// No description provided for @deviceFaultOpenSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get deviceFaultOpenSystemSettings;

  /// No description provided for @deviceFaultGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get deviceFaultGotIt;

  /// No description provided for @deviceFaultOpenSettingsToast.
  ///
  /// In en, this message translates to:
  /// **'Allow access in system settings, then return.'**
  String get deviceFaultOpenSettingsToast;

  /// No description provided for @deviceFaultNameCam.
  ///
  /// In en, this message translates to:
  /// **'camera'**
  String get deviceFaultNameCam;

  /// No description provided for @deviceFaultNameMic.
  ///
  /// In en, this message translates to:
  /// **'microphone'**
  String get deviceFaultNameMic;

  /// No description provided for @deviceFaultNoDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'No {device} found'**
  String deviceFaultNoDeviceTitle(String device);

  /// No description provided for @deviceFaultStartFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The {device} failed to start'**
  String deviceFaultStartFailedTitle(String device);

  /// No description provided for @deviceAINoiseReduction.
  ///
  /// In en, this message translates to:
  /// **'AI noise reduction'**
  String get deviceAINoiseReduction;

  /// No description provided for @deviceAINoiseReductionHint.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Turn it on to reduce background noise'**
  String get deviceAINoiseReductionHint;

  /// No description provided for @deviceEarpiece.
  ///
  /// In en, this message translates to:
  /// **'Earpiece'**
  String get deviceEarpiece;

  /// No description provided for @deviceFlipCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip camera'**
  String get deviceFlipCamera;

  /// No description provided for @deviceCameraFront.
  ///
  /// In en, this message translates to:
  /// **'Switched to the front camera'**
  String get deviceCameraFront;

  /// No description provided for @deviceCameraBack.
  ///
  /// In en, this message translates to:
  /// **'Switched to the back camera'**
  String get deviceCameraBack;

  /// No description provided for @devicePermissionHint.
  ///
  /// In en, this message translates to:
  /// **'The browser will ask for device access.'**
  String get devicePermissionHint;

  /// No description provided for @devicePermissionJoinWithAudio.
  ///
  /// In en, this message translates to:
  /// **'Turn on audio when joining'**
  String get devicePermissionJoinWithAudio;

  /// No description provided for @devicePermissionJoinWithVideo.
  ///
  /// In en, this message translates to:
  /// **'Turn on video when joining'**
  String get devicePermissionJoinWithVideo;

  /// No description provided for @devicePermissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get devicePermissionNotNow;

  /// No description provided for @devicePermissionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Audio and video are only used in this meeting and are not stored.'**
  String get devicePermissionPrivacy;

  /// No description provided for @devicePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Authorize camera and microphone'**
  String get devicePermissionTitle;

  /// No description provided for @devicePermissionUseCamMic.
  ///
  /// In en, this message translates to:
  /// **'Use camera and microphone'**
  String get devicePermissionUseCamMic;

  /// No description provided for @devicePermissionUseCamera.
  ///
  /// In en, this message translates to:
  /// **'Use camera'**
  String get devicePermissionUseCamera;

  /// No description provided for @devicePermissionUseMic.
  ///
  /// In en, this message translates to:
  /// **'Use microphone'**
  String get devicePermissionUseMic;

  /// No description provided for @deviceFaultMobileSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t use the {device}'**
  String deviceFaultMobileSystemTitle(String device);

  /// No description provided for @deviceFaultMobileSystemBody.
  ///
  /// In en, this message translates to:
  /// **'Allow this app to access the {device} in system settings, then come back'**
  String deviceFaultMobileSystemBody(String device);

  /// No description provided for @deviceFaultMobileBusyTitle.
  ///
  /// In en, this message translates to:
  /// **'The {device} is in use'**
  String deviceFaultMobileBusyTitle(String device);

  /// No description provided for @deviceFaultMobileBusyBody.
  ///
  /// In en, this message translates to:
  /// **'End the call or close the app using the {device}, then try again'**
  String deviceFaultMobileBusyBody(String device);

  /// No description provided for @deviceFaultMobileFailBody.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment'**
  String get deviceFaultMobileFailBody;

  /// No description provided for @deviceFaultMobileFailRestartBody.
  ///
  /// In en, this message translates to:
  /// **'Restart the app and try again'**
  String get deviceFaultMobileFailRestartBody;

  /// No description provided for @deviceFaultRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get deviceFaultRetry;

  /// No description provided for @deviceFaultNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get deviceFaultNotNow;

  /// No description provided for @deviceFaultEnabled.
  ///
  /// In en, this message translates to:
  /// **'The {device} is on'**
  String deviceFaultEnabled(String device);

  /// No description provided for @deviceFaultInterrupted.
  ///
  /// In en, this message translates to:
  /// **'On a call. The {device} is paused'**
  String deviceFaultInterrupted(String device);

  /// No description provided for @deviceFaultInterruptedBlocked.
  ///
  /// In en, this message translates to:
  /// **'On a call. Can\'t turn on the {device}'**
  String deviceFaultInterruptedBlocked(String device);

  /// No description provided for @deviceFaultResumed.
  ///
  /// In en, this message translates to:
  /// **'The {device} is back on'**
  String deviceFaultResumed(String device);

  /// No description provided for @deviceFaultPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get deviceFaultPaused;

  /// No description provided for @deviceFaultPreHint.
  ///
  /// In en, this message translates to:
  /// **'No access to the {device}'**
  String deviceFaultPreHint(String device);

  /// No description provided for @deviceFaultPreHintNone.
  ///
  /// In en, this message translates to:
  /// **'No {device} found'**
  String deviceFaultPreHintNone(String device);

  /// No description provided for @deviceFaultPreHintAction.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get deviceFaultPreHintAction;

  /// No description provided for @deviceFaultHostMutedAll.
  ///
  /// In en, this message translates to:
  /// **'The host muted everyone'**
  String get deviceFaultHostMutedAll;

  /// No description provided for @deviceFaultHostUnmutedAll.
  ///
  /// In en, this message translates to:
  /// **'The host allowed everyone to unmute'**
  String get deviceFaultHostUnmutedAll;

  /// No description provided for @deviceFaultHostCamOffAll.
  ///
  /// In en, this message translates to:
  /// **'The host turned off video for everyone'**
  String get deviceFaultHostCamOffAll;

  /// No description provided for @deviceFaultHostCamOnAll.
  ///
  /// In en, this message translates to:
  /// **'The host allowed everyone to start video'**
  String get deviceFaultHostCamOnAll;

  /// No description provided for @deviceFaultHostChatMutedAll.
  ///
  /// In en, this message translates to:
  /// **'The host disabled chat for everyone'**
  String get deviceFaultHostChatMutedAll;

  /// No description provided for @deviceFaultHostChatUnmutedAll.
  ///
  /// In en, this message translates to:
  /// **'The host enabled chat for everyone'**
  String get deviceFaultHostChatUnmutedAll;

  /// No description provided for @deviceFaultHostShareOwnerOnly.
  ///
  /// In en, this message translates to:
  /// **'The host allowed only the host and admins to share the screen'**
  String get deviceFaultHostShareOwnerOnly;

  /// No description provided for @deviceFaultHostShareEveryone.
  ///
  /// In en, this message translates to:
  /// **'The host allowed everyone to share the screen'**
  String get deviceFaultHostShareEveryone;

  /// No description provided for @deviceFaultOccupiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Another app is using the {device}'**
  String deviceFaultOccupiedTitle(String device);

  /// No description provided for @deviceFaultDesktopSystemBody.
  ///
  /// In en, this message translates to:
  /// **'Allow this app to access the {device} in system settings, then come back'**
  String deviceFaultDesktopSystemBody(String device);

  /// No description provided for @deviceFaultDesktopBusyBody.
  ///
  /// In en, this message translates to:
  /// **'Close the app using the {device}, then try again'**
  String deviceFaultDesktopBusyBody(String device);

  /// No description provided for @deviceFaultDesktopNoDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'Check that the {device} is connected. This closes once it\'s plugged in'**
  String deviceFaultDesktopNoDeviceBody(String device);

  /// No description provided for @deviceFaultDesktopFailRestartBody.
  ///
  /// In en, this message translates to:
  /// **'Restart the app and try again'**
  String get deviceFaultDesktopFailRestartBody;

  /// No description provided for @deviceFaultDesktopScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Cannot share the screen'**
  String get deviceFaultDesktopScreenTitle;

  /// No description provided for @deviceFaultDesktopScreenBody.
  ///
  /// In en, this message translates to:
  /// **'Allow this app to record the screen in system settings, then restart the app'**
  String get deviceFaultDesktopScreenBody;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get settingsOpen;

  /// No description provided for @settingsTabAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get settingsTabAudio;

  /// No description provided for @settingsTabVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get settingsTabVideo;

  /// No description provided for @settingsTabVideoEffect.
  ///
  /// In en, this message translates to:
  /// **'Background & beauty'**
  String get settingsTabVideoEffect;

  /// No description provided for @settingsTabShare.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get settingsTabShare;

  /// No description provided for @settingsTabGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsTabGeneral;

  /// No description provided for @settingsAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio settings'**
  String get settingsAudioTitle;

  /// No description provided for @settingsVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Video settings'**
  String get settingsVideoTitle;

  /// No description provided for @settingsVideoEffectTitle.
  ///
  /// In en, this message translates to:
  /// **'Background & beauty'**
  String get settingsVideoEffectTitle;

  /// No description provided for @settingsShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing settings'**
  String get settingsShareTitle;

  /// No description provided for @settingsGeneralTitle.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneralTitle;

  /// No description provided for @settingsAudioInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get settingsAudioInput;

  /// No description provided for @settingsAudioOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get settingsAudioOutput;

  /// No description provided for @settingsMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get settingsMicrophone;

  /// No description provided for @settingsMicLevel.
  ///
  /// In en, this message translates to:
  /// **'Input level'**
  String get settingsMicLevel;

  /// No description provided for @settingsSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get settingsSpeaker;

  /// No description provided for @settingsSpeakerTest.
  ///
  /// In en, this message translates to:
  /// **'Speaker test'**
  String get settingsSpeakerTest;

  /// No description provided for @settingsSpeakerTestStart.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get settingsSpeakerTestStart;

  /// No description provided for @settingsSpeakerTestStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get settingsSpeakerTestStop;

  /// No description provided for @settingsCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get settingsCamera;

  /// No description provided for @settingsResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get settingsResolution;

  /// No description provided for @settingsResolutionDesc.
  ///
  /// In en, this message translates to:
  /// **'Resolution you send'**
  String get settingsResolutionDesc;

  /// No description provided for @settingsQuality1080P.
  ///
  /// In en, this message translates to:
  /// **'Super Definition'**
  String get settingsQuality1080P;

  /// No description provided for @settingsQuality720P.
  ///
  /// In en, this message translates to:
  /// **'High Definition'**
  String get settingsQuality720P;

  /// No description provided for @settingsQuality540P.
  ///
  /// In en, this message translates to:
  /// **'Standard Definition'**
  String get settingsQuality540P;

  /// No description provided for @settingsQuality360P.
  ///
  /// In en, this message translates to:
  /// **'Low Definition'**
  String get settingsQuality360P;

  /// No description provided for @settingsMirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror my video'**
  String get settingsMirror;

  /// No description provided for @settingsMirrorDesc.
  ///
  /// In en, this message translates to:
  /// **'When on, both you and everyone else see a mirrored image'**
  String get settingsMirrorDesc;

  /// No description provided for @settingsShareSystemAudio.
  ///
  /// In en, this message translates to:
  /// **'Share computer audio'**
  String get settingsShareSystemAudio;

  /// No description provided for @settingsShareSystemAudioDesc.
  ///
  /// In en, this message translates to:
  /// **'Send the sound your computer plays along with the shared screen'**
  String get settingsShareSystemAudioDesc;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageZhCN.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageZhCN;

  /// No description provided for @settingsLanguageEnUS.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnUS;

  /// No description provided for @settingsCameraPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera preview unavailable'**
  String get settingsCameraPreviewUnavailable;

  /// No description provided for @settingsThemeToLight.
  ///
  /// In en, this message translates to:
  /// **'Switch to light theme'**
  String get settingsThemeToLight;

  /// No description provided for @settingsThemeToDark.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark theme'**
  String get settingsThemeToDark;

  /// No description provided for @virtualBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Virtual background'**
  String get virtualBackgroundTitle;

  /// No description provided for @virtualBackgroundClose.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get virtualBackgroundClose;

  /// No description provided for @virtualBackgroundBlurred.
  ///
  /// In en, this message translates to:
  /// **'Blur'**
  String get virtualBackgroundBlurred;

  /// No description provided for @virtualBackgroundCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get virtualBackgroundCustom;

  /// No description provided for @beautyTitle.
  ///
  /// In en, this message translates to:
  /// **'Beauty'**
  String get beautyTitle;

  /// No description provided for @beautySmooth.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get beautySmooth;

  /// No description provided for @beautyWhitening.
  ///
  /// In en, this message translates to:
  /// **'Whitening'**
  String get beautyWhitening;

  /// No description provided for @beautyRuddy.
  ///
  /// In en, this message translates to:
  /// **'Rosy'**
  String get beautyRuddy;

  /// No description provided for @beautyReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get beautyReset;

  /// No description provided for @roomEntryJoining.
  ///
  /// In en, this message translates to:
  /// **'Joining the meeting'**
  String get roomEntryJoining;

  /// No description provided for @roomEntryFailureJoin.
  ///
  /// In en, this message translates to:
  /// **'Unable to join the meeting'**
  String get roomEntryFailureJoin;

  /// No description provided for @roomEntryPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the meeting password'**
  String get roomEntryPasswordTitle;

  /// No description provided for @roomEntryJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get roomEntryJoin;

  /// No description provided for @roomEntryFailureWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password. Please try again.'**
  String get roomEntryFailureWrongPassword;

  /// No description provided for @roomEntryFailureInvalidRoomId.
  ///
  /// In en, this message translates to:
  /// **'Invalid meeting ID. Check it and try again.'**
  String get roomEntryFailureInvalidRoomId;

  /// No description provided for @roomEntryFailureRoomNotFound.
  ///
  /// In en, this message translates to:
  /// **'The meeting does not exist or has ended.'**
  String get roomEntryFailureRoomNotFound;

  /// No description provided for @roomEntryFailureRoomFull.
  ///
  /// In en, this message translates to:
  /// **'The meeting is full. Please try again later.'**
  String get roomEntryFailureRoomFull;

  /// No description provided for @roomEntryFailureIllegalRoomId.
  ///
  /// In en, this message translates to:
  /// **'Invalid meeting ID format. Check it and try again.'**
  String get roomEntryFailureIllegalRoomId;

  /// No description provided for @roomEntryFailureIllegalRoomName.
  ///
  /// In en, this message translates to:
  /// **'Invalid meeting name. Change it and try again.'**
  String get roomEntryFailureIllegalRoomName;

  /// No description provided for @roomEntryFailureRoomExists.
  ///
  /// In en, this message translates to:
  /// **'This room already exists. Please create a new one.'**
  String get roomEntryFailureRoomExists;

  /// No description provided for @roomEntryFailureSensitiveWord.
  ///
  /// In en, this message translates to:
  /// **'The content contains sensitive words. Change it and try again.'**
  String get roomEntryFailureSensitiveWord;

  /// No description provided for @preRoomPreviewRegion.
  ///
  /// In en, this message translates to:
  /// **'Local preview'**
  String get preRoomPreviewRegion;

  /// No description provided for @preRoomCameraOff.
  ///
  /// In en, this message translates to:
  /// **'Camera is off'**
  String get preRoomCameraOff;

  /// No description provided for @preRoomCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New meeting'**
  String get preRoomCreateTitle;

  /// No description provided for @preRoomCreateSub.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get preRoomCreateSub;

  /// No description provided for @preRoomScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get preRoomScheduleTitle;

  /// No description provided for @preRoomScheduleSub.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get preRoomScheduleSub;

  /// No description provided for @preRoomScheduleUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This feature is not supported yet.'**
  String get preRoomScheduleUnsupported;

  /// No description provided for @preRoomOrJoin.
  ///
  /// In en, this message translates to:
  /// **'Or join'**
  String get preRoomOrJoin;

  /// No description provided for @preRoomRoomIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Meeting number'**
  String get preRoomRoomIdLabel;

  /// No description provided for @preRoomRoomIdPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter a meeting number'**
  String get preRoomRoomIdPlaceholder;

  /// No description provided for @preRoomJoin.
  ///
  /// In en, this message translates to:
  /// **'Join the meeting'**
  String get preRoomJoin;

  /// No description provided for @preRoomQuickMeeting.
  ///
  /// In en, this message translates to:
  /// **'Quick meeting'**
  String get preRoomQuickMeeting;

  /// No description provided for @preRoomEditMeetingInfo.
  ///
  /// In en, this message translates to:
  /// **'Edit meeting'**
  String get preRoomEditMeetingInfo;

  /// No description provided for @preRoomEditMeeting.
  ///
  /// In en, this message translates to:
  /// **'Edit meeting'**
  String get preRoomEditMeeting;

  /// No description provided for @preRoomEditMeetingSuccess.
  ///
  /// In en, this message translates to:
  /// **'Meeting updated'**
  String get preRoomEditMeetingSuccess;

  /// No description provided for @preRoomSaveMeeting.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get preRoomSaveMeeting;

  /// No description provided for @preRoomCancelMeeting.
  ///
  /// In en, this message translates to:
  /// **'Cancel meeting'**
  String get preRoomCancelMeeting;

  /// No description provided for @preRoomAgenda.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get preRoomAgenda;

  /// No description provided for @preRoomMeetingName.
  ///
  /// In en, this message translates to:
  /// **'Meeting name'**
  String get preRoomMeetingName;

  /// No description provided for @preRoomEnableSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Turn on speaker'**
  String get preRoomEnableSpeaker;

  /// No description provided for @preRoomEnableVideo.
  ///
  /// In en, this message translates to:
  /// **'Turn on video'**
  String get preRoomEnableVideo;

  /// No description provided for @preRoomQuickMeetingName.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s quick meeting'**
  String preRoomQuickMeetingName(String name);

  /// No description provided for @preRoomBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get preRoomBack;

  /// No description provided for @preRoomCopyInvite.
  ///
  /// In en, this message translates to:
  /// **'Copy invite'**
  String get preRoomCopyInvite;

  /// No description provided for @preRoomInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invitation copied'**
  String get preRoomInviteCopied;

  /// No description provided for @preRoomLabelSep.
  ///
  /// In en, this message translates to:
  /// **': '**
  String get preRoomLabelSep;

  /// No description provided for @preRoomEntryPassword.
  ///
  /// In en, this message translates to:
  /// **'Join password'**
  String get preRoomEntryPassword;

  /// No description provided for @preRoomAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get preRoomAddMember;

  /// No description provided for @preRoomJoinSub.
  ///
  /// In en, this message translates to:
  /// **'Enter meeting ID'**
  String get preRoomJoinSub;

  /// No description provided for @preRoomLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get preRoomLogout;

  /// No description provided for @preRoomDeviceCheck.
  ///
  /// In en, this message translates to:
  /// **'Device check'**
  String get preRoomDeviceCheck;

  /// No description provided for @preRoomLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Logged in'**
  String get preRoomLoggedIn;

  /// No description provided for @preRoomLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'Logged out'**
  String get preRoomLoggedOut;

  /// No description provided for @preRoomLogin.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get preRoomLogin;

  /// No description provided for @preRoomLoginSignUp.
  ///
  /// In en, this message translates to:
  /// **'Log in / Sign up'**
  String get preRoomLoginSignUp;

  /// No description provided for @preRoomLogoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of the current account?'**
  String get preRoomLogoutConfirm;

  /// No description provided for @preRoomMyMeeting.
  ///
  /// In en, this message translates to:
  /// **'My meeting'**
  String get preRoomMyMeeting;

  /// No description provided for @preRoomRecentMeetings.
  ///
  /// In en, this message translates to:
  /// **'Recent meetings'**
  String get preRoomRecentMeetings;

  /// No description provided for @preRoomEmptyRoomId.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid meeting number'**
  String get preRoomEmptyRoomId;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get calendarTitle;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get calendarTomorrow;

  /// No description provided for @calendarSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get calendarSun;

  /// No description provided for @calendarMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get calendarMon;

  /// No description provided for @calendarTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get calendarTue;

  /// No description provided for @calendarWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get calendarWed;

  /// No description provided for @calendarThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get calendarThu;

  /// No description provided for @calendarFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get calendarFri;

  /// No description provided for @calendarSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get calendarSat;

  /// No description provided for @calendarDateWk.
  ///
  /// In en, this message translates to:
  /// **'{m}/{d} {wk}'**
  String calendarDateWk(String m, String d, String wk);

  /// No description provided for @calendarOwner.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get calendarOwner;

  /// No description provided for @calendarJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get calendarJoin;

  /// No description provided for @calendarEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get calendarEnter;

  /// No description provided for @calendarStatusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get calendarStatusLive;

  /// No description provided for @calendarStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'To join'**
  String get calendarStatusUpcoming;

  /// No description provided for @calendarEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'No meetings on this day'**
  String get calendarEmptyDay;

  /// No description provided for @calendarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get calendarLoading;

  /// No description provided for @calendarStatusSoon.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get calendarStatusSoon;

  /// No description provided for @calendarEmptyRecent.
  ///
  /// In en, this message translates to:
  /// **'No upcoming meetings'**
  String get calendarEmptyRecent;

  /// No description provided for @calendarMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get calendarMore;

  /// No description provided for @calendarShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get calendarShare;

  /// No description provided for @calendarDateFull.
  ///
  /// In en, this message translates to:
  /// **'{m, select, 1{Jan} 2{Feb} 3{Mar} 4{Apr} 5{May} 6{Jun} 7{Jul} 8{Aug} 9{Sep} 10{Oct} 11{Nov} 12{Dec} other{{m}}} {d}, {y}'**
  String calendarDateFull(String y, String m, String d);

  /// No description provided for @calendarLoginToView.
  ///
  /// In en, this message translates to:
  /// **'Sign in to view'**
  String get calendarLoginToView;

  /// No description provided for @calendarMonthFull.
  ///
  /// In en, this message translates to:
  /// **'{m, select, 1{January} 2{February} 3{March} 4{April} 5{May} 6{June} 7{July} 8{August} 9{September} 10{October} 11{November} 12{December} other{{m}}} {y}'**
  String calendarMonthFull(String y, String m);

  /// No description provided for @scheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedule meeting'**
  String get scheduleTitle;

  /// No description provided for @scheduleEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit room'**
  String get scheduleEditTitle;

  /// No description provided for @scheduleTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get scheduleTopic;

  /// No description provided for @scheduleTopicPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Give the meeting a name…'**
  String get scheduleTopicPlaceholder;

  /// No description provided for @scheduleDefaultTopic.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s temporary room'**
  String scheduleDefaultTopic(String name);

  /// No description provided for @scheduleStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get scheduleStart;

  /// No description provided for @scheduleStartTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get scheduleStartTime;

  /// No description provided for @scheduleHourUnit.
  ///
  /// In en, this message translates to:
  /// **''**
  String get scheduleHourUnit;

  /// No description provided for @scheduleMinuteUnit.
  ///
  /// In en, this message translates to:
  /// **''**
  String get scheduleMinuteUnit;

  /// No description provided for @scheduleDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get scheduleDuration;

  /// No description provided for @scheduleDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String scheduleDurationMinutes(String count);

  /// No description provided for @scheduleDurationHour.
  ///
  /// In en, this message translates to:
  /// **'{count} hour'**
  String scheduleDurationHour(String count);

  /// No description provided for @scheduleDurationHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String scheduleDurationHours(String count);

  /// No description provided for @scheduleTimezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get scheduleTimezone;

  /// No description provided for @scheduleRemind.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get scheduleRemind;

  /// No description provided for @scheduleRemindAtStart.
  ///
  /// In en, this message translates to:
  /// **'When the meeting starts'**
  String get scheduleRemindAtStart;

  /// No description provided for @scheduleRemindBefore.
  ///
  /// In en, this message translates to:
  /// **'Minutes before start: {count}'**
  String scheduleRemindBefore(String count);

  /// No description provided for @scheduleParticipants.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get scheduleParticipants;

  /// No description provided for @scheduleMembersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} people'**
  String scheduleMembersCount(String count);

  /// No description provided for @scheduleMembersMore.
  ///
  /// In en, this message translates to:
  /// **'{count} people'**
  String scheduleMembersMore(String count);

  /// No description provided for @scheduleParticipantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Participants ({count})'**
  String scheduleParticipantsTitle(String count);

  /// No description provided for @scheduleParticipantsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter a member name'**
  String get scheduleParticipantsPlaceholder;

  /// No description provided for @schedulePickContacts.
  ///
  /// In en, this message translates to:
  /// **'Choose contacts'**
  String get schedulePickContacts;

  /// No description provided for @scheduleClearInput.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get scheduleClearInput;

  /// No description provided for @scheduleAttendeeSearch.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get scheduleAttendeeSearch;

  /// No description provided for @scheduleAttendeeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching contacts'**
  String get scheduleAttendeeEmpty;

  /// No description provided for @scheduleAttendeeCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String scheduleAttendeeCount(String count);

  /// No description provided for @scheduleSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get scheduleSecurity;

  /// No description provided for @scheduleMembers.
  ///
  /// In en, this message translates to:
  /// **'Member management'**
  String get scheduleMembers;

  /// No description provided for @scheduleRoomPassword.
  ///
  /// In en, this message translates to:
  /// **'Room password'**
  String get scheduleRoomPassword;

  /// No description provided for @schedulePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a 6-digit password'**
  String get schedulePasswordHint;

  /// No description provided for @scheduleShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show or hide password'**
  String get scheduleShowPassword;

  /// No description provided for @schedulePassword.
  ///
  /// In en, this message translates to:
  /// **'Meeting password'**
  String get schedulePassword;

  /// No description provided for @scheduleOptionMuteAll.
  ///
  /// In en, this message translates to:
  /// **'Mute all'**
  String get scheduleOptionMuteAll;

  /// No description provided for @scheduleMuteVideo.
  ///
  /// In en, this message translates to:
  /// **'Stop all video'**
  String get scheduleMuteVideo;

  /// No description provided for @scheduleCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get scheduleCancel;

  /// No description provided for @scheduleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get scheduleConfirm;

  /// No description provided for @scheduleSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get scheduleSave;

  /// No description provided for @scheduleCalSun.
  ///
  /// In en, this message translates to:
  /// **'Su'**
  String get scheduleCalSun;

  /// No description provided for @scheduleCalMon.
  ///
  /// In en, this message translates to:
  /// **'Mo'**
  String get scheduleCalMon;

  /// No description provided for @scheduleCalTue.
  ///
  /// In en, this message translates to:
  /// **'Tu'**
  String get scheduleCalTue;

  /// No description provided for @scheduleCalWed.
  ///
  /// In en, this message translates to:
  /// **'We'**
  String get scheduleCalWed;

  /// No description provided for @scheduleCalThu.
  ///
  /// In en, this message translates to:
  /// **'Th'**
  String get scheduleCalThu;

  /// No description provided for @scheduleCalFri.
  ///
  /// In en, this message translates to:
  /// **'Fr'**
  String get scheduleCalFri;

  /// No description provided for @scheduleCalSat.
  ///
  /// In en, this message translates to:
  /// **'Sa'**
  String get scheduleCalSat;

  /// No description provided for @scheduleShareTitleInvite.
  ///
  /// In en, this message translates to:
  /// **'{name} invites you to a meeting'**
  String scheduleShareTitleInvite(String name);

  /// No description provided for @scheduleShareTitleSuccess.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get scheduleShareTitleSuccess;

  /// No description provided for @scheduleShareTitleDetail.
  ///
  /// In en, this message translates to:
  /// **'Meeting details'**
  String get scheduleShareTitleDetail;

  /// No description provided for @scheduleShareRoomName.
  ///
  /// In en, this message translates to:
  /// **'Room name'**
  String get scheduleShareRoomName;

  /// No description provided for @scheduleShareRoomId.
  ///
  /// In en, this message translates to:
  /// **'Room ID'**
  String get scheduleShareRoomId;

  /// No description provided for @scheduleShareAttendees.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get scheduleShareAttendees;

  /// No description provided for @scheduleShareCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy invitation'**
  String get scheduleShareCopyAll;

  /// No description provided for @scheduleCopyRoomId.
  ///
  /// In en, this message translates to:
  /// **'Copy room ID'**
  String get scheduleCopyRoomId;

  /// No description provided for @scheduleCopyPassword.
  ///
  /// In en, this message translates to:
  /// **'Copy password'**
  String get scheduleCopyPassword;

  /// No description provided for @scheduleCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get scheduleCopyLink;

  /// No description provided for @scheduleViewDetail.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get scheduleViewDetail;

  /// No description provided for @scheduleEditRoom.
  ///
  /// In en, this message translates to:
  /// **'Edit room'**
  String get scheduleEditRoom;

  /// No description provided for @scheduleCancelRoom.
  ///
  /// In en, this message translates to:
  /// **'Cancel room'**
  String get scheduleCancelRoom;

  /// No description provided for @scheduleCancelRoomDesc.
  ///
  /// In en, this message translates to:
  /// **'This reservation will be removed from the calendar, and participants will no longer be able to join.'**
  String get scheduleCancelRoomDesc;

  /// No description provided for @scheduleCancelThink.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get scheduleCancelThink;

  /// No description provided for @scheduleCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel room'**
  String get scheduleCancelConfirm;

  /// No description provided for @scheduleCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancel room successfully'**
  String get scheduleCancelled;

  /// No description provided for @scheduleMeetingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Meeting cancelled successfully'**
  String get scheduleMeetingCancelled;

  /// No description provided for @scheduleUpdated.
  ///
  /// In en, this message translates to:
  /// **'Room updated successfully'**
  String get scheduleUpdated;

  /// No description provided for @scheduleNameSep.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get scheduleNameSep;

  /// No description provided for @scheduleTZUTCMinus1200.
  ///
  /// In en, this message translates to:
  /// **'UTC-12:00 (Baker Island)'**
  String get scheduleTZUTCMinus1200;

  /// No description provided for @scheduleTZUTCMinus1100.
  ///
  /// In en, this message translates to:
  /// **'UTC-11:00 (Samoa)'**
  String get scheduleTZUTCMinus1100;

  /// No description provided for @scheduleTZUTCMinus1000.
  ///
  /// In en, this message translates to:
  /// **'UTC-10:00 (Hawaii)'**
  String get scheduleTZUTCMinus1000;

  /// No description provided for @scheduleTZUTCMinus0900.
  ///
  /// In en, this message translates to:
  /// **'UTC-09:00 (Alaska)'**
  String get scheduleTZUTCMinus0900;

  /// No description provided for @scheduleTZUTCMinus0800.
  ///
  /// In en, this message translates to:
  /// **'UTC-08:00 (Los Angeles)'**
  String get scheduleTZUTCMinus0800;

  /// No description provided for @scheduleTZUTCMinus0700.
  ///
  /// In en, this message translates to:
  /// **'UTC-07:00 (Denver)'**
  String get scheduleTZUTCMinus0700;

  /// No description provided for @scheduleTZUTCMinus0600.
  ///
  /// In en, this message translates to:
  /// **'UTC-06:00 (Chicago)'**
  String get scheduleTZUTCMinus0600;

  /// No description provided for @scheduleTZUTCMinus0500.
  ///
  /// In en, this message translates to:
  /// **'UTC-05:00 (New York)'**
  String get scheduleTZUTCMinus0500;

  /// No description provided for @scheduleTZUTCMinus0400.
  ///
  /// In en, this message translates to:
  /// **'UTC-04:00 (Halifax)'**
  String get scheduleTZUTCMinus0400;

  /// No description provided for @scheduleTZUTCMinus0300.
  ///
  /// In en, this message translates to:
  /// **'UTC-03:00 (Buenos Aires)'**
  String get scheduleTZUTCMinus0300;

  /// No description provided for @scheduleTZUTCMinus0200.
  ///
  /// In en, this message translates to:
  /// **'UTC-02:00 (Mid-Atlantic)'**
  String get scheduleTZUTCMinus0200;

  /// No description provided for @scheduleTZUTCMinus0100.
  ///
  /// In en, this message translates to:
  /// **'UTC-01:00 (Azores)'**
  String get scheduleTZUTCMinus0100;

  /// No description provided for @scheduleTZUTCPlus0000.
  ///
  /// In en, this message translates to:
  /// **'UTC+00:00 (London)'**
  String get scheduleTZUTCPlus0000;

  /// No description provided for @scheduleTZUTCPlus0100.
  ///
  /// In en, this message translates to:
  /// **'UTC+01:00 (Berlin)'**
  String get scheduleTZUTCPlus0100;

  /// No description provided for @scheduleTZUTCPlus0200.
  ///
  /// In en, this message translates to:
  /// **'UTC+02:00 (Cairo)'**
  String get scheduleTZUTCPlus0200;

  /// No description provided for @scheduleTZUTCPlus0300.
  ///
  /// In en, this message translates to:
  /// **'UTC+03:00 (Moscow)'**
  String get scheduleTZUTCPlus0300;

  /// No description provided for @scheduleTZUTCPlus0400.
  ///
  /// In en, this message translates to:
  /// **'UTC+04:00 (Dubai)'**
  String get scheduleTZUTCPlus0400;

  /// No description provided for @scheduleTZUTCPlus0500.
  ///
  /// In en, this message translates to:
  /// **'UTC+05:00 (Karachi)'**
  String get scheduleTZUTCPlus0500;

  /// No description provided for @scheduleTZUTCPlus0530.
  ///
  /// In en, this message translates to:
  /// **'UTC+05:30 (Mumbai)'**
  String get scheduleTZUTCPlus0530;

  /// No description provided for @scheduleTZUTCPlus0600.
  ///
  /// In en, this message translates to:
  /// **'UTC+06:00 (Dhaka)'**
  String get scheduleTZUTCPlus0600;

  /// No description provided for @scheduleTZUTCPlus0700.
  ///
  /// In en, this message translates to:
  /// **'UTC+07:00 (Bangkok)'**
  String get scheduleTZUTCPlus0700;

  /// No description provided for @scheduleTZUTCPlus0800.
  ///
  /// In en, this message translates to:
  /// **'UTC+08:00 (Beijing)'**
  String get scheduleTZUTCPlus0800;

  /// No description provided for @scheduleTZUTCPlus0900.
  ///
  /// In en, this message translates to:
  /// **'UTC+09:00 (Tokyo)'**
  String get scheduleTZUTCPlus0900;

  /// No description provided for @scheduleTZUTCPlus1000.
  ///
  /// In en, this message translates to:
  /// **'UTC+10:00 (Sydney)'**
  String get scheduleTZUTCPlus1000;

  /// No description provided for @scheduleTZUTCPlus1100.
  ///
  /// In en, this message translates to:
  /// **'UTC+11:00 (Solomon Islands)'**
  String get scheduleTZUTCPlus1100;

  /// No description provided for @scheduleTZUTCPlus1200.
  ///
  /// In en, this message translates to:
  /// **'UTC+12:00 (Auckland)'**
  String get scheduleTZUTCPlus1200;

  /// No description provided for @scheduleErrorTopic.
  ///
  /// In en, this message translates to:
  /// **'The topic must be {min}–{max} characters.'**
  String scheduleErrorTopic(String min, String max);

  /// No description provided for @scheduleErrorPassword.
  ///
  /// In en, this message translates to:
  /// **'The password must be {length} digits.'**
  String scheduleErrorPassword(String length);

  /// No description provided for @scheduleShareTitleInvitePlain.
  ///
  /// In en, this message translates to:
  /// **'You are invited to a meeting'**
  String get scheduleShareTitleInvitePlain;

  /// No description provided for @scheduleErrorStartTime.
  ///
  /// In en, this message translates to:
  /// **'The start time must be later than now.'**
  String get scheduleErrorStartTime;

  /// No description provided for @whiteboardAnnotation.
  ///
  /// In en, this message translates to:
  /// **'Annotate'**
  String get whiteboardAnnotation;

  /// No description provided for @whiteboardCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get whiteboardCollapse;

  /// No description provided for @whiteboardOpen.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard'**
  String get whiteboardOpen;

  /// No description provided for @whiteboardClose.
  ///
  /// In en, this message translates to:
  /// **'Close whiteboard'**
  String get whiteboardClose;

  /// No description provided for @whiteboardCloseScreenShareFirst.
  ///
  /// In en, this message translates to:
  /// **'Stop screen sharing first'**
  String get whiteboardCloseScreenShareFirst;

  /// No description provided for @whiteboardToolSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get whiteboardToolSelect;

  /// No description provided for @whiteboardToolPen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get whiteboardToolPen;

  /// No description provided for @whiteboardToolLaser.
  ///
  /// In en, this message translates to:
  /// **'Laser'**
  String get whiteboardToolLaser;

  /// No description provided for @whiteboardToolShape.
  ///
  /// In en, this message translates to:
  /// **'Shape'**
  String get whiteboardToolShape;

  /// No description provided for @whiteboardToolArrow.
  ///
  /// In en, this message translates to:
  /// **'Arrow'**
  String get whiteboardToolArrow;

  /// No description provided for @whiteboardToolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get whiteboardToolEraser;

  /// No description provided for @whiteboardToolText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get whiteboardToolText;

  /// No description provided for @whiteboardShapeRect.
  ///
  /// In en, this message translates to:
  /// **'Rectangle'**
  String get whiteboardShapeRect;

  /// No description provided for @whiteboardShapeEllipse.
  ///
  /// In en, this message translates to:
  /// **'Ellipse'**
  String get whiteboardShapeEllipse;

  /// No description provided for @whiteboardShapeLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get whiteboardShapeLine;

  /// No description provided for @whiteboardShapeTriangle.
  ///
  /// In en, this message translates to:
  /// **'Triangle'**
  String get whiteboardShapeTriangle;

  /// No description provided for @whiteboardUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get whiteboardUndo;

  /// No description provided for @whiteboardRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get whiteboardRedo;

  /// No description provided for @whiteboardClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get whiteboardClear;

  /// No description provided for @whiteboardClearAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all annotations?'**
  String get whiteboardClearAllConfirmTitle;

  /// No description provided for @whiteboardClearAllConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'Annotations from all participants will be permanently removed. Continue?'**
  String get whiteboardClearAllConfirmContent;

  /// No description provided for @whiteboardCloseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'End whiteboard?'**
  String get whiteboardCloseConfirmTitle;

  /// No description provided for @whiteboardCloseConfirmContent.
  ///
  /// In en, this message translates to:
  /// **'The whiteboard content cannot be recovered after it ends. Continue?'**
  String get whiteboardCloseConfirmContent;

  /// No description provided for @whiteboardSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get whiteboardSave;

  /// No description provided for @whiteboardOpened.
  ///
  /// In en, this message translates to:
  /// **'Whiteboard opened'**
  String get whiteboardOpened;

  /// No description provided for @whiteboardPenSettings.
  ///
  /// In en, this message translates to:
  /// **'Pen settings'**
  String get whiteboardPenSettings;

  /// No description provided for @whiteboardStrokeWidth.
  ///
  /// In en, this message translates to:
  /// **'Stroke'**
  String get whiteboardStrokeWidth;

  /// No description provided for @whiteboardLineType.
  ///
  /// In en, this message translates to:
  /// **'Line type'**
  String get whiteboardLineType;

  /// No description provided for @whiteboardColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get whiteboardColor;

  /// No description provided for @whiteboardObjectEraser.
  ///
  /// In en, this message translates to:
  /// **'Object eraser'**
  String get whiteboardObjectEraser;

  /// No description provided for @whiteboardPixelEraser.
  ///
  /// In en, this message translates to:
  /// **'Pixel eraser'**
  String get whiteboardPixelEraser;

  /// No description provided for @whiteboardSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get whiteboardSolid;

  /// No description provided for @whiteboardDashed.
  ///
  /// In en, this message translates to:
  /// **'Dashed'**
  String get whiteboardDashed;

  /// No description provided for @whiteboardEnterText.
  ///
  /// In en, this message translates to:
  /// **'Enter text'**
  String get whiteboardEnterText;

  /// No description provided for @userPickerPeopleUnit.
  ///
  /// In en, this message translates to:
  /// **'people'**
  String get userPickerPeopleUnit;

  /// No description provided for @userPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select contacts'**
  String get userPickerTitle;

  /// No description provided for @userPickerInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get userPickerInvite;

  /// No description provided for @userPickerInviteCount.
  ///
  /// In en, this message translates to:
  /// **'Invite ({count})'**
  String userPickerInviteCount(String count);

  /// No description provided for @userPickerSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String userPickerSelectedCount(String count);

  /// No description provided for @userPickerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get userPickerClear;

  /// No description provided for @userPickerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get userPickerRemove;

  /// No description provided for @userPickerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get userPickerBack;

  /// No description provided for @userPickerPickedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select contacts on the left'**
  String get userPickerPickedEmpty;

  /// No description provided for @invitationRoomName.
  ///
  /// In en, this message translates to:
  /// **'Meeting topic'**
  String get invitationRoomName;

  /// No description provided for @invitationTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get invitationTime;

  /// No description provided for @invitationRoomId.
  ///
  /// In en, this message translates to:
  /// **'Meeting ID'**
  String get invitationRoomId;

  /// No description provided for @invitationLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get invitationLink;

  /// No description provided for @captionLanguageAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-detect (Chinese/English)'**
  String get captionLanguageAuto;

  /// No description provided for @captionLanguageZhHans.
  ///
  /// In en, this message translates to:
  /// **'简体中文(Chinese)'**
  String get captionLanguageZhHans;

  /// No description provided for @captionLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English(English)'**
  String get captionLanguageEn;

  /// No description provided for @captionLanguageYue.
  ///
  /// In en, this message translates to:
  /// **'粵語(Cantonese)'**
  String get captionLanguageYue;

  /// No description provided for @captionLanguageVi.
  ///
  /// In en, this message translates to:
  /// **'Tiếng Việt(Vietnamese)'**
  String get captionLanguageVi;

  /// No description provided for @captionLanguageJa.
  ///
  /// In en, this message translates to:
  /// **'日本語(Japanese)'**
  String get captionLanguageJa;

  /// No description provided for @captionLanguageKo.
  ///
  /// In en, this message translates to:
  /// **'한국어(Korean)'**
  String get captionLanguageKo;

  /// No description provided for @captionLanguageId.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Indonesia(Indonesian)'**
  String get captionLanguageId;

  /// No description provided for @captionLanguageTh.
  ///
  /// In en, this message translates to:
  /// **'ภาษาไทย(Thai)'**
  String get captionLanguageTh;

  /// No description provided for @captionLanguagePt.
  ///
  /// In en, this message translates to:
  /// **'Português(Portuguese)'**
  String get captionLanguagePt;

  /// No description provided for @captionLanguageTr.
  ///
  /// In en, this message translates to:
  /// **'Türkçe(Turkish)'**
  String get captionLanguageTr;

  /// No description provided for @captionLanguageAr.
  ///
  /// In en, this message translates to:
  /// **'العربية(Arabic)'**
  String get captionLanguageAr;

  /// No description provided for @captionLanguageEs.
  ///
  /// In en, this message translates to:
  /// **'Español(Spanish)'**
  String get captionLanguageEs;

  /// No description provided for @captionLanguageHi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी(Hindi)'**
  String get captionLanguageHi;

  /// No description provided for @captionLanguageFr.
  ///
  /// In en, this message translates to:
  /// **'Français(French)'**
  String get captionLanguageFr;

  /// No description provided for @captionLanguageMs.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Melayu(Malay)'**
  String get captionLanguageMs;

  /// No description provided for @captionLanguageFil.
  ///
  /// In en, this message translates to:
  /// **'Filipino(Filipino)'**
  String get captionLanguageFil;

  /// No description provided for @captionLanguageDe.
  ///
  /// In en, this message translates to:
  /// **'Deutsch(German)'**
  String get captionLanguageDe;

  /// No description provided for @captionLanguageIt.
  ///
  /// In en, this message translates to:
  /// **'Italiano(Italian)'**
  String get captionLanguageIt;

  /// No description provided for @captionLanguageRu.
  ///
  /// In en, this message translates to:
  /// **'Русский(Russian)'**
  String get captionLanguageRu;

  /// No description provided for @captionGroupTranscription.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get captionGroupTranscription;

  /// No description provided for @captionGroupTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get captionGroupTranslation;

  /// No description provided for @captionGroupCaption.
  ///
  /// In en, this message translates to:
  /// **'Captions'**
  String get captionGroupCaption;

  /// No description provided for @captionClose.
  ///
  /// In en, this message translates to:
  /// **'Hide live captions'**
  String get captionClose;

  /// No description provided for @captionDragHint.
  ///
  /// In en, this message translates to:
  /// **'Hold to drag. Double-click to reset.'**
  String get captionDragHint;

  /// No description provided for @captionFontLarge.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get captionFontLarge;

  /// No description provided for @captionFontMedium.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get captionFontMedium;

  /// No description provided for @captionFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get captionFontSize;

  /// No description provided for @captionFontSmall.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get captionFontSmall;

  /// No description provided for @captionSettings.
  ///
  /// In en, this message translates to:
  /// **'Caption and translation settings'**
  String get captionSettings;

  /// No description provided for @captionShowBilingual.
  ///
  /// In en, this message translates to:
  /// **'Show bilingual captions'**
  String get captionShowBilingual;

  /// No description provided for @captionShowFloating.
  ///
  /// In en, this message translates to:
  /// **'Show live captions'**
  String get captionShowFloating;

  /// No description provided for @captionSourceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Source language'**
  String get captionSourceLanguage;

  /// No description provided for @captionTargetLanguage.
  ///
  /// In en, this message translates to:
  /// **'Target language'**
  String get captionTargetLanguage;

  /// No description provided for @captionTitle.
  ///
  /// In en, this message translates to:
  /// **'Captions'**
  String get captionTitle;

  /// No description provided for @captionLive.
  ///
  /// In en, this message translates to:
  /// **'Live captions'**
  String get captionLive;

  /// No description provided for @captionLiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Only affects your view'**
  String get captionLiveDesc;

  /// No description provided for @loginAgreementPrefix.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the'**
  String get loginAgreementPrefix;

  /// No description provided for @loginAgreementRequired.
  ///
  /// In en, this message translates to:
  /// **'Please check the Privacy Policy and User Agreement'**
  String get loginAgreementRequired;

  /// No description provided for @loginAnd.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get loginAnd;

  /// No description provided for @loginBrandLine.
  ///
  /// In en, this message translates to:
  /// **'Start a meeting, or join one'**
  String get loginBrandLine;

  /// No description provided for @loginFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to log in. Please try again.'**
  String get loginFailed;

  /// No description provided for @loginExpiredDescription.
  ///
  /// In en, this message translates to:
  /// **'Your login has expired. Please log in again to keep your account secure.'**
  String get loginExpiredDescription;

  /// No description provided for @loginExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Login expired'**
  String get loginExpiredTitle;

  /// No description provided for @loginKickedOfflineDescription.
  ///
  /// In en, this message translates to:
  /// **'Your account was just used to log in on another device, so this device has been signed out. If this wasn\'t you, please review your account security.'**
  String get loginKickedOfflineDescription;

  /// No description provided for @loginKickedOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get loginKickedOfflineTitle;

  /// No description provided for @loginLead.
  ///
  /// In en, this message translates to:
  /// **'Continue with a phone number or UserID'**
  String get loginLead;

  /// No description provided for @loginCodePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Please enter verification code'**
  String get loginCodePlaceholder;

  /// No description provided for @loginPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get loginPhoneNumber;

  /// No description provided for @loginPhoneNumberPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Please enter phone number'**
  String get loginPhoneNumberPlaceholder;

  /// No description provided for @loginPhoneVerification.
  ///
  /// In en, this message translates to:
  /// **'Phone verification'**
  String get loginPhoneVerification;

  /// No description provided for @loginPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get loginPrivacyPolicy;

  /// No description provided for @loginSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get loginSendCode;

  /// No description provided for @loginTermsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get loginTermsOfService;

  /// No description provided for @loginUserIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'UserID may contain only letters, numbers, underscores, and hyphens, and must not exceed 32 bytes'**
  String get loginUserIdInvalid;

  /// No description provided for @loginUserIdLead.
  ///
  /// In en, this message translates to:
  /// **'Continue with UserID'**
  String get loginUserIdLead;

  /// No description provided for @loginUserIdPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Please enter UserID'**
  String get loginUserIdPlaceholder;

  /// No description provided for @loginVerificationCode.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get loginVerificationCode;

  /// No description provided for @roomInviteAcceptJoin.
  ///
  /// In en, this message translates to:
  /// **'Accept and join'**
  String get roomInviteAcceptJoin;

  /// No description provided for @roomInviteDecline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get roomInviteDecline;

  /// No description provided for @roomInviteInvitesYou.
  ///
  /// In en, this message translates to:
  /// **'invites you to join the meeting'**
  String get roomInviteInvitesYou;

  /// No description provided for @roomInviteTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Invite timed out'**
  String get roomInviteTimedOut;

  /// No description provided for @transcriptionClose.
  ///
  /// In en, this message translates to:
  /// **'Hide transcript'**
  String get transcriptionClose;

  /// No description provided for @transcriptionCopiedAll.
  ///
  /// In en, this message translates to:
  /// **'Copied {count} transcript entries'**
  String transcriptionCopiedAll(String count);

  /// No description provided for @transcriptionCopiedResults.
  ///
  /// In en, this message translates to:
  /// **'Copied {count} search results'**
  String transcriptionCopiedResults(String count);

  /// No description provided for @transcriptionCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy the full transcript'**
  String get transcriptionCopyAll;

  /// No description provided for @transcriptionCopyResults.
  ///
  /// In en, this message translates to:
  /// **'Copy search results'**
  String get transcriptionCopyResults;

  /// No description provided for @transcriptionEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Speech will appear here as people talk'**
  String get transcriptionEmptyHint;

  /// No description provided for @transcriptionNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No matching transcript'**
  String get transcriptionNoMatch;

  /// No description provided for @transcriptionOff.
  ///
  /// In en, this message translates to:
  /// **'Transcription is off for this room'**
  String get transcriptionOff;

  /// No description provided for @transcriptionOnForRoom.
  ///
  /// In en, this message translates to:
  /// **'Transcription is on for this room'**
  String get transcriptionOnForRoom;

  /// No description provided for @transcriptionOpen.
  ///
  /// In en, this message translates to:
  /// **'Show transcript'**
  String get transcriptionOpen;

  /// No description provided for @transcriptionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get transcriptionSearch;

  /// No description provided for @transcriptionSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search transcript'**
  String get transcriptionSearchPlaceholder;

  /// No description provided for @transcriptionStart.
  ///
  /// In en, this message translates to:
  /// **'Start transcription'**
  String get transcriptionStart;

  /// No description provided for @transcriptionStartConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get transcriptionStartConfirm;

  /// No description provided for @transcriptionStartContent.
  ///
  /// In en, this message translates to:
  /// **'This applies to the whole room. Speech will be transcribed, and all participants can view live captions and the transcript.'**
  String get transcriptionStartContent;

  /// No description provided for @transcriptionStartShowMine.
  ///
  /// In en, this message translates to:
  /// **'Also show captions for me'**
  String get transcriptionStartShowMine;

  /// No description provided for @transcriptionStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start transcription?'**
  String get transcriptionStartTitle;

  /// No description provided for @transcriptionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop transcription'**
  String get transcriptionStop;

  /// No description provided for @transcriptionStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get transcriptionStopConfirm;

  /// No description provided for @transcriptionStopContent.
  ///
  /// In en, this message translates to:
  /// **'This applies to the whole room. Live captions will stop for all participants and the transcript will no longer update. Existing transcript stays available.'**
  String get transcriptionStopContent;

  /// No description provided for @transcriptionStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop transcription?'**
  String get transcriptionStopTitle;

  /// No description provided for @transcriptionWaitHost.
  ///
  /// In en, this message translates to:
  /// **'Available after the host starts transcription'**
  String get transcriptionWaitHost;

  /// No description provided for @transcriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get transcriptionTitle;

  /// No description provided for @transcriptionRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Room transcription'**
  String get transcriptionRoomTitle;

  /// No description provided for @transcriptionRoomDesc.
  ///
  /// In en, this message translates to:
  /// **'Applies to everyone in the room'**
  String get transcriptionRoomDesc;

  /// No description provided for @transcriptionViewDesc.
  ///
  /// In en, this message translates to:
  /// **'See the full transcript'**
  String get transcriptionViewDesc;

  /// No description provided for @micSettings.
  ///
  /// In en, this message translates to:
  /// **'Mic settings'**
  String get micSettings;

  /// No description provided for @cameraSettings.
  ///
  /// In en, this message translates to:
  /// **'Camera settings'**
  String get cameraSettings;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get switchLanguage;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'RoomKit'**
  String get appTitle;

  /// No description provided for @notAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get notAvailableYet;

  /// No description provided for @roomChatImagePreview.
  ///
  /// In en, this message translates to:
  /// **'Image preview'**
  String get roomChatImagePreview;

  /// No description provided for @roomChatMediaUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Media is not ready yet'**
  String get roomChatMediaUnavailable;

  /// No description provided for @roomChatUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This message type can\'t be viewed yet'**
  String get roomChatUnsupported;

  /// No description provided for @roomChatMutedSendFailed.
  ///
  /// In en, this message translates to:
  /// **'You have been muted and cannot send messages'**
  String get roomChatMutedSendFailed;

  /// No description provided for @roomChatSensitiveWord.
  ///
  /// In en, this message translates to:
  /// **'The message contains sensitive words'**
  String get roomChatSensitiveWord;

  /// No description provided for @roomChatNotInGroup.
  ///
  /// In en, this message translates to:
  /// **'You are no longer in the meeting chat'**
  String get roomChatNotInGroup;

  /// No description provided for @roomChatVideoSizeExceeded.
  ///
  /// In en, this message translates to:
  /// **'The video is too large to send'**
  String get roomChatVideoSizeExceeded;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
