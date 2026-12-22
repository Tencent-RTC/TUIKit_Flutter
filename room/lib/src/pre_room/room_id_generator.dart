import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';

import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

typedef RoomIDGeneration = ({String roomID, CompletionHandler? failure});

abstract final class RoomIDGenerator {
  static const _firstRoomNumber = 100000;
  static const _roomNumberCount = 900000;
  static const _maxAttempts = 5;
  static final math.Random _random = math.Random.secure();

  static Future<RoomIDGeneration> generate({
    required Future<GetRoomInfoCompletionHandler> Function(String roomID)
    getRoomInfo,
  }) async {
    var lastRoomID = '';
    for (var attempt = 0; attempt < _maxAttempts; attempt++) {
      final roomID = (_firstRoomNumber + _random.nextInt(_roomNumberCount))
          .toString();
      lastRoomID = roomID;
      final lookup = await getRoomInfo(roomID);
      if (lookup.errorCode == RoomErrorCode.roomNotFound) {
        return (roomID: roomID, failure: null);
      }
      if (!lookup.isSuccess) {
        return (roomID: '', failure: lookup);
      }
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    return (roomID: '$lastRoomID-${timestamp.substring(0, 6)}', failure: null);
  }
}
