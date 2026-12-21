import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

import 'advance_beauty_plugin.dart';
import 'advance_beauty_preferences.dart';
import 'beauty_backend.dart';

/// Backend backed by the dynamically registered advanced beauty plugin.
class AdvanceBeautyBackend implements BeautyBackend {
  Widget? _panel;
  String? _preferencesKey;
  AdvanceBeautyPreferences _settings = const AdvanceBeautyPreferences();
  bool _snapshotSupported = false;
  bool _active = false;
  int _generation = 0;

  @override
  Future<bool> activate() async {
    final int generation = ++_generation;
    final String? key = AdvanceBeautyPreferences.currentKey;
    final AdvanceBeautyPreferences settings = await AdvanceBeautyPreferences.load(key);
    if (generation != _generation || key != AdvanceBeautyPreferences.currentKey) {
      return false;
    }

    _preferencesKey = key;
    _settings = settings;
    _snapshotSupported = AdvanceBeautyPlugin.getBeautyParams() != null;
    AdvanceBeautyPlugin.setBeautyParams(settings.params);
    AdvanceBeautyPlugin.enableBeauty(true);

    final Widget? panel = AdvanceBeautyPlugin.getPanel(backgroundColor: Colors.transparent);
    if (panel == null) {
      AdvanceBeautyPlugin.enableBeauty(false);
      return false;
    }

    _panel = panel;
    _active = true;
    return true;
  }

  @override
  void deactivate() {
    _active = false;
    ++_generation;
  }

  @override
  Widget buildPanel(BuildContext context) => _panel ?? const SizedBox.shrink();

  @override
  void persist() {
    if (!_active || !_snapshotSupported) return;
    final List<Map<String, dynamic>>? params = AdvanceBeautyPlugin.getBeautyParams();
    if (params == null) return;
    _settings = AdvanceBeautyPreferences(params: params);
    unawaited(_settings.save(_preferencesKey));
  }

  @override
  void dispose() {
    _active = false;
    ++_generation;
    _panel = null;
  }
}
