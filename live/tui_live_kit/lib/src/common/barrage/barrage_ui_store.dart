/// 两端共用的评论 Store，对应 iOS `Common/Barrage/BarrageStore.swift` 的 `BarrageUIStore`。
///
/// 负责 AtomicXCore `BarrageStore` / `GiftStore` 的创建、订阅、发送与释放，
/// 把两秒连击结算后的本地礼物评论与普通文本按时间合并为最近 100 条时间线。
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import '../live_kit_resources.dart';
import 'barrage_stream_view.dart' show LiveMessage;

class BarrageUIStore with WidgetsBindingObserver {
  BarrageUIStore({
    BarrageStore Function(String liveID)? storeFactory,
    GiftStore Function(String liveID)? giftStoreFactory,
    bool Function()? isMessageBanned,
  })  : _storeFactory = storeFactory ?? BarrageStore.create,
        _giftStoreFactory = giftStoreFactory ?? GiftStore.create,
        _isMessageBanned = isMessageBanned;

  final BarrageStore Function(String liveID) _storeFactory;
  final GiftStore Function(String liveID) _giftStoreFactory;
  final bool Function()? _isMessageBanned;

  static const int _maximumCommentCount = 100;
  static const int _mutedErrorCode = 10017;
  static const String _localTipTimestampKey = 'livekit.localTipTimestamp';

  /// 评论时间线变化回调。
  VoidCallback? onStateChanged;

  /// 发送失败回调，文案已按错误码映射为中英文本地化文案。
  void Function(String message)? onSendError;

  /// 语聊房按本地到达顺序排列整秒时间戳的文本和已结算礼物。
  bool ordersByArrival = false;

  /// 语聊房用它挡掉魔音卡，视频直播不设置。
  bool Function(String giftName)? giftNameFilter;

  String get liveID => _liveID;

  /// 席位坐标尚未就绪时，按当前房间的画布和实际连线判断是否预留舞台。
  bool get isGridActive {
    if (_liveID.isEmpty) return false;
    if (CoHostStore.create(_liveID).coHostState.coHostStatus.value == CoHostStatus.connected) return true;
    final template = LiveSeatStore.create(_liveID).liveSeatState.canvas.value.templateID;
    if (template == CoGuestLayoutTemplate.gridLayout.templateId) return true;
    if (template != CoGuestLayoutTemplate.dynamicLayout.templateId) return false;
    final localID = LoginStore.shared.loginState.loginUserInfo?.userID;
    return CoGuestStore.create(_liveID).coGuestState.connected.value.any((user) =>
        user.role != Role.owner &&
        user.userID.isNotEmpty &&
        user.userID != localID &&
        (user.liveID.isEmpty || user.liveID == _liveID));
  }

  List<BarrageComment> get comments => _comments;
  List<BarrageComment> _comments = const <BarrageComment>[];

  String _liveID = '';
  String _hostUserID = '';
  BarrageStore? _barrageStore;
  VoidCallback? _messageListListener;
  final Set<int> _pendingSendIDs = <int>{};
  final Set<String> _pendingTexts = <String>{};
  int _generation = 0;
  int _sendRequestSeed = 0;

  final List<Barrage> _barrages = <Barrage>[];
  final List<BarrageComment> _textComments = <BarrageComment>[];
  final List<BarrageComment> _giftComments = <BarrageComment>[];
  final Map<String, double> _textArrivals = <String, double>{};

  GiftStore? _giftStore;
  GiftListener? _giftListener;
  bool _usesGiftReceiverEvents = false;
  bool _isGiftBarrageBound = false;
  bool _isGiftBarrageSuspended = false;
  bool _isApplicationActive = false;
  int _giftCollectionID = 0;
  int _giftTimerSeed = 0;
  final Map<ComboKey, _PendingGiftBarrage> _pendingGiftBarrages = <ComboKey, _PendingGiftBarrage>{};

  void bind({required String liveID, required String hostUserID, bool usesGiftReceiverEvents = false}) {
    if (liveID.isEmpty) {
      unbind();
      return;
    }
    if (_liveID == liveID && _usesGiftReceiverEvents == usesGiftReceiverEvents && _barrageStore != null) {
      if (_hostUserID != hostUserID) {
        _hostUserID = hostUserID;
        _rebuildTextComments();
      }
      return;
    }
    unbind();
    _liveID = liveID;
    _hostUserID = hostUserID;
    _usesGiftReceiverEvents = usesGiftReceiverEvents;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _isApplicationActive = lifecycle != AppLifecycleState.paused &&
        lifecycle != AppLifecycleState.hidden &&
        lifecycle != AppLifecycleState.detached;
    WidgetsBinding.instance.addObserver(this);
    final int generation = _generation;
    final BarrageStore store = _storeFactory(liveID);
    _barrageStore = store;
    _messageListListener = () {
      if (generation != _generation) return;
      _apply(store.barrageState.messageList.value);
    };
    store.barrageState.messageList.addListener(_messageListListener!);
    _apply(store.barrageState.messageList.value);
  }

  void unbind() {
    _generation += 1;
    WidgetsBinding.instance.removeObserver(this);
    _pendingSendIDs.clear();
    _pendingTexts.clear();
    final BarrageStore? store = _barrageStore;
    final VoidCallback? listener = _messageListListener;
    if (store != null && listener != null) {
      store.barrageState.messageList.removeListener(listener);
    }
    _barrageStore = null;
    _messageListListener = null;
    _liveID = '';
    _hostUserID = '';
    _usesGiftReceiverEvents = false;
    _isGiftBarrageBound = false;
    _isGiftBarrageSuspended = false;
    _isApplicationActive = false;
    _updateGiftCollection();
    _barrages.clear();
    _textComments.clear();
    _giftComments.clear();
    _textArrivals.clear();
    _rebuildComments();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setApplicationActive(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _setApplicationActive(false);
    }
  }

  void _setApplicationActive(bool active) {
    if (_isApplicationActive == active) return;
    _isApplicationActive = active;
    _updateGiftCollection();
  }

  Future<void> sendComment(String text) async {
    final String value = text.trim();
    if (value.isEmpty || _pendingTexts.contains(value)) return;
    final BarrageStore? store = _barrageStore;
    if (store == null) return;
    if (isSelfMessageBanned()) {
      onSendError?.call(sendErrorMessage(_mutedErrorCode));
      return;
    }
    final int generation = _generation;
    final int requestID = ++_sendRequestSeed;
    _pendingSendIDs.add(requestID);
    _pendingTexts.add(value);
    int? errorCode;
    try {
      final CompletionHandler result = await store.sendTextMessage(text: value);
      if (!result.isSuccess) errorCode = result.errorCode;
    } on Object {
      errorCode = -1;
    }
    if (generation != _generation || !_pendingSendIDs.remove(requestID)) return;
    _pendingTexts.remove(value);
    if (errorCode != null) {
      debugPrint('[TUILiveKit][Barrage] send failed code=$errorCode');
      onSendError?.call(sendErrorMessage(errorCode));
    }
  }

  bool isSelfMessageBanned() {
    if (_liveID.isEmpty) return false;
    if (_isMessageBanned != null) return _isMessageBanned();
    final String? userID = LoginStore.shared.loginState.loginUserInfo?.userID;
    if (userID == null || userID.isEmpty) return false;
    return LiveAudienceStore.create(_liveID)
        .liveAudienceState
        .messageBannedUserList
        .value
        .any((LiveUserInfo user) => user.userID == userID);
  }

  void bindGiftBarrage() {
    if (_liveID.isEmpty || _isGiftBarrageBound) return;
    _isGiftBarrageBound = true;
    _updateGiftCollection();
  }

  void unbindGiftBarrage() {
    if (!_isGiftBarrageBound) return;
    _isGiftBarrageBound = false;
    _updateGiftCollection();
  }

  void setGiftBarrageSuspended(bool suspended) {
    if (_liveID.isEmpty || _isGiftBarrageSuspended == suspended) return;
    _isGiftBarrageSuspended = suspended;
    _updateGiftCollection();
  }

  void _updateGiftCollection() {
    _giftCollectionID += 1;
    final GiftListener? listener = _giftListener;
    if (listener != null) _giftStore?.removeGiftListener(listener);
    _giftListener = null;
    _giftStore = null;
    for (final pending in _pendingGiftBarrages.values) {
      pending.timer?.cancel();
    }
    _pendingGiftBarrages.clear();
    if (!_isGiftBarrageBound || _isGiftBarrageSuspended || !_isApplicationActive || _liveID.isEmpty) return;

    // Resubscribe after interruptions so SDK events queued during an interruption cannot settle on resume.
    final GiftStore giftStore = _giftStoreFactory(_liveID);
    giftStore.setLanguage(LiveKitResources.giftLanguageCode);
    _giftStore = giftStore;
    final int collectionID = _giftCollectionID;
    final GiftListener nextListener = GiftListener(
      onReceiveGift: (eventLiveID, gift, count, sender) {
        if (_usesGiftReceiverEvents || collectionID != _giftCollectionID) return;
        _receiveGift(eventLiveID, gift, count, sender, null);
      },
      onReceiveGiftWithReceiver: (eventLiveID, gift, count, sender, receiver) {
        if (!_usesGiftReceiverEvents || collectionID != _giftCollectionID) return;
        _receiveGift(eventLiveID, gift, count, sender, _receiverIfNotHost(receiver));
      },
    );
    _giftListener = nextListener;
    giftStore.addGiftListener(nextListener);
  }

  LiveUserInfo? _receiverIfNotHost(LiveUserInfo? receiver) {
    if (_hostUserID.isEmpty || receiver == null || receiver.userID.isEmpty || receiver.userID == _hostUserID) {
      return null;
    }
    return receiver;
  }

  void _receiveGift(
    String eventLiveID,
    Gift gift,
    int count,
    LiveUserInfo sender,
    LiveUserInfo? receiver,
  ) {
    if (eventLiveID != _liveID || count <= 0 || giftNameFilter?.call(gift.name) == false) return;
    final key = ComboKey(senderID: sender.userID, receiverID: receiver?.userID ?? '', giftID: gift.giftID);
    final pending = _pendingGiftBarrages[key] ??
        _PendingGiftBarrage(
          gift: gift,
          sender: sender,
          receiver: receiver,
          receivedAt: DateTime.now().millisecondsSinceEpoch / 1000,
        );
    const maxInt = 0x7FFFFFFFFFFFFFFF;
    pending.count = pending.count > maxInt - count ? maxInt : pending.count + count;
    pending.timer?.cancel();
    pending.timerID = ++_giftTimerSeed;
    final int collectionID = _giftCollectionID;
    final int timerID = pending.timerID;
    pending.timer = Timer(const Duration(seconds: 2), () {
      if (_giftCollectionID != collectionID || _pendingGiftBarrages[key]?.timerID != timerID) return;
      _pendingGiftBarrages.remove(key);
      appendGiftComment(pending.toBarrage());
    });
    _pendingGiftBarrages[key] = pending;
  }

  void appendGiftComment(LiveGiftBarrage gift) {
    if (_liveID.isEmpty) return;
    final String id = 'gift-${gift.id}';
    if (_giftComments.any((BarrageComment comment) => comment.id == id)) return;
    _giftComments.add(BarrageComment(
      id: id,
      userName: _resolvedSenderName(senderID: gift.senderID, senderName: gift.senderName),
      content: '',
      level: gift.senderLevel,
      isHost: _isHost(gift.senderID),
      gift: gift,
      timestamp: ordersByArrival ? gift.receivedAt : DateTime.now().millisecondsSinceEpoch / 1000,
    ));
    _trimToLimit(_giftComments);
    _rebuildComments();
  }

  static String sendErrorMessage(int code) {
    final String key;
    switch (code) {
      case 10017:
      case -2381:
        key = 'muted';
      case -2380:
        key = 'all_muted';
      case 10023:
      case 10006:
      case 7008:
      case 9506:
      case -2:
        key = 'too_frequent';
      case 7015:
      case 80001:
        key = 'content_rejected';
      case 8001:
      case 80002:
        key = 'too_long';
      case 6014:
      case 6206:
      case -1002:
        key = 'login_expired';
      case 6208:
        key = 'login_elsewhere';
      case -2101:
        key = 'not_joined';
      case 10010:
        key = 'room_unavailable';
      case 10007:
        key = 'no_permission';
      case 9508:
      case 9512:
        key = 'network_error';
      case 9510:
      case 9518:
      case 9519:
      case 9520:
      case 9521:
      case 9523:
      case 9524:
      case 9525:
        key = 'timeout';
      case 10016:
        key = 'send_rejected';
      default:
        key = 'send_failed';
    }
    return LiveKitResources.localizedString('tuilivekit.comment.$key');
  }

  bool _isHost(String userID) => _hostUserID.isNotEmpty && userID == _hostUserID;

  void _apply(List<Barrage> barrages) {
    _barrages
      ..clear()
      ..addAll(
          barrages.length > _maximumCommentCount ? barrages.sublist(barrages.length - _maximumCommentCount) : barrages);
    _rebuildTextComments();
  }

  void _rebuildTextComments() {
    final double now = DateTime.now().millisecondsSinceEpoch / 1000;
    _textComments
      ..clear()
      ..addAll(_barrages.map((barrage) {
        final String id = '${barrage.sequence}-${barrage.timestampInSecond}';
        final double seconds = barrage.timestampInSecond.toDouble();
        double timestamp = seconds;
        if (ordersByArrival) {
          final double? localTimestamp =
              barrage.sequence < 0 ? double.tryParse(barrage.extensionInfo[_localTipTimestampKey] ?? '') : null;
          final double arrival = seconds > 0 ? math.min(math.max(now, seconds), seconds + 0.999) : now;
          if (localTimestamp != null && localTimestamp.isFinite && localTimestamp.floorToDouble() == seconds) {
            timestamp = localTimestamp;
          } else {
            timestamp = _textArrivals[id] ?? arrival;
          }
          _textArrivals[id] = timestamp;
        }
        return BarrageComment(
          id: id,
          userName: _resolvedSenderName(senderID: barrage.sender.userID, senderName: barrage.sender.userName),
          content: barrage.textContent,
          level: barrage.sender.level,
          isHost: _isHost(barrage.sender.userID),
          gift: null,
          timestamp: timestamp,
        );
      }));
    if (ordersByArrival) {
      final ids = _textComments.map((comment) => comment.id).toSet();
      _textArrivals.removeWhere((id, _) => !ids.contains(id));
    }
    for (int index = 0; index < _giftComments.length; index++) {
      final comment = _giftComments[index];
      final gift = comment.gift;
      if (gift == null) continue;
      _giftComments[index] = BarrageComment(
        id: comment.id,
        userName: comment.userName,
        content: comment.content,
        level: comment.level,
        isHost: _isHost(gift.senderID),
        gift: gift,
        timestamp: comment.timestamp,
      );
    }
    _rebuildComments();
  }

  void _rebuildComments() {
    final List<BarrageComment> merged = <BarrageComment>[..._textComments, ..._giftComments]
      ..sort((BarrageComment lhs, BarrageComment rhs) {
        final int order = lhs.timestamp.compareTo(rhs.timestamp);
        return order == 0 ? lhs.id.compareTo(rhs.id) : order;
      });
    final int skip = merged.length > _maximumCommentCount ? merged.length - _maximumCommentCount : 0;
    _comments = List<BarrageComment>.unmodifiable(merged.skip(skip));
    onStateChanged?.call();
  }
}

class ComboKey {
  const ComboKey({required this.senderID, required this.receiverID, required this.giftID});

  final String senderID;
  final String receiverID;
  final String giftID;

  @override
  bool operator ==(Object other) =>
      other is ComboKey && other.senderID == senderID && other.receiverID == receiverID && other.giftID == giftID;

  @override
  int get hashCode => Object.hash(senderID, receiverID, giftID);
}

class _PendingGiftBarrage {
  _PendingGiftBarrage(
      {required Gift gift, required LiveUserInfo sender, LiveUserInfo? receiver, required this.receivedAt})
      : giftID = gift.giftID,
        giftName = gift.name,
        giftIconURL = gift.iconURL,
        senderID = sender.userID,
        senderName = sender.userName,
        senderLevel = sender.level,
        receiverID = receiver?.userID ?? '',
        receiverName = receiver == null
            ? ''
            : receiver.userName.isEmpty
                ? receiver.userID
                : receiver.userName;

  final String giftID;
  final String giftName;
  final String giftIconURL;
  final String senderID;
  final String senderName;
  final int? senderLevel;
  final String receiverID;
  final String receiverName;
  final double receivedAt;
  int count = 0;
  int timerID = 0;
  Timer? timer;

  LiveGiftBarrage toBarrage() => LiveGiftBarrage(
        giftID: giftID,
        giftName: giftName,
        giftIconURL: giftIconURL,
        count: count,
        senderID: senderID,
        senderName: senderName,
        senderLevel: senderLevel,
        receiverID: receiverID,
        receiverName: receiverName,
        receivedAt: receivedAt,
      );
}

String _resolvedSenderName({required String senderID, required String senderName}) {
  final String resolved = senderName.isEmpty ? senderID : senderName;
  return resolved.isEmpty ? LiveKitResources.localizedString('tuilivekit.common.viewer') : resolved;
}

void _trimToLimit(List<BarrageComment> comments) {
  if (comments.length <= BarrageUIStore._maximumCommentCount) return;
  comments.removeRange(0, comments.length - BarrageUIStore._maximumCommentCount);
}

/// 公共时间线的展示投影；时间用于两源排序，也供宿主开发模拟展示读取。
class BarrageComment extends LiveMessage {
  const BarrageComment({
    required super.id,
    required super.userName,
    required super.content,
    required super.level,
    required super.isHost,
    required super.gift,
    required this.timestamp,
  });

  final double timestamp;
}

/// AtomicXCore 礼物事件在本地结算后生成的弹幕，不向房间发送。
@immutable
class LiveGiftBarrage {
  LiveGiftBarrage({
    String? id,
    required this.giftID,
    required this.giftName,
    required this.giftIconURL,
    required this.count,
    required this.senderID,
    required this.senderName,
    required this.senderLevel,
    this.receiverID = '',
    this.receiverName = '',
    double? receivedAt,
  })  : id = id ?? _generateID(),
        receivedAt = receivedAt ?? DateTime.now().millisecondsSinceEpoch / 1000;

  final String id;
  final String giftID;
  final String giftName;
  final String giftIconURL;
  final int count;
  final String senderID;
  final String senderName;
  final int? senderLevel;
  final String receiverID;
  final String receiverName;
  final double receivedAt;

  static int _nextID = 0;

  static String _generateID() {
    _nextID += 1;
    return '${DateTime.now().microsecondsSinceEpoch}-$_nextID';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LiveGiftBarrage &&
        other.id == id &&
        other.giftID == giftID &&
        other.giftName == giftName &&
        other.giftIconURL == giftIconURL &&
        other.count == count &&
        other.senderID == senderID &&
        other.senderName == senderName &&
        other.senderLevel == senderLevel &&
        other.receiverID == receiverID &&
        other.receiverName == receiverName &&
        other.receivedAt == receivedAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        giftID,
        giftName,
        giftIconURL,
        count,
        senderID,
        senderName,
        senderLevel,
        receiverID,
        receiverName,
        receivedAt,
      );
}
