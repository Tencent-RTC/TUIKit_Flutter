import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_manager.dart';
import 'package:tencent_chat_uikit/src/message_input/mention/mention_info.dart';

/// Parser for text translation that handles emoji and @ mentions.
/// This implementation mirrors iOS/Android TranslationTextParser logic.
class TranslationTextParser {
  static const String kSplitStringResultKey = 'result';
  static const String kSplitStringTextKey = 'text';
  static const String kSplitStringTextIndexKey = 'textIndex';

  /// Parse text message and return components for translation.
  /// - [text]: The original text to parse
  /// - [atUserNames]: List of @ user names (without @ prefix)
  /// Returns: Map with "result", "text", and "textIndex" keys
  static Map<String, dynamic>? splitTextByEmojiAndAtUsers(
    String text, {
    List<String>? atUserNames,
  }) {
    if (text.isEmpty) return null;

    List<String> result = [];

    List<String> atUsers = [];
    atUserNames?.forEach((user) {
      atUsers.add('@$user ');
    });

    List<_TextRange> atUserRanges = _rangeOfAtUsers(atUsers, text);

    var splitResult = _splitArrayWithRanges(atUserRanges, text);
    if (splitResult == null) return null;

    List<String> splitArrayByAtUser = splitResult.strings;
    Set<int> atUserIndex = splitResult.specialIndexes.toSet();

    int k = -1;
    List<int> textIndexArray = [];

    for (int i = 0; i < splitArrayByAtUser.length; i++) {
      String str = splitArrayByAtUser[i];
      if (atUserIndex.contains(i)) {
        result.add(str);
        k++;
      } else {
        List<_TextRange> emojiRanges = _matchTextByEmoji(str);
        var emojiSplitResult = _splitArrayWithRanges(emojiRanges, str);
        if (emojiSplitResult != null) {
          List<String> splitArrayByEmoji = emojiSplitResult.strings;
          Set<int> emojiIndex = emojiSplitResult.specialIndexes.toSet();

          for (int j = 0; j < splitArrayByEmoji.length; j++) {
            String tmp = splitArrayByEmoji[j];
            result.add(tmp);
            k++;
            if (!emojiIndex.contains(j)) {
              textIndexArray.add(k);
            }
          }
        }
      }
    }

    List<String> textArray = [];
    for (int n in textIndexArray) {
      if (n < result.length) {
        textArray.add(result[n]);
      }
    }

    return {
      kSplitStringResultKey: result,
      kSplitStringTextKey: textArray,
      kSplitStringTextIndexKey: textIndexArray,
    };
  }

  static String? replacedStringWithArray(
    List<String> array,
    List<int> indexArray,
    Map<String, String>? replaceDict,
  ) {
    if (replaceDict == null) return null;
    List<String> mutableArray = List.from(array);

    for (int value in indexArray) {
      if (value < 0 || value >= mutableArray.length) continue;
      String? replacement = replaceDict[mutableArray[value]];
      if (replacement != null) {
        mutableArray[value] = replacement;
      }
    }

    return mutableArray.join();
  }

  /// Get @ user names from message's atUserList.
  /// Returns a list of user display names (without @ prefix)
  /// [allMembersText] - The localized text for "All" (e.g., "All", "所有人")
  static Future<List<String>?> getAtUserNames(
    MessageInfo? messageInfo, {
    String allMembersText = 'All',
  }) async {
    if (messageInfo == null || messageInfo.atUserList.isEmpty) {
      return null;
    }

    List<String> atUserIDs = messageInfo.atUserList;

    List<String> regularUserIDs = [];
    List<int> atAllIndexes = [];

    for (int i = 0; i < atUserIDs.length; i++) {
      String userID = atUserIDs[i];
      if (userID == MentionInfo.atAllUserID) {
        atAllIndexes.add(i);
      } else {
        regularUserIDs.add(userID);
      }
    }

    if (regularUserIDs.isEmpty) {
      return List.filled(atAllIndexes.length, allMembersText);
    }

    List<String> names = List.filled(regularUserIDs.length, '');
    
    final handler = await ContactStore.shared.getContactInfo(userIDList: regularUserIDs);
    if (handler.isSuccess) {
      for (int index = 0; index < regularUserIDs.length; index++) {
        final userID = regularUserIDs[index];
        final contactInfo = handler.contactInfoList.where((c) => c.userID == userID).firstOrNull;
        if (contactInfo != null && (contactInfo.nickname?.isNotEmpty == true)) {
          names[index] = contactInfo.nickname!;
        } else {
          names[index] = userID;
        }
      }
    } else {
      for (int index = 0; index < regularUserIDs.length; index++) {
        names[index] = regularUserIDs[index];
      }
    }

    for (int idx in atAllIndexes) {
      if (idx <= names.length) {
        names.insert(idx, allMembersText);
      }
    }

    return names;
  }

  static List<_TextRange> _rangeOfAtUsers(List<String> atUsers, String string) {
    if (atUsers.isEmpty) return [];

    List<int> atPositions = [];
    for (int i = 0; i < string.length; i++) {
      if (string[i] == '@') {
        atPositions.add(i);
      }
    }

    List<_TextRange> result = [];
    Set<int> usedPositions = {};

    for (String user in atUsers) {
      for (int idx in atPositions) {
        if (usedPositions.contains(idx)) continue;
        if (string.length >= user.length && idx <= string.length - user.length) {
          String substring = string.substring(idx, idx + user.length);
          if (substring == user) {
            result.add(_TextRange(idx, user.length));
            usedPositions.add(idx);
          }
        }
      }
    }
    return result;
  }

  static _SplitResult? _splitArrayWithRanges(List<_TextRange> ranges, String string) {
    if (ranges.isEmpty) return _SplitResult([string], []);
    if (string.isEmpty) return null;

    ranges.sort((a, b) => a.location.compareTo(b.location));

    List<String> result = [];
    List<int> indexes = [];
    int prev = 0;
    int j = -1;

    for (int i = 0; i < ranges.length; i++) {
      _TextRange cur = ranges[i];

      if (cur.location > prev) {
        String str = string.substring(prev, cur.location);
        result.add(str);
        j++;
      }

      String str = string.substring(cur.location, cur.location + cur.length);
      result.add(str);
      j++;
      indexes.add(j);

      prev = cur.location + cur.length;

      if (i == ranges.length - 1 && prev < string.length) {
        String last = string.substring(prev);
        result.add(last);
      }
    }

    return _SplitResult(result, indexes);
  }

  static List<_TextRange> _matchTextByEmoji(String text) {
    List<_TextRange> result = [];

    List<String> emojiList = EmojiManager.findEmojiKeyListFromText(text);
    if (emojiList.isEmpty) return result;

    Set<int> usedPositions = {};

    for (String emoji in emojiList) {
      int searchStart = 0;
      while (searchStart < text.length) {
        int index = text.indexOf(emoji, searchStart);
        if (index == -1) break;

        if (!usedPositions.contains(index)) {
          result.add(_TextRange(index, emoji.length));
          usedPositions.add(index);
          searchStart = index + emoji.length;
        } else {
          searchStart = index + 1;
        }
      }
    }

    return result;
  }

  /// Build translated display text from original text and translation map.
  /// This handles emoji and @ reconstruction.
  static String buildTranslatedDisplayText(
    String originalText,
    Map<String, String> translatedTextMap,
    List<String>? atUserNames,
  ) {
    if (translatedTextMap.isEmpty) return originalText;

    final splitResult = splitTextByEmojiAndAtUsers(
      originalText,
      atUserNames: atUserNames,
    );

    if (splitResult == null) {
      return translatedTextMap[originalText] ?? originalText;
    }

    final resultArray = splitResult[kSplitStringResultKey] as List<String>? ?? [];
    final textIndexArray = splitResult[kSplitStringTextIndexKey] as List<int>? ?? [];

    final translated = replacedStringWithArray(
      resultArray,
      textIndexArray,
      translatedTextMap,
    );

    return translated ?? originalText;
  }
}

class _TextRange {
  final int location;
  final int length;
  _TextRange(this.location, this.length);
}

class _SplitResult {
  final List<String> strings;
  final List<int> specialIndexes;
  _SplitResult(this.strings, this.specialIndexes);
}
