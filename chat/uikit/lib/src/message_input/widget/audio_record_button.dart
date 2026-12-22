import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/audio_player/audio_player_platform.dart';
import 'package:tencent_chat_uikit/src/audio_recorder/audio_recorder.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/language/index.dart';
import 'package:tencent_chat_uikit/src/permission/permission.dart';

import '../message_input_config.dart';
import 'audio_record_overlay.dart';

class AudioRecordButton extends StatefulWidget {
  const AudioRecordButton({
    super.key,
    required this.config,
    required this.onSendAudio,
    required this.onSendText,
    this.onTap,
  });

  final MessageInputConfigProtocol config;
  final ValueChanged<RecordInfo> onSendAudio;
  final ValueChanged<String> onSendText;
  final VoidCallback? onTap;

  @override
  State<AudioRecordButton> createState() => _AudioRecordButtonState();
}

class _AudioRecordButtonState extends State<AudioRecordButton> with WidgetsBindingObserver {
  final _overlayKey = GlobalKey<AudioRecordOverlayState>();
  OverlayEntry? _entry;
  int? _pointer;
  Timer? _startTimer;
  bool _longPressed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _startTimer?.cancel();
    _dismissOverlay();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _endPress();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null || _entry != null) return;
    _pointer = event.pointer;
    _longPressed = false;
    if (widget.onTap == null) {
      _prepareRecording(event.pointer);
    } else {
      _startTimer = Timer(const Duration(milliseconds: 200), () => _prepareRecording(event.pointer));
    }
  }

  Future<void> _prepareRecording(int pointer) async {
    _longPressed = true;
    AudioPlayerPlatform.stop();
    final status = await Permission.check(PermissionType.microphone);
    if (!mounted || _pointer != pointer) return;
    if (status != PermissionStatus.granted) {
      _pointer = null;
      await Permission.checkAndRequest(context, [PermissionType.microphone]);
      return;
    }
    _startTimer = Timer(const Duration(milliseconds: 100), _showOverlay);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _overlayKey.currentState?.updatePointerPosition(event.position);
  }

  void _endPress({Offset? releasePosition}) {
    _startTimer?.cancel();
    _pointer = null;
    final overlay = _overlayKey.currentState;
    if (overlay == null) {
      _dismissOverlay();
    } else if (releasePosition == null) {
      overlay.cancelRecording();
    } else {
      overlay.releaseAt(releasePosition);
    }
  }

  void _showOverlay() {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final config = widget.config;
    final entry = OverlayEntry(
      builder: (_) => Material(
        type: MaterialType.transparency,
        child: AudioRecordOverlay(
          key: _overlayKey,
          colorScheme: colors,
          chatLocalizations: locale,
          enableAudioToText: config.enableAudioToTextOnRecord,
          enableRealtimeAudioToText: config.enableRealtimeAudioToText,
          enableSendRecordedAudio: config.enableSendRecordedAudio,
          onRecordCancelled: _dismissOverlay,
          onSendAudio: (record) {
            if (!mounted) return;
            _dismissOverlay();
            widget.onSendAudio(record);
          },
          onSendText: (text) {
            if (!mounted) return;
            _dismissOverlay();
            widget.onSendText(text);
          },
        ),
      ),
    );
    _entry = entry;
    Overlay.of(context).insert(entry);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_entry != entry) return;
      _overlayKey.currentState?.startRecord(
        filePath: ChatUtil.generateMediaPath(
          messageType: MessageType.audio,
          prefix: '',
          withExtension: 'm4a',
          isCache: true,
        ),
      );
    });
  }

  void _dismissOverlay() {
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final idle = widget.onTap != null;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: (event) {
        if (event.pointer == _pointer) _endPress(releasePosition: event.position);
      },
      onPointerCancel: (event) {
        if (event.pointer == _pointer) _endPress();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: idle
            ? () {
                if (!_longPressed) widget.onTap?.call();
              }
            : null,
        child: Container(
          alignment: idle ? AlignmentDirectional.centerStart : Alignment.center,
          padding: idle ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8) : null,
          child: Text(
            idle ? locale.sendMessageOrHoldToTalk : locale.holdToTalk,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: idle
                ? FontScheme.fontBody.copyWith(color: colors.textColorTertiary)
                : FontScheme.fontSubBody.copyWith(color: colors.textColorPrimary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
