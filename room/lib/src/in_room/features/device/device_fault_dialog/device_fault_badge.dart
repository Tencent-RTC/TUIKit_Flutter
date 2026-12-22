import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/in_room/features/device/device_fault_dialog/device_fault_dialog.dart';

class DeviceFaultBadge extends StatelessWidget {
  const DeviceFaultBadge({
    super.key,
    required this.target,
    required this.child,
  });

  final DeviceFaultTarget target;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final state = DeviceStore.shared.state;
    final isCamera = target == DeviceFaultTarget.camera;
    final lastError = isCamera
        ? state.cameraLastError
        : state.microphoneLastError;
    final devices = isCamera ? state.cameraList : state.microphoneList;
    final hasDeviceList =
        isCamera ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS);
    return ListenableBuilder(
      listenable: Listenable.merge([lastError, if (hasDeviceList) devices]),
      builder: (context, child) {
        if (lastError.value == DeviceError.noError &&
            (!hasDeviceList || devices.value.isNotEmpty)) {
          return child!;
        }
        return Stack(
          clipBehavior: Clip.none,
          children: [
            child!,
            const Positioned(top: -6, right: -8, child: _NoticeDot()),
          ],
        );
      },
      child: child,
    );
  }
}

class _NoticeDot extends StatelessWidget {
  const _NoticeDot();

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    return IgnorePointer(
      child: Container(
        width: 14,
        height: 14,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.warning,
          shape: BoxShape.circle,
          border: Border.all(color: colors.backgroundSurface, width: 1.5),
        ),
        child: const Text(
          '!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            height: 11 / 9,
            color: Color(0xFF000000),
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
