import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_pc/share_data_entry_snapshot.dart';

enum ShareState { idle, sharing, paused }

class ShareController extends ChangeNotifier {
  ShareController._() {
    final screenStatus = ScreenShareStore.shared.state.screenStatus;
    _state = _toShareState(screenStatus.value);
    screenStatus.addListener(_syncState);
  }

  static final ShareController instance = ShareController._();

  ShareState _state = ShareState.idle;
  ShareDataEntrySnapshot? _currentSource;

  ShareState get state => _state;
  ShareDataEntrySnapshot? get currentSource => _currentSource;
  bool get isSharing => _state != ShareState.idle;

  Future<void> start({required ShareDataEntrySnapshot source}) async {
    if (_state != ShareState.idle) {
      debugPrint('[ShareController] start ignored, state=$_state');
      return;
    }

    _beginShare(source);

    _currentSource = source;
    _state = ShareState.sharing;
    notifyListeners();
  }

  Future<void> stop() async {
    if (_state == ShareState.idle) return;

    ScreenShareStore.shared.stopScreenShare();

    _state = ShareState.idle;
    _currentSource = null;
    notifyListeners();
  }

  void _beginShare(ShareDataEntrySnapshot source) {
    ScreenShareStore.shared.startScreenShare(
      sourceId: source.sourceId,
      property: const ShareConfig(enableCaptureMouse: true),
    );
  }

  void _syncState() {
    final status = ScreenShareStore.shared.state.screenStatus.value;
    final nextState = _toShareState(status);
    if (_state == nextState) return;

    _state = nextState;
    if (nextState == ShareState.idle) {
      _currentSource = null;
    }
    notifyListeners();
  }

  ShareState _toShareState(DeviceStatus status) {
    return switch (status) {
      DeviceStatus.off => ShareState.idle,
      DeviceStatus.on => ShareState.sharing,
      DeviceStatus.paused => ShareState.paused,
    };
  }
}
