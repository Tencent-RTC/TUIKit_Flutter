library;

import 'package:atomic_x_core/atomicxcore.dart';

import '../../settings/voice_lounge_settings.dart';
import '../../../common/live_kit_resources.dart';

class VoiceLoungeNoticeStore {
  VoiceLoungeNoticeStore({
    required String liveID,
    required bool isHost,
    required LiveUserInfo? Function() hostSender,
    DateTime Function()? now,
  })  : _liveID = liveID,
        _isHost = isHost,
        _hostSender = hostSender,
        _now = now ?? DateTime.now;

  final String _liveID;
  final bool _isHost;
  final LiveUserInfo? Function() _hostSender;
  final DateTime Function() _now;
  final List<String> _pendingNotices = <String>[];
  BarrageStore? _store;
  String _openingTopic = '';
  bool _isOpeningTopicShown = false;
  int _sequence = 0;

  void activate(BarrageStore store, String topic) {
    if (_store != null || _liveID.isEmpty) return;
    _store = store;
    _openingTopic = topic;
    _pendingNotices.addAll(<String>[
      vl('tuilivekit.voicelounge.notice.civility'),
      vl('tuilivekit.voicelounge.notice.no_ads'),
    ]);
    if (_isHost) showOpeningTopic();
    flushPending();
  }

  void updateTopic(String topic) {
    if (_store == null || _isOpeningTopicShown) return;
    _openingTopic = topic;
  }

  void showOpeningTopic() {
    if (_store == null || _isOpeningTopicShown) return;
    _isOpeningTopicShown = true;
    if (_openingTopic.isNotEmpty) {
      _pendingNotices.add(
        _openingTopic == VoiceLoungeConfig.defaultTopic()
            ? _openingTopic
            : vlFormat('tuilivekit.voicelounge.notice.topic', <String>[
                _openingTopic,
              ]),
      );
    }
    flushPending();
  }

  void flushPending() {
    final BarrageStore? store = _store;
    if (store == null || _pendingNotices.isEmpty) return;
    final LiveUserInfo? sender = _hostSender();
    if (sender == null || sender.userID.isEmpty) return;
    final List<String> notices = List<String>.of(_pendingNotices);
    _pendingNotices.clear();
    for (final String text in notices) {
      if (!identical(_store, store)) return;
      store.appendLocalTip(
        Barrage(
          liveID: _liveID,
          sender: sender,
          sequence: -(++_sequence),
          timestampInSecond: _now().millisecondsSinceEpoch ~/ 1000,
          messageType: BarrageType.text,
          textContent: text,
        ),
      );
    }
  }

  void deactivate() {
    _store = null;
    _openingTopic = '';
    _isOpeningTopicShown = false;
    _pendingNotices.clear();
  }
}
