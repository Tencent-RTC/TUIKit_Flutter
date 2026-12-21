import 'package:flutter/widgets.dart';
import 'package:tencent_cloud_uikit_core/tencent_cloud_uikit_core.dart';

/// Thin bridge to the optional advanced beauty plugin.
///
/// The plugin registers itself as a TUICore service. This component never
/// imports the plugin package directly, so it stays fully dynamic: when the
/// service is missing, [isAvailable] returns false and the base backend is
/// used instead.
class AdvanceBeautyPlugin {
  const AdvanceBeautyPlugin._();

  static const String serviceName = 'TEBeautyService';

  static const String methodEnableBeauty = 'enableBeauty';
  static const String methodGetBeautyPanel = 'getBeautyPanel';
  static const String methodReset = 'reset';

  /// Optional parameter-snapshot protocol. A plugin that does not implement
  /// these methods leaves [paramKeyParams] untouched, which makes the bridge
  /// degrade to [null] instead of throwing.
  static const String methodGetBeautyParams = 'getBeautyParams';
  static const String methodSetBeautyParams = 'setBeautyParams';

  static const String paramKeyEnable = 'enable';
  static const String paramKeyParams = 'params';
  static const String paramKeyPanel = 'beautyPanel';
  static const String paramKeyBackgroundColor = 'backgroundColor';
  static const String paramKeyRevertWithDialog = 'revertWithDialog';

  static Future<bool> isAvailable() => TUICore.instance.getService(serviceName);

  static void enableBeauty(bool enabled) {
    TUICore.instance.callService(serviceName, methodEnableBeauty, <String, dynamic>{
      paramKeyEnable: enabled,
    });
  }

  static Widget? getPanel({Color? backgroundColor}) {
    final Map<String, dynamic> param = <String, dynamic>{
      if (backgroundColor != null) paramKeyBackgroundColor: backgroundColor.toARGB32(),
    };
    TUICore.instance.callService(serviceName, methodGetBeautyPanel, param);
    final Object? panel = param[paramKeyPanel];
    return panel is Widget ? panel : null;
  }

  static void setBeautyParams(List<Map<String, dynamic>> params) {
    TUICore.instance.callService(serviceName, methodSetBeautyParams, <String, dynamic>{
      paramKeyParams: params,
    });
  }

  /// Returns null when the plugin does not implement the snapshot protocol,
  /// which lets callers skip persistence instead of storing an empty list.
  static List<Map<String, dynamic>>? getBeautyParams() {
    final Map<String, dynamic> param = <String, dynamic>{};
    TUICore.instance.callService(serviceName, methodGetBeautyParams, param);
    if (!param.containsKey(paramKeyParams)) return null;
    return _validateParams(param[paramKeyParams]);
  }

  static void reset() {
    TUICore.instance.callService(serviceName, methodReset, <String, dynamic>{});
  }

  static List<Map<String, dynamic>> _validateParams(Object? value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> result = <Map<String, dynamic>>[];
    for (final Object? item in value) {
      if (item is Map<String, dynamic>) result.add(item);
    }
    return result;
  }
}
