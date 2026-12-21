import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tencent_live_uikit/tencent_live_uikit.dart';
import '../common/app_strings.dart';
import 'broadcast_type_bar_view.dart';

class AppPusherView extends StatefulWidget {
  const AppPusherView({super.key, required this.liveID});
  final String liveID;

  @override
  State<AppPusherView> createState() => _AppPusherViewState();
}

class _AppPusherViewState extends State<AppPusherView> {
  BroadcastType _type = BroadcastType.video;
  String _voiceLiveID = '';
  bool _voiceCreate = true;

  void _select(BroadcastType type) {
    if (type == _type) return;
    if (type == BroadcastType.video) {
      setState(() => _type = BroadcastType.video);
      return;
    }
    if (type == BroadcastType.voice) {
      final userID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
      if (userID.isEmpty) return;
      setState(() {
        _type = BroadcastType.voice;
        _voiceLiveID = 'voice_$userID';
        _voiceCreate = true;
      });
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '${AppStrings.of(context, type.name)} · ${AppStrings.of(context, 'unavailable')}'),
      ),
    );
  }

  Widget _buildVideo() => PusherView(
        key: const ValueKey('video'),
        liveID: widget.liveID,
        onExit: () => Navigator.of(context).pop(),
        prepareAccessory: BroadcastTypeBarView(
            selected: BroadcastType.video, onSelect: _select),
      );

  Widget _buildVoice() => VoiceLoungeView(
        key: ValueKey('voice_$_voiceLiveID'),
        liveID: _voiceLiveID,
        role: _voiceCreate ? VoiceLoungeRole.host : VoiceLoungeRole.audience,
        prepareAccessoryView: BroadcastTypeBarView(
            selected: BroadcastType.voice, onSelect: _select),
        onClose: () => Navigator.of(context).pop(),
        onSwitchLive: (String nextLiveID) {
          setState(() {
            _voiceLiveID = nextLiveID;
            _voiceCreate = false;
          });
        },
        onError: (String message) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
                content: Text(message), duration: const Duration(seconds: 2)),
          );
        },
      );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _type == BroadcastType.voice
            ? SystemUiOverlayStyle.light
                .copyWith(statusBarColor: Colors.transparent)
            : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: _type == BroadcastType.voice ? _buildVoice() : _buildVideo(),
        ),
      );
}
