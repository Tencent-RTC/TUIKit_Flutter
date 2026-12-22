import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

import 'message_input.dart';
import 'message_list.dart';

class RoomChatPC extends StatefulWidget {
  const RoomChatPC({super.key, this.isActive = true});

  final bool isActive;

  @override
  State<RoomChatPC> createState() => _RoomChatPCState();
}

class _RoomChatPCState extends State<RoomChatPC> {
  late final MessageListStore _messages;
  late final MessageInputStore _input;
  late final RoomParticipantStore _participants;

  final _draftController = TextEditingController();
  final _focusNode = FocusNode();
  bool _isSending = false;
  bool _isPickingImage = false;
  bool _isEmojiOpen = false;
  final Set<String> _retryingMessageIDs = {};

  RoomParticipant? get _localParticipant =>
      _participants.state.localParticipant.value;

  bool get _isMuted => _localParticipant?.isMessageDisabled == true;

  @override
  void initState() {
    super.initState();
    final roomID = RoomStore.shared.state.currentRoom.value?.roomID ?? '';
    final conversationID = '$groupConversationIDPrefix$roomID';
    _messages = MessageListStore.create(conversationID: conversationID);
    _input = MessageInputStore.create(conversationID: conversationID);
    _participants = RoomParticipantStore.create(roomID);

    _participants.state.localParticipant.addListener(_onMuteChanged);
  }

  @override
  void didUpdateWidget(covariant RoomChatPC oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      _isEmojiOpen = false;
      _focusNode.unfocus();
    }
  }

  @override
  void dispose() {
    _participants.state.localParticipant.removeListener(_onMuteChanged);
    _draftController.dispose();
    _focusNode.dispose();
    _input.dispose();
    super.dispose();
  }

  void _onMuteChanged() {
    if (mounted && _isMuted && _isEmojiOpen) {
      setState(() => _isEmojiOpen = false);
    }
  }

  void _insertEmoji(String emoji) {
    if (_isMuted) return;

    final selection = _draftController.selection;
    final start = selection.isValid
        ? selection.start
        : _draftController.text.length;
    final end = selection.isValid ? selection.end : start;
    final text = _draftController.text.replaceRange(start, end, emoji);
    _draftController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    if (!RoomKitTheme.of(context).isMobile) {
      _focusNode.requestFocus();
    }
  }

  void _editMessage(MessageInfo message) {
    final payload = message.messagePayload;
    if (_isMuted ||
        message.status != MessageStatus.revoked ||
        !message.isSentBySelf ||
        payload is! TextMessagePayload) {
      return;
    }

    _draftController.value = TextEditingValue(
      text: payload.text,
      selection: TextSelection.collapsed(offset: payload.text.length),
    );
    _focusNode.requestFocus();
  }

  Future<void> _sendText() async {
    final text = _draftController.text.trim();
    if (_isMuted || _isSending || text.isEmpty) return;

    _draftController.clear();
    _focusNode.requestFocus();
    await _send(TextSendMessagePayload(text: text));
  }

  Future<void> _send(SendMessagePayload payload) async {
    if (_isMuted || _isSending) return;
    setState(() {
      _isSending = true;
      _isEmojiOpen = false;
    });

    try {
      final result = await _input.sendMessage(payload: payload);
      if (!mounted) return;
      if (!result.isSuccess) {
        _showSendFailure(result.errorCode);
      }
    } catch (_) {
      if (mounted) _showSendFailure(RoomErrorCode.failed);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _retryMessage(MessageInfo message) async {
    if (_isMuted ||
        _isSending ||
        !_canRetry(message) ||
        _retryingMessageIDs.contains(message.msgID)) {
      return;
    }

    final payload = _retryPayload(message);
    if (payload == null) {
      _showFailure();
      return;
    }

    final l10n = AppLocalizations.of(context);
    _retryingMessageIDs.add(message.msgID);
    final confirmed = await RoomKitDialog.show<bool>(
      context,
      title: l10n.roomChatRetry,
      closable: false,
      confirmText: l10n.roomChatRetry,
      cancelText: l10n.roomCommonCancel,
      body: Text(l10n.roomChatResendConfirmMessage),
      onConfirm: () => true,
    );
    if (!mounted ||
        confirmed != true ||
        _isMuted ||
        _isSending ||
        !_canRetry(message)) {
      _retryingMessageIDs.remove(message.msgID);
      return;
    }

    setState(() {
      _isSending = true;
      _isEmojiOpen = false;
    });

    try {
      final deleteResult = await MessageActionStore.create(message).delete();
      if (!mounted) return;
      if (!deleteResult.isSuccess) {
        RoomError.showToast(context, deleteResult);
        return;
      }

      final sendResult = await _input.sendMessage(payload: payload);
      if (!mounted) return;
      if (!sendResult.isSuccess) {
        _showSendFailure(sendResult.errorCode);
      }
    } catch (_) {
      if (mounted) _showSendFailure(RoomErrorCode.failed);
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
          _retryingMessageIDs.remove(message.msgID);
        });
      }
    }
  }

  bool _canRetry(MessageInfo message) {
    return message.status == MessageStatus.sendFail ||
        (message.isSentBySelf && message.status == MessageStatus.violation);
  }

  SendMessagePayload? _retryPayload(MessageInfo message) {
    final payload = message.messagePayload;
    if (payload is TextMessagePayload) {
      return TextSendMessagePayload(text: payload.text);
    }
    if (payload is ImageMessagePayload) {
      final imagePath = payload.originalImagePath;
      if (imagePath == null || imagePath.isEmpty) return null;
      return ImageSendMessagePayload(
        imagePath: imagePath,
        imageWidth: payload.originalImageWidth,
        imageHeight: payload.originalImageHeight,
      );
    }
    return null;
  }

  void _showSendFailure(int errorCode) {
    RoomKitToast.show(
      context,
      message: RoomError.chatSendMessageOf(
        AppLocalizations.of(context),
        errorCode,
      ),
      type: RoomKitToastType.error,
    );
  }

  void _showFailure() {
    RoomKitToast.show(
      context,
      message: AppLocalizations.of(context).roomErrorFailureDefault,
      type: RoomKitToastType.error,
    );
  }

  Future<void> _pickImage() async {
    if (_isPickingImage || _isSending || _isMuted) return;
    setState(() {
      _isPickingImage = true;
      _isEmojiOpen = false;
    });

    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: AppLocalizations.of(context).roomChatImage,
            extensions: const ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'],
            uniformTypeIdentifiers: const [
              'public.jpeg',
              'public.png',
              'com.compuserve.gif',
              'com.microsoft.bmp',
              'org.webmproject.webp',
            ],
          ),
        ],
      );
      if (!mounted || file == null || _isMuted) return;
      await _send(ImageSendMessagePayload(imagePath: file.path));
    } catch (_) {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _participants.state.localParticipant,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final muted = _isMuted;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: MessageList(
                store: _messages,
                participants: _participants,
                isActive: widget.isActive,
                onEdit: _editMessage,
                onRetry: _retryMessage,
              ),
            ),
            MessageInput(
              controller: _draftController,
              focusNode: _focusNode,
              disabled: muted,
              toolsDisabled: muted || _isPickingImage || _isSending,
              sending: _isSending,
              emojiOpen: _isEmojiOpen && !muted && widget.isActive,
              placeholder: muted
                  ? l10n.roomChatMutedPlaceholder
                  : l10n.roomChatInputPlaceholder,
              onToggleEmoji: () {
                setState(() => _isEmojiOpen = !_isEmojiOpen);
              },
              onCloseEmoji: () {
                if (mounted) setState(() => _isEmojiOpen = false);
              },
              onInsertEmoji: _insertEmoji,
              onPickImage: _pickImage,
              onSend: _sendText,
            ),
          ],
        );
      },
    );
  }
}
