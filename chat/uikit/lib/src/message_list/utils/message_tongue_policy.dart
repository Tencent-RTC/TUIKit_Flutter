import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_tongue_widget.dart';

class MessageTonguePolicy {
  static const int scrollThreshold = 15;

  static int messageSeq(MessageInfo message) {
    final seq = message.sequence;
    if (seq != null && seq > 0) return seq;
    return 0;
  }

  static List<GroupAtInfo> initPendingAtMentions({
    required bool isSupportTongue,
    required bool hasLocateMessage,
    required bool isGroupConversation,
    required List<GroupAtInfo>? groupAtInfoList,
  }) {
    if (!isSupportTongue || hasLocateMessage || !isGroupConversation) {
      return [];
    }
    if (groupAtInfoList == null || groupAtInfoList.isEmpty) {
      return [];
    }
    return List<GroupAtInfo>.from(groupAtInfoList)
      ..sort((a, b) => a.msgSeq.compareTo(b.msgSeq));
  }

  static bool pruneVisibleAtMentions(
    List<GroupAtInfo> remainingAtInfoList,
    Set<int> visibleSeqs,
  ) {
    if (remainingAtInfoList.isEmpty || visibleSeqs.isEmpty) {
      return false;
    }
    final beforeCount = remainingAtInfoList.length;
    remainingAtInfoList.removeWhere((info) => visibleSeqs.contains(info.msgSeq));
    return remainingAtInfoList.length != beforeCount;
  }

  static TongueType resolveFallbackAfterMention({
    required int newMessageCount,
    required bool hasNewerMessages,
    required int? minVisibleIndex,
  }) {
    if (newMessageCount > 0) return TongueType.newMessages;
    if (hasNewerMessages) return TongueType.backToLatest;
    if (minVisibleIndex != null && minVisibleIndex > scrollThreshold) {
      return TongueType.backToLatest;
    }
    return TongueType.none;
  }
}
