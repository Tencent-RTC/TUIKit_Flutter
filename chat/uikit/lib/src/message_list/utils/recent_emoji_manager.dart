import 'package:flutter/widgets.dart';
import 'package:tencent_chat_uikit/src/base_component/utils/storage_util.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_config.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_data.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_model.dart';

class RecentEmojiManager {
  static const String _recentEmojiKey = 'recent_reaction_emojis';
  static const int _maxRecentCount = 8;
  static const int _quickEmojiCount = 6;

  /// 表情面板「最近使用」区，与 Android RecentEmojiManager 对齐（最多 8 个）。
  static const String _recentStickerKey = 'recent_picker_stickers';
  static const int maxRecentStickerCount = 8;

  /// 最近使用的表情名（[TUIEmoji_Smile] 这类 name），内存缓存供表情面板同步读取。
  static final List<String> _recentStickers = [];

  /// 最近使用表情变化时自增，表情面板监听它刷新首行。
  static final ValueNotifier<int> recentStickerVersion = ValueNotifier<int>(0);

  static bool _recentStickersLoaded = false;

  static Future<void> _ensureRecentStickersLoaded() async {
    if (_recentStickersLoaded) return;
    _recentStickersLoaded = true;
    final result = await StorageUtil.get(_recentStickerKey);
    if (result is List) {
      _recentStickers
        ..clear()
        ..addAll(result.whereType<String>());
    }
  }

  /// 读取最近使用的表情（同步），未加载过时返回空列表。
  static List<String> get recentStickerNames => List<String>.unmodifiable(_recentStickers);

  static Future<void> loadRecentStickers() => _ensureRecentStickersLoaded();

  static Future<void> addRecentSticker(String name) async {
    if (name.isEmpty) return;
    await _ensureRecentStickersLoaded();
    _recentStickers.remove(name);
    _recentStickers.insert(0, name);
    if (_recentStickers.length > maxRecentStickerCount) {
      _recentStickers.removeRange(maxRecentStickerCount, _recentStickers.length);
    }
    await StorageUtil.set<List<String>>(_recentStickerKey, List<String>.from(_recentStickers));
    recentStickerVersion.value++;
  }

  @visibleForTesting
  static Future<void> clearRecentStickers() async {
    _recentStickers.clear();
    _recentStickersLoaded = true;
    await StorageUtil.set<List<String>>(_recentStickerKey, <String>[]);
    recentStickerVersion.value++;
  }

  static Future<List<String>> getRecentEmojiIds() async {
    final result = await StorageUtil.get(_recentEmojiKey);
    if (result is List) {
      return result.whereType<String>().take(_maxRecentCount).toList();
    }
    return [];
  }

  static Future<void> addRecentEmoji(String emojiId) async {
    if (emojiId.isEmpty) return;
    final recent = (await getRecentEmojiIds()).toList();
    recent.remove(emojiId);
    recent.insert(0, emojiId);
    if (recent.length > _maxRecentCount) {
      recent.removeRange(_maxRecentCount, recent.length);
    }
    await StorageUtil.set<List<String>>(_recentEmojiKey, recent);
  }

  static Future<List<EmojiPickerModelItem>> getQuickEmojis(
    BuildContext context, {
    int count = _quickEmojiCount,
    List<String> prioritizedIds = const [],
  }) async {
    final allEmojis = _getAllEmojis(context);
    if (allEmojis.isEmpty || count <= 0) return [];

    final emojiByName = <String, EmojiPickerModelItem>{
      for (final emoji in allEmojis) emoji.name: emoji,
    };
    final recentIds = await getRecentEmojiIds();
    final orderedKeys = <String>[
      ...prioritizedIds,
      ...recentIds,
      for (final emoji in allEmojis) emoji.name,
    ];

    final result = <EmojiPickerModelItem>[];
    final usedKeys = <String>{};
    for (final key in orderedKeys) {
      final emoji = emojiByName[key];
      if (emoji == null || !usedKeys.add(key)) continue;
      result.add(emoji);
      if (result.length >= count) break;
    }

    return result;
  }

  static List<EmojiPickerModelItem> _getAllEmojis(BuildContext context) {
    EmojiPickerConfig.loadData(context);
    if (EmojiPickerConfig.customStickerLists.isNotEmpty) {
      final firstGroup = EmojiPickerConfig.customStickerLists.first;
      if (firstGroup.type == 0) {
        // type 0 is default emoji
        return firstGroup.stickers;
      }
    }
    return [];
  }

  static List<EmojiPickerModelItem> getAllEmojis(BuildContext context) {
    return _getAllEmojis(context);
  }

  static String? getEmojiPath(String reactionID) {
    for (final entry in emojiPickerDataDefault.entries) {
      if (entry.value == reactionID) {
        return entry.key;
      }
    }
    return null;
  }

  static EmojiPickerModelItem? getEmojiByReactionID(BuildContext context, String reactionID) {
    final allEmojis = _getAllEmojis(context);
    try {
      return allEmojis.firstWhere((e) => e.name == reactionID);
    } catch (_) {
      final path = getEmojiPath(reactionID);
      if (path != null) {
        return EmojiPickerModelItem(name: reactionID, path: path);
      }
      return null;
    }
  }
}
