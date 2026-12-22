import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/audio_recorder/audio_recorder.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/ai/ai_media_process_manager.dart';
import 'package:tencent_chat_uikit/src/ai/tts/tts_playback_helper.dart';
import 'package:tencent_chat_uikit/src/ai/tts/tts_text_sanitizer.dart';
import 'package:tencent_chat_uikit/src/ai/tts/voice_message_config.dart';
import 'package:tencent_chat_uikit/src/common/language/index.dart';
import 'package:tencent_chat_uikit/src/message_input/asr/asr_service_error.dart';
import 'package:tencent_chat_uikit/src/message_input/asr/realtime_asr.dart';
import 'package:tencent_chat_uikit/src/message_input/src/record_pointer_up_action.dart';

/// State machine of [AudioRecordOverlay].
///
/// - [recording]: default state on overlay show. Waveform + cancel (and optional
///   convert) buttons + release-to-* hint.
/// - [converting]: voice-to-text in progress. Three-dot animation; bottom
///   buttons stay visible but ignore taps.
/// - [editing]: conversion succeeded. Editable TextField with converted text +
///   three buttons (cancel / send original / send text).
/// - [error]: conversion failed (or returned empty / timed out). Any tap on the
///   overlay closes it.
enum _OverlayState { recording, converting, editing, error }

const double _recognitionBubbleBottomRatio = 0.34;

@visibleForTesting
BoxConstraints recognitionBubbleBodyConstraints({
  required bool expanded,
  required double screenHeight,
}) {
  const compactHeight = 56.0;
  if (!expanded) {
    return const BoxConstraints.tightFor(height: compactHeight);
  }
  return BoxConstraints(
    minHeight: compactHeight,
    maxHeight: screenHeight * 0.4,
  );
}

@visibleForTesting
double recognitionBubbleAnchorFromTop({
  required double initialViewportHeight,
}) {
  return initialViewportHeight * (1 - _recognitionBubbleBottomRatio);
}

@visibleForTesting
double recognitionBubbleTop({
  required double anchorY,
  required double bubbleHeight,
}) {
  return anchorY - bubbleHeight;
}

@visibleForTesting
const double recordingHintSlotHeight = 20;

const double _kRecordButtonSize = 72;
const double _kRecordButtonHoverSize = 84;
const double _kRecordButtonIdleAlpha = 0.18;

/// Height of the curved "release to send" area above the safe-area inset.
const double _kRecordArcHeight = 115;

@visibleForTesting
const double recognitionWaveformViewportHeight = 24;

@visibleForTesting
String formatRecordingDuration(int durationMs) {
  final totalSeconds = durationMs <= 0 ? 0 : durationMs ~/ 1000;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// Press-to-talk recording overlay. Hovering cancel turns it red, hovering
/// convert highlights the convert button, and the last 10s show a
/// countdown. Later states: see [_OverlayState].
class AudioRecordOverlay extends StatefulWidget {
  final ValueChanged<RecordInfo> onSendAudio;
  final AudioRecorder? recorder;

  /// Fired when the recording is cancelled (user dragged to cancel button,
  /// pressed cancel in editing state, or tapped the error bubble).
  final VoidCallback onRecordCancelled;

  /// Fired when the user accepts the converted text (and optionally edits it)
  /// and presses "send" in editing state. Required when [enableAudioToText]
  /// is true and the user reaches the editing state.
  final ValueChanged<String> onSendText;

  /// When true, recording state shows an additional convert-to-text button
  /// next to cancel; releasing on it triggers voice-to-text conversion.
  final bool enableAudioToText;

  /// 滑到「转文字」时边说边出字。还需要 [RealtimeAsr.provider] 已注入可用实现，
  /// 否则自动退回「松手后上传整段音频再识别」。
  final bool enableRealtimeAudioToText;

  /// 松手是否发送原语音。false 时中间区域松手按取消处理、提示改为「滑到转文字」，
  /// 转文字结果里也不提供「发送原语音」。
  final bool enableSendRecordedAudio;

  /// Manager that performs upload + voice-to-text conversion. Defaults to a
  /// real [AiMediaProcessManager] backed by SDK experimental APIs; tests can
  /// inject a fake.
  final AiMediaProcessManager? mediaProcessManager;

  /// Optional: provide these when the overlay lives inside an [OverlayEntry],
  /// where the normal InheritedWidget lookup would fail.
  final SemanticColorScheme? colorScheme;
  final ChatLocalizations? chatLocalizations;

  const AudioRecordOverlay({
    super.key,
    required this.onSendAudio,
    required this.onSendText,
    required this.onRecordCancelled,
    this.recorder,
    this.enableAudioToText = false,
    this.enableRealtimeAudioToText = true,
    this.enableSendRecordedAudio = true,
    this.mediaProcessManager,
    this.colorScheme,
    this.chatLocalizations,
  });

  @override
  State<AudioRecordOverlay> createState() => AudioRecordOverlayState();
}

class AudioRecordOverlayState extends State<AudioRecordOverlay>
    with TickerProviderStateMixin {
  late final AudioRecorder _audioRecorder;
  late final AnimationController _waveAnimationController;
  late final AnimationController _dotsAnimationController;
  late final AiMediaProcessManager _mediaProcessManager;

  _OverlayState _state = _OverlayState.recording;
  bool _isRecording = false;
  bool _isFingerOverCancel = false;
  bool _isFingerOverConvert = false;
  int _recordingDurationMs = 0;

  RecordPointerUpAction? _releaseAction;
  late final RecordInfo _originalAudio;
  bool _closed = false;

  final _editingController = TextEditingController();
  final _editingFocusNode = FocusNode();

  /// First ASR transcription text — the immutable source for translation.
  /// Switching languages always translates from this, never from a prior
  /// translation, to avoid cumulative information loss.
  String _asrOriginalText = '';

  String? _translatedText;

  bool _isTranslating = false;

  bool _isPlayingTts = false;

  TtsPlaybackHelper? _ttsHelper;

  /// 本次长按的实时识别会话。null 表示这次没跑实时识别（关掉了 / 没注入 provider /
  /// 采集起不来），松手后走原来的整段上传识别。
  RealtimeAsrSession? _realtimeSession;
  StreamSubscription<String>? _realtimeSubscription;

  /// 实时识别到目前为止的文本，非空时录音气泡铺开显示它。
  String _realtimeText = '';

  /// 识别气泡主体底边（箭头根部）相对浮层顶部的固定坐标。
  ///
  /// Android 手势条显隐会改变 MediaQuery 高度；如果每帧都按新高度从底部重算，
  /// 气泡会跟着系统栏上下跳。一次录音只在首次布局时取值，后续 Insets 变化不改它。
  double? _recognitionBubbleAnchorY;

  /// 手指是否已经滑到过「转文字」一次。会话按下时就建好了，这里只触发一次
  /// [RealtimeAsrSession.beginRecognize]，滑走再滑回来不重开。
  bool _hasBegunRealtimeRecognize = false;

  /// 语音识别服务不可用的提示框进程内只弹一次：聊天页反复重建，放在页面上就成了
  /// 每进一次页面弹一次。之后的失败按普通失败展示。
  static bool _asrUnavailableDialogShown = false;

  /// Translate target languages offered in the record-translation selector.
  /// Codes must match the IMSDK text-translation backend contract. Notably
  /// Traditional Chinese is `zh-TR`, NOT the more common BCP-47 `zh-TW` —
  /// the latter is rejected by the backend.
  static const List<Map<String, String>> _translateLanguageOptions = [
    {"code": "zh", "name": "简体中文"},
    {"code": "zh-TR", "name": "繁體中文"},
    {"code": "en", "name": "English"},
    {"code": "ja", "name": "日本語"},
    {"code": "ko", "name": "한국어"},
    {"code": "fr", "name": "Français"},
    {"code": "es", "name": "Español"},
    {"code": "it", "name": "Italiano"},
    {"code": "de", "name": "Deutsch"},
    {"code": "tr", "name": "Türkçe"},
    {"code": "ru", "name": "Русский"},
    {"code": "pt", "name": "Português"},
    {"code": "vi", "name": "Tiếng Việt"},
    {"code": "id", "name": "Bahasa Indonesia"},
    {"code": "th", "name": "ภาษาไทย"},
    {"code": "ms", "name": "Bahasa Melayu"},
  ];

  static const int _maxDurationSec = 60;

  static const int _countdownThresholdSec = 10;

  /// Horizontal padding for the converting / editing / error panel content.
  /// Larger than the recording-state padding to give the bubble + buttons
  /// some breathing room near the screen edges.
  static const double _kPanelHPadding = 40.0;

  /// Vertical gap between the bubble (text/dots/error) and the three-button
  /// row in the converting / editing / error states.
  static const double _kBubbleToButtonsGap = 40.0;

  /// Distance from the right edge of the panel content (i.e., from the
  /// right edge of the bubble — they align by virtue of using the same
  /// horizontal padding) to the horizontal CENTER of the "send" button.
  /// Used to position the bubble's downward arrow so it points at the
  /// send button's circle. Send circle is 80 wide → its center sits at
  /// 40px from the row's right edge.
  static const double _kSendButtonCenterFromRight = 40.0;

  /// 录音识别气泡：只有波形时的宽度。
  static const double _kRecognitionBubbleCompactWidth = 200.0;

  /// 录音识别气泡离屏幕左右边缘的最小距离。
  static const double _kRecognitionBubbleEdgeMargin = 16.0;

  /// 实时文本最多占这么高，再多就内部滚动，免得气泡顶出屏幕。
  static const double _kRecognitionTextMaxHeight = 220.0;

  final GlobalKey _cancelButtonKey = GlobalKey();
  final GlobalKey _convertButtonKey = GlobalKey();

  final List<double> _waveHeights = List.generate(20, (_) => 0.5);
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _waveAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    )..addListener(_updateWaveHeights);

    // Three-dot pulse: 1.2s loop is comfortable. Runs from the start because
    // the realtime bubble shows the same dots while waiting for its first text.
    _dotsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();

    _audioRecorder = widget.recorder ?? AudioRecorder();
    _audioRecorder.initialize(
      onProgressUpdate: _onProgressUpdate,
      onStateChanged: _onStateChanged,
    );

    _mediaProcessManager =
        widget.mediaProcessManager ?? AiMediaProcessManager();
  }

  @override
  void dispose() {
    if (!_closed) _audioRecorder.cancelRecord();
    _closed = true;
    _waveAnimationController.removeListener(_updateWaveHeights);
    _waveAnimationController.dispose();
    _dotsAnimationController.dispose();
    _audioRecorder.dispose();
    unawaited(_disposeRealtimeSession());
    _ttsHelper?.stop();
    _editingController.dispose();
    _editingFocusNode.dispose();
    super.dispose();
  }

  void _updateWaveHeights() {
    if (!_isRecording || !mounted) return;
    setState(() {
      for (int i = 0; i < _waveHeights.length; i++) {
        final target = 0.2 + _random.nextDouble() * 0.8;
        _waveHeights[i] = _waveHeights[i] + (target - _waveHeights[i]) * 0.3;
      }
    });
  }

  void _onProgressUpdate(int durationMs, double progress) {
    if (mounted && !_closed) {
      setState(() {
        _recordingDurationMs = durationMs;
      });
    }
  }

  void _onStateChanged(bool isRecording) {
    if (mounted && !_closed) {
      setState(() {
        _isRecording = isRecording;
      });

      if (isRecording) {
        _waveAnimationController.repeat();
      } else {
        _waveAnimationController.stop();
        _waveAnimationController.reset();
      }
    }
  }

  Future<void> startRecord({required String filePath}) async {
    final started = await _audioRecorder.startRecord(
      filePath: filePath,
      onComplete: _onRecordingComplete,
    );
    if (!started) {
      _cancel();
    } else if (_isRecording && !_closed) {
      unawaited(_primeRealtimeSession());
    }
  }

  void updatePointerPosition(Offset position) {
    if (!_isRecording || _closed || _releaseAction != null) return;
    final overCancel = _isPointerOverButton(_cancelButtonKey, position);
    final overConvert =
        !overCancel && _isPointerOverButton(_convertButtonKey, position);
    if (overCancel == _isFingerOverCancel &&
        overConvert == _isFingerOverConvert) {
      return;
    }
    setState(() {
      _isFingerOverCancel = overCancel;
      _isFingerOverConvert = overConvert;
    });
    _beginRecognitionIfNeeded();
  }

  bool _isPointerOverButton(GlobalKey key, Offset position) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return false;
    final bounds = (Offset.zero & box.size).inflate(20);
    return bounds.contains(box.globalToLocal(position));
  }

  void releaseAt(Offset position) {
    if (!_isRecording || _closed || _releaseAction != null) return;
    _releaseAction = recordPointerUpAction(
      overCancel: _isPointerOverButton(_cancelButtonKey, position),
      overConvert: _isPointerOverButton(_convertButtonKey, position),
      allowSendAudio: widget.enableSendRecordedAudio,
    );
    if (_releaseAction == RecordPointerUpAction.cancel) {
      cancelRecording();
      return;
    }
    _audioRecorder.stopRecord();
  }

  void cancelRecording() {
    if (_state == _OverlayState.recording) _cancel();
  }

  void _onRecordingComplete(RecordInfo? record) {
    if (_closed || _state != _OverlayState.recording) return;
    final locale = widget.chatLocalizations ?? ChatLocalizations.of(context);
    if (record?.errorCode == AudioRecordResultCode.errorLessThanMinDuration) {
      Toast.warning(context, locale.sayTimeShort);
    }
    if (record == null ||
        record.path.isEmpty ||
        (record.errorCode != AudioRecordResultCode.success &&
            record.errorCode !=
                AudioRecordResultCode.successExceedMaxDuration)) {
      _cancel();
      return;
    }
    if (record.errorCode == AudioRecordResultCode.successExceedMaxDuration) {
      Toast.warning(context, locale.recordLimitTips);
    }
    final action = _releaseAction ??
        recordPointerUpAction(
          overCancel: _isFingerOverCancel,
          overConvert: _isFingerOverConvert,
          allowSendAudio: widget.enableSendRecordedAudio,
        );
    switch (action) {
      case RecordPointerUpAction.cancel:
        _cancel();
      case RecordPointerUpAction.send:
        _sendAudio(record);
      case RecordPointerUpAction.convert:
        _enterConverting(record);
    }
  }

  void _cancel() {
    if (_closed) return;
    _closed = true;
    if (_isRecording) {
      unawaited(_audioRecorder.cancelRecord());
      unawaited(_disposeRealtimeSession());
    }
    widget.onRecordCancelled();
  }

  void _sendAudio(RecordInfo record) {
    if (_closed || !widget.enableSendRecordedAudio) return;
    _closed = true;
    widget.onSendAudio(record);
  }

  void _sendText() {
    final text = _editingController.text.trim();
    if (_closed || text.isEmpty) return;
    _closed = true;
    widget.onSendText(text);
  }

  Future<void> _primeRealtimeSession() async {
    if (!widget.enableAudioToText || !widget.enableRealtimeAudioToText) {
      return;
    }
    await RealtimeAsr.ensureDefaultProvider();
    if (_closed || !_isRecording || !RealtimeAsr.isAvailable) {
      return;
    }
    final session = RealtimeAsr.provider.createSession(
      language: WidgetsBinding.instance.platformDispatcher.locale.languageCode,
    );
    final primed = await session.prime();
    // 采集起来之前手指已经松开（录音结束 / 取消），这次不再需要实时识别
    if (!primed ||
        _closed ||
        !_isRecording ||
        _state != _OverlayState.recording) {
      await session.cancel();
      return;
    }
    _realtimeSubscription = session.onTextChanged.listen((text) {
      if (_closed || _state != _OverlayState.recording) return;
      setState(() {
        _realtimeText = text;
      });
    });
    setState(() {
      _realtimeSession = session;
    });
    _beginRecognitionIfNeeded();
  }

  void _beginRecognitionIfNeeded() {
    final session = _realtimeSession;
    if (!_isFingerOverConvert ||
        _hasBegunRealtimeRecognize ||
        session == null) {
      return;
    }
    _hasBegunRealtimeRecognize = true;
    unawaited(session.beginRecognize());
  }

  Future<void> _disposeRealtimeSession({bool cancel = true}) async {
    final session = _realtimeSession;
    _realtimeSession = null;
    _hasBegunRealtimeRecognize = false;
    await _realtimeSubscription?.cancel();
    _realtimeSubscription = null;
    if (cancel) {
      await session?.cancel();
    }
  }

  void _enterConverting(RecordInfo record) {
    _originalAudio = record;
    final session = _realtimeSession;
    final partialText =
        session != null && session.isRecognizing ? session.text : '';
    if (partialText.trim().isNotEmpty) {
      // 边说边识别的文本松手那一刻就在手上，拿它把编辑态一次铺成最终形态，
      // 别再走一轮「三个点 → 文本」。尾句还在路上，收尾后再补一次完整文本。
      _applyRecognizedText(partialText);
    } else {
      setState(() {
        _state = _OverlayState.converting;
      });
      _dotsAnimationController.repeat();
    }
    _finishConversion(record.path);
  }

  /// 优先用边说边识别的结果；没有（关掉了 / 设备不支持 / 会话没建起来 /
  /// 一个字都没识别出来）才回落到上传整段音频再识别。
  Future<void> _finishConversion(String filePath) async {
    final session = _realtimeSession;
    if (session != null && session.isRecognizing) {
      // 松手那一刻尾句往往还在路上，finish() 内部会留一个收尾窗口再返回
      final realtimeText = await session.finish();
      await _disposeRealtimeSession(cancel: false);
      if (_closed) return;
      if (realtimeText.trim().isNotEmpty) {
        _applyRecognizedText(realtimeText);
        return;
      }
    } else {
      await _disposeRealtimeSession();
      if (_closed) return;
    }
    await _runConversion(filePath);
  }

  /// 识别结果到了。还在识别中就进编辑态；已经用部分结果铺开时原地替换，
  /// 但用户动手改过编辑框就让路。
  void _applyRecognizedText(String text) {
    final userEdited = _editingController.text != _asrOriginalText;
    if (userEdited || _isTranslating || _translatedText != null) return;
    _dotsAnimationController.stop();
    _dotsAnimationController.reset();
    _ttsHelper?.stop();
    setState(() {
      _state = _OverlayState.editing;
      _asrOriginalText = text;
      _isPlayingTts = false;
    });
    _setControllerText(text);
  }

  @visibleForTesting
  void enterConvertingForTest(String filePath) {
    _enterConverting(RecordInfo(path: filePath, duration: 1));
  }

  @visibleForTesting
  void updateRecordingDurationForTest(int durationMs) {
    _onProgressUpdate(durationMs, durationMs / (_maxDurationSec * 1000));
  }

  Future<void> _runConversion(String filePath) async {
    final result = await _mediaProcessManager.convert(filePath);
    if (_closed) return;

    if (result is AiAsrSuccess && result.text.isNotEmpty) {
      _applyRecognizedText(result.text);
      return;
    }
    if (result is AiAsrFailure &&
        AsrServiceError.isServiceUnavailable(result.code)) {
      _showAsrUnavailableDialogOnce();
    }
    // 已经用实时识别的部分结果铺开了，保住它，不切到失败态
    if (_state == _OverlayState.editing) return;
    setState(() {
      _state = _OverlayState.error;
    });
    _dotsAnimationController.stop();
    _dotsAnimationController.reset();
  }

  /// 每次转文字照常请求，资源包续上后不用重启就能恢复。
  void _showAsrUnavailableDialogOnce() {
    if (_asrUnavailableDialogShown) return;
    _asrUnavailableDialogShown = true;
    final chatLocale =
        widget.chatLocalizations ?? ChatLocalizations.of(context);
    // 走 DialogOverlayManager 插到最上层；Navigator 弹窗会压在录音浮层下面
    AtomicAlertDialog.showWithConfig(
      context,
      config: AlertDialogConfig(
        title: chatLocale.asrUnavailableTitle,
        content: chatLocale.asrUnavailableContent,
        confirmConfig: ButtonConfig(text: chatLocale.asrUnavailableConfirm),
      ),
    );
  }

  int get _remainingSeconds {
    final elapsed = (_recordingDurationMs / 1000).floor();
    return _maxDurationSec - elapsed;
  }

  bool get _showCountdown =>
      _remainingSeconds <= _countdownThresholdSec && _isRecording;

  @override
  Widget build(BuildContext context) {
    final colorScheme =
        widget.colorScheme ?? BaseThemeProvider.colorsOf(context);
    final chatLocale =
        widget.chatLocalizations ?? ChatLocalizations.of(context);

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: _state == _OverlayState.recording
                ? ColoredBox(color: Colors.black.withValues(alpha: 0.7))
                : DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          colorScheme.bgColorOperate.withValues(alpha: 0),
                          colorScheme.bgColorOperate.withValues(alpha: 0.7),
                          colorScheme.bgColorOperate,
                          colorScheme.bgColorOperate,
                        ],
                        stops: const [0, 0.42, 0.67, 1],
                      ),
                    ),
                  ),
          ),
        ),

        // 录音中的识别气泡：浮在屏幕中部，与底部按钮行分开。
        if (_state == _OverlayState.recording)
          _buildRecognitionBubble(colorScheme),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _buildBottomPanel(colorScheme, chatLocale),
        ),

        if (_state == _OverlayState.error) _buildErrorTapCatcher(),
      ],
    );
  }

  Widget _buildBottomPanel(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.padding.bottom;
    // viewInsets.bottom > 0 means the soft keyboard is up. Lift the entire
    // overlay panel above the keyboard so the bubble + buttons remain
    // visible while the user edits the converted text.
    final keyboardInset = mediaQuery.viewInsets.bottom;
    final liftedAboveKeyboard = keyboardInset > 0;
    // NOTE: Do NOT wrap with AnimatedPadding — `viewInsets.bottom` is already
    // updated continuously by the framework in sync with the system keyboard
    // animation (iOS in particular). Layering an AnimatedPadding on top adds
    // a second easing curve, making the panel visibly lag behind the keyboard.
    // The recording state floats on the mask and draws its own arc down to
    // the screen edge (spec 02-17), so it skips the solid panel.
    final isRecording = _state == _OverlayState.recording;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        color: Colors.transparent,
        padding: EdgeInsets.only(
          // When keyboard is up the safe-area is irrelevant (keyboard already
          // covers it), so collapse padding to 0 to avoid extra empty space.
          bottom: liftedAboveKeyboard || isRecording ? 0 : bottomPadding,
        ),
        child: isRecording
            ? _buildRecording(colorScheme, chatLocale)
            : _buildPreviewPanel(colorScheme, chatLocale),
      ),
    );
  }

  Widget _buildRecording(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRecordingButtonsRow(colorScheme, chatLocale),
        const SizedBox(height: 24),
        _buildHintText(colorScheme, chatLocale),
        const SizedBox(height: 14),
        _RecordSendArc(
          isCancelling: _isFingerOverCancel || _isFingerOverConvert,
          bottomPadding: bottomPadding,
          colorScheme: colorScheme,
        ),
      ],
    );
  }

  /// 屏幕中部的识别气泡。三种形态：
  ///
  /// - 默认：居中的小气泡，只有波形，箭头在正中
  /// - 停在「转文字」且已经识别出字：铺满宽度显示实时文本，箭头指向转文字按钮
  /// - 停在「取消」：小气泡变红并左移到取消按钮上方，箭头指向取消按钮
  Widget _buildRecognitionBubble(SemanticColorScheme colorScheme) {
    final size = MediaQuery.of(context).size;
    final anchorY = _recognitionBubbleAnchorY ??=
        recognitionBubbleAnchorFromTop(initialViewportHeight: size.height);
    // 没有实时会话（没注入 provider / 开关关了 / 采集起不来）时不铺开：铺开了也永远不会出字，
    // 那就是一个停在「识别中」的空框。有会话就立刻铺开，不等第一个结果。
    final expanded = _isFingerOverConvert && _realtimeSession != null;
    final bubbleColor = _isFingerOverCancel
        ? colorScheme.textColorError
        : colorScheme.bgColorBubbleOwn;

    // 两个圆形按钮各自在自己那一侧，spaceEvenly 排布下中心大致在 1/4 与 3/4 处
    final cancelCenterFromLeft = size.width * 0.25;
    final convertCenterFromRight = size.width * 0.25;

    final double left;
    final double right;
    final double arrowRightOffset;
    if (expanded) {
      left = _kRecognitionBubbleEdgeMargin;
      right = _kRecognitionBubbleEdgeMargin;
      arrowRightOffset =
          (convertCenterFromRight - _kRecognitionBubbleEdgeMargin)
              .clamp(20.0, size.width);
    } else if (_isFingerOverCancel) {
      left = (cancelCenterFromLeft - _kRecognitionBubbleCompactWidth / 2)
          .clamp(_kRecognitionBubbleEdgeMargin, size.width);
      right = (size.width - left - _kRecognitionBubbleCompactWidth)
          .clamp(_kRecognitionBubbleEdgeMargin, size.width);
      arrowRightOffset = size.width - right - cancelCenterFromLeft;
    } else {
      left = (size.width - _kRecognitionBubbleCompactWidth) / 2;
      right = left;
      arrowRightOffset = _kRecognitionBubbleCompactWidth / 2;
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _RecognitionBubbleLayoutDelegate(
            left: left,
            right: right,
            anchorY: anchorY,
          ),
          child: _BubbleWithArrow(
            key: const Key('vtt_recognition_bubble'),
            color: bubbleColor,
            arrowRightOffset: arrowRightOffset,
            child: Container(
              constraints: recognitionBubbleBodyConstraints(
                expanded: expanded,
                screenHeight: size.height,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: expanded
                  ? _buildRecognitionBubbleText(colorScheme)
                  : _buildCompactBubbleContent(colorScheme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactBubbleContent(SemanticColorScheme colorScheme) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            KeyedSubtree(
              key: const Key('vtt_recording_waveform'),
              child: _buildWaveform(colorScheme, barCount: 20),
            ),
            const SizedBox(width: 8),
            Text(
              formatRecordingDuration(_recordingDurationMs),
              key: const Key('vtt_recording_duration'),
              maxLines: 1,
              softWrap: false,
              style: FontScheme.caption3Bold.copyWith(
                color: colorScheme.textColorAntiPrimary,
                decoration: TextDecoration.none,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecognitionBubbleText(SemanticColorScheme colorScheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxHeight: _kRecognitionTextMaxHeight),
            child: SingleChildScrollView(
              reverse: true, // 新识别出的字追加在末尾，让视口跟着走
              // 还没出字时先放半透明占位，免得铺开的气泡是一片空白
              child: Text(
                _realtimeText.isEmpty
                    ? (widget.chatLocalizations ??
                            ChatLocalizations.of(context))
                        .realtimeTranscribing
                    : _realtimeText,
                style: FontScheme.fontBody.copyWith(
                  height: 1.4,
                  color: _realtimeText.isEmpty
                      ? colorScheme.textColorAntiPrimary.withValues(alpha: 0.6)
                      : colorScheme.textColorAntiPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // 铺开出字后文本是主角，波形缩到行尾。时长让位。
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: _buildWaveform(colorScheme, barCount: 8),
        ),
      ],
    );
  }

  Widget _buildRecordingButtonsRow(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final cancelBtn = _buildCancelButton(colorScheme, chatLocale);
    if (!widget.enableAudioToText) {
      return Center(child: cancelBtn);
    }
    final convertBtn = _buildConvertButton(colorScheme, chatLocale);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [cancelBtn, convertBtn],
    );
  }

  /// 随音量起伏的竖条，气泡内容用。[barCount] 控制宽度：气泡铺开后波形缩到行尾当状态指示。
  Widget _buildWaveform(SemanticColorScheme colorScheme,
      {required int barCount}) {
    return SizedBox(
      height: recognitionWaveformViewportHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (index) {
          const baseHeights = [
            6.0,
            8.0,
            14.0,
            10.0,
            18.0,
            8.0,
            12.0,
            6.0,
            14.0,
            18.0
          ];
          final baseHeight = baseHeights[index % baseHeights.length];
          final waveIndex = index % _waveHeights.length;
          final animatedHeight = _isRecording
              ? baseHeight * _waveHeights[waveIndex]
              : baseHeight * 0.3;

          return Padding(
            padding: EdgeInsetsDirectional.only(start: index == 0 ? 0 : 2.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 2.5,
              height: animatedHeight.clamp(3.0, 24.0),
              decoration: BoxDecoration(
                color: colorScheme.textColorAntiPrimary,
                borderRadius: BorderRadius.circular(1.25),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHintText(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    String hintText;

    // 手指位置的提示优先于倒计时：用户正在决定松手干什么，这时候读秒没有意义
    if (_isFingerOverCancel) {
      hintText = chatLocale.releaseToCancel;
    } else if (_isFingerOverConvert) {
      // 实时文本已经铺在气泡里了，再写「松开转文字」是噪音
      hintText = _realtimeSession != null ? '' : chatLocale.releaseToConvert;
    } else if (_showCountdown) {
      hintText = chatLocale.recordCountdownTips(_remainingSeconds);
    } else if (!widget.enableSendRecordedAudio) {
      // 中间松手不会发语音，只会取消
      hintText = widget.enableAudioToText
          ? chatLocale.slideToTranscribeHint
          : chatLocale.releaseToCancel;
    } else {
      hintText = chatLocale.releaseToSend;
    }

    return SizedBox(
      height: recordingHintSlotHeight,
      child: Center(
        child: Text(
          hintText,
          style: FontScheme.fontSummary.copyWith(
            color: colorScheme.textColorButton.withValues(alpha: 0.8),
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  Widget _buildCancelButton(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final isHover = _isFingerOverCancel;
    final bgColor = isHover
        ? colorScheme.listColorDefault
        : colorScheme.textColorButton
            .withValues(alpha: _kRecordButtonIdleAlpha);
    final iconColor =
        isHover ? colorScheme.textColorPrimary : colorScheme.textColorButton;

    return AnimatedContainer(
      key: _cancelButtonKey,
      duration: const Duration(milliseconds: 200),
      width: isHover ? _kRecordButtonHoverSize : _kRecordButtonSize,
      height: isHover ? _kRecordButtonHoverSize : _kRecordButtonSize,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Semantics(
          key: const Key('vtt_cancel_button'),
          label: chatLocale.cancel,
          child: SvgPicture.asset(
            'chat_assets/icon/record_cancel_x.svg',
            package: 'tencent_chat_uikit',
            width: 28,
            height: 28,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }

  Widget _buildConvertButton(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final isHover = _isFingerOverConvert;
    final bgColor = isHover
        ? colorScheme.listColorDefault
        : colorScheme.textColorButton
            .withValues(alpha: _kRecordButtonIdleAlpha);
    final textColor =
        isHover ? colorScheme.textColorPrimary : colorScheme.textColorButton;

    return AnimatedContainer(
      key: _convertButtonKey,
      duration: const Duration(milliseconds: 200),
      width: isHover ? _kRecordButtonHoverSize : _kRecordButtonSize,
      height: isHover ? _kRecordButtonHoverSize : _kRecordButtonSize,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Semantics(
          label: chatLocale.convertToText,
          excludeSemantics: true,
          child: Text(
            chatLocale.messageInputTranscribeGlyph,
            key: const Key('vtt_convert_button'),
            textAlign: TextAlign.center,
            style: FontScheme.fontPageTitle.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewPanel(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    final editing = _state == _OverlayState.editing;
    final failed = _state == _OverlayState.error;
    final Widget bubbleContent;
    if (editing) {
      bubbleContent = _buildTranscriptEditor(colorScheme);
    } else if (failed) {
      bubbleContent = _buildErrorContent(colorScheme, chatLocale);
    } else {
      bubbleContent = _ConvertingBubbleContent(
        key: const Key('vtt_converting_dots'),
        controller: _dotsAnimationController,
        dotColor: colorScheme.textColorAntiPrimary,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _kPanelHPadding),
          child: _BubbleWithArrow(
            key: failed ? const Key('vtt_error_bubble') : null,
            color: failed
                ? colorScheme.textColorError
                : colorScheme.bgColorBubbleOwn,
            arrowRightOffset: _kSendButtonCenterFromRight,
            child: bubbleContent,
          ),
        ),
        if (editing) ...[
          const SizedBox(height: 12),
          _buildTranslateChipRow(colorScheme),
          const SizedBox(height: 16),
        ] else
          const SizedBox(height: _kBubbleToButtonsGap),
        _buildEditingButtonsRow(colorScheme, chatLocale, disabled: !editing),
        const SizedBox(height: 16),
        _buildPreviewWaveformBar(colorScheme),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildTranscriptEditor(SemanticColorScheme colorScheme) {
    final textColor = colorScheme.textColorAntiPrimary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _editingFocusNode.requestFocus,
      child: Container(
        constraints: const BoxConstraints(minHeight: 70, maxHeight: 220),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Theme(
          data: Theme.of(context).copyWith(
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: textColor,
              selectionHandleColor: textColor,
              selectionColor: textColor.withValues(alpha: 0.35),
            ),
          ),
          child: TextField(
            key: const Key('vtt_editing_textfield'),
            controller: _editingController,
            focusNode: _editingFocusNode,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            cursorColor: textColor,
            selectionControls: _NoCollapsedHandleSelectionControls.instance,
            magnifierConfiguration: TextMagnifierConfiguration.disabled,
            style: FontScheme.caption1Regular.copyWith(
              color: textColor,
              decoration: TextDecoration.none,
            ),
            decoration: const InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorContent(
      SemanticColorScheme colorScheme, ChatLocalizations chatLocale) {
    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      alignment: Alignment.center,
      child: Text(
        chatLocale.voiceToTextFailed,
        style: FontScheme.caption1Regular.copyWith(
          color: colorScheme.textColorButton,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }

  Widget _buildPreviewWaveformBar(SemanticColorScheme colorScheme) {
    const dotSize = 3.0;
    const dotPadding = 4.0;
    const dotSpacing = dotSize + dotPadding * 2;
    const maxDots = 24;
    final dot = Padding(
      padding: const EdgeInsets.symmetric(horizontal: dotPadding),
      child: Container(
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: colorScheme.textColorPrimary,
          shape: BoxShape.circle,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: colorScheme.bgColorInput,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const SizedBox(width: 48),
            Expanded(
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final count =
                      min(maxDots, constraints.maxWidth ~/ dotSpacing);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.filled(count, dot),
                  );
                },
              ),
            ),
            SizedBox(
              width: 48,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  formatRecordingDuration(_originalAudio.duration * 1000),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.none,
                    color: colorScheme.textColorPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Row of action chips shown between the text bubble and the three buttons.
  /// Before translation: a single "Translate" chip. After translation:
  /// "Undo Translation" / "Switch Language" / "Read Aloud" (or "Stop").
  Widget _buildTranslateChipRow(SemanticColorScheme colorScheme) {
    final chatLocale = ChatLocalizations.of(context);
    final List<Widget> children;
    if (_translatedText == null) {
      children = [
        _buildActionChip(
          colorScheme,
          label: chatLocale.voiceTranslate,
          onTap: _isTranslating ? null : _onTranslateTapped,
        ),
      ];
    } else {
      children = [
        _buildActionChip(
          colorScheme,
          label: chatLocale.voiceCancelTranslation,
          onTap: _onCancelTranslationTapped,
        ),
        const SizedBox(width: 8),
        _buildActionChip(
          colorScheme,
          label: chatLocale.voiceSwitchLanguage,
          onTap: _isTranslating ? null : _onSwitchLanguageTapped,
        ),
        const SizedBox(width: 8),
        _buildActionChip(
          colorScheme,
          label: _isPlayingTts
              ? chatLocale.voiceStopReadAloud
              : chatLocale.voiceReadAloud,
          onTap: _onReadAloudTapped,
        ),
      ];
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _kPanelHPadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildActionChip(
    SemanticColorScheme colorScheme, {
    required String label,
    required VoidCallback? onTap,
  }) {
    final disabled = onTap == null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.buttonColorSecondaryDefault,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: FontScheme.caption2Regular.copyWith(
            color: disabled
                ? colorScheme.textColorDisable
                : colorScheme.textColorPrimary,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  Future<void> _onTranslateTapped() async {
    final config = VoiceMessageConfig.instance;
    // Refresh from local storage so a previously saved language survives an
    // app restart (the singleton's in-memory cache starts empty).
    await config.load();
    if (_closed) return;
    var lang = config.recordTranslateTargetLanguage;
    if (lang.isEmpty) {
      final picked = await _showLanguageSelector();
      if (picked == null) return;
      await config.setRecordTranslateTargetLanguage(picked);
      lang = picked;
    }
    await _translateTo(lang);
  }

  Future<void> _onSwitchLanguageTapped() async {
    final picked = await _showLanguageSelector();
    if (picked == null) return;
    await VoiceMessageConfig.instance.setRecordTranslateTargetLanguage(picked);
    await _translateTo(picked);
  }

  /// Always translates from [_asrOriginalText] (never from a prior translation).
  Future<void> _translateTo(String languageCode) async {
    if (!mounted) return;
    setState(() => _isTranslating = true);
    final result = await _mediaProcessManager.translateSingleText(
      text: _asrOriginalText,
      targetLanguage: languageCode,
    );
    if (!mounted) return;
    setState(() => _isTranslating = false);
    if (result.success && result.text != null && result.text!.isNotEmpty) {
      _translatedText = result.text;
      _setControllerText(result.text!);
      setState(() {});
    } else {
      Toast.error(context, ChatLocalizations.of(context).voiceTranslateFailed);
    }
  }

  void _onCancelTranslationTapped() {
    _translatedText = null;
    _setControllerText(_asrOriginalText);
    setState(() {});
  }

  void _setControllerText(String text) {
    _editingController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _onReadAloudTapped() async {
    if (_isPlayingTts) {
      await _ttsHelper?.stop();
      if (mounted) setState(() => _isPlayingTts = false);
      return;
    }
    // Strip emoji so they aren't spoken.
    final text = sanitizeTextForTts(_editingController.text);
    if (text.isEmpty) return;
    // Refresh selected voice from local storage (survives app restart).
    await VoiceMessageConfig.instance.load();
    if (_closed) return;
    _ttsHelper ??= TtsPlaybackHelper(service: _mediaProcessManager);
    setState(() => _isPlayingTts = true);
    await _ttsHelper!.speak(
      text: text,
      voiceId: VoiceMessageConfig.instance.selectedVoiceId,
      onComplete: () {
        if (mounted) setState(() => _isPlayingTts = false);
      },
      onError: (e) {
        if (mounted) {
          setState(() => _isPlayingTts = false);
          Toast.error(context, ChatLocalizations.of(context).voiceTtsFailed);
        }
      },
    );
  }

  /// Language picker shown as an [OverlayEntry] so it renders ABOVE the audio
  /// record overlay (which itself lives in an OverlayEntry). A modal bottom
  /// sheet would be a Navigator route and appear behind the record panel.
  /// Returns the selected language code, or null when dismissed.
  Future<String?> _showLanguageSelector() async {
    final overlay = Overlay.of(context);
    final colorScheme =
        widget.colorScheme ?? BaseThemeProvider.colorsOf(context);
    final chatLocale = ChatLocalizations.of(context);
    final currentLang =
        VoiceMessageConfig.instance.recordTranslateTargetLanguage;

    final completer = Completer<String?>();
    late OverlayEntry entry;

    void close(String? result) {
      if (entry.mounted) entry.remove();
      if (!completer.isCompleted) completer.complete(result);
    }

    entry = OverlayEntry(
      builder: (overlayContext) {
        final mediaQuery = MediaQuery.of(overlayContext);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => close(null),
                child: const ColoredBox(color: Colors.black54),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Material(
                color: colorScheme.bgColorOperate,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: mediaQuery.size.height * 0.6,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            chatLocale.voiceSwitchLanguageSheetTitle,
                            style: FontScheme.caption2Regular.copyWith(
                              color: colorScheme.textColorSecondary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _translateLanguageOptions.length,
                            itemBuilder: (context, index) {
                              final option = _translateLanguageOptions[index];
                              final selected = currentLang == option['code'];
                              return InkWell(
                                onTap: () => close(option['code']),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Text(
                                    option['name'] ?? '',
                                    style: FontScheme.caption1Regular.copyWith(
                                      color: selected
                                          ? colorScheme.textColorLink
                                          : colorScheme.textColorPrimary,
                                      decoration: TextDecoration.none,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(entry);
    return completer.future;
  }

  Widget _buildEditingButtonsRow(
    SemanticColorScheme colorScheme,
    ChatLocalizations chatLocale, {
    required bool disabled,
  }) {
    // Layout:
    // - Outer horizontal padding `_kPanelHPadding` keeps the row away from
    //   screen edges.
    // - The three buttons are spaced evenly via `MainAxisAlignment.spaceBetween`,
    //   so the gap between cancel↔sendOriginal matches sendOriginal↔send.
    // - Send button stays anchored to the right edge (same horizontal padding
    //   as the bubble), which keeps the bubble's downward arrow aligned with
    //   its center (`_kSendButtonCenterFromRight`).
    // - The send button's vertical center aligns with the small icon-circles'
    //   vertical centers (24px from the row top): 80/2 - 48/2 = 16px upward
    //   translation.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _kPanelHPadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SmallActionButton(
            key: const Key('vtt_btn_cancel'),
            label: chatLocale.cancel,
            iconAsset: 'chat_assets/icon/close_audio_record.svg',
            colorScheme: colorScheme,
            onTap: disabled ? null : _cancel,
          ),
          if (widget.enableSendRecordedAudio)
            _SmallActionButton(
              key: const Key('vtt_btn_send_original'),
              label: chatLocale.sendOriginalVoice,
              iconAsset: 'chat_assets/icon/send_origin_audio.svg',
              colorScheme: colorScheme,
              onTap: disabled ? null : () => _sendAudio(_originalAudio),
            ),
          Transform.translate(
            offset: const Offset(0, -16),
            child: ValueListenableBuilder(
              valueListenable: _editingController,
              builder: (_, value, __) => _SendTextButton(
                key: const Key('vtt_btn_send_text'),
                label: chatLocale.send,
                colorScheme: colorScheme,
                enabled: !disabled && value.text.trim().isNotEmpty,
                onTap: _sendText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorTapCatcher() {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _cancel,
      ),
    );
  }
}

class _RecognitionBubbleLayoutDelegate extends SingleChildLayoutDelegate {
  const _RecognitionBubbleLayoutDelegate({
    required this.left,
    required this.right,
    required this.anchorY,
  });

  final double left;
  final double right;
  final double anchorY;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width =
        (constraints.maxWidth - left - right).clamp(0.0, constraints.maxWidth);
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: constraints.maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxTop = (size.height - childSize.height).clamp(0.0, size.height);
    final top = recognitionBubbleTop(
      anchorY: anchorY,
      bubbleHeight: childSize.height,
    ).clamp(0.0, maxTop);
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_RecognitionBubbleLayoutDelegate oldDelegate) {
    return left != oldDelegate.left ||
        right != oldDelegate.right ||
        anchorY != oldDelegate.anchorY;
  }
}

/// Rounded rectangle "bubble" with a downward-pointing triangle tail at
/// the bottom edge. The tail is positioned via [arrowRightOffset] which
/// measures the distance from the bubble's RIGHT edge to the tail's
/// horizontal center — used to make the tail point at the send button.
class _BubbleWithArrow extends StatelessWidget {
  const _BubbleWithArrow({
    super.key,
    required this.color,
    required this.arrowRightOffset,
    required this.child,
  });

  final Color color;
  final double arrowRightOffset;
  final Widget child;

  static const double _kArrowWidth = 14.0;
  static const double _kArrowHeight = 8.0;
  static const double _kRadius = 12.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(_kRadius),
          ),
          child: child,
        ),
        // Downward triangle tail. `bottom: -arrowHeight` makes the tail
        // protrude below the bubble. `right` positions its center along
        // the bubble's bottom edge.
        Positioned(
          right: arrowRightOffset - _kArrowWidth / 2,
          bottom: -_kArrowHeight + 0.5, // 0.5px overlap to avoid hairline gap
          child: CustomPaint(
            size: const Size(_kArrowWidth, _kArrowHeight),
            painter: _BubbleArrowPainter(color: color),
          ),
        ),
      ],
    );
  }
}

class _BubbleArrowPainter extends CustomPainter {
  _BubbleArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BubbleArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Animated three-dot content used in the converting state. Each dot
/// pulses out of phase, producing a smooth left-to-right shimmer.
/// Wrapped in a [_BubbleWithArrow] by the caller so the bubble shape +
/// downward arrow are consistent with the editing/error bubbles.
class _ConvertingBubbleContent extends StatelessWidget {
  const _ConvertingBubbleContent({
    super.key,
    required this.controller,
    required this.dotColor,
  });

  final AnimationController controller;

  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 70),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      alignment: Alignment.centerLeft,
      child: _PulsingDots(controller: controller, dotColor: dotColor),
    );
  }
}

/// Three dots pulsing out of phase. Shown both while the upload-then-convert
/// request is in flight and while the realtime bubble waits for its first
/// recognized characters.
class _PulsingDots extends StatelessWidget {
  const _PulsingDots({required this.controller, required this.dotColor});

  final AnimationController controller;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (controller.value + i / 3) % 1.0;
            final brightness = 0.3 + 0.7 * (1 - (phase * 2 - 1).abs());
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: dotColor.withValues(alpha: brightness),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _SmallActionButton extends StatelessWidget {
  const _SmallActionButton({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.colorScheme,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final SemanticColorScheme colorScheme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final iconColor =
        disabled ? colorScheme.textColorDisable : colorScheme.textColorPrimary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: disabled
                  ? colorScheme.buttonColorSecondaryDisabled
                  : colorScheme.buttonColorSecondaryDefault,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: SvgPicture.asset(
              iconAsset,
              package: 'tencent_chat_uikit',
              width: 20,
              height: 20,
              // Force-tint the icon so it's always visible regardless of
              // the SVG's intrinsic fill color (works around cases where
              // some SVG fills don't render reliably under OverlayEntry).
              colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: FontScheme.caption2Regular.copyWith(
              color: disabled
                  ? colorScheme.textColorDisable
                  : colorScheme.textColorSecondary,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary "send" button used in editing state. 80pt, matching Android.
class _SendTextButton extends StatelessWidget {
  const _SendTextButton({
    super.key,
    required this.label,
    required this.colorScheme,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final SemanticColorScheme colorScheme;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: enabled
              ? colorScheme.buttonColorPrimaryDefault
              : colorScheme.buttonColorPrimaryDisabled,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: FontScheme.caption1Medium.copyWith(
            color: colorScheme.textColorButton,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

/// Selection controls that behave like [MaterialTextSelectionControls] for
/// the left/right (active selection) handles but draw NOTHING for the
/// collapsed (no-selection) handle — i.e., when the caret is just blinking
/// after a tap, no diamond/water-drop is shown below it.
///
/// Background:
/// - On iOS, [CupertinoTextSelectionControls] paints an oval "water-drop"
///   handle below the caret in collapsed state.
/// - On Android (Material), the collapsed handle is a 45°-rotated square
///   that visually reads as a diamond / water-drop too.
/// Both look distracting on top of the editing bubble's blue background,
/// so we suppress them while keeping long-press selection fully usable.
class _NoCollapsedHandleSelectionControls
    extends MaterialTextSelectionControls {
  _NoCollapsedHandleSelectionControls._();

  static final _NoCollapsedHandleSelectionControls instance =
      _NoCollapsedHandleSelectionControls._();

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textHeight, [
    VoidCallback? onTap,
  ]) {
    if (type == TextSelectionHandleType.collapsed) {
      return const SizedBox.shrink();
    }
    return super.buildHandle(context, type, textHeight, onTap);
  }

  @override
  Offset getHandleAnchor(
    TextSelectionHandleType type,
    double textLineHeight,
  ) {
    if (type == TextSelectionHandleType.collapsed) {
      return Offset.zero;
    }
    return super.getHandleAnchor(type, textLineHeight);
  }
}

/// Curved send area at the bottom of the recording overlay: a light dome
/// with the voice glyph, which turns gray while the finger is over cancel
/// or transcribe.
class _RecordSendArc extends StatelessWidget {
  final bool isCancelling;
  final double bottomPadding;
  final SemanticColorScheme colorScheme;

  const _RecordSendArc({
    required this.isCancelling,
    required this.bottomPadding,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final top = isCancelling
        ? colorScheme.floatingColorDefault
        : colorScheme.bgColorBottomBar;
    final bottom = Color.lerp(top, colorScheme.textColorPrimary, 0.1) ?? top;
    final iconColor = isCancelling
        ? colorScheme.textColorTertiary
        : colorScheme.textColorSecondary;
    return SizedBox(
      height: _kRecordArcHeight + bottomPadding,
      width: double.infinity,
      child: CustomPaint(
        painter: _RecordSendArcPainter(top: top, bottom: bottom),
        child: Padding(
          padding: const EdgeInsets.only(top: 34),
          child: Align(
            alignment: Alignment.topCenter,
            child: SvgPicture.asset(
              'chat_assets/icon/message_sound.svg',
              package: 'tencent_chat_uikit',
              width: 30,
              height: 30,
              colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordSendArcPainter extends CustomPainter {
  final Color top;
  final Color bottom;

  _RecordSendArcPainter({required this.top, required this.bottom});

  @override
  void paint(Canvas canvas, Size size) {
    // Same curve as the design: edges start 55pt down, the crest peaks at
    // the top, sampled from a 375pt-wide reference.
    final w = size.width;
    final path = Path()
      ..moveTo(0, 55)
      ..cubicTo(w / 3, -18.33, w * 2 / 3, -18.33, w, 55)
      ..lineTo(w, size.height)
      ..lineTo(0, size.height)
      ..close();
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RecordSendArcPainter oldDelegate) =>
      oldDelegate.top != top || oldDelegate.bottom != bottom;
}
