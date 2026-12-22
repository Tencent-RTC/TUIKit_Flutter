import 'package:flutter/foundation.dart';

/// Manages the display state of translation text bubbles.
///
/// Core features:
/// - Hidden set mode: Uses an in-memory Set<String> to store message IDs that are hidden in this session
/// - Shown by default: When translatedText has value, the translation bubble is shown by default
/// - Session-only: Hidden state only affects current session, lost when exiting message list
/// - Re-entering chat: If translatedText has value, it will be shown again
class TranslationDisplayManager extends ChangeNotifier {
  final Set<String> _hiddenMessageIDs = {};

  final Set<String> _translatingMessageIDs = {};

  bool isHidden(String messageID) {
    return _hiddenMessageIDs.contains(messageID);
  }

  bool isTranslating(String messageID) {
    return _translatingMessageIDs.contains(messageID);
  }

  void hide(String messageID) {
    if (_hiddenMessageIDs.add(messageID)) {
      notifyListeners();
    }
  }

  void show(String messageID) {
    if (_hiddenMessageIDs.remove(messageID)) {
      notifyListeners();
    }
  }

  void setTranslating(String messageID, bool translating) {
    bool changed = false;
    if (translating) {
      changed = _translatingMessageIDs.add(messageID);
      _hiddenMessageIDs.remove(messageID);
    } else {
      changed = _translatingMessageIDs.remove(messageID);
    }
    if (changed) {
      notifyListeners();
    }
  }

  void clear() {
    if (_hiddenMessageIDs.isNotEmpty || _translatingMessageIDs.isNotEmpty) {
      _hiddenMessageIDs.clear();
      _translatingMessageIDs.clear();
      notifyListeners();
    }
  }
}
