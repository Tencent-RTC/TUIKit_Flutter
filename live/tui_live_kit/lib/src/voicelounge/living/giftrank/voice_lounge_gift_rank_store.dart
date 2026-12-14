library;

import 'dart:async';
import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

import '../../voice_lounge_session.dart';

class VoiceLoungeGiftRankEntry {
  const VoiceLoungeGiftRankEntry(
      {required this.userID, required this.name, required this.avatarURL, required this.coins});

  final String userID;
  final String name;
  final String avatarURL;
  final int coins;

  Map<String, Object> toJson() => <String, Object>{
        VoiceLoungeGiftRankController.keyUserID: userID,
        VoiceLoungeGiftRankController.keyName: name,
        VoiceLoungeGiftRankController.keyAvatarURL: avatarURL,
        VoiceLoungeGiftRankController.keyCoins: coins,
      };

  static VoiceLoungeGiftRankEntry? fromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final Object? userID = json[VoiceLoungeGiftRankController.keyUserID];
    final Object? coins = json[VoiceLoungeGiftRankController.keyCoins];
    final Object? name = json[VoiceLoungeGiftRankController.keyName];
    final Object? avatarURL = json[VoiceLoungeGiftRankController.keyAvatarURL];
    if (userID is! String || userID.isEmpty || coins is! int || coins < 0) {
      return null;
    }
    if (name != null && name is! String || avatarURL != null && avatarURL is! String) {
      return null;
    }
    final String parsedName = name as String? ?? '';
    return VoiceLoungeGiftRankEntry(
        userID: userID,
        name: parsedName.isEmpty ? userID : parsedName,
        avatarURL: avatarURL as String? ?? '',
        coins: coins);
  }
}

class VoiceLoungeGiftRankController extends ChangeNotifier {
  VoiceLoungeGiftRankController({required this.session, GiftStore? giftStore}) : _giftStore = giftStore {
    _listener = GiftListener(onReceiveGiftWithReceiver: _onReceiveGift);
    _giftStore?.addGiftListener(_listener);
    session.addListener(_onSessionChanged);
    refresh();
  }

  static const String rankMetaKey = 'vl_rank';
  static const String countMetaKey = 'vl_gift_count';
  static const String keyUserID = 'userId';
  static const String keyName = 'name';
  static const String keyAvatarURL = 'avatarUrl';
  static const String keyCoins = 'coins';
  static const int maxPublishedEntries = 20;
  static const int maxPublishedBytes = 3800;
  static const Duration publishDelay = Duration(seconds: 1);
  static const Duration refreshDelay = Duration(milliseconds: 2500);

  final VoiceLoungeSession session;
  final GiftStore? _giftStore;
  final Map<String, VoiceLoungeGiftRankEntry> _localTotals = <String, VoiceLoungeGiftRankEntry>{};
  late final GiftListener _listener;
  int _localGiftCount = 0;
  List<VoiceLoungeGiftRankEntry>? _remoteRanking;
  int? _remoteGiftCount;
  String? _lastRankingJSON;
  String? _lastCount;
  Timer? _publishTimer;
  Timer? _refreshTimer;
  bool _disposed = false;

  List<VoiceLoungeGiftRankEntry> get ranking {
    if (!session.isHost && _remoteRanking != null) return _remoteRanking!;
    return _localTotals.values.toList()..sort((a, b) => b.coins.compareTo(a.coins));
  }

  int get giftCount {
    final int remote = !session.isHost ? _remoteGiftCount ?? 0 : 0;
    return remote > _localGiftCount ? remote : _localGiftCount;
  }

  int coinsFor(String userID) {
    for (final VoiceLoungeGiftRankEntry entry in ranking) {
      if (entry.userID == userID) return entry.coins;
    }
    return 0;
  }

  void _onSessionChanged() {
    if (!_disposed && !session.isHost) refresh();
  }

  void _onReceiveGift(String liveID, Gift gift, int count, LiveUserInfo sender, LiveUserInfo? receiver) {
    if (_disposed || liveID != session.liveID || count <= 0 || gift.coins < 0 || sender.userID.isEmpty) {
      return;
    }
    final String receiverID = receiver?.userID ?? '';
    final String hostUserID = session.hostUserID;
    if (receiverID.isNotEmpty && hostUserID.isNotEmpty && receiverID != hostUserID) {
      return;
    }
    final VoiceLoungeGiftRankEntry? existing = _localTotals[sender.userID];
    _localTotals[sender.userID] = VoiceLoungeGiftRankEntry(
        userID: sender.userID,
        name: sender.userName.isEmpty ? sender.userID : sender.userName,
        avatarURL: sender.avatarURL.isEmpty ? existing?.avatarURL ?? '' : sender.avatarURL,
        coins: (existing?.coins ?? 0) + gift.coins * count);
    _localGiftCount += count;
    if (session.isHost) {
      _publishTimer?.cancel();
      _publishTimer = Timer(publishDelay, _publish);
    } else {
      _refreshTimer?.cancel();
      _refreshTimer = Timer(refreshDelay, refresh);
    }
    notifyListeners();
  }

  Map<String, String> publishedMetaData() {
    final List<VoiceLoungeGiftRankEntry> entries = ranking.take(maxPublishedEntries).toList();
    String payload = jsonEncode(<Map<String, Object>>[for (final entry in entries) entry.toJson()]);
    while (utf8.encode(payload).length > maxPublishedBytes && entries.isNotEmpty) {
      entries.removeLast();
      payload = jsonEncode(<Map<String, Object>>[for (final entry in entries) entry.toJson()]);
    }
    return <String, String>{rankMetaKey: payload, countMetaKey: '$_localGiftCount'};
  }

  void _publish() {
    if (_disposed || !session.isHost || session.isEnding || session.connectState != ConnectState.connected) {
      return;
    }
    session.updateRoomMetaData(publishedMetaData());
  }

  void refresh() {
    if (_disposed || session.isHost || session.currentLounge.liveID != session.liveID) {
      return;
    }
    final Map<String, String> metaData = session.currentLounge.metaData;
    bool changed = false;
    final String? rawCount = metaData[countMetaKey];
    if (rawCount != _lastCount) {
      _lastCount = rawCount;
      final int? count = int.tryParse(rawCount ?? '');
      if (count != null && count >= 0 && count != _remoteGiftCount) {
        _remoteGiftCount = count;
        changed = true;
      }
    }
    final String? raw = metaData[rankMetaKey];
    if (raw != null && raw != _lastRankingJSON) {
      _lastRankingJSON = raw;
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is List<dynamic>) {
          final List<VoiceLoungeGiftRankEntry> entries = <VoiceLoungeGiftRankEntry>[];
          for (final dynamic item in decoded) {
            final VoiceLoungeGiftRankEntry? entry = VoiceLoungeGiftRankEntry.fromJson(item);
            if (entry != null) entries.add(entry);
          }
          entries.sort((a, b) => b.coins.compareTo(a.coins));
          _remoteRanking = List<VoiceLoungeGiftRankEntry>.unmodifiable(entries);
          changed = true;
        }
      } on FormatException {
        debugPrint('[VoiceLounge] invalid gift ranking metadata');
      }
    }
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _publishTimer?.cancel();
    _refreshTimer?.cancel();
    _giftStore?.removeGiftListener(_listener);
    session.removeListener(_onSessionChanged);
    super.dispose();
  }
}
