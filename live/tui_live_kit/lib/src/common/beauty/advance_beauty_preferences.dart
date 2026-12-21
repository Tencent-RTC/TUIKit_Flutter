import 'advance_beauty_plugin.dart';
import 'beauty_preference_store.dart';

/// Advanced beauty preferences, isolated from the base cache by namespace.
///
/// Stores a raw plugin parameter snapshot (a JSON array of maps) rather than
/// interpreting it, so the live kit stays decoupled from TencentEffect types.
class AdvanceBeautyPreferences {
  static const String _namespace = 'beauty_advanced.v1';
  static const String _paramsKey = 'params';

  const AdvanceBeautyPreferences({this.params = const <Map<String, dynamic>>[]});

  final List<Map<String, dynamic>> params;

  static String? get currentKey => BeautyPreferenceStore.accountKey(_namespace);

  static Future<bool> isServiceAvailable() => AdvanceBeautyPlugin.isAvailable();

  static List<Map<String, dynamic>> _validated(Object? value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> result = <Map<String, dynamic>>[];
    for (final Object? item in value) {
      if (item is Map) {
        result.add(Map<String, dynamic>.from(item));
      }
    }
    return result;
  }

  static Future<AdvanceBeautyPreferences> load(String? key) async {
    final Map<String, dynamic>? data = await BeautyPreferenceStore.read(_namespace, key);
    if (data == null) return const AdvanceBeautyPreferences();
    return AdvanceBeautyPreferences(params: _validated(data[_paramsKey]));
  }

  Future<void> save(String? key) => BeautyPreferenceStore.write(_namespace, key, <String, dynamic>{
        _paramsKey: params,
      });

  static Future<void> restore({bool Function()? canApply}) async {
    final String? key = currentKey;
    final AdvanceBeautyPreferences settings = await load(key);
    if (key == AdvanceBeautyPreferences.currentKey && (canApply?.call() ?? true)) {
      AdvanceBeautyPlugin.setBeautyParams(settings.params);
    }
  }
}
