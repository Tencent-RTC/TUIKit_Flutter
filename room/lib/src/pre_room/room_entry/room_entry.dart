import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

import 'package:tencent_conference_uikit/src/pre_room/room_id_generator.dart';

@immutable
class RoomEntryResult {
  const RoomEntryResult.success(this.roomID)
    : failure = null,
      isRoomIDTaken = false;

  const RoomEntryResult.failure(CompletionHandler this.failure)
    : roomID = '',
      isRoomIDTaken = false;

  const RoomEntryResult.roomIDTaken()
    : roomID = '',
      failure = null,
      isRoomIDTaken = true;

  final String roomID;

  final CompletionHandler? failure;

  final bool isRoomIDTaken;

  bool get isSuccess => failure == null && !isRoomIDTaken;
}

abstract final class RoomEntry {
  static const maxRoomIDBytes = 48;
  static const maxRoomNameBytes = 30;
  static const maxNicknameCharacters = 10;

  static bool isValidRoomID(String roomID) {
    if (roomID.isEmpty || roomID.length > maxRoomIDBytes) {
      return false;
    }
    return roomID.codeUnits.every((unit) => unit >= 0x20 && unit <= 0x7E);
  }

  static String fitRoomName(
    String nickname,
    String Function(String name) topic,
  ) {
    final runes = nickname.runes.take(maxNicknameCharacters).toList();
    for (var length = runes.length; length > 0; length--) {
      final name = topic(String.fromCharCodes(runes.take(length)));
      if (utf8.encode(name).length <= maxRoomNameBytes) {
        return name;
      }
    }
    return topic('');
  }

  static Future<RoomEntryResult> create({required String roomName}) async {
    final generated = await RoomIDGenerator.generate(
      getRoomInfo: RoomStore.shared.getRoomInfo,
    );
    final lookupFailure = generated.failure;
    if (lookupFailure != null) {
      return RoomEntryResult.failure(lookupFailure);
    }
    final roomID = generated.roomID;

    final result = await RoomStore.shared.createAndJoinRoom(
      roomID: roomID,
      roomType: RoomType.standard,
      options: CreateRoomOptions(roomName: roomName),
    );
    if (!result.isSuccess) {
      return RoomEntryResult.failure(result);
    }

    final room = RoomStore.shared.state.currentRoom.value;
    final ownerID = room?.roomOwner.userID.trim() ?? '';
    final selfID =
        LoginStore.shared.loginState.loginUserInfo?.userID.trim() ?? '';
    if (ownerID.isNotEmpty && selfID.isNotEmpty && ownerID != selfID) {
      await RoomStore.shared.leaveRoom();
      return const RoomEntryResult.roomIDTaken();
    }
    return RoomEntryResult.success(roomID);
  }

  static Future<RoomEntryResult> join(String roomID, {String? password}) async {
    final normalizedRoomID = roomID.trim();
    final result = await RoomStore.shared.joinRoom(
      roomID: normalizedRoomID,
      roomType: RoomType.standard,
      password: password ?? '',
    );
    if (!result.isSuccess) {
      return RoomEntryResult.failure(result);
    }
    return RoomEntryResult.success(normalizedRoomID);
  }
}
