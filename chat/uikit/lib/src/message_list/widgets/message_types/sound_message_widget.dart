import 'dart:io';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/audio_player/audio_player.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_list/message_list_config.dart';
import 'package:tencent_chat_uikit/src/message_list/utils/message_utils.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_status_mixin.dart';

class SoundMessageWidget extends StatefulWidget {
  final MessageInfo message;
  final bool isSelf;
  final double maxWidth;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final MessageListStore? messageListStore;
  final GlobalKey? bubbleKey;
  final MessageListConfigProtocol config;
  final bool isInMergedDetailView;
  final Color? bubbleColor;

  const SoundMessageWidget({
    super.key,
    required this.message,
    required this.isSelf,
    required this.maxWidth,
    required this.config,
    this.onTap,
    this.onLongPress,
    this.messageListStore,
    this.bubbleKey,
    this.isInMergedDetailView = false,
    this.bubbleColor,
  });

  @override
  State<SoundMessageWidget> createState() => _SoundMessageWidgetState();
}

class _SoundMessageWidgetState extends State<SoundMessageWidget> with MessageStatusMixin, SingleTickerProviderStateMixin {
  static const _waveFrameCount = 3;
  static const _waveFrameIntervalMs = 300;
  late final AnimationController _waveAnimation;
  bool _isPlaying = false;
  bool _isDownloading = false;

  late AudioPlayer _audioPlayer;

  @override
  void initState() {
    super.initState();
    _waveAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _waveFrameCount * _waveFrameIntervalMs),
    );
    _audioPlayer = AudioPlayer.createInstance().setListener(_AudioPlayerListenerImpl(
      onPlayingChanged: _setPlaying,
    ));
  }

  void _setPlaying(bool isPlaying) {
    if (!mounted || _isPlaying == isPlaying) return;
    if (isPlaying) {
      _waveAnimation.repeat();
    } else {
      _waveAnimation.reset();
    }
    setState(() => _isPlaying = isPlaying);
  }

  @override
  void dispose() {
    // 只解除本条消息的回调；不调用平台层 dispose，避免滑出屏幕的其它语音条
    // 清掉正在播放那条的进度/完成回调。退出聊天页由 MessageList 统一停止播放。
    _audioPlayer.setListener(null);
    _waveAnimation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    final statusAndTimeWidgets = buildStatusAndTimeWidgets(
      message: widget.message,
      isSelf: widget.isSelf,
      colors: colors,
      isShowTimeInBubble: widget.config.isShowTimeInBubble,
      enableReadReceipt: widget.config.enableReadReceipt,
      isInMergedDetailView: widget.isInMergedDetailView,
    );

    // The ASR bubble is built by MessageAttachmentBuilder and placed by
    // MessageItem outside the row holding the read receipt; inside this Column
    // it would drag the receipt to the bottom (Bug-956459).
    return GestureDetector(
      onTap: _handleTap,
      onLongPress: widget.onLongPress,
      child: Container(
        key: widget.bubbleKey,
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth,
        ),
        margin: EdgeInsets.zero,
        decoration: _getBubbleDecoration(colors),
        padding: EdgeInsets.symmetric(
          horizontal: MetricsScheme.chatBubblePaddingH,
          vertical: MetricsScheme.chatBubblePaddingV,
        ),
        child: Column(
          crossAxisAlignment: widget.isSelf ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            _buildSoundContent(colors),
            if (statusAndTimeWidgets.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: statusAndTimeWidgets,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _handleTap() {
    widget.onTap?.call();
    _playSoundMessage();
  }

  Widget _buildSoundContent(SemanticColorScheme colorsTheme) {
    final int soundDuration = (widget.message.messagePayload as AudioMessagePayload?)?.audioDuration ?? 0;
    final Color contentColor =
        widget.isSelf ? colorsTheme.textColorAntiPrimary : colorsTheme.textColorPrimary;

    final soundIcon = CustomPaint(
      size: const Size.square(22),
      painter: _VoiceWavePainter(
        color: contentColor,
        mirror: widget.isSelf != (Directionality.of(context) == TextDirection.rtl),
        animation: _isPlaying ? _waveAnimation : null,
      ),
    );

    final Widget durationText = Text(
      // 始终显示总时长（同 Android/微信），播放中气泡宽度不随秒数变化
      '$soundDuration"',
      style: FontScheme.fontBody.copyWith(color: contentColor, height: 24 / 17),
    );

    final List<Widget> content = widget.isSelf
        ? [durationText, const SizedBox(width: 6), soundIcon]
        : [soundIcon, const SizedBox(width: 6), durationText];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...content,
        if (_isDownloading) ...[
          const SizedBox(width: 8),
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(contentColor),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _playSoundMessage() async {
    if (_isDownloading) return;
    if (_isPlaying || _audioPlayer.isPaused) {
      await _audioPlayer.stop();
      _setPlaying(false);
      return;
    }

    String? soundPath = (widget.message.messagePayload as AudioMessagePayload?)?.audioPath;
    if (soundPath == null || soundPath.isEmpty || !File(soundPath).existsSync()) {
      if (widget.messageListStore == null || widget.message.rawMessage == null) return;
      setState(() => _isDownloading = true);
      try {
        await MessageActionStore.create(widget.message).downloadMedia();
        soundPath = (widget.message.messagePayload as AudioMessagePayload?)?.audioPath;
      } catch (e) {
        debugPrint('download sound failed: $e');
        return;
      } finally {
        if (mounted) setState(() => _isDownloading = false);
      }
    }

    if (!mounted || soundPath == null || soundPath.isEmpty || !File(soundPath).existsSync()) return;
    try {
      await _audioPlayer.play(soundPath);
    } catch (e) {
      debugPrint('play sound failed: $e');
      _setPlaying(false);
    }
  }

  Color _getBubbleColor(SemanticColorScheme colorsTheme) {
    if (widget.bubbleColor != null) return widget.bubbleColor!;
    if (widget.isSelf) {
      return colorsTheme.bgColorBubbleOwn;
    } else {
      return colorsTheme.bgColorBubbleReciprocal;
    }
  }

  ShapeDecoration _getBubbleDecoration(SemanticColorScheme colors) => MessageUtil.bubbleDecoration(
        color: _getBubbleColor(colors),
        alignment: widget.config.alignment,
        isSelf: widget.isSelf,
        radius: widget.config.textBubbleCornerRadius,
        showTail: !widget.isInMergedDetailView,
      );
}

class _VoiceWavePainter extends CustomPainter {
  final Color color;
  final bool mirror;
  final Animation<double>? animation;

  _VoiceWavePainter({required this.color, required this.mirror, this.animation}) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final frame = animation == null
        ? -1
        : (animation!.value * _SoundMessageWidgetState._waveFrameCount).floor() % _SoundMessageWidgetState._waveFrameCount;
    final paint = Paint();
    // Android highlights only one of the three layers per frame.
    Color layerColor(int index) => frame < 0 || frame == index ? color : color.withValues(alpha: color.a * 0.3);

    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(size.width / 22, size.height / 22);
    canvas.drawCircle(const Offset(6.9, 11), 1.2, paint..color = layerColor(0));

    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.55;
    const center = Offset(6.8, 11);
    const halfSweep = math.pi / 4;
    canvas.drawArc(Rect.fromCircle(center: center, radius: 4.4), -halfSweep, 2 * halfSweep, false, paint..color = layerColor(1));
    canvas.drawArc(Rect.fromCircle(center: center, radius: 8.5), -halfSweep, 2 * halfSweep, false, paint..color = layerColor(2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VoiceWavePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.mirror != mirror || oldDelegate.animation != animation;
}

class _AudioPlayerListenerImpl extends AudioPlayerListener {
  _AudioPlayerListenerImpl({required this.onPlayingChanged});

  final ValueChanged<bool> onPlayingChanged;

  @override
  void onPlay() => onPlayingChanged(true);

  @override
  void onResume() => onPlayingChanged(true);

  @override
  void onPause() => onPlayingChanged(false);

  @override
  void onCompletion() => onPlayingChanged(false);

  @override
  void onError(String errorMessage) {
    debugPrint('Audio player error: $errorMessage');
    onPlayingChanged(false);
  }
}