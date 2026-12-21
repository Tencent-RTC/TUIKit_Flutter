/// 独立订阅收礼事件，只播放带资源地址的高级礼物特效。
library;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../live_kit_resources.dart';
import 'gift_animation_view.dart';

class GiftDisplayConfig {
  static final ValueNotifier<bool> _landscapeGiftAnimationEnabled = ValueNotifier<bool>(false);

  static bool get isLandscapeGiftAnimationEnabled => _landscapeGiftAnimationEnabled.value;

  static set isLandscapeGiftAnimationEnabled(bool enabled) {
    _landscapeGiftAnimationEnabled.value = enabled;
  }

  static ValueListenable<bool> get landscapeGiftAnimationEnabledListenable => _landscapeGiftAnimationEnabled;
}

class GiftDisplayController extends ChangeNotifier {
  GiftDisplayController({
    required this.liveID,
    this.usesGiftReceiverEvents = false,
    GiftAnimationController? animationController,
    GiftStore? giftStore,
  })  : _animation = animationController,
        _injectedGiftStore = giftStore;

  /// 展示链订阅的直播间；空串表示不订阅（例如单测里的纯 UI 用法）。
  final String liveID;
  final bool usesGiftReceiverEvents;
  String hostUserID = '';
  bool Function(String giftName)? giftNameFilter;
  GiftAnimationController? _animation;

  final GiftStore? _injectedGiftStore;
  GiftStore? _giftStore;
  bool _disposed = false;
  int _viewCount = 0;
  GiftListener? _listener;
  bool _isSuspended = false;
  bool _isLandscapeMode = false;
  bool _isAnimationEnabled = true;
  bool _isApplicationActive = true;

  /// 解除订阅后忽略迟到回调。
  int _bindingID = 0;

  void bind() {
    if (_disposed) return;
    _setApplicationActive(
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused &&
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden &&
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached,
    );
    _viewCount += 1;
    if (_viewCount == 1) {
      GiftDisplayConfig._landscapeGiftAnimationEnabled.addListener(_updateAnimationPresentation);
      _updateAnimationPresentation();
      _bindGiftEvents();
    }
  }

  void unbind() {
    if (_disposed || _viewCount == 0) return;
    _viewCount -= 1;
    if (_viewCount == 0) {
      GiftDisplayConfig._landscapeGiftAnimationEnabled.removeListener(_updateAnimationPresentation);
      _unbindGiftEvents();
    }
  }

  void _bindGiftEvents() {
    if (_disposed ||
        _viewCount == 0 ||
        liveID.isEmpty ||
        _listener != null ||
        _isSuspended ||
        !_isAnimationEnabled ||
        !_isApplicationActive) {
      return;
    }
    _bindingID += 1;
    final int bindingID = _bindingID;
    final GiftStore giftStore = _injectedGiftStore ?? GiftStore.create(liveID);
    giftStore.setLanguage(LiveKitResources.giftLanguageCode);
    _giftStore = giftStore;

    final GiftListener listener = GiftListener(
      onReceiveGift: (eventLiveID, gift, count, sender) {
        if (_bindingID != bindingID || usesGiftReceiverEvents) return;
        _receive(eventLiveID, gift, count, sender, null);
      },
      onReceiveGiftWithReceiver: (eventLiveID, gift, count, sender, receiver) {
        if (_bindingID != bindingID || !usesGiftReceiverEvents) return;
        _receive(eventLiveID, gift, count, sender, receiver);
      },
    );
    _listener = listener;
    giftStore.addGiftListener(listener);
  }

  void _unbindGiftEvents() {
    _bindingID += 1;
    final GiftListener? listener = _listener;
    if (listener != null) _giftStore?.removeGiftListener(listener);
    _listener = null;
    _giftStore = null;
    resetPresentation();
  }

  void _syncGiftEvents() {
    if (_viewCount > 0 && !_isSuspended && _isAnimationEnabled && _isApplicationActive) {
      _bindGiftEvents();
    } else {
      _unbindGiftEvents();
    }
  }

  void _receive(
    String eventLiveID,
    Gift gift,
    int count,
    LiveUserInfo sender,
    LiveUserInfo? receiver,
  ) {
    if (eventLiveID != liveID || count <= 0) return;
    final visibleReceiver =
        hostUserID.isNotEmpty && receiver != null && receiver.userID != hostUserID ? receiver : null;
    show(GiftDisplayItem(
      giftID: gift.giftID,
      name: gift.name,
      iconURL: gift.iconURL,
      resourceURL: gift.resourceURL,
      coins: gift.coins,
      count: count,
      senderID: sender.userID,
      senderName: sender.userName,
      senderAvatarURL: sender.avatarURL,
      receiverID: visibleReceiver?.userID ?? '',
      receiverName: visibleReceiver?.userName ?? '',
    ));
  }

  /// 中断清空当前展示；恢复后只接收新礼物。
  void setSuspended(bool isSuspended) {
    if (_disposed || _isSuspended == isSuspended) return;
    _isSuspended = isSuspended;
    resetPresentation();
    _syncGiftEvents();
  }

  void setLandscapeMode(bool landscape) {
    if (_disposed || _isLandscapeMode == landscape) return;
    _isLandscapeMode = landscape;
    _updateAnimationPresentation();
  }

  void _updateAnimationPresentation() {
    if (_disposed) return;
    final bool enabled = !_isLandscapeMode || GiftDisplayConfig.isLandscapeGiftAnimationEnabled;
    if (_isAnimationEnabled == enabled) return;
    _isAnimationEnabled = enabled;
    resetPresentation();
    _syncGiftEvents();
  }

  void show(GiftDisplayItem gift) {
    if (_disposed ||
        _isSuspended ||
        !_isApplicationActive ||
        !_isAnimationEnabled ||
        giftNameFilter?.call(gift.name) == false ||
        !gift.isAdvanced) {
      return;
    }
    if (_animation == null) {
      _animation = GiftAnimationController();
      notifyListeners();
    }
    _animation!.enqueue(gift.resourceURL);
  }

  void resetPresentation() {
    if (_disposed) return;
    _animation?.reset();
  }

  void _setApplicationActive(bool isActive) {
    if (_isApplicationActive == isActive) return;
    _isApplicationActive = isActive;
    resetPresentation();
    _syncGiftEvents();
  }

  @override
  void dispose() {
    if (_disposed) return;
    GiftDisplayConfig._landscapeGiftAnimationEnabled.removeListener(_updateAnimationPresentation);
    _unbindGiftEvents();
    _disposed = true;
    _animation?.dispose();
    super.dispose();
  }
}

class GiftDisplayView extends StatefulWidget {
  const GiftDisplayView({super.key, required this.controller});

  final GiftDisplayController controller;

  @override
  State<GiftDisplayView> createState() => _GiftDisplayViewState();
}

class _GiftDisplayViewState extends State<GiftDisplayView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.bind();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.unbind();
    super.dispose();
  }

  @override
  void didUpdateWidget(GiftDisplayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.unbind();
      widget.controller.bind();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden || state == AppLifecycleState.detached) {
      widget.controller._setApplicationActive(false);
    } else if (state == AppLifecycleState.resumed) {
      widget.controller._setApplicationActive(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final animation = widget.controller._animation;
          return animation == null ? const SizedBox.shrink() : GiftAnimationView(controller: animation);
        },
      ),
    );
  }
}

@immutable
class GiftDisplayItem {
  const GiftDisplayItem({
    required this.giftID,
    required this.name,
    required this.iconURL,
    required this.resourceURL,
    required this.coins,
    required this.count,
    required this.senderID,
    required this.senderName,
    required this.senderAvatarURL,
    this.receiverID = '',
    this.receiverName = '',
  });

  final String giftID;
  final String name;
  final String iconURL;
  final String resourceURL;
  final int coins;
  final int count;
  final String senderID;
  final String senderName;
  final String senderAvatarURL;
  final String receiverID;
  final String receiverName;

  /// 同一送礼人、可见接收人和礼物才参与连击合并。
  String get comboKey => '${senderID}_${receiverID}_$giftID';

  /// 带动画资源的礼物走全屏特效。
  bool get isAdvanced => resourceURL.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GiftDisplayItem &&
        other.giftID == giftID &&
        other.name == name &&
        other.iconURL == iconURL &&
        other.resourceURL == resourceURL &&
        other.coins == coins &&
        other.count == count &&
        other.senderID == senderID &&
        other.senderName == senderName &&
        other.senderAvatarURL == senderAvatarURL &&
        other.receiverID == receiverID &&
        other.receiverName == receiverName;
  }

  @override
  int get hashCode => Object.hash(
        giftID,
        name,
        iconURL,
        resourceURL,
        coins,
        count,
        senderID,
        senderName,
        senderAvatarURL,
        receiverID,
        receiverName,
      );
}
