library;

import 'seat/voice_lounge_seat_area_view.dart';
import 'seat/voice_lounge_seat_tap_handler.dart';
import 'seat/voice_lounge_seat_store.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../common/barrage/audience_welcome_view.dart';
import '../../common/barrage/barrage_input_view.dart';
import '../../common/barrage/barrage_stream_view.dart';
import '../../common/barrage/barrage_gift_notice_view.dart';
import '../../common/gift/display/gift_display_view.dart';
import '../../common/gift/send/gift_send_panel_view.dart';
import '../../common/like/like_animation_view.dart';
import '../../player/living/audience/audience_list_panel.dart';
import '../settings/theme/voice_lounge_background_view.dart';
import '../settings/voice_lounge_settings.dart';
import '../voice_lounge_session.dart';
import 'bottombar/voice_lounge_bottom_bar.dart';
import 'coguest/voice_lounge_co_guest_banner_view.dart';
import 'confirm/voice_lounge_confirmation.dart';
import 'giftrank/voice_lounge_gift_rank_store.dart';
import 'like/voice_lounge_like_button.dart';
import 'topbar/voice_lounge_audience_manage_panel.dart';
import 'topbar/voice_lounge_top_bar.dart';

class VoiceLoungeLivingView extends StatefulWidget {
  const VoiceLoungeLivingView({super.key});

  @override
  State<VoiceLoungeLivingView> createState() => _VoiceLoungeLivingViewState();
}

class _VoiceLoungeLivingViewState extends State<VoiceLoungeLivingView> with WidgetsBindingObserver {
  final GlobalKey<GiftSendPanelViewState> _giftPanelKey = GlobalKey<GiftSendPanelViewState>();
  final GlobalKey<AudienceListPanelState> _audiencePanelKey = GlobalKey<AudienceListPanelState>();
  final GlobalKey _likeLayerKey = GlobalKey();
  final GlobalKey _likeButtonKey = GlobalKey();
  final LikeAnimationController _likeAnimationController = LikeAnimationController();
  VoiceLoungeSession? _session;
  VoiceLoungeStoreBinding? _boundStores;
  BarrageStreamController? _stream;
  GiftDisplayController? _giftDisplayController;
  VoiceLoungeGiftRankController? _giftRank;
  VoiceLoungeSeatStore? _seatStore;
  VoiceLoungeSeatTapHandler? _seatTapHandler;
  double _visibleCommentHeight = 0;
  bool _appActive = true;
  bool _tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _appActive =
        state != AppLifecycleState.paused && state != AppLifecycleState.hidden && state != AppLifecycleState.detached;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeStoreBinding? stores = session.stores;
    _tickerEnabled = TickerMode.of(context);
    if (!identical(_session, session) || !identical(_boundStores, stores)) {
      _unbindInteractions();
      _session = session;
      _boundStores = stores;
      final VoiceLoungeSeatStore seatStore = VoiceLoungeSeatStore(session: session);
      _seatStore = seatStore;
      _seatTapHandler = VoiceLoungeSeatTapHandler(
        store: seatStore,
        onSendGift: (userID, nickname) => _presentGiftPanel(userID),
      );
      if (stores != null) {
        _giftDisplayController = GiftDisplayController(
          liveID: session.liveID,
          giftStore: stores.gift,
          usesGiftReceiverEvents: true,
        )
          ..hostUserID = session.hostUserID
          ..giftNameFilter = _acceptsGift
          ..setSuspended(!_interactionsVisible);
        _giftRank = VoiceLoungeGiftRankController(session: session, giftStore: stores.gift);
        _stream = BarrageStreamController(
          BarrageScene.voiceLounge,
          barrageStoreFactory: (_) => stores.barrage,
          giftStoreFactory: (_) => stores.gift,
          audienceStoreFactory: (_) => stores.audience,
          isMessageBanned: () => stores.audience.liveAudienceState.messageBannedUserList.value
              .any((user) => user.userID == session.selfUserID),
          messageTransform: _transformMessages,
        )
          ..ordersByArrival = true
          ..giftNameFilter = _acceptsGift
          ..giftNoticeShowsAvatarBorder = false
          ..onSendError = session.showToast
          ..bind(
            liveID: session.liveID,
            hostUserID: session.hostUserID,
            presentationSuspended: !_interactionsVisible,
            canPresentWelcome: () => _interactionsVisible,
          );
        _likeAnimationController.bind(session.liveID, store: stores.like);
      }
      session.addListener(_onSessionChanged);
    }
    _onSessionChanged();
  }

  bool get _interactionsVisible =>
      _appActive &&
      _tickerEnabled &&
      _session?.stage == VoiceLoungeStage.living &&
      _session?.connectState == ConnectState.connected &&
      !(_session?.isEnding ?? true);

  void _onSessionChanged() {
    if (!mounted) return;
    final VoiceLoungeSession? session = _session;
    if (session != null) {
      _stream?.bind(
        liveID: session.liveID,
        hostUserID: session.hostUserID,
        presentationSuspended: !_interactionsVisible,
        canPresentWelcome: () => _interactionsVisible,
      );
      _stream?.setSuspended(!_interactionsVisible);
      _stream?.refreshMessages();
      _giftDisplayController?.hostUserID = session.hostUserID;
      _giftDisplayController?.setSuspended(!_interactionsVisible);
    }
    session?.musicPlayback?.setSuspended(!_appActive);
    if (!_interactionsVisible) _likeAnimationController.removeAllAnimations();
  }

  List<LiveMessage> _transformMessages(List<LiveMessage> messages) {
    final String hostName = _session?.hostName ?? '';
    return messages.where((message) => message.gift != null || message.content.isNotEmpty).map((message) {
      if (message.gift != null || !message.isHost || hostName.isEmpty) return message;
      return LiveMessage(
        id: message.id,
        userName: hostName,
        content: message.content,
        level: message.level,
        isHost: message.isHost,
        gift: message.gift,
        isSystemAnnouncement: message.isSystemAnnouncement,
      );
    }).toList(growable: false);
  }

  static bool _acceptsGift(String name) => !_cardGiftNames.contains(name);

  static const Set<String> _cardGiftNames = <String>{'超级跑车', '为你钟情', '浪漫舟游'};

  void _onCommentHeightChanged(double height) {
    if (!mounted || height == _visibleCommentHeight) return;
    setState(() => _visibleCommentHeight = height);
  }

  void _showAudienceList() {
    final VoiceLoungeSession? session = _session;
    final AudienceListPanelState? panel = _audiencePanelKey.currentState;
    if (!mounted || !_interactionsVisible || session == null || panel == null || session.stores == null) {
      return;
    }
    panel.attachStore(session.liveID, audienceStore: session.stores!.audience);
    panel.show();
  }

  void _showAudienceManagement(LiveUserInfo user) {
    final VoiceLoungeSession? session = _session;
    if (!mounted ||
        !_interactionsVisible ||
        session == null ||
        !session.isHost ||
        user.userID.isEmpty ||
        user.userID == session.selfUserID ||
        user.userID == session.hostUserID ||
        session.coGuest.connectedUsers.any((connected) => connected.userID == user.userID) ||
        (_seatStore?.seatList.any((seat) => seat.userInfo.userID == user.userID) ?? false)) {
      return;
    }
    unawaited(
        showVoiceLoungeSheet<void>(context: context, builder: (context) => VoiceLoungeAudienceManagePanel(user: user)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    if (!mounted || _appActive == active) return;
    setState(() => _appActive = active);
    _onSessionChanged();
  }

  void _unbindInteractions() {
    _session?.removeListener(_onSessionChanged);
    _stream?.dispose();
    _stream = null;
    _visibleCommentHeight = 0;
    _likeAnimationController.unbind();
    _seatTapHandler = null;
    _seatStore?.dispose();
    _seatStore = null;
    _giftRank?.dispose();
    _giftRank = null;
    _giftDisplayController?.dispose();
    _giftDisplayController = null;
    _session = null;
    _boundStores = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unbindInteractions();
    _likeAnimationController.dispose();
    super.dispose();
  }

  Future<void> _onLeaveTap(BuildContext context) async {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (session.isHost) {
      await showVoiceLoungeEndConfirm(context: context, onEnd: session.end);
    } else {
      session.leave();
    }
  }

  void _presentGiftPanel(String receiver) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    _giftPanelKey.currentState?.present(session.liveID, receiver: receiver);
  }

  void _openCommentComposer() {
    final stream = _stream;
    if (!mounted || !_interactionsVisible || stream == null) return;
    final banError = stream.selfMessageBanError;
    if (banError != null) {
      _session?.showToast(banError);
      return;
    }
    stream.composer.show();
  }

  Offset? _likeButtonCenterInLayer() {
    final RenderBox? layerBox = _likeLayerKey.currentContext?.findRenderObject() as RenderBox?;
    final RenderBox? buttonBox = _likeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (layerBox == null || buttonBox == null) return null;
    final Offset global = buttonBox.localToGlobal(
      Offset(buttonBox.size.width / 2, buttonBox.size.height / 2),
    );
    return layerBox.globalToLocal(global);
  }

  void _handleLikeButtonTap() {
    final Offset? origin = _likeButtonCenterInLayer();
    if (origin != null) {
      _likeAnimationController.showButtonLike(origin: origin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final BarrageStreamController? stream = _stream;
    return VoiceLoungeBackgroundView(
      background: session.config.background,
      dimColor: const Color(0x730D0E14),
      child: Material(
        color: Colors.transparent,
        child: LayoutBuilder(builder: (context, constraints) {
          final EdgeInsets safe = MediaQuery.paddingOf(context);
          final double stageTop = safe.top + 106;
          final double stageHeight = VoiceLoungeSeatLayoutView.livingHeight(session.config.seatLayout);
          final double barHeight = 62 + safe.bottom;
          final double listTop = stageTop + VoiceLoungeSeatLayoutView.barrageTopOffset(session.config.seatLayout) + 12;
          final double columnLimit = math.max(0, constraints.maxHeight - barHeight - 14 - 44 - 12 - stageTop);
          final bool column = session.config.seatLayout == VoiceLoungeSeatLayout.oneV8x;
          final double messagesWidth =
              column ? math.min(constraints.maxWidth * 0.78, constraints.maxWidth - 96) : constraints.maxWidth * 0.78;
          final bool bannerVisible = session.coGuest.bannerKind != null;
          final double messagesBottom = barHeight + 8 + (bannerVisible ? 60 : 0);
          final double messagesHeight = math.max(0, constraints.maxHeight - messagesBottom - listTop);
          final double welcomeBottom = messagesBottom + math.min(_visibleCommentHeight, messagesHeight) + 8;
          return Stack(clipBehavior: Clip.none, children: <Widget>[
            Positioned(
                left: 0,
                right: 0,
                top: 10,
                child: VoiceLoungeTopBar(
                    onLeave: () => unawaited(_onLeaveTap(context)),
                    onAudienceTap: _showAudienceList,
                    giftRank: _giftRank)),
            Positioned(
              left: 16,
              right: 16,
              top: stageTop,
              height: column ? math.min(stageHeight, columnLimit) : stageHeight,
              child: VoiceLoungeSeatArea(
                store: _seatStore,
                tapHandler: _seatTapHandler,
                columnMaxHeight: columnLimit,
              ),
            ),
            if (stream != null)
              Positioned(
                  left: 14,
                  bottom: messagesBottom,
                  width: messagesWidth,
                  height: messagesHeight,
                  child: ListenableBuilder(
                    listenable: stream,
                    builder: (context, child) => BarrageStreamView(
                      messages: stream.messages,
                      onVisibleContentHeightChanged: _onCommentHeightChanged,
                    ),
                  )),
            Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: VoiceLoungeBottomBar(
                    onEnd: () => unawaited(_onLeaveTap(context)),
                    onGift: () => _presentGiftPanel(session.hostUserID),
                    onCommentTap: _openCommentComposer)),
            if (!session.isHost)
              Positioned(
                  right: 14,
                  bottom: barHeight + 14,
                  child: VoiceLoungeLikeButton(key: _likeButtonKey, onLike: _handleLikeButtonTap)),
            if (!session.isHost)
              Positioned.fill(key: _likeLayerKey, child: LikeAnimationView(controller: _likeAnimationController)),
            if (_interactionsVisible && stream != null)
              Positioned(
                  left: 0, right: 0, bottom: welcomeBottom, child: AudienceWelcomeView(controller: stream.welcomes)),
            if (!session.isHost)
              Positioned(
                  left: 14, width: messagesWidth, bottom: barHeight + 10, child: const VoiceLoungeCoGuestBannerView()),
            if (stream != null && _giftDisplayController != null) ...[
              BarrageGiftNoticeView.positioned(stream.giftNotices, bottom: constraints.maxHeight - listTop),
              Positioned.fill(child: GiftDisplayView(controller: _giftDisplayController!)),
            ],
            AudienceListPanel(
                key: _audiencePanelKey,
                onError: session.showToast,
                onMemberTap: session.isHost ? _showAudienceManagement : null,
                giftCoinsForUser: _giftRank?.coinsFor),
            GiftSendPanelView(key: _giftPanelKey),
            if (stream != null)
              Positioned.fill(
                key: const ValueKey<String>('commentComposer'),
                child: BarrageInputView.bound(stream.composer),
              ),
          ]);
        }),
      ),
    );
  }
}
