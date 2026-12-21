/// 弹幕时间线、入场横幅和即时礼物的布局及阅读锚点。
library;

import '../theme/live_theme.dart';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'audience_welcome_view.dart';
import 'barrage_input_view.dart';
import 'barrage_ui_store.dart';
import 'barrage_gift_notice_view.dart';
import 'emoji/barrage_emoji_converter.dart';

import '../gift/display/gift_display_view.dart';
import '../live_image_loader.dart';
import '../live_kit_resources.dart';
import '../theme/level_badge_view.dart';

/// All coordinates use the interaction host's local coordinate system.
class LiveInteractionLayout {
  LiveInteractionLayout(
      {required double? topBoundary,
      required double bottom,
      double defaultCommentHeight = 184,
      required double contentHeight,
      required bool isWelcomeVisible,
      required double giftNoticeHeight,
      required double safeBottom}) {
    commentHeight = topBoundary == null ? defaultCommentHeight : math.max(0, bottom - topBoundary);
    final welcomeReservation = isWelcomeVisible ? 32.0 : 0.0;
    final giftReservation = giftNoticeHeight > 0 ? giftNoticeHeight + 4 : 0.0;
    visibleCommentHeight =
        topBoundary == null ? null : math.max(0, bottom - topBoundary - welcomeReservation - giftReservation);
    final used = math.min(contentHeight, visibleCommentHeight ?? commentHeight);
    welcomeTop = bottom - used - 4 - 28;
    giftNoticeBottom = math.min(safeBottom, bottom - 4) - used - welcomeReservation;
  }
  late final double commentHeight;
  late final double? visibleCommentHeight;
  late final double welcomeTop;
  late final double giftNoticeBottom;
}

class LiveMessage {
  const LiveMessage({
    required this.id,
    required this.userName,
    required this.content,
    required this.level,
    this.isHost = false,
    this.gift,
    this.isSystemAnnouncement = false,
  });

  final String id;
  final String userName;
  final String content;
  final int? level;
  final bool isHost;
  final bool isSystemAnnouncement;

  /// 非空表示这一条渲染为礼物评论行。
  final LiveGiftBarrage? gift;

  @override
  bool operator ==(Object other) {
    return other is LiveMessage &&
        other.id == id &&
        other.userName == userName &&
        other.content == content &&
        other.level == level &&
        other.isHost == isHost &&
        other.isSystemAnnouncement == isSystemAnnouncement &&
        other.gift == gift;
  }

  @override
  int get hashCode => Object.hash(id, userName, content, level, isHost, gift, isSystemAnnouncement);
}

enum BarrageScene { playerPortrait, playerLandscape, pusher, voiceLounge }

/// Barrage 组件统一持有评论、礼物评论、即时提示和入场欢迎的生命周期。
class BarrageStreamController extends ChangeNotifier {
  BarrageStreamController(
    this.scene, {
    BarrageStore Function(String liveID)? barrageStoreFactory,
    GiftStore Function(String liveID)? giftStoreFactory,
    LiveAudienceStore Function(String liveID)? audienceStoreFactory,
    bool Function()? isMessageBanned,
    AtomicPusher? pusher,
    bool showsSystemAnnouncementOnConnect = true,
    List<LiveMessage> Function(List<LiveMessage> messages)? messageTransform,
  })  : _store = BarrageUIStore(
          storeFactory: barrageStoreFactory,
          giftStoreFactory: giftStoreFactory,
          isMessageBanned: isMessageBanned,
        ),
        _pusher = pusher ?? (scene == BarrageScene.pusher ? AtomicPusher.shared : null),
        _showsSystemAnnouncementOnConnect = showsSystemAnnouncementOnConnect,
        _messageTransform = messageTransform,
        giftNotices = GiftNoticeController(giftStoreFactory: giftStoreFactory),
        _welcomes = AudienceWelcomeController(audienceStoreFactory: audienceStoreFactory) {
    composer = BarrageInputController(
      _store,
      checkBanOnOpen: scene == BarrageScene.playerPortrait,
      landscape: scene == BarrageScene.playerLandscape,
    );
    _store.onStateChanged = _updateMessages;
    _store.onSendError = _handleSendError;
    composer.addListener(_onEditingChanged);
    GiftDisplayConfig.landscapeGiftAnimationEnabledListenable.addListener(_updateGiftNoticeSuspension);
    _updateMessages();
  }

  final BarrageScene scene;
  final BarrageUIStore _store;
  final AtomicPusher? _pusher;
  final bool _showsSystemAnnouncementOnConnect;
  final GiftNoticeController giftNotices;
  final AudienceWelcomeController _welcomes;
  late final BarrageInputController composer;
  List<LiveMessage> Function(List<LiveMessage> messages)? _messageTransform;
  void Function(String message)? onSendError;
  List<LiveMessage> _messages = const [];
  bool _showsAnnouncement = false;
  bool _hasConnectedForSystemAnnouncement = false;
  bool _isSystemAnnouncementListening = false;
  bool _isPresentationSuspended = false;
  bool _isLandscapeMode = false;
  double _contentHeight = 0;
  double _visibleHeight = 184;
  double? _editingHeight;
  double? _contentBeforeEditing;
  double? _panelHeight;

  List<LiveMessage> get messages => _messages;
  AudienceWelcomeController get welcomes => _welcomes;
  String? get selfMessageBanError => _store.isSelfMessageBanned() ? BarrageUIStore.sendErrorMessage(10017) : null;

  set messageTransform(List<LiveMessage> Function(List<LiveMessage> messages)? transform) {
    _messageTransform = transform;
  }

  set ordersByArrival(bool value) => _store.ordersByArrival = value;

  set giftNameFilter(bool Function(String giftName)? value) {
    _store.giftNameFilter = value;
    giftNotices.giftNameFilter = value;
  }

  set giftNoticeShowsAvatarBorder(bool value) => giftNotices.showsAvatarBorder = value;

  void _handleSendError(String message) {
    if (_store.liveID.isNotEmpty) onSendError?.call(message);
  }

  void _updateMessages() {
    final isPusher = scene == BarrageScene.pusher;
    final isPlayer = scene == BarrageScene.playerPortrait || scene == BarrageScene.playerLandscape;
    final source = isPusher ? 'pusher' : 'player';
    if (_store.liveID.isEmpty) _showsAnnouncement = false;
    final messages = <LiveMessage>[
      if (_store.liveID.isNotEmpty && (isPlayer || (isPusher && _showsAnnouncement)))
        LiveMessage(
          id: '$source-system-${_store.liveID}',
          userName: '',
          content: LiveKitResources.localizedString('tuilivekit.$source.system_announcement'),
          level: 0,
          isSystemAnnouncement: true,
        ),
      ..._store.comments,
    ];
    _messages = _messageTransform?.call(messages) ?? messages;
    notifyListeners();
  }

  void refreshMessages() {
    if (_store.liveID.isNotEmpty) _updateMessages();
  }

  Future<void> sendComment(String text) => _store.sendComment(text);

  void bind({
    required String liveID,
    String hostUserID = '',
    bool? bindsGiftBarrage = true,
    bool presentationSuspended = false,
    bool Function()? canPresentWelcome,
  }) {
    if (liveID.isEmpty) {
      unbind();
      return;
    }
    _isPresentationSuspended = presentationSuspended;
    _store.bind(
      liveID: liveID,
      hostUserID: hostUserID,
      usesGiftReceiverEvents: scene == BarrageScene.voiceLounge,
    );
    _store.setGiftBarrageSuspended(presentationSuspended);
    if (bindsGiftBarrage != null) {
      if (bindsGiftBarrage) {
        _store.bindGiftBarrage();
      } else {
        _store.unbindGiftBarrage();
      }
    }
    giftNotices.bind(
      liveID: liveID,
      hostUserID: hostUserID,
      usesGiftReceiverEvents: scene == BarrageScene.voiceLounge,
      isSuspended: _isGiftNoticeSuspended,
    );
    if (scene == BarrageScene.playerLandscape) {
      _welcomes.unbind();
    } else {
      _welcomes.bind(
        liveID,
        canPresent: canPresentWelcome,
        isSuspended: _isWelcomeSuspended,
      );
    }
    _bindSystemAnnouncementIfNeeded();
  }

  void unbind({bool keepingMessages = false}) {
    final retainedMessages = _messages;
    _stopSystemAnnouncementListener();
    _hasConnectedForSystemAnnouncement = false;
    _showsAnnouncement = false;
    giftNotices.unbind();
    _welcomes.unbind();
    _store.unbind();
    _isPresentationSuspended = false;
    if (keepingMessages) {
      _messages = retainedMessages;
      notifyListeners();
    }
  }

  void bindGiftBarrage() => _store.bindGiftBarrage();
  void unbindGiftBarrage() => _store.unbindGiftBarrage();

  void setSuspended(bool suspended) {
    if (_isPresentationSuspended == suspended) return;
    _isPresentationSuspended = suspended;
    _store.setGiftBarrageSuspended(suspended);
    _updateGiftNoticeSuspension();
    _welcomes.setSuspended(_isWelcomeSuspended);
  }

  void setLandscapeMode(bool landscape) {
    if (_isLandscapeMode == landscape) return;
    _isLandscapeMode = landscape;
    _updateGiftNoticeSuspension();
    _welcomes.setSuspended(_isWelcomeSuspended);
  }

  bool get _isWelcomeSuspended => _isPresentationSuspended || _isLandscapeMode;

  bool get _isGiftNoticeSuspended =>
      _isPresentationSuspended || (_isLandscapeMode && !GiftDisplayConfig.isLandscapeGiftAnimationEnabled);

  void _updateGiftNoticeSuspension() => giftNotices.setSuspended(_isGiftNoticeSuspended);

  void _bindSystemAnnouncementIfNeeded() {
    final pusher = _pusher;
    if (scene != BarrageScene.pusher ||
        pusher == null ||
        !_showsSystemAnnouncementOnConnect ||
        _isSystemAnnouncementListening ||
        _hasConnectedForSystemAnnouncement) {
      return;
    }
    _isSystemAnnouncementListening = true;
    pusher.state.networkState.addListener(_onPusherStateChanged);
    pusher.state.pusherInfo.addListener(_onPusherStateChanged);
    _onPusherStateChanged();
  }

  void _onPusherStateChanged() {
    final pusher = _pusher;
    if (scene != BarrageScene.pusher ||
        pusher == null ||
        _store.liveID.isEmpty ||
        pusher.state.pusherInfo.value.liveID != _store.liveID ||
        pusher.state.networkState.value != PusherConnectState.connected ||
        _hasConnectedForSystemAnnouncement) {
      return;
    }
    _hasConnectedForSystemAnnouncement = true;
    _showsAnnouncement = true;
    _stopSystemAnnouncementListener();
    _updateMessages();
  }

  void _stopSystemAnnouncementListener() {
    final pusher = _pusher;
    if (!_isSystemAnnouncementListening || pusher == null) return;
    pusher.state.networkState.removeListener(_onPusherStateChanged);
    pusher.state.pusherInfo.removeListener(_onPusherStateChanged);
    _isSystemAnnouncementListening = false;
  }

  void updateGiftPanel(bool presented, double heightAboveSafeArea) {
    final height = presented ? heightAboveSafeArea : null;
    if (_panelHeight == height) return;
    _panelHeight = height;
    notifyListeners();
  }

  void _onEditingChanged() {
    if (composer.isPresented) {
      _editingHeight ??= _visibleHeight;
      _contentBeforeEditing ??= _contentHeight;
    } else {
      _editingHeight = null;
      _contentBeforeEditing = null;
    }
    notifyListeners();
  }

  void _measureContent(double height) {
    if ((_contentHeight - height).abs() <= 0.5) return;
    _contentHeight = height;
    if (_editingHeight == null) notifyListeners();
  }

  @override
  void dispose() {
    unbind();
    GiftDisplayConfig.landscapeGiftAnimationEnabledListenable.removeListener(_updateGiftNoticeSuspension);
    _store.onStateChanged = null;
    _store.onSendError = null;
    composer.dispose();
    _welcomes.dispose();
    giftNotices.dispose();
    super.dispose();
  }
}

class BarrageStreamView extends StatefulWidget {
  /// 独立的通知视口保持在滚动区外。竖屏滑动仅作用于评论和横幅。
  static Widget bound(
    BarrageStreamController stream, {
    double toolbarHeight = 0,
    double safeBottom = 0,
    List<Rect> Function()? seatRegions,
    List<Rect> Function()? smallWindows,
    double translation = 0,
    double opacity = 1,
    bool enabled = true,
  }) {
    if (stream.scene == BarrageScene.playerLandscape) {
      return Offstage(
          offstage: !enabled,
          child: ListenableBuilder(
              listenable: stream,
              builder: (context, _) => BarrageStreamView(key: ObjectKey(stream), messages: stream._messages)));
    }
    return ListenableBuilder(
      key: ObjectKey(stream),
      listenable: Listenable.merge([stream, stream.composer.barTopInset, stream._welcomes, stream.giftNotices]),
      builder: (context, _) => LayoutBuilder(builder: (context, constraints) {
        final size = constraints.biggest;
        final box = context.findRenderObject() as RenderBox?;
        final bounds = Offset.zero & size;
        Iterable<Rect> localRegions(List<Rect> Function()? query) {
          if (box == null || !box.attached) return const [];
          return (query?.call() ?? const <Rect>[])
              .map((rect) => box.globalToLocal(rect.topLeft) & rect.size)
              .where((rect) => !rect.isEmpty && rect.overlaps(bounds));
        }

        final pusher = stream.scene == BarrageScene.pusher;
        final normalBottom = size.height - safeBottom - toolbarHeight - 14;
        final seats = localRegions(seatRegions).toList();
        double? top;
        if (seats.isNotEmpty) {
          final edge = math.min(size.height, seats.map((r) => r.bottom).reduce(math.max) + 8);
          if (pusher || normalBottom - edge >= 184) top = edge;
        } else if (pusher && stream._store.isGridActive) {
          top = size.height;
        }
        final panel = stream._panelHeight;
        final bottom = panel == null ? normalBottom : math.min(normalBottom, size.height - safeBottom - panel - 4);
        final layout = LiveInteractionLayout(
            topBoundary: top,
            bottom: bottom,
            contentHeight: stream._contentBeforeEditing ?? stream._contentHeight,
            isWelcomeVisible: stream._welcomes.active != null,
            giftNoticeHeight: stream.giftNotices.contentHeight,
            safeBottom: size.height - safeBottom);
        final editing = stream._editingHeight != null;
        if (!editing) stream._visibleHeight = layout.visibleCommentHeight ?? layout.commentHeight;
        final height = stream._editingHeight ?? layout.commentHeight;
        final input = stream.composer.barTopInset.value ??
            math.max(MediaQuery.viewInsetsOf(context).bottom, MediaQuery.viewPaddingOf(context).bottom) +
                BarrageInputView.inputBarHeight +
                20 +
                BarrageInputView.keyboardGap;
        final inset = editing ? input + 6 : size.height - bottom;
        var width = math.min(size.width * defaultWidthRatio, size.width - 24);
        final viewportBottom = size.height - inset;
        for (final rect in localRegions(smallWindows)) {
          if (rect.bottom > viewportBottom - height && rect.top < viewportBottom) {
            width = math.min(width, rect.left - 8 - 12);
          }
        }
        return Stack(children: [
          Positioned.fill(
              child: Transform.translate(
                  offset: Offset(translation, 0),
                  child: IgnorePointer(
                      ignoring: opacity == 0,
                      child: Opacity(
                          opacity: opacity,
                          child: Stack(children: [
                            Positioned(
                                left: 12,
                                bottom: inset,
                                width: math.max(17, width),
                                height: height,
                                child: BarrageStreamView(
                                    key: ObjectKey(stream),
                                    messages: stream._messages,
                                    maximumVisibleHeight: editing ? null : layout.visibleCommentHeight,
                                    onContentHeightChanged: stream._measureContent)),
                            Positioned(
                                left: 0,
                                right: 0,
                                top: layout.welcomeTop,
                                height: AudienceWelcomeView.bannerSize.height,
                                child: IgnorePointer(
                                    child: ClipRect(
                                        clipper: _WelcomeClipper(math.max(0, (top ?? 0) - layout.welcomeTop)),
                                        child: AudienceWelcomeView(controller: stream._welcomes)))),
                          ]))))),
          BarrageGiftNoticeView.positioned(stream.giftNotices,
              bottom: size.height - layout.giftNoticeBottom, availableHeight: layout.giftNoticeBottom - (top ?? 0)),
        ]);
      }),
    );
  }

  const BarrageStreamView({
    super.key,
    required this.messages,
    this.onVisibleContentHeightChanged,
    this.onContentHeightChanged,
    this.maximumVisibleHeight,
  });

  final List<LiveMessage> messages;
  final double? maximumVisibleHeight;
  final ValueChanged<double>? onContentHeightChanged;

  /// 上报当前可见评论内容高度，供入场横幅避让。
  final void Function(double height)? onVisibleContentHeightChanged;

  static const double defaultWidthRatio = 0.8;

  static const int maximumMessageCount = 100;
  static const int contentCharacterLimit = 200;
  static const double bottomThreshold = 8;
  static const double topFadeHeight = 22;

  static const double messageRowSpacing = 2;

  @override
  State<BarrageStreamView> createState() => _BarrageStreamViewState();
}

class _BarrageStreamViewState extends State<BarrageStreamView> {
  final ScrollController _scrollController = ScrollController();

  /// 用于按行做可见锚点定位。
  final Map<String, GlobalKey> _rowKeys = <String, GlobalKey>{};
  final GlobalKey _contentKey = GlobalKey();

  List<LiveMessage> _messages = <LiveMessage>[];
  int _unreadCount = 0;
  bool _isFollowingLatest = true;
  bool _isUserScrolling = false;
  int _scrollRequest = 0;
  _VisibleAnchor? _readingAnchor;
  double _lastContentHeight = -1;
  double _clipTop = 0;
  Size _lastViewportSize = Size.zero;

  double _lastVisibleContentHeight = -1;
  bool _contentSizeRefreshScheduled = false;
  int _measurementGeneration = 0;

  @override
  void initState() {
    super.initState();
    _messages = widget.messages.length > BarrageStreamView.maximumMessageCount
        ? widget.messages.sublist(widget.messages.length - BarrageStreamView.maximumMessageCount)
        : List<LiveMessage>.of(widget.messages);
    _scheduleScrollToLatest(animated: false);
  }

  @override
  void didUpdateWidget(BarrageStreamView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind(widget.messages);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _bind(List<LiveMessage> messages) {
    final List<LiveMessage> nextMessages = messages.length > BarrageStreamView.maximumMessageCount
        ? messages.sublist(messages.length - BarrageStreamView.maximumMessageCount)
        : List<LiveMessage>.of(messages);
    if (_isSameMessages(_messages, nextMessages)) {
      return;
    }

    final bool wasEmpty = _messages.isEmpty;
    final bool wasFollowingLatest = _isFollowingLatest;
    final int addedCount = _numberOfNewMessages(_messages, nextMessages);
    final bool latestIsHost = nextMessages.isNotEmpty &&
        nextMessages.last.isHost &&
        !_messages.any((message) => message.id == nextMessages.last.id);
    // 非跟随态先记录当前可见位置，重建后再恢复。
    final _VisibleAnchor? visibleAnchor =
        wasFollowingLatest ? null : _captureVisibleAnchor(retainedIDs: nextMessages.map((m) => m.id).toSet());

    setState(() {
      _messages = nextMessages;
      if (wasEmpty || wasFollowingLatest || latestIsHost) {
        _isFollowingLatest = true;
        _unreadCount = 0;
      } else if (addedCount > 0) {
        _unreadCount += addedCount;
      }
    });

    if (wasEmpty || wasFollowingLatest || latestIsHost) {
      _scheduleScrollToLatest(animated: !wasEmpty);
    } else {
      _restoreVisibleAnchor(visibleAnchor);
    }
  }

  bool _isSameMessages(List<LiveMessage> lhs, List<LiveMessage> rhs) {
    if (lhs.length != rhs.length) {
      return false;
    }
    for (int index = 0; index < lhs.length; index++) {
      if (lhs[index] != rhs[index]) {
        return false;
      }
    }
    return true;
  }

  int _numberOfNewMessages(List<LiveMessage> previous, List<LiveMessage> next) {
    final ids = previous.map((message) => message.id).toSet();
    return next.where((message) => !ids.contains(message.id)).length;
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) {
      return true;
    }
    return _scrollController.position.extentAfter <= BarrageStreamView.bottomThreshold;
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null) {
        _scrollRequest += 1;
        _isUserScrolling = true;
      }
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      if (_isUserScrolling) {
        _updateFollowingState();
      }
      return false;
    }
    if (notification is ScrollEndNotification) {
      _updateFollowingState();
      _isUserScrolling = false;
    }
    return false;
  }

  void _updateFollowingState() {
    final bool isNearBottom = _isNearBottom;
    if (!isNearBottom) _readingAnchor = _captureVisibleAnchor();
    if (_isFollowingLatest == isNearBottom && !(isNearBottom && _unreadCount > 0)) {
      return;
    }
    setState(() {
      _isFollowingLatest = isNearBottom;
      if (isNearBottom) {
        _unreadCount = 0;
      }
    });
  }

  void _scrollToLatest({required bool animated}) {
    if (!_scrollController.hasClients || _messages.isEmpty) {
      return;
    }
    final double offset = _scrollController.position.maxScrollExtent;
    if (animated) {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(offset);
    }
    if (!_isFollowingLatest || _unreadCount != 0) {
      setState(() {
        _isFollowingLatest = true;
        _unreadCount = 0;
      });
    }
  }

  /// Commit the latest scroll intent after the current native layout.
  void _scheduleScrollToLatest({required bool animated}) {
    _isUserScrolling = false;
    _scrollRequest += 1;
    final int request = _scrollRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _scrollRequest != request || !_isFollowingLatest) {
        return;
      }
      _scrollToLatest(animated: animated);
    });
  }

  _VisibleAnchor? _captureVisibleAnchor({Set<String>? retainedIDs}) {
    if (!_scrollController.hasClients) {
      return null;
    }
    final RenderBox? content = _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (content == null) {
      return null;
    }
    final double visibleTop = _scrollController.position.pixels + _clipTop;
    for (final LiveMessage message in _messages) {
      if (retainedIDs != null && !retainedIDs.contains(message.id)) continue;
      final RenderBox? row = _rowKeys[message.id]?.currentContext?.findRenderObject() as RenderBox?;
      if (row == null) {
        continue;
      }
      final double rowTop = content.globalToLocal(row.localToGlobal(Offset.zero)).dy;
      if (rowTop + row.size.height >= visibleTop) {
        return _VisibleAnchor(
            id: message.id, distanceFromBottom: _lastViewportSize.height - rowTop + _scrollController.position.pixels);
      }
    }
    return null;
  }

  /// 新增或裁剪消息后浏览位置不跳。
  void _restoreVisibleAnchor(_VisibleAnchor? anchor) {
    _readingAnchor = anchor;
    final request = ++_scrollRequest;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != _scrollRequest || !_scrollController.hasClients) {
        return;
      }
      final RenderBox? content = _contentKey.currentContext?.findRenderObject() as RenderBox?;
      final RenderBox? row =
          anchor == null ? null : _rowKeys[anchor.id]?.currentContext?.findRenderObject() as RenderBox?;
      if (content == null) return;
      if (row == null || anchor == null) {
        _scrollController.jumpTo(_scrollController.position.minScrollExtent);
        return;
      }
      final double rowTop = content.globalToLocal(row.localToGlobal(Offset.zero)).dy;
      final double maximumOffset = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(
        math.min(maximumOffset, math.max(0, rowTop - _lastViewportSize.height + anchor.distanceFromBottom)),
      );
    });
  }

  void _onNewMessageButton() {
    setState(() {
      _isFollowingLatest = true;
      _unreadCount = 0;
    });
    _scheduleScrollToLatest(animated: true);
  }

  /// 只保留在列的行 key，避免随消息裁剪泄漏。
  GlobalKey _rowKey(String id) => _rowKeys.putIfAbsent(id, () => GlobalKey());

  void _pruneRowKeys() {
    final Set<String> validIDs = <String>{for (final LiveMessage m in _messages) m.id};
    _rowKeys.removeWhere((String id, GlobalKey key) => !validIDs.contains(id));
  }

  /// 高度取行高加行距之和并被视口高度截断，变化小于 0.5 不上报。
  void _notifyVisibleContentHeightIfNeeded() {
    double rowsHeight = 0;
    int measuredRowCount = 0;
    for (final LiveMessage message in _messages) {
      final RenderBox? row = _rowKeys[message.id]?.currentContext?.findRenderObject() as RenderBox?;
      if (row == null || !row.hasSize) {
        continue;
      }
      rowsHeight += math.max(0, row.size.height);
      measuredRowCount += 1;
    }
    final double gapsHeight = math.max(0, measuredRowCount - 1) * BarrageStreamView.messageRowSpacing;
    final rawHeight = rowsHeight + gapsHeight;
    if ((_lastContentHeight - rawHeight).abs() > 0.5) {
      _lastContentHeight = rawHeight;
      widget.onContentHeightChanged?.call(rawHeight);
    }
    final double viewportHeight = _lastViewportSize == Size.zero ? double.infinity : _lastViewportSize.height;
    final double visibleContentHeight =
        math.min(math.min(viewportHeight, widget.maximumVisibleHeight ?? viewportHeight), rowsHeight + gapsHeight);
    if ((visibleContentHeight - _lastVisibleContentHeight).abs() <= 0.5) {
      return;
    }
    _lastVisibleContentHeight = visibleContentHeight;
    widget.onVisibleContentHeightChanged?.call(visibleContentHeight);
  }

  void _scheduleContentSizeRefresh() {
    if (_contentSizeRefreshScheduled) return;
    _contentSizeRefreshScheduled = true;
    // Remote image metadata can change the natural row height after layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _contentSizeRefreshScheduled = false;
      if (!mounted) return;
      _notifyVisibleContentHeightIfNeeded();
      if (_isFollowingLatest) {
        _scheduleScrollToLatest(animated: false);
      } else {
        _restoreVisibleAnchor(_readingAnchor);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final generation = ++_measurementGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _measurementGeneration) return;
      _notifyVisibleContentHeightIfNeeded();
    });
    if (_messages.isEmpty) return const SizedBox.shrink();
    _pruneRowKeys();

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              // 键盘/连麦改变高度后重新贴底。
              final Size viewport = constraints.biggest;
              final visible =
                  math.min(viewport.height, widget.maximumVisibleHeight ?? viewport.height).clamp(0.0, viewport.height);
              final nextClipTop = viewport.height - visible;
              if (viewport != _lastViewportSize || nextClipTop != _clipTop) {
                final anchor = _isFollowingLatest ? null : _captureVisibleAnchor();
                _lastViewportSize = viewport;
                _clipTop = nextClipTop;
                _restoreVisibleAnchor(anchor);
                if (_isFollowingLatest && _messages.isNotEmpty) {
                  _scheduleScrollToLatest(animated: false);
                }
              }
              final double fadeEnd = math.min(
                0.5,
                BarrageStreamView.topFadeHeight / math.max(1, visible),
              );
              return ClipRect(
                  clipper: _CommentViewportClipper(_clipTop),
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (Rect bounds) {
                      return LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: const <Color>[
                          Color(0x00000000),
                          Color(0xFF000000),
                          Color(0xFF000000),
                        ],
                        stops: <double>[0, fadeEnd, 1],
                      ).createShader(Rect.fromLTWH(0, _clipTop, bounds.width, math.max(1, visible)));
                    },
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScrollNotification,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: viewport.height),
                          child: Column(
                            key: _contentKey,
                            // 消息始终贴容器底部。
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              SizedBox(height: BarrageStreamView.topFadeHeight + _clipTop),
                              for (int index = 0; index < _messages.length; index++) ...<Widget>[
                                if (index > 0) const SizedBox(height: BarrageStreamView.messageRowSpacing),
                                if (_messages[index].gift != null)
                                  NotificationListener<SizeChangedLayoutNotification>(
                                    onNotification: (_) {
                                      _scheduleContentSizeRefresh();
                                      return false;
                                    },
                                    child: SizeChangedLayoutNotifier(
                                      child: GiftCommentRow(
                                        key: _rowKey(_messages[index].id),
                                        comment: _messages[index].gift!,
                                      ),
                                    ),
                                  )
                                else
                                  _LiveMessageRow(
                                    key: _rowKey(_messages[index].id),
                                    message: _messages[index],
                                    maximumWidth: viewport.width,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ));
            },
          ),
        ),
        if (_unreadCount > 0)
          Positioned(
            left: 0,
            bottom: 0,
            height: 26,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _onNewMessageButton,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  // UIColor(red: 0.039, green: 0.047, blue: 0.071, alpha: 0.96)
                  color: _MessageListStyle.unreadBackground,
                  borderRadius: BorderRadius.circular(13),
                  // UIColor(red: 0.61, green: 0.93, blue: 1, alpha: 0.34)
                  border: Border.all(color: _MessageListStyle.unreadBorder, width: 1),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x61000000),
                      offset: Offset(0, 5),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    LiveKitResources.localizedFormat('tuilivekit.pusher.living.new_messages', _unreadCount),
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _WelcomeClipper extends CustomClipper<Rect> {
  const _WelcomeClipper(this.top);
  final double top;
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, top.clamp(0, size.height), size.width, size.height);
  @override
  bool shouldReclip(_WelcomeClipper oldClipper) => oldClipper.top != top;
}

class _VisibleAnchor {
  const _VisibleAnchor({required this.id, required this.distanceFromBottom});

  final String id;
  final double distanceFromBottom;
}

/// 行几何。
class _RowGeometry {
  const _RowGeometry({
    required this.width,
    required this.height,
    required this.verticalInset,
  });

  final double width;
  final double height;
  final double verticalInset;
}

class _LiveMessageRow extends StatelessWidget {
  const _LiveMessageRow({super.key, required this.message, required this.maximumWidth});

  final LiveMessage message;

  static const double _messageFontSize = 13;
  final double maximumWidth;
  static const double _horizontalInset = 6;
  static const double _minimumHeight = 21;
  static const double _badgeHeight = 18;
  static const double _badgeSpacing = 4;
  static const double _hostBadgeWidth = 35;
  static const TextStyle _textStyle = TextStyle(
    inherit: false,
    color: _MessageListStyle.messageForeground,
    fontSize: _messageFontSize,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.none,
  );

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final TextSpan span = _buildSpan(textScaler, direction);
    final _RowGeometry geometry = _measure(span, textScaler, direction);

    return SizedBox(
      width: geometry.width,
      height: geometry.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // UIColor(red: 0.039, green: 0.039, blue: 0.059, alpha: 0.34)
          color: LiveCommentRowStyle.background,
          borderRadius: BorderRadius.circular(LiveCommentRowStyle.cornerRadius),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _horizontalInset,
            vertical: geometry.verticalInset,
          ),
          child: Text.rich(
            span,
            style: _textStyle,
            textDirection: direction,
            textScaler: textScaler,
            softWrap: true,
            overflow: TextOverflow.clip,
            semanticsLabel: '${message.userName}：${BarrageEmojiConverter.serialize(_displayContent)}',
          ),
        ),
      ),
    );
  }

  String get _displayContent {
    if (message.isSystemAnnouncement ||
        BarrageEmojiConverter.visibleLength(message.content) <= BarrageStreamView.contentCharacterLimit) {
      return message.content;
    }
    return '${BarrageEmojiConverter.visiblePrefix(message.content, BarrageStreamView.contentCharacterLimit)}...';
  }

  List<InlineSpan> _contentSpans() {
    return BarrageEmojiConverter.buildSpans(_displayContent).map((span) {
      if (span is TextSpan) {
        return TextSpan(text: LiveCommentRowStyle.wrappableText(span.text ?? ''), style: span.style);
      }
      return span;
    }).toList();
  }

  TextSpan _buildSpan(TextScaler textScaler, TextDirection direction) {
    if (message.isSystemAnnouncement) {
      return TextSpan(
          text: LiveCommentRowStyle.wrappableText(message.content),
          style: _textStyle.copyWith(color: LiveTheme.nickname));
    }
    return TextSpan(
      style: _textStyle,
      children: <InlineSpan>[
        if (message.level != null)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: _badgeSpacing),
              child: _CommentLevelBadge(level: message.level!),
            ),
          ),
        if (message.isHost)
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: EdgeInsets.only(right: _badgeSpacing),
              child: _LiveHostBadgeView(),
            ),
          ),
        TextSpan(
          text: LiveCommentRowStyle.wrappableText('${LiveCommentRowStyle.displayUserName(message.userName)}：'),
          style: const TextStyle(
            // UIColor(red: 0.471, green: 0.847, blue: 1, alpha: 1)
            color: LiveTheme.nickname,
            fontSize: _messageFontSize,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
        ),
        TextSpan(
          style: const TextStyle(
            // UIColor.white.withAlphaComponent(0.94)
            color: _MessageListStyle.messageForeground,
            fontSize: _messageFontSize,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
          children: _contentSpans(),
        ),
      ],
    );
  }

  /// 宽度由列表容器扣除左右 8 内边距，高度不小于 21，
  /// 单行上下内边距 2、多行 1。
  _RowGeometry _measure(TextSpan span, TextScaler textScaler, TextDirection direction) {
    final TextPainter painter = TextPainter(
      text: span,
      textDirection: direction,
      textScaler: textScaler,
    );
    // Text.rich scales WidgetSpan children using their inherited font size.
    // Match those rendered dimensions when measuring the inline placeholders.
    final badgeScale = textScaler.scale(_messageFontSize) / _messageFontSize;
    painter.setPlaceholderDimensions(<PlaceholderDimensions>[
      if (!message.isSystemAnnouncement && message.level != null)
        PlaceholderDimensions(
          size:
              Size(LevelBadgeView.sizeForLevel(message.level!).width * 1.2 + _badgeSpacing, _badgeHeight) * badgeScale,
          alignment: PlaceholderAlignment.middle,
        ),
      if (!message.isSystemAnnouncement && message.isHost)
        PlaceholderDimensions(
          size: const Size(_hostBadgeWidth + _badgeSpacing, _badgeHeight) * badgeScale,
          alignment: PlaceholderAlignment.middle,
        ),
      ...List<PlaceholderDimensions>.generate(
        BarrageEmojiConverter.normalize(_displayContent)
            .characters
            .where((character) => BarrageEmoji.byMarker.containsKey(character))
            .length,
        (_) => PlaceholderDimensions(size: const Size(20, 20) * badgeScale, alignment: PlaceholderAlignment.middle),
      ),
    ]);
    painter.layout();
    final double textWidth = math.min(math.max(1, maximumWidth - _horizontalInset * 2), painter.width.ceilToDouble());
    painter.layout(maxWidth: textWidth);
    final double textHeight = painter.height.ceilToDouble();
    painter.dispose();

    const double verticalInset = 3;
    return _RowGeometry(
      width: textWidth + _horizontalInset * 2,
      height: math.max(_minimumHeight, textHeight + verticalInset * 2),
      verticalInset: verticalInset,
    );
  }
}

class _LiveHostBadgeView extends StatelessWidget {
  const _LiveHostBadgeView();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 35,
      height: 18,
      decoration: BoxDecoration(
        // UIColor(red: 0.196, green: 0.4, blue: 0.643, alpha: 1)
        color: _MessageListStyle.hostBadgeBackground,
        borderRadius: BorderRadius.circular(9),
        // UIColor(red: 0.61, green: 0.93, blue: 1, alpha: 0.49)
        border: Border.all(color: _MessageListStyle.hostBadgeBorder, width: 1 / MediaQuery.devicePixelRatioOf(context)),
      ),
      child: Center(
        child: Text(
          LiveKitResources.localizedString('tuilivekit.common.host'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 10,
            fontWeight: FontWeight.bold,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

abstract final class LiveCommentRowStyle {
  static const background = Color(0x570A0A0F);
  static const cornerRadius = 9.0;

  static String displayUserName(String raw) {
    final name = raw.replaceAll(RegExp(r'\r\n|[\n\r\u000B\u000C\u0085\u2028\u2029]'), ' ');
    return name.characters.length > 20 ? '${name.characters.take(20)}…' : name;
  }

  // Flutter wraps at word boundaries. Zero-width break opportunities preserve
  // grapheme clusters while allowing the inline text to wrap at any character;
  // accessibility uses the unmodified message through semanticsLabel.
  static String wrappableText(String text) => text.characters.join('\u200B');
}

abstract final class _MessageListStyle {
  static const unreadBackground = Color(0xF50A0C12);
  static const unreadBorder = Color(0x579CEDFF);
  static const messageForeground = Color(0xF0FFFFFF);
  static const hostBadgeBackground = Color(0xFF3266A4);
  static const hostBadgeBorder = Color(0x7D9CEDFF);
}

/// 礼物评论行：等级徽章、送礼人、动作词、礼物名、礼物图与件数，
/// 与普通评论行共用同一条评论历史与同样的气泡底。
class GiftCommentRow extends StatefulWidget {
  const GiftCommentRow({super.key, required this.comment});

  final LiveGiftBarrage comment;

  @override
  State<GiftCommentRow> createState() => _GiftCommentRowState();
}

class _GiftCommentRowState extends State<GiftCommentRow> {
  static const double _horizontalInset = 6;
  static const double _giftImageSize = 22;
  static const double _fontSize = 13;
  static const TextStyle _textStyle = TextStyle(
    inherit: false,
    color: _GiftCommentStyle.giftForeground,
    fontSize: _fontSize,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.none,
  );
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  ImageInfo? _imageInfo;
  bool _showsImage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveImage();
  }

  @override
  void didUpdateWidget(GiftCommentRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.comment.giftIconURL != widget.comment.giftIconURL) {
      _resolveImage();
    }
  }

  void _resolveImage() {
    _releaseImage();
    _showsImage = widget.comment.giftIconURL.isNotEmpty;
    if (!_showsImage) return;
    final provider = LiveImageLoader.provider(widget.comment.giftIconURL);
    if (provider == null) {
      _showsImage = false;
      return;
    }
    final stream = provider.resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((image, _) {
      if (!mounted || _imageStream != stream) {
        image.dispose();
        return;
      }
      setState(() {
        _imageInfo?.dispose();
        _imageInfo = image;
      });
    }, onError: (Object error, StackTrace? stack) {
      if (!mounted || _imageStream != stream) return;
      setState(() => _showsImage = false);
    });
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  void _releaseImage() {
    if (_imageListener != null) _imageStream?.removeListener(_imageListener!);
    _imageStream = null;
    _imageListener = null;
    _imageInfo?.dispose();
    _imageInfo = null;
  }

  @override
  void dispose() {
    _releaseImage();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    final senderName = comment.senderName.isNotEmpty
        ? comment.senderName
        : comment.senderID.isNotEmpty
            ? comment.senderID
            : LiveKitResources.localizedString('tuilivekit.common.viewer');
    final action = LiveKitResources.localizedString('tuilivekit.common.gift.sent');
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final span = TextSpan(style: _textStyle, children: [
      if (comment.senderLevel != null)
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _CommentLevelBadge(level: comment.senderLevel!),
          ),
        ),
      TextSpan(
        text: LiveCommentRowStyle.wrappableText(LiveCommentRowStyle.displayUserName(senderName)),
        style: const TextStyle(color: LiveTheme.nickname),
      ),
      TextSpan(
        text: LiveCommentRowStyle.wrappableText(' $action '),
        style: const TextStyle(color: _GiftCommentStyle.actionForeground),
      ),
      TextSpan(text: LiveCommentRowStyle.wrappableText('${comment.giftName} ')),
      if (_showsImage) ...[
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: SizedBox(
            width: _giftImageSize,
            height: _giftImageSize,
            child: RawImage(image: _imageInfo?.image, fit: BoxFit.contain),
          ),
        ),
        const TextSpan(text: ' '),
      ],
      TextSpan(text: '×${comment.count}', style: const TextStyle(fontWeight: FontWeight.bold)),
    ]);
    return LayoutBuilder(builder: (context, constraints) {
      final scale = scaler.scale(_fontSize) / _fontSize;
      final painter = TextPainter(
        text: span,
        textDirection: direction,
        textScaler: scaler,
      )..setPlaceholderDimensions([
          if (comment.senderLevel != null)
            PlaceholderDimensions(
              size: Size(LevelBadgeView.sizeForLevel(comment.senderLevel!).width * 1.2 + 4, 18) * scale,
              alignment: PlaceholderAlignment.middle,
            ),
          if (_showsImage)
            PlaceholderDimensions(
              size: const Size(_giftImageSize, _giftImageSize) * scale,
              alignment: PlaceholderAlignment.middle,
            ),
        ]);
      painter.layout();
      final width = math.min(math.max(1.0, constraints.maxWidth - _horizontalInset * 2), painter.width.ceilToDouble());
      painter.layout(maxWidth: width);
      final height = painter.height.ceilToDouble() + 6;
      painter.dispose();
      return Container(
        width: width + _horizontalInset * 2,
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: _horizontalInset, vertical: 3),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: LiveCommentRowStyle.background,
          borderRadius: BorderRadius.circular(LiveCommentRowStyle.cornerRadius),
        ),
        child: Text.rich(span,
            textDirection: direction,
            textScaler: scaler,
            softWrap: true,
            overflow: TextOverflow.clip,
            semanticsLabel: '$senderName $action ${comment.giftName} ×${comment.count}'),
      );
    });
  }
}

abstract final class _GiftCommentStyle {
  static const actionForeground = Color(0xFFFFF4CF);
  static const giftForeground = Color(0xFFFFE7A3);
}

class _CommentLevelBadge extends StatelessWidget {
  const _CommentLevelBadge({required this.level});
  final int level;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: LevelBadgeView.sizeForLevel(level).width * 1.2,
        height: 18,
        child: FittedBox(child: LevelBadgeView(level: level, isInline: true)),
      );
}

class _CommentViewportClipper extends CustomClipper<Rect> {
  const _CommentViewportClipper(this.top);
  final double top;
  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, top, size.width, math.max(0, size.height - top));
  @override
  bool shouldReclip(_CommentViewportClipper old) => old.top != top;
}
