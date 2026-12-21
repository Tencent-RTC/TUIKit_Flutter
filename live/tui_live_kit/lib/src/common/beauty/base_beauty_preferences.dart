import 'package:atomic_x_core/atomicxcore.dart';

import 'advance_beauty_preferences.dart';
import 'beauty_preference_store.dart';
import 'beauty_view.dart';

/// Base beauty preferences, keyed by app/account and persisted on disk.
class BaseBeautyPreferences {
  static const String _namespace = 'beauty.v1';

  const BaseBeautyPreferences({
    this.isEnabled = true,
    this.smoothLevel = 0,
    this.whitenessLevel = 0,
    this.ruddyLevel = 0,
  });

  final bool isEnabled;
  final double smoothLevel;
  final double whitenessLevel;
  final double ruddyLevel;

  static String? get currentKey => BeautyPreferenceStore.accountKey(_namespace);

  static double _validated(Object? value) {
    if (value is! num || !value.isFinite) return 0;
    return value.toDouble().clamp(0, 9);
  }

  static Future<BaseBeautyPreferences> load(String? key) async {
    final Map<String, dynamic>? data = await BeautyPreferenceStore.read(_namespace, key);
    if (data == null) return const BaseBeautyPreferences();
    return BaseBeautyPreferences(
      isEnabled: data['isEnabled'] is bool ? data['isEnabled'] as bool : true,
      smoothLevel: _validated(data['smoothLevel']),
      whitenessLevel: _validated(data['whitenessLevel']),
      ruddyLevel: _validated(data['ruddyLevel']),
    );
  }

  Future<void> save(String? key) => BeautyPreferenceStore.write(_namespace, key, <String, dynamic>{
        'isEnabled': isEnabled,
        'smoothLevel': smoothLevel,
        'whitenessLevel': whitenessLevel,
        'ruddyLevel': ruddyLevel,
      });

  static Future<void> restore({bool Function()? canApply}) async {
    final bool advanced = await AdvanceBeautyPreferences.isServiceAvailable();
    if (advanced) {
      await AdvanceBeautyPreferences.restore(canApply: canApply);
      return;
    }
    final String? key = currentKey;
    final BaseBeautyPreferences settings = await load(key);
    if (key == BaseBeautyPreferences.currentKey && (canApply?.call() ?? true)) {
      settings.apply();
    }
  }

  void apply() {
    final BaseBeautyStore store = BaseBeautyStore.shared;
    store.setSmoothLevel(isEnabled ? smoothLevel : 0);
    store.setWhitenessLevel(isEnabled ? whitenessLevel : 0);
    store.setRuddyLevel(isEnabled ? ruddyLevel : 0);
  }

  BeautyViewState get viewState => BeautyViewState(
        isBeautyEnabled: isEnabled,
        smoothLevel: smoothLevel,
        whitenessLevel: whitenessLevel,
        ruddyLevel: ruddyLevel,
      );

  BaseBeautyPreferences copyWith({
    bool? isEnabled,
    double? smoothLevel,
    double? whitenessLevel,
    double? ruddyLevel,
  }) =>
      BaseBeautyPreferences(
        isEnabled: isEnabled ?? this.isEnabled,
        smoothLevel: smoothLevel ?? this.smoothLevel,
        whitenessLevel: whitenessLevel ?? this.whitenessLevel,
        ruddyLevel: ruddyLevel ?? this.ruddyLevel,
      );
}

/// Backward-compatible alias for callers that use the original name.
typedef BeautyPreferences = BaseBeautyPreferences;
