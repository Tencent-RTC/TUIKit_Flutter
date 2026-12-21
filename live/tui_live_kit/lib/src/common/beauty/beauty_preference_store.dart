import 'dart:convert';
import 'dart:io';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Internal disk helper shared by both beauty preference tiers.
///
/// Each tier supplies its own namespace so the caches never share a file.
class BeautyPreferenceStore {
  static Future<void> pendingWrite = Future.value();

  static String? accountKey(String namespace) {
    final LoginStore login = LoginStore.shared;
    final String? userID = login.loginState.loginUserInfo?.userID;
    if (userID == null || userID.isEmpty) return null;
    return 'TUILiveKit.$namespace.${login.sdkAppID}.$userID';
  }

  static Future<File> resolveFile(String namespace, String key) async {
    final Directory support = await getApplicationSupportDirectory();
    final String name = sha256.convert(utf8.encode(key)).toString();
    return File('${support.path}/TUILiveKit/$namespace/$name.json');
  }

  static Future<Map<String, dynamic>?> read(String namespace, String? key) async {
    if (key == null) return null;
    await pendingWrite;
    try {
      final File target = await resolveFile(namespace, key);
      if (!await target.exists()) return null;
      final Object? decoded = jsonDecode(await target.readAsString());
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (error) {
      debugPrint('TUILiveKit beauty preferences could not be read: $error');
      return null;
    }
  }

  static Future<void> write(String namespace, String? key, Map<String, dynamic> data) async {
    if (key == null) return;
    final String encoded = jsonEncode(data);
    pendingWrite = pendingWrite.then((_) async {
      try {
        final File target = await resolveFile(namespace, key);
        await target.parent.create(recursive: true);
        final File temporary = File('${target.path}.tmp');
        await temporary.writeAsString(encoded, flush: true);
        await temporary.rename(target.path);
      } catch (error) {
        debugPrint('TUILiveKit beauty preferences could not be saved: $error');
      }
    });
  }
}
