import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/cupertino.dart';

import '../../common/language/gen/chat_localizations.dart';

enum GroupPermission {
  setGroupName,
  setGroupAvatar,
  sendMessage,
  setDoNotDisturb,
  pinGroup,
  setGroupNotice,
  setGroupManagement,
  getGroupType,
  setJoinGroupApprovalType,
  setInviteToGroupApprovalType,
  setGroupRemark,
  setBackground,
  getGroupMemberList,
  setGroupMemberRole,
  getGroupMemberInfo,
  removeGroupMember,
  addGroupMember,
  clearHistoryMessages,
  deleteAndQuit,
  transferOwner,
  dismissGroup,
  reportGroup,
}

class GroupPermissionManager {
  static const Set<GroupPermission> _memberDenied = {
    GroupPermission.setGroupName,
    GroupPermission.setGroupAvatar,
    GroupPermission.setGroupNotice,
    GroupPermission.setGroupManagement,
    GroupPermission.setJoinGroupApprovalType,
    GroupPermission.setInviteToGroupApprovalType,
    GroupPermission.setGroupMemberRole,
    GroupPermission.removeGroupMember,
    GroupPermission.transferOwner,
    GroupPermission.dismissGroup,
  };

  static const Set<GroupPermission> _adminDenied = {
    GroupPermission.setGroupName,
    GroupPermission.setGroupAvatar,
    GroupPermission.setGroupMemberRole,
    GroupPermission.transferOwner,
    GroupPermission.dismissGroup,
  };

  static const Set<GroupPermission> _avChatRoomDenied = {
    GroupPermission.setJoinGroupApprovalType,
    GroupPermission.setInviteToGroupApprovalType,
    GroupPermission.getGroupMemberList,
    GroupPermission.setGroupMemberRole,
    GroupPermission.getGroupMemberInfo,
    GroupPermission.removeGroupMember,
    GroupPermission.addGroupMember,
    GroupPermission.transferOwner,
  };

  static const Set<GroupPermission> _avChatRoomMemberDenied = {
    ..._memberDenied,
    GroupPermission.getGroupMemberList,
    GroupPermission.getGroupMemberInfo,
    GroupPermission.addGroupMember,
  };

  /// Permissions each role lacks; every other permission is granted.
  /// Only the owner can set roles, and the owner cannot quit without
  /// transferring ownership first.
  static const Map<GroupType, Map<GroupMemberRole, Set<GroupPermission>>> _deniedPermissions = {
    GroupType.work: {
      // No admin role in work groups.
      GroupMemberRole.owner: {GroupPermission.setGroupMemberRole, GroupPermission.dismissGroup},
      GroupMemberRole.admin: {
        GroupPermission.setGroupName,
        GroupPermission.setGroupAvatar,
        GroupPermission.setGroupNotice,
        GroupPermission.setGroupManagement,
        GroupPermission.setInviteToGroupApprovalType,
        GroupPermission.setGroupMemberRole,
        GroupPermission.removeGroupMember,
        GroupPermission.transferOwner,
        GroupPermission.dismissGroup,
      },
      GroupMemberRole.member: _memberDenied,
    },
    GroupType.publicGroup: {
      GroupMemberRole.owner: {GroupPermission.deleteAndQuit},
      GroupMemberRole.admin: _adminDenied,
      GroupMemberRole.member: _memberDenied,
    },
    GroupType.meeting: {
      GroupMemberRole.owner: {
        GroupPermission.setDoNotDisturb,
        GroupPermission.setJoinGroupApprovalType,
        GroupPermission.deleteAndQuit
      },
      GroupMemberRole.admin: {
        ..._adminDenied,
        GroupPermission.setDoNotDisturb,
        GroupPermission.setJoinGroupApprovalType
      },
      GroupMemberRole.member: {..._memberDenied, GroupPermission.setDoNotDisturb},
    },
    GroupType.community: {
      GroupMemberRole.owner: {GroupPermission.deleteAndQuit},
      GroupMemberRole.admin: _adminDenied,
      GroupMemberRole.member: _memberDenied,
    },
    GroupType.avChatRoom: {
      GroupMemberRole.owner: {..._avChatRoomDenied, GroupPermission.deleteAndQuit},
      GroupMemberRole.admin: _avChatRoomMemberDenied,
      GroupMemberRole.member: _avChatRoomMemberDenied,
    },
  };

  static bool hasPermission({
    required GroupType groupType,
    required GroupMemberRole memberRole,
    required GroupPermission permission,
  }) {
    final denied = _deniedPermissions[groupType]?[memberRole];
    return denied != null && !denied.contains(permission);
  }

  static List<GroupPermission> getAvailablePermissions({
    required GroupType groupType,
    required GroupMemberRole memberRole,
  }) {
    final denied = _deniedPermissions[groupType]?[memberRole];
    if (denied == null) return [];
    return GroupPermission.values.where((permission) => !denied.contains(permission)).toList();
  }

  static bool canPerformAction({
    required GroupType groupType,
    required GroupMemberRole memberRole,
    required GroupPermission action,
  }) {
    return hasPermission(
      groupType: groupType,
      memberRole: memberRole,
      permission: action,
    );
  }

  static String getGroupTypeDescription(GroupType groupType, BuildContext context) {
    ChatLocalizations chatLocale = ChatLocalizations.of(context);
    switch (groupType) {
      case GroupType.work:
        return chatLocale.groupWork;
      case GroupType.publicGroup:
        return chatLocale.groupPublic;
      case GroupType.meeting:
        return chatLocale.groupMeeting;
      case GroupType.community:
        return chatLocale.groupCommunity;
      case GroupType.avChatRoom:
        return chatLocale.groupAVChatRoom;
      default:
        return chatLocale.groupWork;
    }
  }

  static String getMemberRoleDescription(GroupMemberRole role, BuildContext context) {
    ChatLocalizations chatLocale = ChatLocalizations.of(context);
    switch (role) {
      case GroupMemberRole.owner:
        return chatLocale.groupOwner;
      case GroupMemberRole.admin:
        return chatLocale.admin;
      case GroupMemberRole.member:
        return chatLocale.groupMember;
      default:
        return chatLocale.groupMember;
    }
  }
}