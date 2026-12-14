import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_effect_player/ftceffect_player.dart';
import '../../debug/generate_test_user_sig.dart';

/// Uses FTCMediaXBase for MP4 gift authorization. Missing configuration skips authorization;
/// the SDK's basic beauty remains available. Completion means submission, not authorization success.
class AppEffectLicense {
  static Future<void>? _pending;
  static Future<void> initialize() =>
      _pending ??= _submit().whenComplete(() => _pending = null);
  static Future<void> _submit() async {
    const url = GenerateTestUserSig.effectLicenseUrl;
    const key = GenerateTestUserSig.effectLicenseKey;
    if (url.isEmpty || key.isEmpty) return;
    try {
      await FTCMediaXBase.instance.setLicense(
        url,
        key,
        (code, message) => debugPrint('[AppUIKit] effect license result=$code'),
      );
    } catch (error) {
      debugPrint(
        '[AppUIKit] effect license submission failed: ${error is PlatformException ? error.code : error.runtimeType}',
      );
    }
  }
}
