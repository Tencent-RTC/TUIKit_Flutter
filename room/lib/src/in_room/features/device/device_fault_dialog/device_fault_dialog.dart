import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';

enum DeviceFaultTarget { microphone, camera }

enum _Fault { startFailed, occupied, noDevice, noPermission }

enum _FaultAction { retry, notNow, gotIt }

abstract final class DeviceFault {
  static BuildContext pageContextOf(BuildContext context) =>
      _pageOf(context).context;

  static BuildContext? maybePageContextOf(BuildContext context) =>
      _maybePageOf(context)?.context;

  static DeviceFaultPage? _maybePageOf(BuildContext context) {
    DeviceFaultPage? page;
    bool find(Element element) {
      if (element is StatefulElement && element.state is DeviceFaultPage) {
        page = element.state as DeviceFaultPage;
        return false;
      }
      return true;
    }

    if (context is! Element || find(context)) {
      context.visitAncestorElements(find);
    }
    return page;
  }

  static DeviceFaultPage _pageOf(BuildContext context) {
    final page = _maybePageOf(context);
    if (page == null) {
      throw FlutterError('DeviceFault requires a page with DeviceFaultPage.');
    }
    return page;
  }

  static void handleOpenFailure(
    BuildContext context,
    CompletionHandler result, {
    required Future<void> Function() retry,
  }) {
    if (!context.mounted) {
      return;
    }
    final fault = _faultOfCode(result.errorCode);
    if (fault == null) {
      RoomError.showToast(context, result);
      return;
    }
    _pageOf(context)._showDeviceFault(context, fault.$1, fault.$2, retry);
  }

  static void handleDeviceError(
    BuildContext context,
    DeviceFaultTarget target,
    DeviceError error, {
    required Future<void> Function() retry,
  }) {
    if (!context.mounted || error == DeviceError.noError) {
      return;
    }
    _pageOf(
      context,
    )._showDeviceFault(context, target, _faultOfError(error)!, retry);
  }

  static bool showNoDeviceIfMissing(
    BuildContext context,
    DeviceFaultTarget target,
  ) {
    if (!context.mounted || !_isMissing(target)) {
      return false;
    }
    _pageOf(
      context,
    )._showDeviceFault(context, target, _Fault.noDevice, () async {});
    return true;
  }

  static (DeviceFaultTarget, _Fault)? _faultOfCode(int errorCode) {
    const camera = DeviceFaultTarget.camera;
    const microphone = DeviceFaultTarget.microphone;
    return switch (errorCode) {
      RoomErrorCode.cameraStartFailed ||
      RoomErrorCode.cameraSetParamFailed => (camera, _Fault.startFailed),
      RoomErrorCode.cameraOccupied => (camera, _Fault.occupied),
      RoomErrorCode.cameraNotAuthorized => (camera, _Fault.noPermission),
      RoomErrorCode.microphoneStartFailed ||
      RoomErrorCode.microphoneStopFailed => (microphone, _Fault.startFailed),
      RoomErrorCode.microphoneOccupied => (microphone, _Fault.occupied),
      RoomErrorCode.microphoneNotAuthorized => (
        microphone,
        _Fault.noPermission,
      ),
      _ => null,
    };
  }

  static _Fault? _faultOfError(DeviceError error) => switch (error) {
    DeviceError.noError => null,
    DeviceError.unknownError ||
    DeviceError.notSupportCapture => _Fault.startFailed,
    DeviceError.occupiedError => _Fault.occupied,
    DeviceError.noSystemPermission => _Fault.noPermission,
    DeviceError.noDeviceDetected => _Fault.noDevice,
  };

  static bool _isMissing(DeviceFaultTarget target) {
    final isMobilePlatform =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (target == DeviceFaultTarget.microphone && isMobilePlatform) {
      return false;
    }
    final state = DeviceStore.shared.state;
    return (target == DeviceFaultTarget.camera
            ? state.cameraList.value
            : state.microphoneList.value)
        .isEmpty;
  }
}

mixin DeviceFaultPage<T extends StatefulWidget> on State<T> {
  final _startFailures = <DeviceFaultTarget, int>{};
  final _permissionToasts = <DeviceFaultTarget, RoomKitToastHandle>{};
  Listenable? _recovery;
  ({
    DeviceFaultTarget target,
    _Fault fault,
    int startFailures,
    Future<void> Function() retry,
  })?
  _shown;

  void _showDeviceFault(
    BuildContext context,
    DeviceFaultTarget target,
    _Fault fault,
    Future<void> Function() retry,
  ) {
    if (fault != _Fault.noPermission && DeviceFault._isMissing(target)) {
      fault = _Fault.noDevice;
    }
    if (_shown?.target == target && _shown?.fault == fault) {
      return;
    }
    if (_recovery == null) {
      final state = DeviceStore.shared.state;
      _recovery = Listenable.merge([
        state.cameraLastError,
        state.microphoneLastError,
        state.cameraList,
        state.microphoneList,
      ])..addListener(_onRecovery);
    }
    if (fault == _Fault.noPermission) {
      if (_permissionToasts[target]?.isActive ?? false) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      _permissionToasts[target] = RoomKitToast.show(
        context,
        message: l10n.deviceFaultDesktopSystemBody(
          target == DeviceFaultTarget.camera
              ? l10n.deviceFaultNameCam
              : l10n.deviceFaultNameMic,
        ),
        type: RoomKitToastType.error,
      );
      return;
    }
    if (fault == _Fault.startFailed) {
      _startFailures[target] = (_startFailures[target] ?? 0) + 1;
    }
    setState(() {
      _shown = (
        target: target,
        fault: fault,
        startFailures: _startFailures[target] ?? 0,
        retry: retry,
      );
    });
  }

  void _onRecovery() {
    final state = DeviceStore.shared.state;
    for (final target in DeviceFaultTarget.values) {
      final isCamera = target == DeviceFaultTarget.camera;
      final error = isCamera
          ? state.cameraLastError.value
          : state.microphoneLastError.value;
      final status = isCamera
          ? state.cameraStatus.value
          : state.microphoneStatus.value;
      if (error == DeviceError.noError) {
        _permissionToasts.remove(target)?.close();
        if (status == DeviceStatus.on) {
          _startFailures.remove(target);
        }
      }
      final shown = _shown;
      if (shown != null &&
          shown.target == target &&
          (shown.fault == _Fault.noDevice
              ? !DeviceFault._isMissing(target)
              : error == DeviceError.noError)) {
        _dismiss();
      }
    }
  }

  void _dismiss() => setState(() => _shown = null);

  @override
  void dispose() {
    _recovery?.removeListener(_onRecovery);
    for (final toast in _permissionToasts.values) {
      toast.close();
    }
    super.dispose();
  }

  Widget get deviceFaultOverlay {
    final shown = _shown;
    if (shown == null) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: DeviceFaultDialog(
        key: ValueKey(shown),
        target: shown.target,
        error: switch (shown.fault) {
          _Fault.startFailed => DeviceError.unknownError,
          _Fault.occupied => DeviceError.occupiedError,
          _Fault.noDevice => DeviceError.noDeviceDetected,
          _Fault.noPermission => DeviceError.noSystemPermission,
        },
        startFailures: shown.startFailures,
        onDismiss: _dismiss,
        onRetry: () {
          _dismiss();
          unawaited(shown.retry());
        },
      ),
    );
  }
}

class DeviceFaultDialog extends StatefulWidget {
  const DeviceFaultDialog({
    super.key,
    required this.target,
    required this.error,
    required this.onDismiss,
    required this.onRetry,
    this.startFailures = 1,
  }) : assert(
         error != DeviceError.noError &&
             error != DeviceError.noSystemPermission,
       );

  final DeviceFaultTarget target;
  final DeviceError error;
  final int startFailures;
  final VoidCallback onDismiss;
  final VoidCallback onRetry;

  _Fault get _fault => DeviceFault._faultOfError(error)!;

  @override
  State<DeviceFaultDialog> createState() => _DeviceFaultDialogState();
}

class _DeviceFaultDialogState extends State<DeviceFaultDialog> {
  final FocusScopeNode _focusScope = FocusScopeNode(
    debugLabel: 'DeviceFaultDialog',
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusScope.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusScope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: const Cubic(0.16, 1, 0.3, 1),
      child: _FaultCard(
        target: widget.target,
        fault: widget._fault,
        startFailures: widget.startFailures,
        onAction: (action) => action == _FaultAction.retry
            ? widget.onRetry()
            : widget.onDismiss(),
      ),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
    );

    final surface = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.ease,
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onDismiss,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: const ColoredBox(
                  color: Color.fromRGBO(0, 0, 0, 0.55),
                  child: SizedBox.expand(),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: card),
          ),
        ],
      ),
    );

    return BlockSemantics(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                widget.onDismiss();
                return null;
              },
            ),
          },
          child: FocusScope(node: _focusScope, child: surface),
        ),
      ),
    );
  }
}

class _FaultCard extends StatelessWidget {
  const _FaultCard({
    required this.target,
    required this.fault,
    required this.startFailures,
    required this.onAction,
  });

  final DeviceFaultTarget target;
  final _Fault fault;
  final int startFailures;
  final ValueChanged<_FaultAction> onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final device = target == DeviceFaultTarget.camera
        ? l10n.deviceFaultNameCam
        : l10n.deviceFaultNameMic;

    final (title, body, actions) = switch (fault) {
      _Fault.startFailed || _Fault.noPermission => (
        l10n.deviceFaultStartFailedTitle(device),
        startFailures >= 2
            ? l10n.deviceFaultDesktopFailRestartBody
            : l10n.deviceFaultMobileFailBody,
        const [_FaultAction.retry, _FaultAction.notNow],
      ),
      _Fault.occupied => (
        l10n.deviceFaultOccupiedTitle(device),
        l10n.deviceFaultDesktopBusyBody(device),
        const [_FaultAction.retry, _FaultAction.notNow],
      ),
      _Fault.noDevice => (
        l10n.deviceFaultNoDeviceTitle(device),
        l10n.deviceFaultDesktopNoDeviceBody(device),
        const [_FaultAction.gotIt],
      ),
    };

    final icon = switch (fault) {
      _Fault.noDevice =>
        target == DeviceFaultTarget.camera
            ? RoomKitIconName.cam
            : RoomKitIconName.mic,
      _ => RoomKitIconName.toastWarning,
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
        decoration: BoxDecoration(
          color: colors.backgroundSurface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: tokens.elevation.large,
        ),
        child: Semantics(
          label: title,
          container: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _FaultIcon(icon: icon)),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.17,
                  color: colors.foregroundPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: colors.foregroundSecondary,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (var i = 0; i < actions.length; i++)
                    _FaultActionButton(
                      label: switch (actions[i]) {
                        _FaultAction.retry => l10n.deviceFaultRetry,
                        _FaultAction.notNow => l10n.deviceFaultNotNow,
                        _FaultAction.gotIt => l10n.deviceFaultGotIt,
                      },
                      isPrimary: i == 0,
                      onPressed: () => onAction(actions[i]),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaultIcon extends StatelessWidget {
  const _FaultIcon({required this.icon});

  final RoomKitIconName icon;

  @override
  Widget build(BuildContext context) {
    final danger = RoomKitTheme.of(context).colors.danger;
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.12),
        border: Border.all(color: danger.withValues(alpha: 0.28)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: RoomKitIcon(name: icon, size: 22, color: danger),
    );
  }
}

class _FaultActionButton extends StatelessWidget {
  const _FaultActionButton({
    required this.label,
    required this.isPrimary,
    required this.onPressed,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final foreground = isPrimary
        ? colors.foregroundOnAccent
        : colors.foregroundPrimary;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, isHovered, isPressed) => AnimatedScale(
        scale: isPressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.ease,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.ease,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isPrimary
                ? (isHovered ? colors.accentHover : colors.accent)
                : isHovered
                ? Color.alphaBlend(
                    colors.foregroundPrimary.withValues(alpha: 0.06),
                    colors.backgroundSurfaceSecondary,
                  )
                : colors.backgroundSurfaceSecondary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: foreground,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
