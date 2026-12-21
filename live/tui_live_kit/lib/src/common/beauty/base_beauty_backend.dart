import 'dart:async';

import 'package:flutter/widgets.dart';

import 'base_beauty_preferences.dart';
import 'beauty_backend.dart';
import 'beauty_view.dart';

/// Built-in beauty backend using the SDK's base beauty engine.
class BaseBeautyBackend implements BeautyBackend {
  final _BaseBeautyStore _store = _BaseBeautyStore();

  @override
  Future<bool> activate() => _store.activate();

  @override
  void deactivate() => _store.deactivate();

  @override
  Widget buildPanel(BuildContext context) => Stack(
        children: <Widget>[
          Positioned(
            left: 20,
            right: 20,
            top: 68,
            height: 112,
            child: ValueListenableBuilder<BeautyViewState>(
              valueListenable: _store,
              builder: (BuildContext context, BeautyViewState state, Widget? child) => BeautyView(
                settings: state,
                onSetEnabled: _store.setEnabled,
                onSetSmoothLevel: _store.setSmooth,
                onSetWhitenessLevel: _store.setWhiteness,
                onSetRuddyLevel: _store.setRuddy,
              ),
            ),
          ),
        ],
      );

  @override
  void persist() {}

  @override
  void dispose() => _store.dispose();
}

class _BaseBeautyStore extends ValueNotifier<BeautyViewState> {
  _BaseBeautyStore() : super(const BeautyViewState());
  bool _active = false;
  int _generation = 0;
  String? _preferencesKey;
  BaseBeautyPreferences _settings = const BaseBeautyPreferences();

  Future<bool> activate() async {
    final int generation = ++_generation;
    final String? key = BaseBeautyPreferences.currentKey;
    final BaseBeautyPreferences settings = await BaseBeautyPreferences.load(key);
    if (generation != _generation || key != BaseBeautyPreferences.currentKey) {
      return false;
    }
    _preferencesKey = key;
    _settings = settings;
    _active = true;
    settings.apply();
    value = settings.viewState;
    return true;
  }

  void deactivate() {
    _active = false;
    ++_generation;
  }

  bool get _canEdit => _active && _preferencesKey == BaseBeautyPreferences.currentKey;

  void _update(BaseBeautyPreferences settings) {
    if (!_canEdit) return;
    _settings = settings;
    unawaited(settings.save(_preferencesKey));
    settings.apply();
    value = settings.viewState;
  }

  void setEnabled(bool enabled) {
    if (_settings.isEnabled != enabled) {
      _update(_settings.copyWith(isEnabled: enabled));
    }
  }

  void setSmooth(double level) {
    if (_settings.isEnabled && level.isFinite) {
      _update(_settings.copyWith(smoothLevel: level.clamp(0, 9)));
    }
  }

  void setWhiteness(double level) {
    if (_settings.isEnabled && level.isFinite) {
      _update(_settings.copyWith(whitenessLevel: level.clamp(0, 9)));
    }
  }

  void setRuddy(double level) {
    if (_settings.isEnabled && level.isFinite) {
      _update(_settings.copyWith(ruddyLevel: level.clamp(0, 9)));
    }
  }
}
