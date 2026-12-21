import '../../common/theme/live_seat.dart';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../common/barrage/barrage_input_view.dart';
import '../../common/barrage/barrage_stream_view.dart';
import '../../common/gift/send/gift_send_panel_view.dart';
import '../../common/gift/display/gift_display_view.dart';
import '../../common/like/like_animation_view.dart';
import '../../common/live_kit_resources.dart';
import '../../common/swipe_clean_screen_view.dart';
import 'audience/audience_list_panel.dart';
import 'audience/audience_view.dart';
import 'coguest/co_guest_icon.dart';
import 'hostinfo/host_info_view.dart';
import 'more/more_panel.dart';

class PortraitLivingView extends StatefulWidget {
  const PortraitLivingView({
    super.key,
    required this.liveInfo,
    required this.player,
    required this.safeAreaInsets,
    this.onClose,
    this.adminDeviceRequestsEnabled,
    this.onCoGuestUiStateChanged,
    this.onToast,
    this.videoGeometryChanges,
    this.videoSeatRegions,
    this.isCoHostConnected,
  });

  final bool Function()? isCoHostConnected;
  final Listenable? videoGeometryChanges;
  final List<Rect> Function()? videoSeatRegions;
  final LiveInfo liveInfo;
  final AtomicPlayer player;
  final ValueListenable<bool>? adminDeviceRequestsEnabled;
  final EdgeInsets safeAreaInsets;
  final VoidCallback? onClose;
  final ValueChanged<CoGuestStatus>? onCoGuestUiStateChanged;
  final ValueChanged<String>? onToast;

  @override
  State<PortraitLivingView> createState() => PortraitLivingViewState();
}

class PortraitLivingViewState extends State<PortraitLivingView> {
  final GlobalKey<HostInfoViewState> hostInfoKey = GlobalKey();
  final GlobalKey<AudienceViewState> audienceKey = GlobalKey();
  final GlobalKey<AudienceListPanelState> audiencePanelKey = GlobalKey();
  final GlobalKey<CoGuestIconState> coGuestKey = GlobalKey();
  GlobalKey<GiftSendPanelViewState> giftPanelKey = GlobalKey();
  final GlobalKey<MorePanelState> morePanelKey = GlobalKey();
  final GlobalKey _likeLayerKey = GlobalKey();
  final GlobalKey _likeButtonKey = GlobalKey();

  final GlobalKey<SwipeCleanScreenViewState> _cleanScreenKey = GlobalKey<SwipeCleanScreenViewState>();
  bool _isCleanMode = false;

  late BarrageStreamController _stream;
  late GiftDisplayController _display;

  void _onInteractionChanged() {
    if (mounted) setState(() {});
  }

  final LikeAnimationController likeAnimationController = LikeAnimationController();

  @override
  void initState() {
    super.initState();
    widget.videoGeometryChanges?.addListener(_onInteractionChanged);
    _activateComments();
    likeAnimationController.enableTouchInteraction();
    likeAnimationController.bind(widget.liveInfo.liveID);
    WidgetsBinding.instance.addPostFrameCallback((_) => bindChildren());
  }

  @override
  void didUpdateWidget(covariant PortraitLivingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoGeometryChanges != widget.videoGeometryChanges) {
      oldWidget.videoGeometryChanges?.removeListener(_onInteractionChanged);
      widget.videoGeometryChanges?.addListener(_onInteractionChanged);
    }
    if (oldWidget.liveInfo.liveID != widget.liveInfo.liveID) {
      _releaseComments();
      giftPanelKey = GlobalKey();
      likeAnimationController.unbind();
      _activateComments();
      likeAnimationController.bind(widget.liveInfo.liveID);
    } else if (oldWidget.liveInfo.liveOwner.userID != widget.liveInfo.liveOwner.userID) {
      _stream.bind(
        liveID: widget.liveInfo.liveID,
        hostUserID: widget.liveInfo.liveOwner.userID,
        presentationSuspended: _isCleanMode,
        canPresentWelcome: () => mounted && !_isCleanMode && !_isLandscapeMode,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => bindChildren());
  }

  @override
  void dispose() {
    widget.videoGeometryChanges?.removeListener(_onInteractionChanged);
    _releaseComments();
    likeAnimationController.unbind();
    likeAnimationController.dispose();
    super.dispose();
  }

  void _activateComments() {
    final liveID = widget.liveInfo.liveID;
    _stream = BarrageStreamController(BarrageScene.playerPortrait)
      ..onSendError = (message) {
        if (mounted && liveID == widget.liveInfo.liveID) widget.onToast?.call(message);
      }
      ..setLandscapeMode(_isLandscapeMode)
      ..bind(
        liveID: liveID,
        hostUserID: widget.liveInfo.liveOwner.userID,
        presentationSuspended: _isCleanMode,
        canPresentWelcome: () => mounted && !_isCleanMode && !_isLandscapeMode,
      );
    _display = GiftDisplayController(liveID: liveID)
      ..setLandscapeMode(_isLandscapeMode)
      ..setSuspended(_isCleanMode);
  }

  void _releaseComments() {
    _display.dispose();
    _stream.dispose();
  }

  bool _isLandscapeMode = false;

  void setLandscapeMode(bool landscape) {
    if (_isLandscapeMode == landscape) return;
    _isLandscapeMode = landscape;
    if (landscape) {
      closeCommentComposer();
      dismissPanels();
    }
    _stream.setLandscapeMode(landscape);
    _display.setLandscapeMode(landscape);
    if (mounted) setState(() {});
  }

  void openCommentComposer({BarrageInputMode mode = BarrageInputMode.keyboard}) {
    if (_stream.composer.show(mode: mode)) dismissPanels();
  }

  void closeCommentComposer() => _stream.composer.dismiss();

  /// 对应 iOS `PortraitLivingView.invalidateCoGuestCameraRequests`：返回是否有正在进行的开启请求。
  bool invalidateCoGuestCameraRequests({required bool allowRestore}) {
    return coGuestKey.currentState?.invalidateCameraRequests(allowRestore: allowRestore) ?? false;
  }

  void bindChildren() {
    if (!mounted) return;
    hostInfoKey.currentState?.bind(widget.liveInfo);
    hostInfoKey.currentState?.activateLikeCount(widget.liveInfo.liveID);
    audienceKey.currentState?.bind(widget.liveInfo);
    audiencePanelKey.currentState?.attachStore(widget.liveInfo.liveID);
  }

  void dismissPanels() {
    audiencePanelKey.currentState?.dismiss();
    giftPanelKey.currentState?.dismiss();
    morePanelKey.currentState?.dismissAll();
  }

  void _onSwipeRight() {
    _isCleanMode = true;
    likeAnimationController.resetStageTap();
    _stream.setSuspended(_isCleanMode);
    _display.setSuspended(_isCleanMode);
    dismissPanels();
    closeCommentComposer();
  }

  void _onSwipeLeft() {
    _isCleanMode = false;
    likeAnimationController.resetStageTap();
    _stream.setSuspended(_isCleanMode);
    _display.setSuspended(_isCleanMode);
  }

  void _openGiftPanel() {
    audiencePanelKey.currentState?.dismiss();
    closeCommentComposer();
    morePanelKey.currentState?.dismissAll();
    giftPanelKey.currentState?.show(widget.liveInfo.liveID);
  }

  void _openMorePanel() {
    if (_isCleanMode) return;
    closeCommentComposer();
    audiencePanelKey.currentState?.dismiss();
    giftPanelKey.currentState?.dismiss();
    morePanelKey.currentState?.show();
  }

  Offset? _likeButtonCenterInLikeLayer() {
    final RenderBox? layerBox = _likeLayerKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? buttonBox = _likeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (layerBox == null || buttonBox == null) return null;
    final Offset global = buttonBox.localToGlobal(
      Offset(buttonBox.size.width / 2, buttonBox.size.height / 2),
    );
    return layerBox.globalToLocal(global);
  }

  void _handleLikeButtonTap() {
    final Offset? origin = _likeButtonCenterInLikeLayer();
    if (origin != null) {
      likeAnimationController.showButtonLike(origin: origin);
    }
  }

  void _handleStageTap(TapUpDetails details) {
    if (_isCleanMode || (_cleanScreenKey.currentState?.progress ?? 0) > 0) {
      likeAnimationController.resetStageTap();
      return;
    }
    final RenderBox? layerBox = _likeLayerKey.currentContext?.findRenderObject() as RenderBox?;
    if (layerBox == null) return;
    final Offset local = layerBox.globalToLocal(details.globalPosition);
    final double width = layerBox.size.width;
    final double height = layerBox.size.height;
    final double maxX = width - 28;
    final double maxY = height - 24;
    final Offset point = Offset(
      local.dx.clamp(28.0, maxX < 28 ? 28.0 : maxX).toDouble(),
      (local.dy - 8).clamp(62.0, maxY < 62 ? 62.0 : maxY).toDouble(),
    );
    likeAnimationController.handleStageTap(point: point);
  }

  @override
  Widget build(BuildContext context) {
    final double top = math.max(MediaQuery.paddingOf(context).top, widget.safeAreaInsets.top) + 10;
    final double bottomInset = widget.safeAreaInsets.bottom;
    return LayoutBuilder(builder: (context, constraints) {
      final origin = (context.findRenderObject() as RenderBox?)?.localToGlobal(Offset.zero) ?? Offset.zero;
      final seatTops = (widget.videoSeatRegions?.call() ?? <Rect>[])
          .map((rect) => rect.shift(-origin))
          .where((rect) => !rect.isEmpty && rect.overlaps(Offset.zero & constraints.biggest))
          .map((rect) => rect.top);
      final stageTop = seatTops.isEmpty ? null : seatTops.reduce(math.min);
      final showsCoHostStatus = widget.isCoHostConnected?.call() == true && stageTop != null && stageTop >= 22;
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: _isLandscapeMode ? null : _handleStageTap,
        child: SwipeCleanScreenView(
          key: _cleanScreenKey,
          swipeEnabled: !_isLandscapeMode,
          onSwipeRight: _onSwipeRight,
          onSwipeLeft: _onSwipeLeft,
          builder: (BuildContext context, double progress, Widget? _) {
            final double screenWidth = MediaQuery.sizeOf(context).width;
            final double translation = screenWidth * progress;
            final double contentOpacity = _isLandscapeMode ? 0 : (1 - progress).clamp(0.0, 1.0);
            final bool ignoreContent = _isLandscapeMode || progress >= 0.999;
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Transform.translate(
                  offset: Offset(translation, 0),
                  child: Opacity(
                    opacity: contentOpacity,
                    child: IgnorePointer(
                      ignoring: ignoreContent,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          if (showsCoHostStatus)
                            Positioned(
                                left: 0,
                                right: 0,
                                top: stageTop - 22,
                                height: 22,
                                child: IgnorePointer(
                                    child: LivingScrimView(
                                  direction: LivingScrimDirection.horizontalCenter,
                                  child: Center(
                                      child: Text(
                                          LiveKitResources.localizedString('tuilivekit.player.cohost.connected'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFFF6FAFF)))),
                                ))),
                          Positioned(
                            left: 20,
                            top: top,
                            height: 36,
                            child: HostInfoView(key: hostInfoKey),
                          ),
                          Positioned(
                            right: 42,
                            top: top + 5,
                            child: AudienceView(
                              key: audienceKey,
                              onToast: widget.onToast,
                              onAudience: () {
                                giftPanelKey.currentState?.dismiss();
                                audiencePanelKey.currentState?.show();
                              },
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: PlayerLayout.bottomBarBottomInset,
                            height: PlayerLayout.bottomBarHeight,
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: _BottomCommentEntry(
                                    onTap: openCommentComposer,
                                    onEmojiTap: () => openCommentComposer(mode: BarrageInputMode.emoji),
                                  ),
                                ),
                                const SizedBox(width: PlayerLayout.bottomBarSpacing),
                                SizedBox(
                                  width: PlayerLayout.bottomBarControlSize,
                                  height: PlayerLayout.bottomBarControlSize,
                                  child: CoGuestIcon(
                                    key: coGuestKey,
                                    liveInfo: widget.liveInfo,
                                    onUiStateChanged: widget.onCoGuestUiStateChanged,
                                    onToast: widget.onToast,
                                  ),
                                ),
                                const SizedBox(width: PlayerLayout.bottomBarSpacing),
                                _BottomActionButton(
                                  onTap: _openGiftPanel,
                                  icon: Image(
                                    image: LiveKitResources.image('livekit_player_gift'),
                                    width: PlayerLayout.bottomBarControlSize,
                                    height: PlayerLayout.bottomBarControlSize,
                                  ),
                                ),
                                const SizedBox(width: PlayerLayout.bottomBarSpacing),
                                _BottomActionButton(
                                  onTap: _openMorePanel,
                                  icon: Image(
                                    image: LiveKitResources.image('livekit_living_more'),
                                    width: PlayerLayout.bottomBarControlSize,
                                    height: PlayerLayout.bottomBarControlSize,
                                  ),
                                ),
                                const SizedBox(width: PlayerLayout.bottomBarSpacing),
                                _BottomActionButton(
                                  key: _likeButtonKey,
                                  onTap: _handleLikeButtonTap,
                                  icon: Image(
                                    image: LiveKitResources.image('livekit_player_like'),
                                    width: PlayerLayout.bottomBarControlSize,
                                    height: PlayerLayout.bottomBarControlSize,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            key: _likeLayerKey,
                            child: LikeAnimationView(
                              controller: likeAnimationController,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                    child: BarrageStreamView.bound(_stream,
                        safeBottom: bottomInset,
                        // 底栏从屏幕底部定位，弹幕组件会另计安全区。
                        toolbarHeight: PlayerLayout.bottomBarBottomInset + PlayerLayout.bottomBarHeight - bottomInset,
                        seatRegions: widget.videoSeatRegions,
                        translation: translation,
                        opacity: contentOpacity)),
                if (progress > 0 && !_isLandscapeMode)
                  Positioned(
                    right: 18,
                    bottom: bottomInset + 10,
                    child: Opacity(
                      opacity: progress,
                      child: _RestoreControlsButton(
                        onTap: () => _cleanScreenKey.currentState?.setCleanMode(false),
                      ),
                    ),
                  ),
                AudienceListPanel(key: audiencePanelKey),
                Positioned.fill(child: GiftDisplayView(controller: _display)),
                GiftSendPanelView(key: giftPanelKey, onPresentationChanged: _stream.updateGiftPanel),
                Positioned.fill(child: BarrageInputView.bound(_stream.composer)),
                Positioned.fill(
                  child: MorePanel(
                    key: morePanelKey,
                    player: widget.player,
                    liveID: widget.liveInfo.liveID,
                  ),
                ),
              ],
            );
          },
        ),
      );
    });
  }
}

class _BottomCommentEntry extends StatefulWidget {
  const _BottomCommentEntry({required this.onTap, required this.onEmojiTap});

  final VoidCallback onTap;
  final VoidCallback onEmojiTap;

  @override
  State<_BottomCommentEntry> createState() => _BottomCommentEntryState();
}

class _BottomCommentEntryState extends State<_BottomCommentEntry> {
  bool pressed = false;

  void setPressed(bool value) {
    if (pressed == value) return;
    setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setPressed(true),
      onTapUp: (_) => setPressed(false),
      onTapCancel: () => setPressed(false),
      child: AnimatedScale(
        scale: pressed ? 0.99 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: PlayerLayout.bottomBarHeight,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: PlayerLayout.background,
            borderRadius: BorderRadius.circular(PlayerLayout.bottomBarHeight / 2),
            border: Border.all(color: PlayerLayout.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  LiveKitResources.localizedString(
                    'tuilivekit.player.comment_placeholder',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(
                    color: _PlayerOverlayStyle.commentForeground,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: LiveKitResources.localizedString('tuilivekit.comment.emoji_input'),
                child: GestureDetector(
                  key: const ValueKey('playerEmojiEntry'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onEmojiTap,
                  child: Image(
                    image: LiveKitResources.image('livekit_comment_emoji'),
                    width: 28,
                    height: 28,
                    color: _PlayerOverlayStyle.commentForeground,
                    errorBuilder: (context, error, stackTrace) =>
                        Container(width: 20, height: 20, color: _PlayerOverlayStyle.commentForeground),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomActionButton extends StatefulWidget {
  const _BottomActionButton({super.key, required this.onTap, required this.icon});

  final VoidCallback onTap;
  final Widget icon;

  @override
  State<_BottomActionButton> createState() => _BottomActionButtonState();
}

class _BottomActionButtonState extends State<_BottomActionButton> {
  bool pressed = false;

  void setPressed(bool value) {
    if (pressed == value) return;
    setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setPressed(true),
      onTapUp: (_) => setPressed(false),
      onTapCancel: () => setPressed(false),
      child: AnimatedScale(
        scale: pressed ? 0.92 : 1,
        duration: const Duration(milliseconds: 120),
        child: SizedBox(
          width: PlayerLayout.bottomBarControlSize,
          height: PlayerLayout.bottomBarControlSize,
          child: widget.icon,
        ),
      ),
    );
  }
}

class _RestoreControlsButton extends StatefulWidget {
  const _RestoreControlsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_RestoreControlsButton> createState() => _RestoreControlsButtonState();
}

class _RestoreControlsButtonState extends State<_RestoreControlsButton> {
  bool pressed = false;

  void setPressed(bool value) {
    if (pressed == value) return;
    setState(() => pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: LiveKitResources.localizedString(
        'tuilivekit.player.restore_controls_accessibility',
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setPressed(true),
        onTapUp: (_) => setPressed(false),
        onTapCancel: () => setPressed(false),
        child: AnimatedScale(
          scale: pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          child: Image(
            image: LiveKitResources.image('livekit_ic_controls_restore'),
            width: 56,
            height: 56,
          ),
        ),
      ),
    );
  }
}

/// 房内浮层布局与控件配方，对应 iOS `Player/Living/PortraitLivingView.swift` 的 Constants。
abstract final class PlayerLayout {
  static const double bottomBarBottomInset = 40;
  static const double bottomBarHeight = 39;
  static const double bottomBarControlSize = 39;
  static const double bottomBarSpacing = 8.5;
  static const double messageNormalHeight = 184;

  /// UIColor(red: 0.04, green: 0.04, blue: 0.06, alpha: 0.18)
  static const background = Color(0x2E0A0A0F);

  /// 白色 6% 描边。
  static const border = Color(0x0FFFFFFF);
}

abstract final class _PlayerOverlayStyle {
  static const commentForeground = Color(0x80FFFFFF);
}
