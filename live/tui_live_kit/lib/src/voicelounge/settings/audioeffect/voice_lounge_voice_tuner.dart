library;

import 'dart:async';
import 'dart:convert';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_rtc_sdk/trtc_cloud.dart';

abstract class VoiceLoungeTrtcClient {
  Future<void> enableEarMonitoringEffect();
}

class _SdkVoiceLoungeTrtcClient implements VoiceLoungeTrtcClient {
  Future<TRTCCloud>? _cloud;
  Future<void> _queue = Future<void>.value();

  Future<TRTCCloud> _ensureCloud() => _cloud ??= TRTCCloud.sharedInstance();

  @override
  Future<void> enableEarMonitoringEffect() => _enqueue(() async {
        final TRTCCloud cloud = await _ensureCloud();
        cloud.callExperimentalAPI(jsonEncode(<String, Object>{
          'api': 'enableEarMonitoringEffect',
          'params': <String, Object>{'includeEffects': true},
        }));
      });

  Future<void> _enqueue(Future<void> Function() action) {
    final Future<void> next = _queue.then((_) async {
      try {
        await action();
      } catch (_) {}
    });
    _queue = next;
    return next;
  }
}

class VoiceLoungeVoiceTuner {
  static VoiceLoungeTrtcClient client = _SdkVoiceLoungeTrtcClient();

  static void setVoiceEarMonitorEnable(AudioEffectStore store, bool enable) {
    if (enable) {
      unawaited(client.enableEarMonitoringEffect());
    }
    store.setVoiceEarMonitorEnable(enable);
  }
}
