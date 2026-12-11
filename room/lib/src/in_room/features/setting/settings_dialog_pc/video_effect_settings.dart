import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/in_room/features/setting/video_settings/video_settings.dart';
import 'package:tencent_conference_uikit/src/in_room/features/video_effect/beauty_pc/beauty_pc.dart';

class VideoEffectSettings extends StatelessWidget {
  const VideoEffectSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [CameraSettingsPreview(), BeautyPC()],
    );
  }
}
