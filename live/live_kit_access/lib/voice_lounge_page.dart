library;

import 'package:flutter/material.dart';
import 'package:tencent_live_uikit/tencent_live_uikit.dart';

class VoiceLoungePage extends StatelessWidget {
  const VoiceLoungePage({
    super.key,
    required this.liveID,
    required this.isCreate,
  });

  static const String liveIDPrefix = 'voice_';

  final String liveID;
  final bool isCreate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: VoiceLoungeView(
          mode: isCreate
              ? VoiceLoungeMode.create(liveID)
              : VoiceLoungeMode.join(liveID),
          onClose: () {
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
          onSwitchLive: (String nextLiveID) {
            if (!context.mounted) {
              return;
            }
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (BuildContext context) =>
                    VoiceLoungePage(liveID: nextLiveID, isCreate: false),
              ),
            );
          },
          onError: (String message) {
            final ScaffoldMessengerState? messenger = context.mounted
                ? ScaffoldMessenger.maybeOf(context)
                : null;
            messenger?.showSnackBar(
              SnackBar(
                content: Text(message),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
      ),
    );
  }
}
