import 'package:flutter/foundation.dart';

/// Manages the display state of ASR (Automatic Speech Recognition) text bubbles.
///
/// Core features:
/// - Hidden set mode: Uses an in-memory Set<String> to store message IDs that are hidden in this session
/// - Shown by default: When asrText has value, the ASR text bubble is shown by default
/// - Session-only: Hidden state only affects current session, lost when exiting message list
/// - Re-entering chat: If asrText has value, it will be shown again
class AsrDisplayManager extends ChangeNotifier {
  final Set<String> _hiddenMessageIDs = {};

  final Set<String> _convertingMessageIDs = {};

  bool isHidden(String messageID) {
    return _hiddenMessageIDs.contains(messageID);
  }

  bool isConverting(String messageID) {
    return _convertingMessageIDs.contains(messageID);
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

  void setConverting(String messageID, bool converting) {
    bool changed = false;
    if (converting) {
      changed = _convertingMessageIDs.add(messageID);
      _hiddenMessageIDs.remove(messageID);
    } else {
      changed = _convertingMessageIDs.remove(messageID);
    }
    if (changed) {
      notifyListeners();
    }
  }

  void clear() {
    if (_hiddenMessageIDs.isNotEmpty || _convertingMessageIDs.isNotEmpty) {
      _hiddenMessageIDs.clear();
      _convertingMessageIDs.clear();
      notifyListeners();
    }
  }
}
