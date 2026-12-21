import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/live_kit_resources.dart';
import '../../common/theme/live_toast_view.dart';
import 'hostinfo/host_info_view.dart';
import '../../common/barrage/barrage_input_view.dart';
import '../../common/barrage/barrage_stream_view.dart';
import '../../common/gift/send/gift_send_panel_view.dart';
import '../../common/like/like_animation_view.dart' show LikeAnimationController, LikeAnimationView;
import 'more/quality_panel.dart';

/// Full-screen landscape canvas shown after the device is physically rotated.
///
/// No transform is needed: Flutter rotates every widget, including the video widget.
/// Controls are independent widgets reading the shared stores, never moved from
/// PortraitLivingView.
class LandscapeLivingView extends StatefulWidget {
  const LandscapeLivingView({
    super.key,
    required this.onExitLandscape,
    required this.liveInfo,
    required this.player,
  });

  final VoidCallback onExitLandscape;

  final LiveInfo liveInfo;

  final AtomicPlayer player;

  @override
  State<LandscapeLivingView> createState() => LandscapeLivingViewState();
}

class LandscapeLivingViewState extends State<LandscapeLivingView> {
  bool _controlsVisible = true;
  late BarrageStreamController _stream;
  bool _giftPresented = false;
  bool _qualityPresented = false;

  /// Panels are owned by the landscape view itself.
  final LikeAnimationController _likeAnimation = LikeAnimationController();
  final GlobalKey _likeLayerKey = GlobalKey();
  final GlobalKey _likeButtonKey = GlobalKey();
  GlobalKey<GiftSendPanelViewState> _giftPanelKey = GlobalKey<GiftSendPanelViewState>();

  void showCommentComposer(bool emojiDirectly) {
    _giftPanelKey.currentState?.dismiss();
    _stream.composer.show(mode: emojiDirectly ? BarrageInputMode.emoji : BarrageInputMode.keyboard);
  }

  void _openGift() {
    _stream.composer.dismiss();
    if (_giftPanelKey.currentState?.show(widget.liveInfo.liveID, landscape: true) != true) return;
    _giftPresented = true;
    _showControls();
  }

  void _onGiftPresentationChanged(bool presented, double height) {
    if (!mounted || presented || !_giftPresented) return;
    _giftPresented = false;
    _showControls();
  }

  void _sendLike() {
    final Offset? origin = _likeButtonTopCenterInLikeLayer();
    if (origin != null) {
      _likeAnimation.showButtonLike(origin: origin);
    }
  }

  Offset? _likeButtonTopCenterInLikeLayer() {
    final RenderBox? layerBox = _likeLayerKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? buttonBox = _likeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (layerBox == null || buttonBox == null) return null;
    final Offset global = buttonBox.localToGlobal(Offset(buttonBox.size.width / 2, 0));
    return layerBox.globalToLocal(global);
  }

  void _closePanel() {
    if (!mounted) return;
    _stream.composer.dismiss();
    if (_giftPresented) _giftPanelKey.currentState?.dismiss();
    _qualityPresented = false;
    _showControls();
  }

  void _openQualityPanel() {
    _stream.composer.dismiss();
    _giftPanelKey.currentState?.dismiss();
    setState(() => _qualityPresented = true);
  }

  void _activateStores() {
    final liveID = widget.liveInfo.liveID;
    _stream = BarrageStreamController(BarrageScene.playerLandscape)
      ..onSendError = (message) {
        if (mounted && widget.liveInfo.liveID == liveID) _toast.show(message);
      }
      ..bind(liveID: liveID, hostUserID: widget.liveInfo.liveOwner.userID, bindsGiftBarrage: null)
      ..bindGiftBarrage();
    _stream.composer.addListener(_showControls);
    _likeAnimation.bind(liveID);
  }

  void _releaseStores() {
    _stream.dispose();
    _likeAnimation.unbind();
  }

  Widget _buildDrawer() => Positioned(
        top: 0,
        bottom: 0,
        right: 0,
        width: 360,
        child: Stack(fit: StackFit.expand, children: [
          GiftSendPanelView(key: _giftPanelKey, onPresentationChanged: _onGiftPresentationChanged),
          BarrageInputView.bound(_stream.composer),
        ]),
      );

  bool _danmakuEnabled = true;
  Timer? _idleTimer;
  int _idleGeneration = 0;
  final GlobalKey<HostInfoViewState> _hostInfoKey = GlobalKey<HostInfoViewState>();
  final LiveToastController _toast = LiveToastController();

  @override
  void initState() {
    super.initState();
    _bindHostInfo();
    _activateStores();
    _showControls();
  }

  void _bindHostInfo() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hostInfoKey.currentState?.bind(widget.liveInfo);
      _hostInfoKey.currentState?.activateLikeCount(widget.liveInfo.liveID);
    });
  }

  @override
  void didUpdateWidget(covariant LandscapeLivingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liveInfo.liveID != widget.liveInfo.liveID) {
      _releaseStores();
      _giftPanelKey = GlobalKey();
      _giftPresented = false;
      _qualityPresented = false;
      _bindHostInfo();
      _activateStores();
      _showControls();
    } else if (oldWidget.liveInfo.liveOwner.userID != widget.liveInfo.liveOwner.userID) {
      _stream.bind(
        liveID: widget.liveInfo.liveID,
        hostUserID: widget.liveInfo.liveOwner.userID,
        bindsGiftBarrage: null,
      );
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _releaseStores();
    _likeAnimation.dispose();
    _toast.dispose();
    super.dispose();
  }

  void showControls() => _showControls();

  void _showStayTuned() {
    _toast.show(LiveKitResources.localizedString('tuilivekit.stay_tuned'));
  }

  void toggleBarrage() {
    setState(() => _danmakuEnabled = !_danmakuEnabled);
  }

  void hideControls() {
    _idleGeneration++;
    _idleTimer?.cancel();
    if (mounted) setState(() => _controlsVisible = false);
  }

  void _showControls() {
    _idleTimer?.cancel();
    if (mounted) setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  void _scheduleHide() {
    _idleTimer?.cancel();
    _idleGeneration++;
    final int generation = _idleGeneration;
    if (_giftPresented) return;
    _idleTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted || generation != _idleGeneration || _giftPresented) return;
      setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    if (_giftPresented) return;
    if (_controlsVisible) {
      hideControls();
    } else {
      _showControls();
    }
  }

  @override
  Widget build(BuildContext context) {
    double d(double value) => value;
    final bool interactive = _controlsVisible && !_giftPresented;
    final double alpha = (_controlsVisible && !_giftPresented) ? 1 : 0;

    return Listener(
      onPointerDown: (_) => _scheduleHide(),
      child: SizedBox.expand(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _toggleControls,
          child: Stack(
            children: <Widget>[
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: d(105),
                child: IgnorePointer(
                  child: Opacity(
                    opacity: alpha,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const <double>[0, 0.52, 1],
                          colors: <Color>[
                            Colors.black.withValues(alpha: 0.64),
                            Colors.black.withValues(alpha: 0.22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: d(96),
                child: IgnorePointer(
                  child: Opacity(
                    opacity: alpha,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          stops: const <double>[0, 0.55, 1],
                          colors: <Color>[
                            Colors.black.withValues(alpha: 0.78),
                            Colors.black.withValues(alpha: 0.42),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                key: _likeLayerKey,
                child: LikeAnimationView(controller: _likeAnimation),
              ),
              Positioned(
                left: d(30),
                right: d(30),
                top: d(28),
                height: d(36),
                child: IgnorePointer(
                  ignoring: !interactive,
                  child: Opacity(opacity: alpha, child: _buildTopBar(d)),
                ),
              ),
              Positioned(
                left: d(30),
                right: d(30),
                bottom: d(18),
                height: d(40),
                child: IgnorePointer(
                  ignoring: !interactive,
                  child: Opacity(opacity: alpha, child: _buildBottomBar(d)),
                ),
              ),
              // Left-side barrage stream: 30dp from start, 200x150dp,
              // bottom 10dp above bottomBar (18 + 40 = 58, + 10 = 68).
              Positioned(
                left: 30,
                width: 200,
                height: 150,
                bottom: 68,
                child: BarrageStreamView.bound(_stream, enabled: _danmakuEnabled),
              ),
              // Dismissal layer stays below the panels so taps inside them are untouched.
              if (_stream.composer.isPresented || _giftPresented || _qualityPresented)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closePanel,
                    child: const SizedBox.expand(),
                  ),
                ),
              _buildDrawer(),
              if (_qualityPresented)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 250,
                  child: QualityPanel(
                    player: widget.player,
                    liveID: widget.liveInfo.liveID,
                    landscape: true,
                    onDismiss: _closePanel,
                  ),
                ),
              Positioned.fill(child: LiveToastView(controller: _toast)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(double Function(double) d) {
    return Row(
      children: <Widget>[
        GestureDetector(
          onTap: widget.onExitLandscape,
          child: Image(
            image: LiveKitResources.image('livekit_return_arrow_icon'),
            width: 28,
            height: 36,
            fit: BoxFit.contain,
          ),
        ),
        SizedBox(width: d(12)),
        HostInfoView(key: _hostInfoKey),
        const Spacer(),
        GestureDetector(
          onTap: _openQualityPanel,
          child: Container(
            constraints: BoxConstraints(minWidth: d(72)),
            height: d(30),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: d(12)),
            decoration: BoxDecoration(
              color: const Color(0x800A0A0F),
              borderRadius: BorderRadius.circular(d(30)),
              border: Border.all(color: Colors.white),
            ),
            child: Text(
              LiveKitResources.localizedString('tuilivekit.player.more.quality'),
              style: TextStyle(
                color: Colors.white,
                fontSize: d(14),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(double Function(double) d) {
    return Row(
      children: <Widget>[
        if (_danmakuEnabled) ...<Widget>[
          SizedBox(
            width: d(120),
            height: d(40),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => showCommentComposer(false),
                    child: Container(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.only(left: d(14), right: d(48)),
                      decoration: BoxDecoration(
                        color: const Color(0x2E0A0A0F),
                        borderRadius: BorderRadius.circular(d(18)),
                        border: Border.all(color: const Color(0x0FFFFFFF)),
                      ),
                      child: Text(
                        LiveKitResources.localizedString('tuilivekit.player.comment_placeholder'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: const Color(0x80FFFFFF), fontSize: d(12)),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: d(10),
                  top: 0,
                  bottom: 0,
                  width: d(28),
                  child: GestureDetector(
                    onTap: () => showCommentComposer(true),
                    child: Image(
                      image: LiveKitResources.image('livekit_comment_emoji'),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: d(14)),
        ],
        _imageButton(_danmakuEnabled ? 'livekit_barrage_toggle_on' : 'livekit_barrage_toggle_off', toggleBarrage, d),
        if (_danmakuEnabled) ...<Widget>[
          SizedBox(width: d(14)),
          _imageButton('livekit_barrage_toggle_settings', _showStayTuned, d),
        ],
        const Spacer(),
        _imageButton('livekit_player_gift', _openGift, d),
        SizedBox(width: d(14)),
        _imageButton('livekit_player_like', _sendLike, d, key: _likeButtonKey),
      ],
    );
  }

  Widget _imageButton(String asset, VoidCallback onTap, double Function(double) d, {Key? key}) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: SizedBox(
        width: d(34),
        height: d(34),
        child: Image(image: LiveKitResources.image(asset), fit: BoxFit.contain),
      ),
    );
  }
}
