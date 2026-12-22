import 'package:flutter/cupertino.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

class LocaleProvider extends ChangeNotifier {
  String? _locale;

  LocaleProvider() {
    // Load cached locale value asynchronously
    _loadLocale();
  }

  void _loadLocale() {
    StorageUtil.get('locale').then((value) {
      if (value is String) {
        _locale = value;
      } else {
        _locale = "system";
      }

      notifyListeners();
    });
  }

  Locale? get locale {
    final localeValue = _locale ?? "system";
    switch (localeValue) {
      case 'ar':
        return const Locale('ar');
      case 'en':
        return const Locale('en');
      case 'ja':
        return const Locale('ja');
      case 'ko':
        return const Locale('ko');
      case 'zh':
        return const Locale('zh');
      case 'zh_Hant':
        return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
      default:
        return null;
    }
  }

  changeLanguage(String val) async {
    if (val == _locale) return;
    _locale = val;
    await StorageUtil.set('locale', val);
    notifyListeners();
  }
}
