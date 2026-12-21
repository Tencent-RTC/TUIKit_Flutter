import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'advance_beauty_backend.dart';
import 'advance_beauty_plugin.dart';
import 'base_beauty_backend.dart';
import 'beauty_backend.dart';
import '../live_kit_resources.dart';
import '../theme/bottom_sheet_view.dart';
import '../theme/bottom_sheet_background_view.dart';
import '../theme/live_toast_view.dart';

export 'base_beauty_preferences.dart' show BaseBeautyPreferences, BeautyPreferences;

/// Facade for the beauty panel.
///
/// Selects the advanced plugin backend when the plugin is registered, and
/// otherwise falls back to the built-in base backend. The public API is
/// identical for both tiers.
class BeautyPanelController with WidgetsBindingObserver {
  final ValueNotifier<bool> _presentation = ValueNotifier<bool>(false);
  ValueListenable<bool> get presentation => _presentation;
  bool get isShowing => _presentation.value;

  OverlayEntry? _entry;
  BeautyBackend? _backend;
  int _generation = 0;
  bool _isOpening = false;
  bool _disposed = false;

  Future<void> show(BuildContext context, {bool usePusherTheme = false}) async {
    if (isShowing || _isOpening || _disposed) return;
    _isOpening = true;
    _presentation.value = true;
    final int generation = ++_generation;
    WidgetsBinding.instance.addObserver(this);

    final bool advanced = await AdvanceBeautyPlugin.isAvailable();
    if (_disposed || generation != _generation || !context.mounted) {
      if (generation == _generation) dismiss();
      return;
    }

    final BeautyBackend backend = advanced ? AdvanceBeautyBackend() : BaseBeautyBackend();
    final bool active = await backend.activate();
    if (!active || _disposed || generation != _generation || !context.mounted) {
      backend.dispose();
      if (generation == _generation) dismiss();
      return;
    }
    _isOpening = false;
    _backend = backend;

    _entry = OverlayEntry(
      builder: (_) {
        final BottomSheetView sheet = BottomSheetView(
          sheetHeight: advanced ? 280 : 220,
          dimsBackground: false,
          sheetTitle: LiveKitResources.localizedString('tuilivekit.pusher.beauty'),
          onWillDismiss: _deactivateBackend,
          onDismiss: dismiss,
          child: backend.buildPanel(context),
        );
        return usePusherTheme ? BottomSheetTheme(child: sheet) : sheet;
      },
    );
    LiveToastView.insertBelowToast(Overlay.of(context), _entry!);
  }

  void _deactivateBackend() => _backend?.deactivate();

  void dismiss() {
    ++_generation;
    _isOpening = false;
    _deactivateBackend();
    _backend?.persist();
    WidgetsBinding.instance.removeObserver(this);
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _backend = null;
    _presentation.value = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      dismiss();
    }
  }

  void dispose() async {
    final bool advanced = await AdvanceBeautyPlugin.isAvailable();
    if (advanced) AdvanceBeautyPlugin.enableBeauty(false);
    _disposed = true;
    dismiss();
    _presentation.dispose();
  }
}
