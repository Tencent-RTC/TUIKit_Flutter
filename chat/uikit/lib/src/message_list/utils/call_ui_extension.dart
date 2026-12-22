import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/join_in_group_call_widget.dart';

class CallUIExtension {
  static const String groupCallAttributeKey = 'inner_attr_kit_info';

  static bool hasOngoingGroupCall(Map<String, String>? groupAttributes) {
    final rawAttribute = groupAttributes?[groupCallAttributeKey];
    if (rawAttribute == null || rawAttribute.isEmpty) {
      return false;
    }
    try {
      final decoded = jsonDecode(rawAttribute);
      if (decoded is! Map) {
        return false;
      }
      final businessType = decoded['business_type'] as String?;
      final callId = decoded['call_id'] as String?;
      final mediaType = decoded['call_media_type'] as String?;
      if (businessType != 'callkit' ||
          callId == null ||
          callId.isEmpty ||
          mediaType == null ||
          mediaType.isEmpty) {
        return false;
      }
      final userList = decoded['user_list'];
      if (userList is! List) {
        return false;
      }
      var validUserCount = 0;
      for (final item in userList) {
        if (item is! Map) continue;
        final userId = (item['userid'] ?? item['userID'])?.toString();
        if (userId != null && userId.isNotEmpty) {
          validUserCount++;
        }
      }
      return validUserCount > 1;
    } catch (_) {
      return false;
    }
  }

  static Widget getJoinInGroupCallWidget(
    String groupId,
    Map<String, String>? groupAttributes, {
    ValueChanged<double>? onCollapsedHeightChanged,
  }) {
    try {
      if (groupAttributes == null || !groupAttributes.containsKey(groupCallAttributeKey)) {
        return const SizedBox();
      }

      final groupAttAryString = groupAttributes[groupCallAttributeKey];
      if (groupAttAryString == null || groupAttAryString.isEmpty) {
        return const SizedBox();
      }
      final groupAttAryMap = jsonDecode(groupAttAryString);
      if (groupAttAryMap is! Map) {
        return const SizedBox();
      }

      final callId = groupAttAryMap['call_id']?.toString();
      final businessType = groupAttAryMap['business_type']?.toString();
      final roomIDValue = groupAttAryMap['room_id'];
      final roomIDType = groupAttAryMap['room_id_type'];
      final mediaTypeString = groupAttAryMap['call_media_type']?.toString();
      final userListFromAttribute = groupAttAryMap['user_list'];
      if (userListFromAttribute is! List) {
        return const SizedBox();
      }

      String roomId = "";
      if (roomIDType != null && roomIDValue != null) {
        roomId = roomIDValue.toString();
      }

      final normalizedMediaType = mediaTypeString?.toLowerCase() ?? '';
      final mediaType = (normalizedMediaType.contains('audio') ||
              normalizedMediaType.contains('voice'))
          ? CallMediaType.audio
          : CallMediaType.video;

      final List<String> userIds = [];
      final Map<String, JoinCallBannerUser> initialUsers = {};
      for (final user in userListFromAttribute) {
        if (user is! Map) continue;
        final userId = (user['userid'] ?? user['userID'])?.toString();
        if (userId != null && userId.isNotEmpty) {
          userIds.add(userId);
          final displayName = (user['nickname'] ?? user['name'])?.toString();
          final avatarUrl = (user['avatar_url'] ?? user['faceUrl'])?.toString();
          initialUsers[userId] = JoinCallBannerUser(
            id: userId,
            displayName: (displayName != null && displayName.isNotEmpty) ? displayName : userId,
            avatarUrl: avatarUrl,
          );
        }
      }

      if (businessType != 'callkit' ||
          callId == null ||
          callId.isEmpty ||
          userIds.length <= 1 ||
          (mediaTypeString?.isEmpty ?? true)) {
        return const SizedBox();
      }

      return JoinInGroupCallWidget(
        key: ValueKey(groupId),
        userIDs: userIds,
        roomId: roomId,
        mediaType: mediaType,
        groupId: groupId,
        callId: callId,
        initialUsers: initialUsers,
        onCollapsedHeightChanged: onCollapsedHeightChanged,
      );
    } on FormatException catch (e) {
      debugPrint('CallUIExtension - FormatException: $e');
      return const SizedBox();
    } catch (e) {
      debugPrint('CallUIExtension - Error: $e');
      return const SizedBox();
    }
  }
}
