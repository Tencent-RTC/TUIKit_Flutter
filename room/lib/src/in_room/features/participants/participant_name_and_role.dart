import 'package:atomic_x_core/atomicxcore.dart';

extension RoomParticipantDisplayName on RoomParticipant {
  String get displayName => [
    nameCard,
    userName,
    userID,
  ].firstWhere((name) => name.trim().isNotEmpty, orElse: () => userID).trim();
}

extension ParticipantRoleManagement on ParticipantRole {
  bool canManage(ParticipantRole target) => switch (this) {
    ParticipantRole.owner => target != ParticipantRole.owner,
    ParticipantRole.admin => target == ParticipantRole.generalUser,
    ParticipantRole.generalUser => false,
  };
}
