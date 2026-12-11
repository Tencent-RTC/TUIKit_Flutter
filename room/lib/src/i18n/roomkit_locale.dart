library;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

enum RoomKitLanguage {
  zh,
  en;

  Locale get locale => Locale(name);
}

abstract final class RoomKitLocale {
  static final ValueNotifier<RoomKitLanguage> _language = ValueNotifier(
    _systemLanguage(),
  );

  static RoomKitLanguage get language => _language.value;

  static ValueListenable<RoomKitLanguage> get listenable => _language;

  static void update(RoomKitLanguage language) {
    _language.value = language;
  }

  @visibleForTesting
  static void reset() {
    _language.value = _systemLanguage();
  }

  static RoomKitLanguage _systemLanguage() {
    final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return code == 'zh' ? RoomKitLanguage.zh : RoomKitLanguage.en;
  }
}
