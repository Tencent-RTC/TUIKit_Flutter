import 'dart:async';
import 'dart:io' show File;
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:atomic_x_core/impl/message/message_input_store_impl.dart';
import 'package:atomic_x_core/impl/message/message_list_store_impl.dart';
import 'package:atomic_x_core/impl/message/message_action_store_impl.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:tencent_chat_uikit/src/album_picker/album_picker.dart';
import 'package:tencent_chat_uikit/src/common/utils/offline_push_util.dart';
import 'package:tencent_chat_uikit/src/common/utils/uikit_util.dart';
import 'package:tencent_chat_uikit/src/message_input/album_picker_media_send_manager.dart';
import 'package:tencent_chat_uikit/src/message_input/message_input_initial_text.dart';
import 'package:tencent_chat_uikit/src/message_input/utils/image_size_reader.dart';
import 'package:tencent_chat_uikit/src/audio_recorder/audio_recorder.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart' hide AlertDialog;
import 'package:tuikit_atomic_x/base_component/utils/tui_event_bus.dart';
import 'package:tencent_chat_uikit/src/chat_setting/pages/group_member_picker.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker.dart';
import 'package:tencent_chat_uikit/src/file_picker/file_picker.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text_field/extended_text_field.dart';
import 'package:tencent_chat_uikit/src/user_picker/user_picker.dart';
import 'package:tencent_chat_uikit/src/video_recorder/video_recorder.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/call_ui_extension.dart';
import 'package:tencent_cloud_chat_sdk/enum/V2TimGroupListener.dart';
import 'package:tencent_cloud_chat_sdk/tencent_im_sdk_plugin.dart';

import 'asr/realtime_asr.dart';
import 'mention/mention_info.dart';
import 'mention/mention_member_picker.dart';
import 'message_input_config.dart';
import 'message_input_more_action.dart';
import 'widget/audio_record_button.dart';
import 'widget/quote_preview_bar.dart';
import '../common/language/gen/chat_localizations.dart';

export 'mention/mention_info.dart';
export 'message_input_config.dart';
export 'message_input_more_action.dart';
/// Three-state input mode for the message input bar.
/// - [idle]: Default state on chat entry. Shows hint "发消息或按住说话...", mic icon, keyboard not shown.
/// - [text]: Text input active. Keyboard shown, mic icon on left.
/// - [audio]: Audio recording mode. Shows "Hold to talk" button, keyboard icon on left.
enum _InputMode { idle, text, audio }

class MessageInput extends StatefulWidget {
  final String conversationID;
  final MessageInputConfigProtocol config;
  final VoidCallback? onMessageSent;

  const MessageInput({
    super.key,
    required this.conversationID,
    this.config = const ChatMessageInputConfig(),
    this.onMessageSent,
  });

  @override
  State<MessageInput> createState() => MessageInputState();
}

class MessageInputState extends State<MessageInput> with TickerProviderStateMixin, WidgetsBindingObserver {
  late MessageInputStore _messageInputStore;
  late ConversationListStore _conversationListStore;
  late _MentionTextEditingController _textEditingController;
  final FocusNode _textEditingFocusNode = FocusNode();

  late ChatLocalizations chatLocale;
  late LocaleProvider localeProvider;

  bool _showSendButton = false;
  bool _showEmojiPanel = false;
  bool _showMorePanel = false;
  int _morePanelPageIndex = 0;

  /// More panel entries whose red dot the user already consumed during this
  /// session, so the dot stays gone even before the host persists it.
  final Set<String> _dismissedRedDotIDs = {};

  static const double _defaultPanelHeight = 280.0;
  static const double _iPhoneKeyboardHeightRatio = 0.39;
  static const _panelDuration = Duration(milliseconds: 250);
  double? _lastKeyboardHeight;
  Size _keyboardViewSize = Size.zero;
  String? _keyboardHeightKey;
  Timer? _keyboardMeasureTimer;
  Timer? _keyboardHandoff;
  late final AnimationController _panelAnimationController;
  bool _lastHasPanel = false;
  bool _lastPanelWasEmoji = false;

  /// Flag to indicate we are actively switching to emoji/more panel.
  /// When true, _onFocusChanged should NOT collapse panels.
  bool _isSwitchingPanel = false;

  _InputMode _inputMode = _InputMode.idle;

  Timer? _draftSaveTimer;
  bool _isLoadingDraft = false;
  bool _applyingInitialText = false;
  bool _initialTextUntouched = false;
  static const _draftSaveDelay = Duration(milliseconds: 800);
  static const int _callMemberLimit = 8;
  static const double _inputBarPadding = 8;
  static const double _sendButtonWidth = 54;

  String? _groupID;
  int _previousTextLength = 0;
  bool _isMentionPickerShowing = false;

  ConversationInfo? _conversationInfo;
  
  late final _AlbumPickerMediaSendListenerImpl _albumPickerListener;

  MessageInfo? _quotedMessage;

  bool _hasOngoingGroupCall = false;
  V2TimGroupListener? _groupCallAttributeListener;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _panelAnimationController = AnimationController(vsync: this, duration: _panelDuration);
    _messageInputStore = MessageInputStore.create(conversationID: widget.conversationID);
    _conversationListStore = ConversationListStore.create();
    _albumPickerListener = _AlbumPickerMediaSendListenerImpl(this);
    AlbumPickerMediaSendManager.shared.restorePlaceholders(
      conversationID: widget.conversationID,
      listener: _albumPickerListener,
    );
    _textEditingController = _MentionTextEditingController();
    _textEditingController.addListener(_onTextChanged);
    _textEditingFocusNode.addListener(_onFocusChanged);
    _loadDraft();
    _extractGroupID();
    _observeGroupCallStatus();
    _fetchConversationInfo();
    if (widget.config.enableAudioToTextOnRecord && widget.config.enableRealtimeAudioToText) {
      unawaited(RealtimeAsr.ensureDefaultProvider());
    }
  }

  void _extractGroupID() {
    String groupID = ChatUtil.getGroupID(widget.conversationID);
    _groupID = groupID.isEmpty ? null : groupID;
  }

  bool get _isGroupChat => _groupID != null;

  void _onFocusChanged() {
    if (!_textEditingFocusNode.hasFocus) {
      // If we are actively switching to emoji/more panel, do NOT collapse panels.
      if (_isSwitchingPanel) {
        _isSwitchingPanel = false;
        return;
      }
      // While the @ mention picker is being shown, focus loss is caused by the
      // route push, not by the user dismissing the input. Keep the current
      // text mode so we can resume editing after picker returns.
      if (_isMentionPickerShowing) {
        return;
      }
      // When focus is truly lost (e.g., tapping outside), collapse emoji and more panels.
      // Only fall back to idle when the input is empty; if the user has typed
      // anything (including @ mentions), keep text mode so the entered content
      // remains visible after the keyboard collapses.
      bool needsRebuild = false;
      if (_showEmojiPanel || _showMorePanel) {
        _showEmojiPanel = false;
        _showMorePanel = false;
        needsRebuild = true;
      }
      if (_inputMode == _InputMode.text && _textEditingController.text.isEmpty) {
        _inputMode = _InputMode.idle;
        needsRebuild = true;
      }
      if (needsRebuild) {
        setState(() {});
      }
    }
  }

  /// Collapse all panels (emoji, more). Called externally when user taps blank area.
  /// In text mode, dismisses the keyboard. Only falls back to idle when the input
  /// is empty, so any already-entered text (including @ mentions) stays visible
  /// after the keyboard collapses. Audio recording mode is unaffected.
  void collapseAllPanels() {
    bool needsRebuild = false;
    if (_showEmojiPanel) {
      _showEmojiPanel = false;
      needsRebuild = true;
    }
    if (_showMorePanel) {
      _showMorePanel = false;
      needsRebuild = true;
    }
    if (_inputMode == _InputMode.text) {
      _textEditingFocusNode.unfocus();
      if (_textEditingController.text.isEmpty) {
        _inputMode = _InputMode.idle;
      }
      needsRebuild = true;
    }
    if (needsRebuild) {
      setState(() {});
    }
  }

  /// Insert a mention into the input field from external source (e.g., long press on avatar)
  /// This is called when user long presses on another member's avatar in the message list
  void insertMention({required String userID, required String displayName}) {
    if (!_isGroupChat) return;
    
    final currentUserID = LoginStore.shared.loginState.loginUserInfo?.userID;
    if (userID == currentUserID) return;

    final text = _textEditingController.text;
    final cursorPos = _textEditingController.selection.baseOffset;
    final insertPos = cursorPos < 0 ? text.length : cursorPos;

    final mention = MentionInfo(
      userID: userID,
      displayName: displayName,
      startIndex: insertPos,
    );
    final mentionText = mention.mentionText;

    final beforeCursor = text.substring(0, insertPos);
    final afterCursor = text.substring(insertPos);
    final newText = '$beforeCursor$mentionText$afterCursor';
    final newCursorPos = insertPos + mentionText.length;

    for (final m in _textEditingController._mentions) {
      if (m.startIndex >= insertPos) {
        m.startIndex += mentionText.length;
      }
    }

    _textEditingController.addMention(mention);

    _textEditingController.removeListener(_onTextChanged);
    _textEditingController._isInternalUpdate = true;
    _textEditingController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursorPos),
    );
    _textEditingController._isInternalUpdate = false;
    _previousTextLength = newText.length;
    _textEditingController.addListener(_onTextChanged);

    _textEditingFocusNode.requestFocus();

    setState(() {
      _showSendButton = newText.trim().isNotEmpty;
      _inputMode = _InputMode.text;
      _showEmojiPanel = false;
      _showMorePanel = false;
    });
  }

  void setQuotedMessage(MessageInfo message) {
    setState(() {
      _quotedMessage = message;
      _inputMode = _InputMode.text;
      // Collapse the more / emoji panels so they don't stay layered under
      // the keyboard and obscure the message list once the user enters
      // quote-reply mode (TAPD bug 1020398462158964479).
      _showEmojiPanel = false;
      _showMorePanel = false;
    });
    _textEditingFocusNode.requestFocus();
  }

  void clearQuotedMessage() {
    setState(() {
      _quotedMessage = null;
    });
  }

  Future<void> _fetchConversationInfo() async {
    final result = await _conversationListStore.getConversationInfo(
      conversationID: widget.conversationID,
    );
    if (result.isSuccess && result.conversationInfo != null) {
      _conversationInfo = result.conversationInfo;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyboardMeasureTimer?.cancel();
    _keyboardHandoff?.cancel();
    final groupListener = _groupCallAttributeListener;
    _groupCallAttributeListener = null;
    if (groupListener != null) {
      TencentImSDKPlugin.v2TIMManager.removeGroupListener(listener: groupListener);
    }
    _textEditingController.removeListener(_onTextChanged);
    _textEditingFocusNode.removeListener(_onFocusChanged);
    _draftSaveTimer?.cancel();
    _saveDraftImmediately();
    _panelAnimationController.dispose();
    _textEditingController.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    _isLoadingDraft = true;
    final result = await _conversationListStore.getConversationInfo(
      conversationID: widget.conversationID,
    );
    if (!mounted) {
      _isLoadingDraft = false;
      return;
    }
    final draft = result.isSuccess ? result.conversationInfo?.draft : null;
    if (draft != null && draft.isNotEmpty) {
      _setDraftToInput(draft);
    } else {
      final prompt = messageInputTextToPrefill(
        currentText: _textEditingController.text,
        draft: draft,
        initialInputText: widget.config.initialInputText,
        enabled: widget.config.shouldShowSendRedDot?.call() ?? true,
      );
      if (prompt != null) {
        _applyInitialInputText(prompt);
      }
    }
    _isLoadingDraft = false;
  }

  /// Shows [prompt] without opening the keyboard or storing it as a draft,
  /// until the user actually edits it.
  void _applyInitialInputText(String prompt) {
    _applyingInitialText = true;
    _initialTextUntouched = true;
    _textEditingController.text = prompt;
    _textEditingController.selection = TextSelection.collapsed(offset: prompt.length);
    _applyingInitialText = false;
    if (mounted) {
      setState(() {
        _inputMode = _InputMode.text;
      });
    } else {
      _inputMode = _InputMode.text;
    }
  }

  void _setDraftToInput(String draft) {
    _textEditingController.text = draft;
    _textEditingController.selection = TextSelection.fromPosition(
      TextPosition(offset: draft.length),
    );
    // Switch to text mode synchronously so the very first build after the
    // draft load renders the input field with the draft content, instead of
    // briefly showing the idle placeholder "发消息或按住说话..." until the
    // keyboard pops up and triggers a rebuild via viewInsets changes.
    if (mounted) {
      setState(() {
        _inputMode = _InputMode.text;
      });
    } else {
      _inputMode = _InputMode.text;
    }
    // Auto focus after frame is built (keyboard pop-up requires post-frame).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _textEditingFocusNode.requestFocus();
      }
    });
  }

  void _scheduleDraftSave() {
    if (_isLoadingDraft) return;

    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(_draftSaveDelay, () {
      _saveDraftImmediately();
    });
  }

  void _saveDraftImmediately() {
    if (_initialTextUntouched) return;
    final draftText = _textEditingController.text;
    _conversationListStore.setConversationDraft(
      conversationID: widget.conversationID,
      draft: draftText.isEmpty ? null : draftText,
    );
  }

  void _clearDraft() {
    _draftSaveTimer?.cancel();
    _conversationListStore.setConversationDraft(
      conversationID: widget.conversationID,
      draft: null,
    );
  }

  void _onTextChanged() {
    final hasText = _textEditingController.text.trim().isNotEmpty;
    if (hasText != _showSendButton) {
      setState(() {
        _showSendButton = hasText;
      });
    }
    if (_isLoadingDraft || _applyingInitialText) return;
    _initialTextUntouched = false;
    _scheduleDraftSave();

    _handleMentionDetection();
  }

  void _handleMentionDetection() {
    if (!widget.config.enableMention) return;
    if (_isMentionPickerShowing) return;

    final text = _textEditingController.text;
    final currentLength = text.length;

    if (currentLength == _previousTextLength + 1 && _isGroupChat) {
      final cursorPos = _textEditingController.selection.baseOffset;
      if (cursorPos > 0) {
        final lastChar = text[cursorPos - 1];
        if (lastChar == '@' || lastChar == '＠') {
          _showMentionPicker();
        }
      }
    }

    _previousTextLength = currentLength;
  }

  void _showMentionPicker() {
    if (_groupID == null) return;
    _isMentionPickerShowing = true;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MentionMemberPicker(
          groupID: _groupID!,
          onMembersSelected: _onMembersSelected,
          onCancel: () {
            _isMentionPickerShowing = false;
            // Keep the '@' character when cancelled (per spec requirement)
            // No action needed - '@' remains in input
          },
        ),
      ),
    ).then((_) {
      _isMentionPickerShowing = false;
      // After the picker route pops (whether by selecting members or by
      // cancelling), restore the input state so the typed text is visible
      // and the keyboard pops back up for continued editing.
      if (!mounted) return;
      if (_textEditingController.text.isNotEmpty && _inputMode != _InputMode.audio) {
        if (_inputMode != _InputMode.text) {
          setState(() {
            _inputMode = _InputMode.text;
          });
        }
        _textEditingFocusNode.requestFocus();
      }
    });
  }

  void _onMembersSelected(List<MentionInfo> mentions) {
    Navigator.of(context).pop();
    _isMentionPickerShowing = false;

    if (mentions.isEmpty) {
      // Keep the '@' character when no member selected (per spec requirement)
      return;
    }

    final text = _textEditingController.text;
    final cursorPos = _textEditingController.selection.baseOffset;

    int atPos = cursorPos - 1;
    bool isAtSymbol(String char) => char == '@' || char == '＠';

    if (atPos < 0 || !isAtSymbol(text[atPos])) {
      for (int i = cursorPos - 1; i >= 0; i--) {
        if (isAtSymbol(text[i])) {
          atPos = i;
          break;
        }
      }
    }

    final beforeAt = text.substring(0, atPos);
    final afterAt = text.substring(atPos + 1);

    final StringBuffer mentionBuffer = StringBuffer();
    int currentPos = atPos;
    
    for (int i = 0; i < mentions.length; i++) {
      final mention = mentions[i];
      final mentionText = mention.mentionText;
      mentionBuffer.write(mentionText);
      
      final updatedMention = mention.copyWith(startIndex: currentPos);
      _textEditingController.addMention(updatedMention);
      currentPos += mentionText.length;
    }

    final newText = '$beforeAt$mentionBuffer$afterAt';
    
    // Temporarily disable listener and mark as internal update to prevent
    // the value setter from incorrectly adjusting mention positions
    _textEditingController.removeListener(_onTextChanged);
    _textEditingController._isInternalUpdate = true;
    _textEditingController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: currentPos),
    );
    _textEditingController._isInternalUpdate = false;
    _previousTextLength = newText.length;
    _textEditingController.addListener(_onTextChanged);

    // Explicitly switch back to text mode so the input field renders the
    // mention text instead of the idle hint. Defensive: even if focus state
    // gets out of sync, the UI will still show the typed content.
    setState(() {
      _inputMode = _InputMode.text;
      _showSendButton = newText.trim().isNotEmpty;
    });
    _textEditingFocusNode.requestFocus();
  }

  void _onEmojiClicked(Map<String, dynamic> data) {
    final name = data['name'];
    if (data['eventType'] == 'stickClick' && data['type'] == 0 && name is String && name.isNotEmpty) {
      _textEditingController.editFromEmojiPanel(name);
    }
  }

  void _onDeleteClick() {
    _textEditingController.editFromEmojiPanel('');
  }

  void _toggleMorePanel() {
    if (_showMorePanel) {
      setState(() {
        _showMorePanel = false;
      });
    } else {
      _isSwitchingPanel = _textEditingFocusNode.hasFocus;
      _textEditingFocusNode.unfocus();
      unawaited(_refreshGroupCallStatus());
      setState(() {
        _showEmojiPanel = false;
        _showMorePanel = true;
      });
    }
  }

  Future<void> _handleTextSendMessagePayload() async {
    // 只有空白/换行时不让发；发出去的仍是原始输入（尾部换行保留，不做裁剪）
    final text = _textEditingController.text;
    if (text.trim().isEmpty) return;

    final messageInfo = MessageInfo();
    messageInfo.messageType = MessageType.text;
    messageInfo.messagePayload = TextMessagePayload(text: text);

    final mentionList = _textEditingController.mentionList;
    if (mentionList.isNotEmpty) {
      messageInfo.atUserList = mentionList.map((m) => m.userID).toList();
    }

    // Clear draft and mentions BEFORE sending (not dependent on send result)
    // Must clear mentions first to prevent value setter from incorrectly handling the clear operation
    _textEditingController.clearMentions();
    _textEditingController._isInternalUpdate = true;
    _textEditingController.clear();
    _textEditingController._isInternalUpdate = false;
    _clearDraft();

    final result = await _sendMessage(messageInfo);
    if (!result.isSuccess) {
      debugPrint("_handleTextSendMessagePayload, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}");
    }
  }
  
  void _onPickAlbum() async {
    final themeState = BaseThemeProvider.of(context);
    final locale = localeProvider.locale;

    AlbumPickerConfig config = AlbumPickerConfig(
      mediaFilter: AlbumPickerMediaFilter.imageAndVideo,
      maxSelectionCount: 9,
      itemsPerRow: 3,
      showsCameraItem: false,
      style: AlbumPickerStyle.likeWeChat,
      language: _localeToAlbumPickerLanguage(locale),
    );

    AlbumPickerTheme theme = AlbumPickerTheme(
      primaryColor: themeState.hasCustomPrimaryColor
          ? _hexToColor(themeState.currentPrimaryColor)
          : null,
    );

    try {
      await AlbumPickerMediaSendManager.shared.pickAlbumMedia(
        conversationID: widget.conversationID,
        listener: _albumPickerListener,
        config: config,
        theme: theme,
      );
    } catch (e) {
      debugPrint("_onPickAlbum error: $e");
    }
  }

  Color? _hexToColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length != 6) return null;
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }

  AlbumPickerLanguage _localeToAlbumPickerLanguage(Locale? locale) {
    if (locale == null) return AlbumPickerLanguage.system;
    if (locale.languageCode == 'zh') {
      return (locale.scriptCode == 'Hant')
          ? AlbumPickerLanguage.zhHant
          : AlbumPickerLanguage.zhHans;
    }
    if (locale.languageCode == 'ar') return AlbumPickerLanguage.ar;
    if (locale.languageCode == 'en') return AlbumPickerLanguage.en;
    return AlbumPickerLanguage.system;
  }

  Future<CompletionHandler> _sendMessage(MessageInfo messageInfo) async {
    final payload = _convertToSendPayload(messageInfo.messagePayload);
    if (payload == null) {
      return CompletionHandler()..errorCode = -1..errorMessage = "Unsupported payload";
    }
    if (payload is ImageSendMessagePayload && _imageFileExceedsSendLimit(payload.imagePath)) {
      if (mounted) {
        Toast.error(context, chatLocale.fileSizeCheckLimited);
      }
      return CompletionHandler()..errorCode = -1..errorMessage = "File size exceeds the limit";
    }

    MessageInfo? quotedMsg = _quotedMessage;
    if (quotedMsg != null) {
      messageInfo.quoteInfo = MessageQuoteInfo(
        msgID: quotedMsg.msgID,
        timestamp: quotedMsg.timestamp ?? 0,
        sequence: quotedMsg.sequence ?? 0,
        sender: quotedMsg.from,
        messageType: quotedMsg.messageType,
        messagePayload: quotedMsg.messagePayload,
      );
    }

    final option = SendMessageOption(
      atUserList: messageInfo.atUserList.isNotEmpty ? messageInfo.atUserList : null,
      quotedMessage: quotedMsg,
      needReadReceipt: widget.config.enableReadReceipt,
      offlinePushInfo: _createOfflinePushInfo(messageInfo),
    );

    final result = await _messageInputStore.sendMessage(payload: payload, option: option);
    if (!result.isSuccess) {
      if (mounted) {
        Toast.error(context, chatLocale.sendMessageFail);
      }
    } else {
      clearQuotedMessage();
      widget.onMessageSent?.call();
    }

    return result;
  }

  bool _imageFileExceedsSendLimit(String path) {
    const gifMaxBytes = 10 * 1024 * 1024;
    const imageMaxBytes = 28 * 1024 * 1024;
    try {
      final file = File(path);
      if (!file.existsSync()) return false;
      final limit = path.toLowerCase().endsWith('.gif') ? gifMaxBytes : imageMaxBytes;
      return file.lengthSync() > limit;
    } catch (_) {
      return false;
    }
  }

  void _sendPlaceholderMessage(MessageInfo placeholder) {
    notificationCenter.post(
      MessageSendNotifyKey.messageSendBegin,
      MessageSendEventData(conversationID: widget.conversationID, message: placeholder),
    );
  }

  void _removePlaceholderMessage(MessageInfo placeholder) {
    if (placeholder.msgID.isNotEmpty) {
      notificationCenter.post(
        MessageActionNotifyKey.messageDelete,
        MessageDeleteEventData(messageIDList: [placeholder.msgID]),
      );
    }
  }

  static SendMessagePayload? _convertToSendPayload(MessagePayload? payload) {
    if (payload == null) return null;
    switch (payload) {
      case TextMessagePayload p:
        return TextSendMessagePayload(text: p.text);
      case ImageMessagePayload p:
        return ImageSendMessagePayload(
          imagePath: p.originalImagePath ?? '',
          imageWidth: p.originalImageWidth,
          imageHeight: p.originalImageHeight,
        );
      case VideoMessagePayload p:
        return VideoSendMessagePayload(
          videoFilePath: p.videoPath ?? '', videoType: p.videoType ?? '',
          duration: p.videoDuration, snapshotPath: p.videoSnapshotPath ?? '',
        );
      case AudioMessagePayload p:
        return AudioSendMessagePayload(audioFilePath: p.audioPath ?? '', duration: p.audioDuration);
      case FileMessagePayload p:
        return FileSendMessagePayload(filePath: p.filePath ?? '', fileName: p.fileName ?? '', fileSize: p.fileSize);
      case FaceMessagePayload p:
        return FaceSendMessagePayload(index: p.faceIndex, data: p.faceData ?? '');
      case CustomMessagePayload p:
        return CustomSendMessagePayload(
          customData: p.customData,
          description: p.description,
          extensionInfo: p.extensionInfo,
        );
      default:
        return null;
    }
  }

  OfflinePushInfo _createOfflinePushInfo(MessageInfo message) {
    final chatName = (_conversationInfo?.title?.isNotEmpty ?? false) ? _conversationInfo?.title : null;
    return OfflinePushUtil.create(
      context: context,
      conversationID: widget.conversationID,
      message: message,
      chatName: chatName,
      timPushFeatures: const {'fcmPushType': 0, 'fcmNotificationType': 0},
    );
  }

  void _onPickFile() async {
    List<PickerResult> filePickerResults = await FilePicker.pickFiles(
      context: context,
      config: FilePickerConfig(maxCount: 1),
    );

    if (filePickerResults.isNotEmpty) {
      final filePickerResult = filePickerResults.first;

      final messageInfo = MessageInfo();
      messageInfo.messageType = MessageType.file;
      messageInfo.messagePayload = FileMessagePayload(
        filePath: filePickerResult.filePath,
        fileName: filePickerResult.fileName,
        fileSize: filePickerResult.fileSize,
      );
      final result = await _sendMessage(messageInfo);
      if (!result.isSuccess) {
        debugPrint("_onPickFile, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}");
      }
    }
  }

  void _observeGroupCallStatus() {
    final groupID = _groupID;
    if (groupID == null || groupID.isEmpty) {
      return;
    }
    final listener = V2TimGroupListener(
      onGroupAttributeChanged: (String changedGroupID, Map<String, String> groupAttributeMap) {
        if (changedGroupID != _groupID || !mounted) {
          return;
        }
        _hasOngoingGroupCall = CallUIExtension.hasOngoingGroupCall(groupAttributeMap);
      },
    );
    _groupCallAttributeListener = listener;
    TencentImSDKPlugin.v2TIMManager.addGroupListener(listener: listener);
    unawaited(_refreshGroupCallStatus());
  }

  Future<void> _refreshGroupCallStatus() async {
    final groupID = _groupID;
    if (groupID == null || groupID.isEmpty) {
      return;
    }
    try {
      final res = await TencentImSDKPlugin.v2TIMManager.getGroupManager().getGroupAttributes(
        groupID: groupID,
        keys: const [CallUIExtension.groupCallAttributeKey],
      );
      if (!mounted || _groupID != groupID) {
        return;
      }
      if (res.code == 0) {
        _hasOngoingGroupCall = CallUIExtension.hasOngoingGroupCall(res.data);
      }
    } catch (_) {}
  }

  void _showGroupCallInProgressToast() {
    if (!mounted) return;
    Toast.warning(context, ChatLocalizations.of(context).groupCallInProgress);
  }

  Future<void> _onAudioCallTap() => _startCall(CallMediaType.audio);

  Future<void> _onVideoCallTap() => _startCall(CallMediaType.video);

  Future<void> _startCall(CallMediaType mediaType) async {
    final groupID = ChatUtil.getGroupID(widget.conversationID);
    final isGroup = groupID.isNotEmpty;

    List<String> participantIds;
    String? chatGroupId;

    if (!isGroup) {
      participantIds = [ChatUtil.getUserID(widget.conversationID)];
    } else {
      if (_hasOngoingGroupCall) {
        _showGroupCallInProgressToast();
        return;
      }
      await _refreshGroupCallStatus();
      if (!mounted) return;
      if (_hasOngoingGroupCall) {
        _showGroupCallInProgressToast();
        return;
      }
      chatGroupId = groupID;
      final selectedMembers = await Navigator.push<List<UserPickerData>>(
        context,
        MaterialPageRoute(
          builder: (_) => GroupMemberPicker(
            groupID: groupID,
            maxCount: _callMemberLimit,
          ),
        ),
      );
      if (selectedMembers == null || selectedMembers.isEmpty || !mounted) {
        return;
      }
      if (_hasOngoingGroupCall) {
        _showGroupCallInProgressToast();
        return;
      }
      await _refreshGroupCallStatus();
      if (!mounted) return;
      if (_hasOngoingGroupCall) {
        _showGroupCallInProgressToast();
        return;
      }
      participantIds = selectedMembers.map((member) => member.key).toList();
    }

    final params = PublishParams()
      ..isSticky = false
      ..data = {
        "participantIds": participantIds,
        "mediaType": mediaType,
        "chatGroupId": chatGroupId,
        "timeout": 30,
      };
    TUIEventBus.shared.publish("call.startCall", null, params);
    UIKitUtil.reportChatInvokeCall();
  }

  void _onTakeVideo() async {
    try {
      VideoRecorderResult result = await VideoRecorder.startRecord(
        context: context,
        config: const VideoRecorderConfig(
          recordMode: RecordMode.mixed,
          minDurationMs: 500
        ),
      );

      if (result.filePath.isEmpty) {
        return;
      }

      final messageInfo = MessageInfo();

      if (result.mediaType == RecordMediaType.photo) {
        messageInfo.messageType = MessageType.image;
        final size = await ImageSizeReader.read(result.filePath);
        messageInfo.messagePayload = ImageMessagePayload(
          originalImagePath: result.filePath,
          originalImageWidth: size?.width ?? 0,
          originalImageHeight: size?.height ?? 0,
        );
      } else {
        messageInfo.messageType = MessageType.video;
        messageInfo.messagePayload = VideoMessagePayload(
          videoPath: result.filePath,
          videoSnapshotPath: result.thumbnailPath,
          videoType: result.filePath.split('.').last,
          videoDuration: (result.durationMs != null) ? (result.durationMs! / 1000).round() : 0,
        );
      }

      final sendResult = await _sendMessage(messageInfo);
      if (!sendResult.isSuccess) {
        debugPrint("_onTakeVideo, errorCode:${sendResult.errorCode}, errorMessage:${sendResult.errorMessage}");
      }
    } catch (e) {
      debugPrint("_onTakeVideo error: $e");
    }
  }

  void _onTakePhoto() async {
    try {
      VideoRecorderResult result = await VideoRecorder.startRecord(
        context: context,
        config: const VideoRecorderConfig(
          recordMode: RecordMode.photoOnly,
        ),
      );

      if (result.filePath.isEmpty) {
        return;
      }

      final messageInfo = MessageInfo();
      messageInfo.messageType = MessageType.image;
      final size = await ImageSizeReader.read(result.filePath);
      messageInfo.messagePayload = ImageMessagePayload(
        originalImagePath: result.filePath,
        originalImageWidth: size?.width ?? 0,
        originalImageHeight: size?.height ?? 0,
      );
      final sendResult = await _sendMessage(messageInfo);
      if (!sendResult.isSuccess) {
        debugPrint("_onTakePhoto, errorCode:${sendResult.errorCode}, errorMessage:${sendResult.errorMessage}");
      }
    } catch (e) {
      debugPrint("_onTakePhoto error: $e");
    }
  }

  void _sendRecordedAudio(RecordInfo recordInfo) {
    final messageInfo = MessageInfo();
    messageInfo.messageType = MessageType.audio;
    messageInfo.messagePayload = AudioMessagePayload(
      audioPath: recordInfo.path,
      audioDuration: recordInfo.duration,
    );
    _sendMessage(messageInfo);
  }

  void _sendTranscribedText(String text) {
    final messageInfo = MessageInfo();
    messageInfo.messageType = MessageType.text;
    messageInfo.messagePayload = TextMessagePayload(text: text);
    _sendMessage(messageInfo);
  }

  List<_MorePanelItem> _buildMorePanelItems() {
    final List<_MorePanelItem> items = [];

    if (widget.config.isShowAlbum) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.album,
        icon: 'chat_assets/icon/more_album.svg',
        title: chatLocale.album,
        onTap: _onPickAlbum,
      ));
    }

    if (widget.config.isShowPhotoTaker) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.takePhoto,
        icon: 'chat_assets/icon/more_camera.svg',
        title: chatLocale.takeAPhoto,
        onTap: _onTakePhoto,
      ));
    }

    if (widget.config.isShowVideoRecorder) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.recordVideo,
        icon: 'chat_assets/icon/more_video.svg',
        title: chatLocale.recordAVideo,
        onTap: _onTakeVideo,
      ));
    }

    if (widget.config.isShowFile) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.file,
        icon: 'chat_assets/icon/more_file.svg',
        title: chatLocale.file,
        onTap: _onPickFile,
      ));
    }

    if (widget.config.isShowVideoCall) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.videoCall,
        icon: 'chat_assets/icon/more_video_call.svg',
        title: chatLocale.videoCall,
        onTap: _onVideoCallTap,
      ));
    }
    if (widget.config.isShowAudioCall) {
      items.add(_MorePanelItem.builtIn(
        id: MessageInputActionIDs.audioCall,
        icon: 'chat_assets/icon/more_audio_call.svg',
        title: chatLocale.audioCall,
        onTap: _onAudioCallTap,
      ));
    }

    for (final action in widget.config.customMoreActions) {
      items.add(_MorePanelItem(
        id: action.id,
        title: action.title,
        iconBuilder: action.buildIcon,
        onTap: () => action.onTap(context, widget.conversationID),
      ));
    }

    return items;
  }

  bool _shouldShowRedDot(String actionID) {
    if (_dismissedRedDotIDs.contains(actionID)) {
      return false;
    }
    return widget.config.shouldShowMoreActionRedDot?.call(actionID) ?? false;
  }

  /// Whether the plus button should carry a dot, i.e. whether any entry behind
  /// it still has an unconsumed one.
  bool get _hasPendingMoreActionRedDot {
    if (widget.config.shouldShowMoreActionRedDot == null) {
      return false;
    }
    return _buildMorePanelItems().any((item) => _shouldShowRedDot(item.id));
  }

  /// Consumes the dot locally and lets the host persist that, mirroring the
  /// plus button on the next build.
  void _dismissRedDot(String actionID) {
    if (!_shouldShowRedDot(actionID)) {
      return;
    }
    setState(() {
      _dismissedRedDotIDs.add(actionID);
    });
    widget.config.onMoreActionRedDotTap?.call(actionID);
  }

  Widget _buildRedDot(SemanticColorScheme colorsTheme) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorsTheme.textColorError,
      ),
    );
  }

  Widget _buildMorePanelContent(SemanticColorScheme colorsTheme) {
    final List<_MorePanelItem> items = _buildMorePanelItems();

    const int itemsPerPage = 8;
    final int pageCount = items.isEmpty ? 0 : (items.length / itemsPerPage).ceil();

    return Container(
      color: colorsTheme.bgColorBottomBar,
      child: Column(
        children: [
          Container(
            height: MetricsScheme.dividerThickness,
            color: colorsTheme.strokeColorPrimary,
          ),
          Expanded(
            child: pageCount == 0
                ? const SizedBox.shrink()
                : PageView.builder(
                    itemCount: pageCount,
                    onPageChanged: (index) {
                      setState(() {
                        _morePanelPageIndex = index;
                      });
                    },
                    itemBuilder: (context, pageIndex) {
                      final startIndex = pageIndex * itemsPerPage;
                      final endIndex = (startIndex + itemsPerPage).clamp(0, items.length);
                      final pageItems = items.sublist(startIndex, endIndex);

                      // Each item row: icon 64 + spacing 8 + up to two text
                      // lines ~30 = ~102pt. Two-row content: 102 + 20 (gap) + 102.
                      const double twoRowHeight = 224;

                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final topPadding = ((constraints.maxHeight - twoRowHeight) / 2)
                              .clamp(8.0, double.infinity);
                          return Padding(
                            padding: EdgeInsets.only(
                              left: 16,
                              right: 16,
                              top: topPadding,
                            ),
                            child: _buildMorePanelPage(pageItems, colorsTheme),
                          );
                        },
                      );
                    },
                  ),
          ),
          // Page indicator dots — always reserve space, hide when only 1 page
          Opacity(
            opacity: pageCount > 1 ? 1.0 : 0.0,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pageCount > 1 ? pageCount : 1, (index) {
                  return Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index == _morePanelPageIndex
                          ? colorsTheme.textColorTertiary
                          : colorsTheme.switchColorOff,
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMorePanelPage(List<_MorePanelItem> pageItems, SemanticColorScheme colorsTheme) {
    const int columns = 4;
    final List<List<_MorePanelItem>> rows = [];
    for (int i = 0; i < pageItems.length; i += columns) {
      rows.add(pageItems.sublist(i, (i + columns).clamp(0, pageItems.length)));
    }

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
            if (rowIndex > 0) const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Equal-width columns (like Android's 4-column GridLayoutManager)
                // so a long label can wrap inside its cell instead of being
                // clipped to the icon's width.
                for (int colIndex = 0; colIndex < columns; colIndex++)
                  Expanded(
                    child: colIndex < rows[rowIndex].length
                        ? _buildMorePanelItemWidget(rows[rowIndex][colIndex], colorsTheme)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMorePanelItemWidget(_MorePanelItem item, SemanticColorScheme colorsTheme) {
    final showRedDot = _shouldShowRedDot(item.id);
    return GestureDetector(
      onTap: () {
        _dismissRedDot(item.id);
        item.onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                width: MetricsScheme.morePanelItemSize,
                height: MetricsScheme.morePanelItemSize,
                decoration: BoxDecoration(
                  color: colorsTheme.bgColorBubbleReciprocal,
                  borderRadius: BorderRadius.circular(MetricsScheme.morePanelItemRadius),
                ),
                child: Center(
                  child: item.iconBuilder(colorsTheme.textColorPrimary),
                ),
              ),
              if (showRedDot)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: _buildRedDot(colorsTheme),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.title,
            textAlign: TextAlign.center,
            style: FontScheme.fontCaption.copyWith(
              color: colorsTheme.textColorSecondary,
              decoration: TextDecoration.none,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    final isPortraitPhone = Theme.of(context).platform == TargetPlatform.iOS && size.width < 600 && size.height > size.width;
    final key = isPortraitPhone ? 'chat.keyboardHeight.${size.width.round()}x${size.height.round()}' : null;
    if (_keyboardViewSize == size && _keyboardHeightKey == key) return;
    _keyboardMeasureTimer?.cancel();
    _keyboardViewSize = size;
    _keyboardHeightKey = key;
    _lastKeyboardHeight = null;
    if (key != null) {
      StorageUtil.get(key).then((height) {
        if (mounted && key == _keyboardHeightKey && height is double && !_showEmojiPanel) {
          _lastKeyboardHeight ??= height;
        }
      });
    }
  }

  double get _keyboardHeight {
    final view = View.of(context);
    return view.viewInsets.bottom / view.devicePixelRatio;
  }

  double get _emojiPanelHeight {
    if (_lastKeyboardHeight != null) return _lastKeyboardHeight!;
    final view = View.of(context);
    final fallback = _defaultPanelHeight + view.viewPadding.bottom / view.devicePixelRatio;
    if (_keyboardHeightKey == null) return fallback;
    return math.max(fallback, (_keyboardViewSize.height * _iPhoneKeyboardHeightRatio).roundToDouble());
  }

  void _rememberKeyboardHeight() {
    final height = _keyboardHeight;
    final key = _keyboardHeightKey;
    if (height <= 0 || height == _lastKeyboardHeight) return;
    if (key != null && height < _defaultPanelHeight / 2) return;
    _lastKeyboardHeight = height;
    if (key != null) unawaited(StorageUtil.set(key, height));
  }

  @override
  void didChangeMetrics() {
    _keyboardMeasureTimer?.cancel();
    if (_keyboardHeightKey != null && !_showEmojiPanel && _textEditingFocusNode.hasFocus && _keyboardHeight > 0) {
      _keyboardMeasureTimer = Timer(_panelDuration, () {
        if (!_showEmojiPanel && _textEditingFocusNode.hasFocus) _rememberKeyboardHeight();
      });
    }
    if (!_showEmojiPanel && _keyboardHandoff == null) return;
    if (_keyboardHandoff != null) {
      if (_keyboardHeight >= _emojiPanelHeight - 0.5) {
        _finishKeyboardHandoff();
        return;
      }
      _waitForKeyboard();
    }
    setState(() {});
  }

  void _waitForKeyboard() {
    _keyboardHandoff?.cancel();
    _keyboardHandoff = Timer(_panelDuration, _finishKeyboardHandoff);
  }

  void _finishKeyboardHandoff() {
    _keyboardHandoff?.cancel();
    _keyboardHandoff = null;
    if (_keyboardHeight > 0 && _keyboardHeight < _emojiPanelHeight - 0.5) {
      _panelAnimationController.reverse();
    } else {
      _panelAnimationController.value = 0;
    }
  }

  void _updatePanelAnimation(bool hasPanel) {
    if (hasPanel) _lastPanelWasEmoji = _showEmojiPanel;
    if (hasPanel == _lastHasPanel) return;
    _lastHasPanel = hasPanel;
    _keyboardHandoff?.cancel();
    _keyboardHandoff = null;
    if (_showEmojiPanel && _keyboardHeight > 0) {
      _panelAnimationController.value = 1;
    } else if (hasPanel) {
      _panelAnimationController.forward();
    } else if (_lastPanelWasEmoji && _textEditingFocusNode.hasFocus && _inputMode == _InputMode.text) {
      _waitForKeyboard();
    } else {
      _panelAnimationController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    chatLocale = ChatLocalizations.of(context);
    localeProvider = Provider.of<LocaleProvider>(context);

    final bool hasPanel = _showEmojiPanel || _showMorePanel;
    _updatePanelAnimation(hasPanel);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final colors = BaseThemeProvider.colorsOf(context);
        return Column(
          children: [
            _buildInputWidget(colors),
            if (_quotedMessage != null)
              QuotePreviewBar(
                quotedMessage: _quotedMessage!,
                startPadding: _quoteBarStartPadding,
                endPadding: _quoteBarEndPadding,
                onClose: clearQuotedMessage,
              ),
            AnimatedBuilder(
              animation: _panelAnimationController,
              builder: (BuildContext context, Widget? _) {
                final double t = Curves.ease.transform(_panelAnimationController.value);
                final bool showPanelContent = hasPanel || t > 0.0;
                final bool isEmoji = hasPanel ? _showEmojiPanel : _lastPanelWasEmoji;
                final expandedHeight = isEmoji ? _emojiPanelHeight : _defaultPanelHeight;
                final visibleHeight = isEmoji ? math.max(bottomPadding, expandedHeight - _keyboardHeight) : expandedHeight;
                final currentHeight = bottomPadding + (visibleHeight - bottomPadding) * t;
                return ClipRect(
                  child: Container(
                    width: double.infinity,
                    height: currentHeight,
                    color: (showPanelContent && isEmoji)
                        ? colors.bgColorEmojiPanel
                        : colors.bgColorBottomBar,
                    child: showPanelContent
                        ? OverflowBox(
                            alignment: Alignment.topCenter,
                            minHeight: expandedHeight,
                            maxHeight: expandedHeight,
                            child: isEmoji
                                ? GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {},
                                    excludeFromSemantics: true,
                                    child: TextFieldTapRegion(
                                      child: EmojiPicker(
                                        onEmojiClick: _onEmojiClicked,
                                        onSendClick: _handleTextSendMessagePayload,
                                        onDeleteClick: _onDeleteClick,
                                      ),
                                    ),
                                  )
                                : _buildMorePanelContent(colors),
                          )
                        : null,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  double get _quoteBarStartPadding {
    final audioWidth = widget.config.isShowAudioRecorder ? MetricsScheme.inputIconSize : 0;
    return _inputBarPadding + audioWidth + _inputBarPadding;
  }

  double get _quoteBarEndPadding {
    final emojiWidth = widget.config.isShowEmoji
        ? _inputBarPadding + MetricsScheme.inputIconSize + _inputBarPadding
        : _inputBarPadding;
    final showSend = _showSendButton && _inputMode != _InputMode.audio;
    final trailingActionWidth = showSend
        ? _sendButtonWidth
        : widget.config.isShowMore
            ? MetricsScheme.inputIconSize
            : 0;
    return emojiWidth + trailingActionWidth + _inputBarPadding;
  }

  Widget _buildInputWidget(SemanticColorScheme colorsTheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorsTheme.bgColorBottomBar,
        border: Border(
          top: BorderSide(color: colorsTheme.strokeColorPrimary, width: MetricsScheme.dividerThickness),
        ),
      ),
      padding: const EdgeInsets.all(_inputBarPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // SizedBox height matches the input field's minHeight so the button is
                // centred on a single line and stays at the bottom when multi-line.
                if (widget.config.isShowAudioRecorder)
                  SizedBox(
                    height: MetricsScheme.inputFieldMinH,
                    child: Center(
                      child: GestureDetector(
                        onTap: _toggleAudioMode,
                        child: _inputMode == _InputMode.audio
                            ? SvgPicture.asset(
                                'chat_assets/icon/input_keyboard.svg',
                                package: 'tencent_chat_uikit',
                                colorFilter: ColorFilter.mode(
                                  colorsTheme.textColorPrimary,
                                  BlendMode.srcIn,
                                ),
                                width: MetricsScheme.inputIconSize,
                                height: MetricsScheme.inputIconSize,
                              )
                            : SvgPicture.asset(
                                'chat_assets/icon/input_audio.svg',
                                package: 'tencent_chat_uikit',
                                colorFilter: ColorFilter.mode(
                                  colorsTheme.textColorPrimary,
                                  BlendMode.srcIn,
                                ),
                                width: MetricsScheme.inputIconSize,
                                height: MetricsScheme.inputIconSize,
                              ),
                      ),
                    ),
                  ),
                const SizedBox(width: 8),

                Expanded(
                  child: Container(
                    constraints: BoxConstraints(minHeight: MetricsScheme.inputFieldMinH),
                    decoration: BoxDecoration(
                      color: colorsTheme.bgColorInput,
                      borderRadius: BorderRadius.circular(MetricsScheme.inputFieldRadius),
                    ),
                    child: _inputMode == _InputMode.text
                        ? _buildInputTextField(colorsTheme: colorsTheme)
                        : AudioRecordButton(
                            config: widget.config,
                            onTap: _inputMode == _InputMode.idle ? _enterTextMode : null,
                            onSendAudio: _sendRecordedAudio,
                            onSendText: _sendTranscribedText,
                          ),
                  ),
                ),

                if (widget.config.isShowEmoji) ...[
                  const SizedBox(width: 8),

                  SizedBox(
                    height: MetricsScheme.inputFieldMinH,
                    child: Center(
                      child: GestureDetector(
                        onTap: _toggleEmojiPanel,
                        child: _showEmojiPanel
                            ? SvgPicture.asset(
                                'chat_assets/icon/input_keyboard.svg',
                                package: 'tencent_chat_uikit',
                                colorFilter: ColorFilter.mode(
                                  colorsTheme.textColorPrimary,
                                  BlendMode.srcIn,
                                ),
                                width: MetricsScheme.inputIconSize,
                                height: MetricsScheme.inputIconSize,
                              )
                            : SvgPicture.asset(
                                'chat_assets/icon/input_emoji.svg',
                                package: 'tencent_chat_uikit',
                                colorFilter: ColorFilter.mode(
                                  colorsTheme.textColorPrimary,
                                  BlendMode.srcIn,
                                ),
                                width: MetricsScheme.inputIconSize,
                                height: MetricsScheme.inputIconSize,
                              ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),
                ] else
                  const SizedBox(width: 8),

                SizedBox(
                  height: MetricsScheme.inputFieldMinH,
                  child: Center(
                    child: _showSendButton && _inputMode != _InputMode.audio
                        ? _buildSendButton(colorsTheme)
                        : widget.config.isShowMore
                            ? GestureDetector(
                                onTap: _toggleMorePanel,
                                child: Stack(
                                  children: [
                                    SvgPicture.asset(
                                      'chat_assets/icon/input_add.svg',
                                      package: 'tencent_chat_uikit',
                                      colorFilter: ColorFilter.mode(
                                        colorsTheme.textColorPrimary,
                                        BlendMode.srcIn,
                                      ),
                                      width: MetricsScheme.inputIconSize,
                                      height: MetricsScheme.inputIconSize,
                                    ),
                                    if (_hasPendingMoreActionRedDot)
                                      PositionedDirectional(
                                        top: 0,
                                        end: 0,
                                        child: _buildRedDot(colorsTheme),
                                      ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  void _toggleAudioMode() {
    setState(() {
      if (_inputMode != _InputMode.audio) {
        _inputMode = _InputMode.audio;
        _textEditingFocusNode.unfocus();
        _showEmojiPanel = false;
        _showMorePanel = false;
      } else {
        _inputMode = _InputMode.text;
        _textEditingFocusNode.requestFocus();
      }
    });
  }

  void _toggleEmojiPanel() {
    if (!_showEmojiPanel && _keyboardHandoff == null && _textEditingFocusNode.hasFocus) {
      _rememberKeyboardHeight();
    }
    setState(() {
      _inputMode = _InputMode.text;
      _showEmojiPanel = !_showEmojiPanel;
      _showMorePanel = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _inputMode == _InputMode.text && !_showMorePanel) {
        _textEditingFocusNode.requestFocus();
      }
    });
  }

  void _enterTextMode() {
    setState(() {
      _showEmojiPanel = false;
      _showMorePanel = false;
      _inputMode = _InputMode.text;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _textEditingFocusNode.requestFocus();
    });
  }

  Widget _buildInputTextField({required SemanticColorScheme colorsTheme}) {
    return _MentionTextField(
      controller: _textEditingController,
      focusNode: _textEditingFocusNode,
      emojiPanelOpen: _showEmojiPanel,
      colorsTheme: colorsTheme,
      hintText: null,
      onTap: () {
        _textEditingFocusNode.requestFocus();
        setState(() {
          _showEmojiPanel = false;
          _showMorePanel = false;
          _inputMode = _InputMode.text;
        });
      },
    );
  }

  Widget _buildSendButton(SemanticColorScheme colorsTheme) {
    final showRedDot = widget.config.shouldShowSendRedDot?.call() ?? false;
    final button = GestureDetector(
      onTap: () {
        if (widget.config.shouldShowSendRedDot?.call() == true) {
          widget.config.onSendRedDotTap?.call();
          setState(() {});
        }
        _handleTextSendMessagePayload();
      },
      child: Container(
        width: _sendButtonWidth,
        height: 32,
        decoration: BoxDecoration(
          color: colorsTheme.buttonColorPrimaryDefault,
          borderRadius: BorderRadius.circular(MetricsScheme.smallButtonRadius),
        ),
        child: Center(
          child: Text(
            chatLocale.send,
            style: FontScheme.fontAction.copyWith(
              color: colorsTheme.textColorButton,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
    if (!showRedDot) {
      return button;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        PositionedDirectional(
          top: 0,
          end: 0,
          child: _buildRedDot(colorsTheme),
        ),
      ],
    );
  }

}

class _MentionTextEditingController extends TextEditingController {
  final List<MentionInfo> _mentions = [];
  bool _isInternalUpdate = false;

  List<MentionInfo> get mentionList => List.unmodifiable(_mentions);

  void addMention(MentionInfo mention) {
    _mentions.add(mention);
    _mentions.sort((a, b) => a.startIndex.compareTo(b.startIndex));
  }

  void removeMention(MentionInfo mention) {
    _mentions.remove(mention);
    final removedLength = mention.length;
    for (final m in _mentions) {
      if (m.startIndex > mention.startIndex) {
        m.startIndex -= removedLength;
      }
    }
  }

  void clearMentions() {
    _mentions.clear();
  }

  void editFromEmojiPanel(String replacement) {
    var start = selection.isValid ? selection.start : text.length;
    var end = selection.isValid ? selection.end : text.length;
    if (replacement.isEmpty && start == end) {
      if (start == 0) return;
      start -= text.substring(0, start).characters.last.length;
    }
    if (start < end) {
      for (final match in RegExp(r'\[TUIEmoji_\w{2,}\]').allMatches(text)) {
        if (match.start >= end) break;
        if (match.end > start) {
          start = math.min(start, match.start);
          end = math.max(end, match.end);
        }
      }
      start = getMentionContaining(start)?.startIndex ?? start;
      end = getMentionContaining(end)?.endIndex ?? end;
      _mentions.removeWhere((mention) => mention.startIndex < end && mention.endIndex > start);
    }
    final delta = replacement.length - (end - start);
    for (final mention in _mentions) {
      if (mention.startIndex >= end) mention.startIndex += delta;
    }
    super.value = TextEditingValue(
      text: text.replaceRange(start, end, replacement),
      selection: TextSelection.collapsed(offset: start + replacement.length),
    );
  }

  MentionInfo? getMentionContaining(int position) {
    for (final mention in _mentions) {
      if (position > mention.startIndex && position < mention.endIndex) {
        return mention;
      }
    }
    return null;
  }

  int getAnchorPosition(MentionInfo mention, int position) {
    final distanceToStart = position - mention.startIndex;
    final distanceToEnd = mention.endIndex - position;
    return distanceToStart <= distanceToEnd ? mention.startIndex : mention.endIndex;
  }

  @override
  set value(TextEditingValue newValue) {
    if (_isInternalUpdate) {
      super.value = newValue;
      return;
    }

    final oldText = text;
    final newText = newValue.text;
    
    if (oldText == newText) {
      super.value = newValue;
      return;
    }

    final delta = newText.length - oldText.length;
    
    if (delta < 0) {
      final cursorPos = newValue.selection.baseOffset;
      final deleteStart = cursorPos;
      final deleteEnd = cursorPos - delta;
      
      // Check if the deletion affects any mention
      // We need to find if any mention overlaps with [deleteStart, deleteEnd) in old text
      MentionInfo? affectedMention;
      for (final mention in _mentions) {
        if (deleteStart < mention.endIndex && deleteEnd > mention.startIndex) {
          affectedMention = mention;
          break;
        }
      }
      
      if (affectedMention != null) {
        _isInternalUpdate = true;
        
        final beforeMention = oldText.substring(0, affectedMention.startIndex);
        final afterMention = oldText.substring(affectedMention.endIndex);
        final updatedText = '$beforeMention$afterMention';
        
        _mentions.remove(affectedMention);
        
        final removedLength = affectedMention.length;
        for (final m in _mentions) {
          if (m.startIndex > affectedMention.startIndex) {
            m.startIndex -= removedLength;
          }
        }
        
        super.value = TextEditingValue(
          text: updatedText,
          selection: TextSelection.collapsed(offset: affectedMention.startIndex),
        );
        
        _isInternalUpdate = false;
        return;
      }
      
      for (final mention in _mentions) {
        if (mention.startIndex >= deleteEnd) {
          mention.startIndex += delta;
        }
      }
    } else if (delta > 0) {
      final insertPos = newValue.selection.baseOffset - delta;
      for (final mention in _mentions) {
        if (mention.startIndex >= insertPos) {
          mention.startIndex += delta;
        }
      }
    }
    
    super.value = newValue;
  }
}

class _MentionTextField extends StatefulWidget {
  final _MentionTextEditingController controller;
  final FocusNode focusNode;
  final bool emojiPanelOpen;
  final SemanticColorScheme colorsTheme;
  final VoidCallback? onTap;
  final String? hintText;

  const _MentionTextField({
    required this.controller,
    required this.focusNode,
    required this.emojiPanelOpen,
    required this.colorsTheme,
    this.onTap,
    this.hintText,
  });

  @override
  State<_MentionTextField> createState() => _MentionTextFieldState();
}

class _MentionTextFieldState extends State<_MentionTextField> {
  final _fieldKey = GlobalKey<ExtendedTextFieldState>();
  bool _isAdjustingSelection = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSelectionChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSelectionChanged);
    super.dispose();
  }

  void _onSelectionChanged() {
    if (_isAdjustingSelection) return;

    final selection = widget.controller.selection;
    if (!selection.isValid) return;

    final selStart = selection.start;
    final selEnd = selection.end;

    if (selStart == selEnd) {
      if (widget.emojiPanelOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.emojiPanelOpen && widget.controller.selection == selection) {
            _fieldKey.currentState?.bringIntoView(selection.extent);
          }
        });
      }
      final mention = widget.controller.getMentionContaining(selStart);
      if (mention != null) {
        final anchorPos = widget.controller.getAnchorPosition(mention, selStart);
        
        // Only adjust if cursor is actually inside the mention (not at boundary)
        if (selStart != anchorPos) {
          _isAdjustingSelection = true;
          // Use microtask to ensure adjustment happens immediately but after current event
          Future.microtask(() {
            if (mounted) {
              widget.controller.selection = TextSelection.collapsed(offset: anchorPos);
            }
            _isAdjustingSelection = false;
          });
        }
      }
    } else {
      int newStart = selStart;
      int newEnd = selEnd;
      bool needsUpdate = false;

      for (final mention in widget.controller.mentionList) {
        if (selStart > mention.startIndex && selStart < mention.endIndex) {
          newStart = mention.startIndex;
          needsUpdate = true;
        }
        if (selEnd > mention.startIndex && selEnd < mention.endIndex) {
          newEnd = mention.endIndex;
          needsUpdate = true;
        }
      }

      if (needsUpdate) {
        _isAdjustingSelection = true;
        Future.microtask(() {
          if (mounted) {
            widget.controller.selection = TextSelection(baseOffset: newStart, extentOffset: newEnd);
          }
          _isAdjustingSelection = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExtendedTextField(
      key: _fieldKey,
      onTap: widget.onTap,
      focusNode: widget.focusNode,
      controller: widget.controller,
      readOnly: widget.emojiPanelOpen,
      showCursor: true,
      minLines: 1,
      maxLines: 5,
      // 24pt line box (same as the bubble) so inline emoji never change the
      // field height.
      style: FontScheme.fontBody.copyWith(
        color: widget.colorsTheme.textColorPrimary,
        height: 24 / 17,
      ),
      strutStyle: StrutStyle.fromTextStyle(
        FontScheme.fontBody.copyWith(height: 24 / 17),
        forceStrutHeight: true,
      ),
      cursorColor: widget.colorsTheme.buttonColorPrimaryDefault,
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hintText,
        hintStyle: FontScheme.fontBody.copyWith(
          color: widget.colorsTheme.textColorTertiary,
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
      ),
      specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
        colorScheme: widget.colorsTheme,
        onTapUrl: (_) {},
        emojiSize: MetricsScheme.chatBubbleEmojiSize,
      ),
    );
  }
}

class _MorePanelItem {
  final String id;
  final String title;
  final VoidCallback onTap;

  final Widget Function(Color color) iconBuilder;

  const _MorePanelItem({
    required this.id,
    required this.title,
    required this.onTap,
    required this.iconBuilder,
  });

  factory _MorePanelItem.builtIn({
    required String id,
    required String icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return _MorePanelItem(
      id: id,
      title: title,
      onTap: onTap,
      iconBuilder: (color) => SvgPicture.asset(
        icon,
        package: 'tencent_chat_uikit',
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        // 内置图标 SVG 画布为 64x64，图形已居中，需按整块方形绘制。
        width: MetricsScheme.morePanelItemSize,
        height: MetricsScheme.morePanelItemSize,
      ),
    );
  }
}

class _AlbumPickerMediaSendListenerImpl implements AlbumPickerMediaSendListener {
  final MessageInputState _state;

  _AlbumPickerMediaSendListenerImpl(this._state);

  @override
  void onSendMessage(MessageInfo messageInfo) {
    _state._sendMessage(messageInfo).then((result) {
      if (!result.isSuccess) {
        debugPrint("AlbumPicker onSendMessage failed: ${result.errorCode}, ${result.errorMessage}");
      }
    });
  }

  @override
  void onSendPlaceholderMessage(MessageInfo placeholder) {
    _state._sendPlaceholderMessage(placeholder);
  }

  @override
  void onRemovePlaceholderMessage(MessageInfo placeholder) {
    _state._removePlaceholderMessage(placeholder);
  }
}
