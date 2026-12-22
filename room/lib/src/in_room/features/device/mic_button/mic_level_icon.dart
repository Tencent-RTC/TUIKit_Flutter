import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';

class MicLevelIcon extends StatelessWidget {
  const MicLevelIcon({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final size = this.size ?? IconTheme.of(context).size!;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned(
            left: size * 0.34375,
            top: size * 0.125,
            width: size * 0.3125,
            height: size * 0.53125,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tokens.radii.pill),
              child: ValueListenableBuilder<int>(
                valueListenable: DeviceStore.shared.state.microphoneInputLevel,
                builder: (context, level, _) => AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.linear,
                  alignment: Alignment.bottomCenter,
                  widthFactor: 1,
                  heightFactor: level.clamp(0, 100) / 100,
                  child: ColoredBox(color: tokens.colors.success),
                ),
              ),
            ),
          ),
          RoomKitIcon(name: RoomKitIconName.mic, size: size),
        ],
      ),
    );
  }
}
