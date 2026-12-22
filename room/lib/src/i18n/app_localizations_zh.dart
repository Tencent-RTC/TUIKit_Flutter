// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get roomCommonConfirm => '确定';

  @override
  String get roomCommonCancel => '取消';

  @override
  String get roomCommonGotIt => '我知道了';

  @override
  String get roomCommonNotification => '通知';

  @override
  String get roomCommonClose => '关闭';

  @override
  String get roomCommonPleaseSelect => '请选择';

  @override
  String get roomCommonCopy => '复制';

  @override
  String get roomCommonCopied => '已复制';

  @override
  String get roomCommonFailureCopy => '复制失败';

  @override
  String get roomInfoHost => '主持人';

  @override
  String get roomInfoInvitation => '复制邀请信息';

  @override
  String roomInfoInvitationRoomId(String id) {
    return '会议号：$id';
  }

  @override
  String roomInfoInvitationPassword(String password) {
    return '密码：$password';
  }

  @override
  String roomInfoInvitationLink(String link) {
    return '链接：$link';
  }

  @override
  String roomInfoNameYou(String name) {
    return '$name（我）';
  }

  @override
  String get networkGood => '良好';

  @override
  String get networkFair => '一般';

  @override
  String get networkWeak => '较弱';

  @override
  String get networkDisconnected => '已断开';

  @override
  String get networkLatency => '延迟';

  @override
  String get networkPacketLoss => '丢包率';

  @override
  String get roomChatTitle => '聊天';

  @override
  String get roomChatInputPlaceholder => '说点什么...';

  @override
  String get roomChatRecall => '撤回';

  @override
  String get roomChatDelete => '删除';

  @override
  String get roomChatRecallSuccess => '已撤回';

  @override
  String get roomChatDeleteSuccess => '已删除';

  @override
  String get roomChatFailureSend => '发送失败';

  @override
  String roomChatRecalled(String name) {
    return '$name 撤回了一条消息';
  }

  @override
  String get roomChatYouRecalled => '你撤回了一条消息';

  @override
  String get roomChatReedit => '重新编辑';

  @override
  String get roomChatEmpty => '暂无消息';

  @override
  String get roomChatEmptyHint => '可以在这里和参会成员聊天';

  @override
  String get roomChatUnmutedToast => '您已解除禁言';

  @override
  String get roomChatMutedPlaceholder => '你已被禁言';

  @override
  String get roomChatMutedAllPlaceholder => '全员禁言中';

  @override
  String get roomChatDownloadSuccess => '已下载';

  @override
  String get roomChatRetry => '重发';

  @override
  String get roomChatDownload => '下载';

  @override
  String get roomChatFileFallback => '文件';

  @override
  String get roomChatImageAlt => '图片';

  @override
  String get roomChatEmoji => '表情';

  @override
  String get roomChatFile => '文件';

  @override
  String get roomChatImage => '图片';

  @override
  String get roomChatVideo => '视频';

  @override
  String get roomChatResendConfirmMessage => '确定重新发送这条消息?';

  @override
  String get roomChatAttachment => '附件';

  @override
  String get roomChatResent => '消息已重新发送';

  @override
  String get roomChatSending => '发送中…';

  @override
  String get participantsSearchPlaceholder => '搜索';

  @override
  String get participantsPanel => '参会者';

  @override
  String get participantsContactInvited => '已邀请';

  @override
  String get participantsContactEmpty => '暂无数据';

  @override
  String get participantsNameSeparator => '、';

  @override
  String participantsCallStarted(String name) {
    return '正在呼叫 $name';
  }

  @override
  String get participantsAudioDisable => '关闭麦克风';

  @override
  String get participantsAudioAllow => '请求打开麦克风';

  @override
  String participantsUnmuteRequested(String name) {
    return '已请求 $name 打开麦克风';
  }

  @override
  String get participantsVideoAllow => '请求打开摄像头';

  @override
  String participantsCamRequested(String name) {
    return '已请求 $name 打开摄像头';
  }

  @override
  String get participantsRenamePlaceholder => '请输入用户名';

  @override
  String get participantsConfirm => '确定';

  @override
  String get participantsInvite => '邀请';

  @override
  String get participantsOwner => '主持人';

  @override
  String get participantsAdmin => '管理员';

  @override
  String get participantsMe => '我';

  @override
  String get participantsMuteAll => '全体静音';

  @override
  String get participantsUnmuteAll => '解除全体静音';

  @override
  String get participantsCamOffAll => '全体禁画';

  @override
  String get participantsCamOnAll => '解除全体禁画';

  @override
  String get participantsMuteAllDone => '已开启全体静音';

  @override
  String get participantsUnmuteAllDone => '已解除全体静音';

  @override
  String get participantsCamOffAllDone => '已开启全体禁画';

  @override
  String get participantsCamOnAllDone => '已解除全体禁画';

  @override
  String get participantsChatMute => '禁言';

  @override
  String get participantsChatUnmute => '解除禁言';

  @override
  String get participantsKick => '踢出房间';

  @override
  String get participantsTransferOwner => '转交主持人';

  @override
  String get participantsSetAdmin => '设为管理员';

  @override
  String get participantsRevokeAdmin => '撤销管理员';

  @override
  String get participantsRename => '修改名称';

  @override
  String get participantsTransferOwnerConfirm => '转交';

  @override
  String get participantsJoined => '已进入';

  @override
  String get participantsCall => '呼叫';

  @override
  String get participantsCalling => '呼叫中';

  @override
  String get participantsCallAll => '呼叫全部';

  @override
  String get participantsShareEveryone => '全体成员可共享屏幕';

  @override
  String get participantsShareOwnerOnly => '仅主持人/管理员可共享屏幕';

  @override
  String participantsMuteDone(String name) {
    return '已关闭 $name 的麦克风';
  }

  @override
  String participantsCamStopDone(String name) {
    return '已关闭 $name 的摄像头';
  }

  @override
  String participantsSetAdminDone(String name) {
    return '已将 $name 设为管理员';
  }

  @override
  String participantsRevokeAdminDone(String name) {
    return '已将$name的管理员身份撤回';
  }

  @override
  String get participantsFailureAdminLimit => '设为管理员失败，管理员人数已达上限';

  @override
  String participantsChatMuted(String name) {
    return '已禁言 $name';
  }

  @override
  String participantsChatUnmuted(String name) {
    return '已解除 $name 禁言';
  }

  @override
  String participantsShareRequested(String name) {
    return '已请求 $name 开启屏幕共享';
  }

  @override
  String participantsShareStopped(String name) {
    return '已停止 $name 的共享';
  }

  @override
  String participantsTransferOwnerMessage(String name) {
    return '确定将主持人转交给 $name？转交后你将变为普通成员。';
  }

  @override
  String participantsKickMessage(String name) {
    return '确定将 $name 踢出房间？';
  }

  @override
  String participantsTransferOwnerDone(String name) {
    return '已将主持人转交给 $name';
  }

  @override
  String participantsKickDone(String name) {
    return '已将 $name 踢出房间';
  }

  @override
  String get participantsRenameDone => '名称修改成功';

  @override
  String get participantsSharing => '共享中';

  @override
  String get participantsPending => '待进入';

  @override
  String get participantsCallAllTip => '呼叫全部待进入成员';

  @override
  String get participantsNoAnswer => '对方未接通/暂不入会';

  @override
  String get participantsMuteAllChat => '全体禁言';

  @override
  String get participantsUnmuteAllChat => '解除全体禁言';

  @override
  String get participantsAllChatMuted => '已开启全体禁言';

  @override
  String get participantsAllChatUnmuted => '已解除全体禁言';

  @override
  String get participantsShareOwnerOnlyDone => '已设为仅主持人/管理员可共享屏幕';

  @override
  String get participantsShareEveryoneDone => '已允许全体成员共享屏幕';

  @override
  String get participantsSearchEmpty => '未找到相关成员';

  @override
  String get participantsClearSearch => '清空搜索';

  @override
  String get participantsMicClosed => '麦克风已关闭';

  @override
  String get participantsMicOpened => '麦克风已打开';

  @override
  String get participantsCamOpened => '摄像头已打开';

  @override
  String get participantsCamClosed => '摄像头已关闭';

  @override
  String get participantsRenameDesc => '其他参会者将看到这个显示名称';

  @override
  String participantsJoinedCount(String count) {
    return '已入会 ($count)';
  }

  @override
  String participantsNotJoinedCount(String count) {
    return '未入会 ($count)';
  }

  @override
  String participantsSearchEmptyDesc(String query) {
    return '没有与“$query”匹配的成员';
  }

  @override
  String get participantsWaitingEmpty => '没有待进入的成员';

  @override
  String get participantsEmpty => '暂无成员';

  @override
  String get participantsInviteNoContacts => '请先选择联系人';

  @override
  String participantsPanelCount(String count) {
    return '参会者（$count）';
  }

  @override
  String get participantsMicOpen => '打开麦克风';

  @override
  String get participantsMicClose => '关闭麦克风';

  @override
  String get participantsCamOpen => '打开摄像头';

  @override
  String get participantsCamClose => '关闭摄像头';

  @override
  String get participantsVideoDisable => '关闭摄像头';

  @override
  String get participantsKickConfirm => '踢出';

  @override
  String get roomMiniSharing => '屏幕共享中';

  @override
  String get roomMiniRestore => '返回主界面';

  @override
  String get roomMore => '更多';

  @override
  String get roomPip => '悬浮小窗';

  @override
  String get roomFullscreen => '全屏';

  @override
  String get roomChatPanel => '会议聊天';

  @override
  String get roomLeave => '离开会议';

  @override
  String get roomEnd => '结束会议';

  @override
  String get roomEndHint => '所有人将退出';

  @override
  String get roomLeaveHint => '仅自己退出';

  @override
  String get roomEndedDone => '已结束会议';

  @override
  String get roomRoomEnded => '主持人已结束会议';

  @override
  String get roomLeft => '已离开会议';

  @override
  String get roomMeetingInProgress => '会议进行中';

  @override
  String get roomPipOff => '已关闭悬浮小窗';

  @override
  String get roomPipOn => '已开启悬浮小窗';

  @override
  String get roomRejoin => '重新入会';

  @override
  String get roomViewSharingScreen => '正在屏幕共享';

  @override
  String get roomViewPrevPage => '上一页';

  @override
  String get roomViewNextPage => '下一页';

  @override
  String get roomViewSharePaused => '已暂停';

  @override
  String get roomViewAutoplayCta => '点击任意位置继续';

  @override
  String get roomViewAutoplayDesc => '浏览器需要一次点击才能播放视频流';

  @override
  String get roomViewAutoplayHint => '点击后所有参会者画面将自动恢复';

  @override
  String get roomViewAutoplayTitle => '点击页面继续播放';

  @override
  String get roomNotificationsBecomeOwner => '您已成为主持人';

  @override
  String get roomNotificationsBecomeAdmin => '您已成为管理员';

  @override
  String get roomNotificationsAdminRevoked => '您的管理员身份被收回';

  @override
  String get roomNotificationsKickedByAdmin => '您已被主持人移出房间';

  @override
  String get roomNotificationsReplacedByAnotherDevice => '您的账号已在其他设备登录';

  @override
  String get roomNotificationsKickedByServer => '您已被服务器移出房间';

  @override
  String get roomNotificationsConnectionTimeout => '网络连接超时，已退出会议';

  @override
  String get roomNotificationsInvalidStatusOnReconnect => '房间已解散或您在离线期间已被移出';

  @override
  String get roomNotificationsRoomLimitExceeded => '房间人数已达上限，无法加入';

  @override
  String get roomNotificationsDefaultKickedOut => '您已被移出房间';

  @override
  String roomNotificationsMicrophoneClosed(String operatorName) {
    return '$operatorName已关闭您的麦克风';
  }

  @override
  String roomNotificationsCameraClosed(String operatorName) {
    return '$operatorName已关闭您的摄像头';
  }

  @override
  String roomNotificationsScreenShareClosed(String operatorName) {
    return '$operatorName已停止您的屏幕共享';
  }

  @override
  String get roomNotificationsMessageMuted => '您已被禁止文字聊天';

  @override
  String get roomNotificationsMessageUnmuted => '您已被允许文字聊天';

  @override
  String get roomNotificationsAllMicrophonesDisabled => '已静音所有成员，麦克风已禁用';

  @override
  String get roomNotificationsAllMicrophonesEnabled => '已允许成员开启麦克风';

  @override
  String get roomNotificationsAllCamerasDisabled => '已关闭所有成员视频，摄像头已禁用';

  @override
  String get roomNotificationsAllCamerasEnabled => '已允许成员开启视频';

  @override
  String get roomNotificationsAllScreenSharesDisabled => '已禁止成员屏幕共享';

  @override
  String get roomNotificationsAllScreenSharesEnabled => '已允许成员开启屏幕共享';

  @override
  String get roomNotificationsAllMessagesDisabled => '已禁止成员文字聊天';

  @override
  String get roomNotificationsAllMessagesEnabled => '已允许成员文字聊天';

  @override
  String roomNotificationsMicrophoneInvitationReceived(String senderName) {
    return '$senderName邀请您开启麦克风';
  }

  @override
  String roomNotificationsCameraInvitationReceived(String senderName) {
    return '$senderName邀请您打开摄像头';
  }

  @override
  String roomNotificationsScreenShareInvitationReceived(String senderName) {
    return '$senderName邀请您开启屏幕共享';
  }

  @override
  String get roomNotificationsOpenMicrophone => '开启麦克风';

  @override
  String get roomNotificationsOpenCamera => '打开摄像头';

  @override
  String get roomNotificationsOpenScreenShare => '开启屏幕共享';

  @override
  String get roomNotificationsKeepMute => '保持关闭';

  @override
  String get roomNotificationsKeepOff => '保持关闭';

  @override
  String get roomNotificationsMicrophone => '麦克风';

  @override
  String get roomNotificationsCamera => '摄像头';

  @override
  String get roomNotificationsScreenShare => '屏幕共享';

  @override
  String roomNotificationsDeviceRequestRejected(String deviceType) {
    return '您的$deviceType请求已被拒绝';
  }

  @override
  String get roomErrorFailureDefault => '操作失败，请稍后重试';

  @override
  String get roomErrorFailureInvalidParameter => '请求参数错误，请稍后重试';

  @override
  String get roomErrorFailureServer => '服务器异常，请稍后重试';

  @override
  String get roomErrorFailureTooFrequent => '操作频繁，请稍后重试';

  @override
  String get roomErrorFailureNotLoggedIn => '未登录，请先登录';

  @override
  String get roomErrorFailurePackage => '功能未开通';

  @override
  String get layoutGrid => '一屏九等分';

  @override
  String get layoutGalleryRight => '右侧成员列表';

  @override
  String get layoutGalleryTop => '顶部成员列表';

  @override
  String get layoutTitle => '视图布局';

  @override
  String get screenShareShare => '共享';

  @override
  String get screenShareStop => '停止共享';

  @override
  String get screenShareSafetyTitle => '安全提醒';

  @override
  String get screenShareSafetyMessage =>
      '共享屏幕时可能会泄露短信验证码、密码等隐私信息，造成财产损失，请警惕各种诈骗行为。';

  @override
  String get screenShareContinue => '继续共享';

  @override
  String get screenShareSharingPhone => '正在共享手机屏幕';

  @override
  String get screenShareLive => '共享中';

  @override
  String get screenShareSharingPhoneHint => '你已切换至应用外共享模式，手机上的所有画面将实时共享给参会者。';

  @override
  String get screenShareStartTitle => '开始共享';

  @override
  String get screenShareStartMessage => '确定开始共享屏幕？其他参会者将看到你的屏幕内容。';

  @override
  String get screenShareStartConfirm => '开始共享';

  @override
  String get screenShareStopTitle => '结束共享';

  @override
  String get screenShareStopMessage => '确定结束共享？其他参会者将无法继续看到你的共享内容。';

  @override
  String get screenShareStopConfirm => '结束共享';

  @override
  String get screenShareStarted => '已开始共享';

  @override
  String get screenShareStopped => '你已停止共享';

  @override
  String get screenShareSharing => '正在共享屏幕';

  @override
  String get screenShareFailureRemoteSharing => '其他参会者正在共享屏幕';

  @override
  String get screenShareFailureOwnerAdminOnly => '当前仅主持人/管理员可以共享屏幕';

  @override
  String get screenShareFailureFailed => '屏幕共享失败，请稍后重试';

  @override
  String get screenShareFailureUnsupported => '屏幕共享失败，当前版本暂不支持';

  @override
  String get screenSharePickTitle => '选择共享内容';

  @override
  String get screenShareScreen1 => '桌面1';

  @override
  String get screenShareScreen2 => '桌面2';

  @override
  String get screenShareAll => '全部';

  @override
  String get screenShareTabWhiteboard => '白板';

  @override
  String get screenShareScreen => '屏幕';

  @override
  String get screenSharePaused => '已暂停共享';

  @override
  String get screenShareResumed => '已恢复共享';

  @override
  String get screenShareNew => '新的共享';

  @override
  String get screenShareGoShare => '返回屏幕共享';

  @override
  String get screenSharePauseShare => '暂停共享';

  @override
  String get screenShareResumeShare => '继续共享';

  @override
  String get screenShareVideoWindowCollapse => '收起';

  @override
  String get screenShareVideoWindowExpand => '展开';

  @override
  String get cloudRecordingRecordLabel => '录制';

  @override
  String get cloudRecordingRecordingLabel => '录制中';

  @override
  String get cloudRecordingStartTitle => '是否开启云端录制？';

  @override
  String get cloudRecordingStartContent =>
      '开启后，将录制房间中的音视频画面、共享屏幕内容到云端，并告知所有参会成员';

  @override
  String get cloudRecordingStartConfirm => '开启录制';

  @override
  String get cloudRecordingNotifyTitle => '云端录制中';

  @override
  String cloudRecordingNotifyContent(String name) {
    return '$name开启了云端录制，房间中的音视频画面、共享屏幕内容将会被录制。如果留在房间中，表示您同意录制。';
  }

  @override
  String get cloudRecordingNotifyConfirm => '我知道了';

  @override
  String get cloudRecordingNotifyCancel => '离开房间';

  @override
  String get cloudRecordingStopTitle => '结束云端录制？';

  @override
  String get cloudRecordingStopContent =>
      '结束录制后，将停止录制房间中的音视频画面、共享屏幕内容到云端，并告知所有参会成员';

  @override
  String get cloudRecordingStopConfirm => '结束录制';

  @override
  String get cloudRecordingFailureNotEnabled => '开始录制失败，录制功能未开通';

  @override
  String get cloudRecordingEndTitle => '云端录制已结束';

  @override
  String get cloudRecordingStartedToast => '录制已开始 · 云端保存';

  @override
  String get cloudRecordingStoppedToast => '录制已停止';

  @override
  String get deviceMicrophone => '麦克风';

  @override
  String get deviceSpeaker => '扬声器';

  @override
  String get deviceMute => '静音';

  @override
  String get deviceSpeakerTest => '扬声器测试';

  @override
  String get deviceSpeakerTestHint => '播放一段提示音';

  @override
  String get deviceCamera => '摄像头';

  @override
  String get deviceResolution => '分辨率';

  @override
  String get deviceMirror => '画面镜像';

  @override
  String get deviceCamOpen => '打开摄像头';

  @override
  String get deviceCamClose => '关闭摄像头';

  @override
  String get deviceAllCamDisabled => '全员禁画中，无法打开摄像头';

  @override
  String get deviceMicOpen => '打开麦克风';

  @override
  String get deviceMicClose => '关闭麦克风';

  @override
  String get deviceAllMicDisabled => '全员静音中，无法打开麦克风';

  @override
  String get deviceFaultOpenSystemSettings => '前往系统设置';

  @override
  String get deviceFaultGotIt => '我知道了';

  @override
  String get deviceFaultOpenSettingsToast => '请在系统设置中开启权限后返回';

  @override
  String get deviceFaultNameCam => '摄像头';

  @override
  String get deviceFaultNameMic => '麦克风';

  @override
  String deviceFaultNoDeviceTitle(String device) {
    return '未检测到$device';
  }

  @override
  String deviceFaultStartFailedTitle(String device) {
    return '$device启动失败';
  }

  @override
  String get deviceAINoiseReduction => 'AI 降噪';

  @override
  String get deviceAINoiseReductionHint => '默认关闭，开启后抑制背景噪音';

  @override
  String get deviceEarpiece => '听筒';

  @override
  String get deviceFlipCamera => '翻转摄像头';

  @override
  String get deviceCameraFront => '已切换为前置摄像头';

  @override
  String get deviceCameraBack => '已切换为后置摄像头';

  @override
  String get devicePermissionHint => '浏览器会向你请求设备权限。';

  @override
  String get devicePermissionJoinWithAudio => '加入后声音直接接入';

  @override
  String get devicePermissionJoinWithVideo => '加入后画面直接开启';

  @override
  String get devicePermissionNotNow => '先不打开，稍后再说';

  @override
  String get devicePermissionPrivacy => '音视频数据仅本次会议使用，不做任何存储。';

  @override
  String get devicePermissionTitle => '授权摄像头和麦克风';

  @override
  String get devicePermissionUseCamMic => '使用摄像头和麦克风';

  @override
  String get devicePermissionUseCamera => '使用摄像头';

  @override
  String get devicePermissionUseMic => '使用麦克风';

  @override
  String deviceFaultMobileSystemTitle(String device) {
    return '无法使用$device';
  }

  @override
  String deviceFaultMobileSystemBody(String device) {
    return '需要在系统设置中允许本 App 访问$device，开启后返回即可使用';
  }

  @override
  String deviceFaultMobileBusyTitle(String device) {
    return '$device正被占用';
  }

  @override
  String deviceFaultMobileBusyBody(String device) {
    return '结束通话或关闭正在使用$device的应用后重试';
  }

  @override
  String get deviceFaultMobileFailBody => '请稍后重试';

  @override
  String get deviceFaultMobileFailRestartBody => '请重启 App 后再试';

  @override
  String get deviceFaultRetry => '重试';

  @override
  String get deviceFaultNotNow => '暂不开启';

  @override
  String deviceFaultEnabled(String device) {
    return '$device已开启';
  }

  @override
  String deviceFaultInterrupted(String device) {
    return '通话中，$device已暂停';
  }

  @override
  String deviceFaultInterruptedBlocked(String device) {
    return '通话中，暂无法开启$device';
  }

  @override
  String deviceFaultResumed(String device) {
    return '$device已恢复';
  }

  @override
  String get deviceFaultPaused => '已暂停';

  @override
  String deviceFaultPreHint(String device) {
    return '未开启$device权限';
  }

  @override
  String deviceFaultPreHintNone(String device) {
    return '未检测到$device';
  }

  @override
  String get deviceFaultPreHintAction => '去开启';

  @override
  String get deviceFaultHostMutedAll => '主持人已开启全体静音';

  @override
  String get deviceFaultHostUnmutedAll => '主持人已解除全体静音';

  @override
  String get deviceFaultHostCamOffAll => '主持人已开启全体禁画';

  @override
  String get deviceFaultHostCamOnAll => '主持人已解除全体禁画';

  @override
  String get deviceFaultHostChatMutedAll => '主持人已开启全体禁言';

  @override
  String get deviceFaultHostChatUnmutedAll => '主持人已解除全体禁言';

  @override
  String get deviceFaultHostShareOwnerOnly => '主持人已设置仅主持人/管理员可共享屏幕';

  @override
  String get deviceFaultHostShareEveryone => '主持人已允许全员共享屏幕';

  @override
  String deviceFaultOccupiedTitle(String device) {
    return '$device被其他应用占用';
  }

  @override
  String deviceFaultDesktopSystemBody(String device) {
    return '需要在系统设置中允许本应用访问$device，开启后返回即可使用';
  }

  @override
  String deviceFaultDesktopBusyBody(String device) {
    return '关闭占用$device的应用后重试';
  }

  @override
  String deviceFaultDesktopNoDeviceBody(String device) {
    return '请检查$device是否已连接，插入设备后自动关闭';
  }

  @override
  String get deviceFaultDesktopFailRestartBody => '请重启应用后再试';

  @override
  String get deviceFaultDesktopScreenTitle => '无法共享屏幕';

  @override
  String get deviceFaultDesktopScreenBody => '需要在系统设置中允许本应用录制屏幕，开启后需重启应用';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsOpen => '打开设置';

  @override
  String get settingsTabAudio => '音频';

  @override
  String get settingsTabVideo => '视频';

  @override
  String get settingsTabVideoEffect => '背景与美颜';

  @override
  String get settingsTabShare => '共享';

  @override
  String get settingsTabGeneral => '通用';

  @override
  String get settingsAudioTitle => '音频设置';

  @override
  String get settingsVideoTitle => '视频设置';

  @override
  String get settingsVideoEffectTitle => '背景与美颜';

  @override
  String get settingsShareTitle => '共享设置';

  @override
  String get settingsGeneralTitle => '通用';

  @override
  String get settingsAudioInput => '输入';

  @override
  String get settingsAudioOutput => '输出';

  @override
  String get settingsMicrophone => '麦克风';

  @override
  String get settingsMicLevel => '音浪检测';

  @override
  String get settingsSpeaker => '扬声器';

  @override
  String get settingsSpeakerTest => '扬声器测试';

  @override
  String get settingsSpeakerTestStart => '测试';

  @override
  String get settingsSpeakerTestStop => '停止';

  @override
  String get settingsCamera => '摄像头';

  @override
  String get settingsResolution => '分辨率';

  @override
  String get settingsResolutionDesc => '发送分辨率';

  @override
  String get settingsQuality1080P => '超清';

  @override
  String get settingsQuality720P => '高清';

  @override
  String get settingsQuality540P => '标清';

  @override
  String get settingsQuality360P => '流畅';

  @override
  String get settingsMirror => '画面镜像';

  @override
  String get settingsMirrorDesc => '开启后，你和其他人看到的画面都会镜像';

  @override
  String get settingsShareSystemAudio => '同时共享电脑声音';

  @override
  String get settingsShareSystemAudioDesc => '共享时把电脑正在播放的声音一起发送给参会者';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageZhCN => '简体中文';

  @override
  String get settingsLanguageEnUS => 'English';

  @override
  String get settingsCameraPreviewUnavailable => '摄像头预览未开启';

  @override
  String get settingsThemeToLight => '切换到浅色';

  @override
  String get settingsThemeToDark => '切换到深色';

  @override
  String get virtualBackgroundTitle => '虚拟背景';

  @override
  String get virtualBackgroundClose => '无';

  @override
  String get virtualBackgroundBlurred => '模糊';

  @override
  String get virtualBackgroundCustom => '自定义';

  @override
  String get beautyTitle => '美颜';

  @override
  String get beautySmooth => '磨皮';

  @override
  String get beautyWhitening => '美白';

  @override
  String get beautyRuddy => '红润';

  @override
  String get beautyReset => '重置';

  @override
  String get roomEntryJoining => '正在进入会议';

  @override
  String get roomEntryFailureJoin => '加入会议失败';

  @override
  String get roomEntryPasswordTitle => '请输入会议密码';

  @override
  String get roomEntryJoin => '加入';

  @override
  String get roomEntryFailureWrongPassword => '密码错误，请重新输入';

  @override
  String get roomEntryFailureInvalidRoomId => '会议号无效，请检查后重试';

  @override
  String get roomEntryFailureRoomNotFound => '会议不存在或已结束';

  @override
  String get roomEntryFailureRoomFull => '会议人数已满，暂时无法加入';

  @override
  String get roomEntryFailureIllegalRoomId => '会议号格式不正确，请检查后重试';

  @override
  String get roomEntryFailureIllegalRoomName => '会议名称不合法，请修改后重试';

  @override
  String get roomEntryFailureRoomExists => '房间已存在，请重新创建';

  @override
  String get roomEntryFailureSensitiveWord => '内容包含敏感词，请修改后重试';

  @override
  String get preRoomPreviewRegion => '本地预览';

  @override
  String get preRoomCameraOff => '摄像头未开启';

  @override
  String get preRoomCreateTitle => '发起会议';

  @override
  String get preRoomCreateSub => '立即开始';

  @override
  String get preRoomScheduleTitle => '预约会议';

  @override
  String get preRoomScheduleSub => '安排到日历';

  @override
  String get preRoomScheduleUnsupported => '暂未支持该功能';

  @override
  String get preRoomOrJoin => '或者加入';

  @override
  String get preRoomRoomIdLabel => '会议号码';

  @override
  String get preRoomRoomIdPlaceholder => '输入会议号码';

  @override
  String get preRoomJoin => '加入会议';

  @override
  String get preRoomQuickMeeting => '快速会议';

  @override
  String get preRoomEditMeetingInfo => '修改会议信息';

  @override
  String get preRoomEditMeeting => '修改会议';

  @override
  String get preRoomEditMeetingSuccess => '修改会议信息成功';

  @override
  String get preRoomSaveMeeting => '保存';

  @override
  String get preRoomCancelMeeting => '取消会议';

  @override
  String get preRoomAgenda => '日程';

  @override
  String get preRoomMeetingName => '会议名称';

  @override
  String get preRoomEnableSpeaker => '开启扬声器';

  @override
  String get preRoomEnableVideo => '开启视频';

  @override
  String preRoomQuickMeetingName(String name) {
    return '$name的快速会议';
  }

  @override
  String get preRoomBack => '返回';

  @override
  String get preRoomCopyInvite => '复制邀请';

  @override
  String get preRoomInviteCopied => '邀请信息已复制';

  @override
  String get preRoomLabelSep => '：';

  @override
  String get preRoomEntryPassword => '入会密码';

  @override
  String get preRoomAddMember => '添加';

  @override
  String get preRoomJoinSub => '输入会议号';

  @override
  String get preRoomLogout => '退出登录';

  @override
  String get preRoomDeviceCheck => '设备检测';

  @override
  String get preRoomLoggedIn => '已登录';

  @override
  String get preRoomLoggedOut => '已退出登录';

  @override
  String get preRoomLogin => '登录';

  @override
  String get preRoomLoginSignUp => '登录 / 注册';

  @override
  String get preRoomLogoutConfirm => '确定退出当前账号吗？';

  @override
  String get preRoomMyMeeting => '我的会议';

  @override
  String get preRoomRecentMeetings => '近期会议';

  @override
  String get preRoomEmptyRoomId => '请输入有效的会议号码';

  @override
  String get calendarTitle => '本周日程';

  @override
  String get calendarToday => '今天';

  @override
  String get calendarTomorrow => '明天';

  @override
  String get calendarSun => '周日';

  @override
  String get calendarMon => '周一';

  @override
  String get calendarTue => '周二';

  @override
  String get calendarWed => '周三';

  @override
  String get calendarThu => '周四';

  @override
  String get calendarFri => '周五';

  @override
  String get calendarSat => '周六';

  @override
  String calendarDateWk(String m, String d, String wk) {
    return '$m月$d日 $wk';
  }

  @override
  String get calendarOwner => '主持人';

  @override
  String get calendarJoin => '加入';

  @override
  String get calendarEnter => '进入';

  @override
  String get calendarStatusLive => '进行中';

  @override
  String get calendarStatusUpcoming => '待加入';

  @override
  String get calendarEmptyDay => '当天暂无会议安排';

  @override
  String get calendarLoading => '加载中…';

  @override
  String get calendarStatusSoon => '待开始';

  @override
  String get calendarEmptyRecent => '暂无近期会议';

  @override
  String get calendarMore => '更多';

  @override
  String get calendarShare => '分享';

  @override
  String calendarDateFull(String y, String m, String d) {
    return '$y年$m月$d日';
  }

  @override
  String get calendarLoginToView => '登录后查看';

  @override
  String calendarMonthFull(String y, String m) {
    return '$y年$m月';
  }

  @override
  String get scheduleTitle => '预约会议';

  @override
  String get scheduleEditTitle => '修改房间';

  @override
  String get scheduleTopic => '主题';

  @override
  String get scheduleTopicPlaceholder => '给会议起个名字…';

  @override
  String scheduleDefaultTopic(String name) {
    return '$name的临时房间';
  }

  @override
  String get scheduleStart => '开始';

  @override
  String get scheduleStartTime => '开始时间';

  @override
  String get scheduleHourUnit => '时';

  @override
  String get scheduleMinuteUnit => '分';

  @override
  String get scheduleDuration => '时长';

  @override
  String scheduleDurationMinutes(String count) {
    return '$count 分钟';
  }

  @override
  String scheduleDurationHour(String count) {
    return '$count 小时';
  }

  @override
  String scheduleDurationHours(String count) {
    return '$count 小时';
  }

  @override
  String get scheduleTimezone => '时区';

  @override
  String get scheduleRemind => '提醒';

  @override
  String get scheduleRemindAtStart => '会议开始时';

  @override
  String scheduleRemindBefore(String count) {
    return '开始前 $count 分钟';
  }

  @override
  String get scheduleParticipants => '参与成员';

  @override
  String scheduleMembersCount(String count) {
    return '$count 人';
  }

  @override
  String scheduleMembersMore(String count) {
    return '等 $count 人';
  }

  @override
  String scheduleParticipantsTitle(String count) {
    return '参与成员（$count）';
  }

  @override
  String get scheduleParticipantsPlaceholder => '请输入成员名称';

  @override
  String get schedulePickContacts => '选择联系人';

  @override
  String get scheduleClearInput => '清空';

  @override
  String get scheduleAttendeeSearch => '正在搜索中…';

  @override
  String get scheduleAttendeeEmpty => '未找到相关联系人';

  @override
  String scheduleAttendeeCount(String count) {
    return '$count人';
  }

  @override
  String get scheduleSecurity => '安全设置';

  @override
  String get scheduleMembers => '成员管理';

  @override
  String get scheduleRoomPassword => '房间密码';

  @override
  String get schedulePasswordHint => '请输入6位数字密码';

  @override
  String get scheduleShowPassword => '显示/隐藏密码';

  @override
  String get schedulePassword => '会议密码';

  @override
  String get scheduleOptionMuteAll => '全体静音';

  @override
  String get scheduleMuteVideo => '全体禁画';

  @override
  String get scheduleCancel => '取消';

  @override
  String get scheduleConfirm => '预约';

  @override
  String get scheduleSave => '保存';

  @override
  String get scheduleCalSun => '日';

  @override
  String get scheduleCalMon => '一';

  @override
  String get scheduleCalTue => '二';

  @override
  String get scheduleCalWed => '三';

  @override
  String get scheduleCalThu => '四';

  @override
  String get scheduleCalFri => '五';

  @override
  String get scheduleCalSat => '六';

  @override
  String scheduleShareTitleInvite(String name) {
    return '$name邀请您加入会议';
  }

  @override
  String get scheduleShareTitleSuccess => '预定成功';

  @override
  String get scheduleShareTitleDetail => '会议详情';

  @override
  String get scheduleShareRoomName => '房间名称';

  @override
  String get scheduleShareRoomId => '房间号';

  @override
  String get scheduleShareAttendees => '参会人';

  @override
  String get scheduleShareCopyAll => '复制邀请信息';

  @override
  String get scheduleCopyRoomId => '复制房间号';

  @override
  String get scheduleCopyPassword => '复制房间密码';

  @override
  String get scheduleCopyLink => '复制房间链接';

  @override
  String get scheduleViewDetail => '查看详情';

  @override
  String get scheduleEditRoom => '修改房间';

  @override
  String get scheduleCancelRoom => '取消房间';

  @override
  String get scheduleCancelRoomDesc => '取消后该预约会从日程里删掉，参会人也不能再加入。';

  @override
  String get scheduleCancelThink => '再想想';

  @override
  String get scheduleCancelConfirm => '确定取消';

  @override
  String get scheduleCancelled => '取消房间成功';

  @override
  String get scheduleMeetingCancelled => '取消会议成功';

  @override
  String get scheduleUpdated => '房间更新成功';

  @override
  String get scheduleNameSep => '、';

  @override
  String get scheduleTZUTCMinus1200 => 'UTC-12:00 (贝克岛)';

  @override
  String get scheduleTZUTCMinus1100 => 'UTC-11:00 (萨摩亚)';

  @override
  String get scheduleTZUTCMinus1000 => 'UTC-10:00 (夏威夷)';

  @override
  String get scheduleTZUTCMinus0900 => 'UTC-09:00 (阿拉斯加)';

  @override
  String get scheduleTZUTCMinus0800 => 'UTC-08:00 (洛杉矶)';

  @override
  String get scheduleTZUTCMinus0700 => 'UTC-07:00 (丹佛)';

  @override
  String get scheduleTZUTCMinus0600 => 'UTC-06:00 (芝加哥)';

  @override
  String get scheduleTZUTCMinus0500 => 'UTC-05:00 (纽约)';

  @override
  String get scheduleTZUTCMinus0400 => 'UTC-04:00 (哈利法克斯)';

  @override
  String get scheduleTZUTCMinus0300 => 'UTC-03:00 (布宜诺斯艾利斯)';

  @override
  String get scheduleTZUTCMinus0200 => 'UTC-02:00 (中大西洋)';

  @override
  String get scheduleTZUTCMinus0100 => 'UTC-01:00 (亚速尔群岛)';

  @override
  String get scheduleTZUTCPlus0000 => 'UTC+00:00 (伦敦)';

  @override
  String get scheduleTZUTCPlus0100 => 'UTC+01:00 (柏林)';

  @override
  String get scheduleTZUTCPlus0200 => 'UTC+02:00 (开罗)';

  @override
  String get scheduleTZUTCPlus0300 => 'UTC+03:00 (莫斯科)';

  @override
  String get scheduleTZUTCPlus0400 => 'UTC+04:00 (迪拜)';

  @override
  String get scheduleTZUTCPlus0500 => 'UTC+05:00 (卡拉奇)';

  @override
  String get scheduleTZUTCPlus0530 => 'UTC+05:30 (孟买)';

  @override
  String get scheduleTZUTCPlus0600 => 'UTC+06:00 (达卡)';

  @override
  String get scheduleTZUTCPlus0700 => 'UTC+07:00 (曼谷)';

  @override
  String get scheduleTZUTCPlus0800 => 'UTC+08:00 (北京)';

  @override
  String get scheduleTZUTCPlus0900 => 'UTC+09:00 (东京)';

  @override
  String get scheduleTZUTCPlus1000 => 'UTC+10:00 (悉尼)';

  @override
  String get scheduleTZUTCPlus1100 => 'UTC+11:00 (所罗门群岛)';

  @override
  String get scheduleTZUTCPlus1200 => 'UTC+12:00 (奥克兰)';

  @override
  String scheduleErrorTopic(String min, String max) {
    return '会议主题须为 $min–$max 个字符';
  }

  @override
  String scheduleErrorPassword(String length) {
    return '会议密码须为 $length 位数字';
  }

  @override
  String get scheduleShareTitleInvitePlain => '邀请您加入会议';

  @override
  String get scheduleErrorStartTime => '开始时间需晚于当前时间。';

  @override
  String get whiteboardAnnotation => '批注';

  @override
  String get whiteboardCollapse => '收起';

  @override
  String get whiteboardOpen => '白板';

  @override
  String get whiteboardClose => '关闭白板';

  @override
  String get whiteboardCloseScreenShareFirst => '请先关闭屏幕共享';

  @override
  String get whiteboardToolSelect => '选择';

  @override
  String get whiteboardToolPen => '画笔';

  @override
  String get whiteboardToolLaser => '激光笔';

  @override
  String get whiteboardToolShape => '形状';

  @override
  String get whiteboardToolArrow => '箭头';

  @override
  String get whiteboardToolEraser => '橡皮擦';

  @override
  String get whiteboardToolText => '文字';

  @override
  String get whiteboardShapeRect => '矩形';

  @override
  String get whiteboardShapeEllipse => '椭圆';

  @override
  String get whiteboardShapeLine => '直线';

  @override
  String get whiteboardShapeTriangle => '三角形';

  @override
  String get whiteboardUndo => '撤销';

  @override
  String get whiteboardRedo => '重做';

  @override
  String get whiteboardClear => '清除';

  @override
  String get whiteboardClearAllConfirmTitle => '确认清除所有批注';

  @override
  String get whiteboardClearAllConfirmContent => '所有参与者的批注清除后将无法恢复，是否继续？';

  @override
  String get whiteboardCloseConfirmTitle => '确认结束白板';

  @override
  String get whiteboardCloseConfirmContent => '结束后白板内容将无法恢复，是否继续？';

  @override
  String get whiteboardSave => '保存';

  @override
  String get whiteboardOpened => '已打开白板';

  @override
  String get whiteboardPenSettings => '画笔设置';

  @override
  String get whiteboardStrokeWidth => '线条粗细';

  @override
  String get whiteboardLineType => '线条类型';

  @override
  String get whiteboardColor => '颜色';

  @override
  String get whiteboardObjectEraser => '对象橡皮擦';

  @override
  String get whiteboardPixelEraser => '像素橡皮擦';

  @override
  String get whiteboardSolid => '实线';

  @override
  String get whiteboardDashed => '虚线';

  @override
  String get whiteboardEnterText => '输入文字';

  @override
  String get userPickerPeopleUnit => '人';

  @override
  String get userPickerTitle => '选择联系人';

  @override
  String get userPickerInvite => '邀请';

  @override
  String userPickerInviteCount(String count) {
    return '邀请 ($count)';
  }

  @override
  String userPickerSelectedCount(String count) {
    return '已选 $count 人';
  }

  @override
  String get userPickerClear => '清空';

  @override
  String get userPickerRemove => '移除';

  @override
  String get userPickerBack => '返回';

  @override
  String get userPickerPickedEmpty => '从左侧选择联系人';

  @override
  String get invitationRoomName => '会议主题';

  @override
  String get invitationTime => '会议时间';

  @override
  String get invitationRoomId => '会议号';

  @override
  String get invitationLink => '会议链接';

  @override
  String get captionLanguageAuto => '自动识别 (中英)';

  @override
  String get captionLanguageZhHans => '简体中文(简体中文)';

  @override
  String get captionLanguageEn => 'English(英语)';

  @override
  String get captionLanguageYue => '粵語(粤语)';

  @override
  String get captionLanguageVi => 'Tiếng Việt(越南语)';

  @override
  String get captionLanguageJa => '日本語(日语)';

  @override
  String get captionLanguageKo => '한국어(韩语)';

  @override
  String get captionLanguageId => 'Bahasa Indonesia(印尼语)';

  @override
  String get captionLanguageTh => 'ภาษาไทย(泰语)';

  @override
  String get captionLanguagePt => 'Português(葡萄牙语)';

  @override
  String get captionLanguageTr => 'Türkçe(土耳其语)';

  @override
  String get captionLanguageAr => 'العربية(阿拉伯语)';

  @override
  String get captionLanguageEs => 'Español(西班牙语)';

  @override
  String get captionLanguageHi => 'हिन्दी(印地语)';

  @override
  String get captionLanguageFr => 'Français(法语)';

  @override
  String get captionLanguageMs => 'Bahasa Melayu(马来语)';

  @override
  String get captionLanguageFil => 'Filipino(菲律宾语)';

  @override
  String get captionLanguageDe => 'Deutsch(德语)';

  @override
  String get captionLanguageIt => 'Italiano(意大利语)';

  @override
  String get captionLanguageRu => 'Русский(俄语)';

  @override
  String get captionGroupTranscription => '转录设置';

  @override
  String get captionGroupTranslation => '翻译设置';

  @override
  String get captionGroupCaption => '字幕设置';

  @override
  String get captionClose => '关闭实时字幕';

  @override
  String get captionDragHint => '按住拖动 · 双击回到默认位置';

  @override
  String get captionFontLarge => '大';

  @override
  String get captionFontMedium => '中';

  @override
  String get captionFontSize => '字幕字号';

  @override
  String get captionFontSmall => '小';

  @override
  String get captionSettings => '字幕与翻译设置';

  @override
  String get captionShowBilingual => '字幕显示双语';

  @override
  String get captionShowFloating => '显示实时字幕';

  @override
  String get captionSourceLanguage => '识别语言';

  @override
  String get captionTargetLanguage => '翻译语言';

  @override
  String get captionTitle => '字幕';

  @override
  String get captionLive => '实时字幕';

  @override
  String get captionLiveDesc => '仅对自己生效';

  @override
  String get loginAgreementPrefix => '我已阅读并同意';

  @override
  String get loginAgreementRequired => '请勾选隐私协议和用户协议';

  @override
  String get loginAnd => '和';

  @override
  String get loginBrandLine => '随时发起，或加入一场会议';

  @override
  String get loginFailed => '登录失败，请稍后重试';

  @override
  String get loginExpiredDescription => '您的登录状态已过期，为了保障账号安全，请重新登录。';

  @override
  String get loginExpiredTitle => '登录已失效';

  @override
  String get loginKickedOfflineDescription =>
      '您的账号刚刚在其他设备登录，当前设备已下线。若非本人操作，请尽快检查账号安全。';

  @override
  String get loginKickedOfflineTitle => '被踢下线';

  @override
  String get loginLead => '使用手机号或 UserID 继续';

  @override
  String get loginCodePlaceholder => '请输入验证码';

  @override
  String get loginPhoneNumber => '手机号';

  @override
  String get loginPhoneNumberPlaceholder => '请输入手机号';

  @override
  String get loginPhoneVerification => '手机验证码';

  @override
  String get loginPrivacyPolicy => '隐私协议';

  @override
  String get loginSendCode => '发送验证码';

  @override
  String get loginTermsOfService => '用户协议';

  @override
  String get loginUserIdInvalid => 'UserID 只能包含字母、数字、下划线和连字符，且不能超过 32 个字节';

  @override
  String get loginUserIdLead => '使用 UserID 继续';

  @override
  String get loginUserIdPlaceholder => '请输入 UserID';

  @override
  String get loginVerificationCode => '验证码';

  @override
  String get roomInviteAcceptJoin => '接受并加入';

  @override
  String get roomInviteDecline => '暂不加入';

  @override
  String get roomInviteInvitesYou => '邀请你加入会议';

  @override
  String get roomInviteTimedOut => '邀请已超时';

  @override
  String get transcriptionClose => '关闭文字转写';

  @override
  String transcriptionCopiedAll(String count) {
    return '已复制 $count 条转写';
  }

  @override
  String transcriptionCopiedResults(String count) {
    return '已复制 $count 条搜索结果';
  }

  @override
  String get transcriptionCopyAll => '复制全文';

  @override
  String get transcriptionCopyResults => '复制搜索结果';

  @override
  String get transcriptionEmptyHint => '发言后将自动显示在这里';

  @override
  String get transcriptionNoMatch => '没有找到匹配的转写';

  @override
  String get transcriptionOff => '房间已关闭转录';

  @override
  String get transcriptionOnForRoom => '房间已开启转录';

  @override
  String get transcriptionOpen => '显示文字转写';

  @override
  String get transcriptionSearch => '搜索';

  @override
  String get transcriptionSearchPlaceholder => '搜索转写内容';

  @override
  String get transcriptionStart => '开启转录';

  @override
  String get transcriptionStartConfirm => '开启';

  @override
  String get transcriptionStartContent =>
      '开启后全房间生效，发言会转成文字，所有成员都可以查看实时字幕和文字转写。';

  @override
  String get transcriptionStartShowMine => '同时显示我的字幕';

  @override
  String get transcriptionStartTitle => '开启转录？';

  @override
  String get transcriptionStop => '关闭转录';

  @override
  String get transcriptionStopConfirm => '关闭';

  @override
  String get transcriptionStopContent =>
      '关闭后全房间生效，所有成员都将无法查看实时字幕，文字转写也不再更新，已有转写仍可查看。';

  @override
  String get transcriptionStopTitle => '关闭转录？';

  @override
  String get transcriptionWaitHost => '主持人开启转录后可用';

  @override
  String get transcriptionTitle => '文字转写';

  @override
  String get transcriptionRoomTitle => '房间转录';

  @override
  String get transcriptionRoomDesc => '开启后全房间生效';

  @override
  String get transcriptionViewDesc => '查看完整转写记录';

  @override
  String get micSettings => '麦克风设置';

  @override
  String get cameraSettings => '视频设置';

  @override
  String get switchLanguage => '切换语言';

  @override
  String get appTitle => 'RoomKit';

  @override
  String get notAvailableYet => '功能暂未开放';

  @override
  String get roomChatImagePreview => '图片预览';

  @override
  String get roomChatMediaUnavailable => '媒体尚未就绪';

  @override
  String get roomChatUnsupported => '暂时不支持查看的消息类型';

  @override
  String get roomChatMutedSendFailed => '您已被禁言，无法发送消息';

  @override
  String get roomChatSensitiveWord => '消息包含敏感词，无法发送';

  @override
  String get roomChatNotInGroup => '您已不在会议聊天中';

  @override
  String get roomChatVideoSizeExceeded => '视频过大，无法发送';
}
