import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/radius.dart';
import '../theme/theme_state.dart';

enum ToastType {
  loading,
  info,
  success,
  warning,
  error,
  help,
}

class ToastTypeHelper {
  static String getIconName(ToastType type) {
    switch (type) {
      case ToastType.loading:
        return 'chat_assets/base_component/loading-blue.png';
      case ToastType.info:
        return 'chat_assets/base_component/info-circle-filled.svg';
      case ToastType.success:
        return 'chat_assets/base_component/check-circle-filled.svg';
      case ToastType.warning:
        return 'chat_assets/base_component/error-circle-filled.svg';
      case ToastType.error:
        return 'chat_assets/base_component/error-circle-filled.svg';
      case ToastType.help:
        return 'chat_assets/base_component/help-circle-filled.svg';
      default:
        return 'chat_assets/base_component/info-circle-filled.svg';
    }
  }

  static Color getIconColor(ToastType type, colors) {
    switch (type) {
      case ToastType.loading:
        return colors.textColorLink;
      case ToastType.info:
        return colors.textColorLink;
      case ToastType.success:
        return colors.textColorSuccess;
      case ToastType.warning:
        return colors.textColorWarning;
      case ToastType.error:
        return colors.textColorError;
      case ToastType.help:
        return colors.textColorLink;
    }
  }
}

class IconToast extends StatefulWidget {
  final ToastType type;
  final String message;
  final String? customIcon;
  final bool isVisible;
  final VoidCallback onDismiss;

  const IconToast({
    super.key,
    this.type = ToastType.info,
    required this.message,
    this.customIcon,
    required this.isVisible,
    required this.onDismiss,
  });

  @override
  State<IconToast> createState() => _IconToastState();
}

class _IconToastState extends State<IconToast> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    if (widget.type == ToastType.loading) {
      _animationController.repeat();
    }
  }

  @override
  void didUpdateWidget(IconToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.type == ToastType.loading && oldWidget.type != ToastType.loading) {
      _animationController.repeat();
    } else if (widget.type != ToastType.loading && oldWidget.type == ToastType.loading) {
      _animationController.stop();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) {
      return const SizedBox.shrink();
    }

    final colors = BaseThemeProvider.colorsOf(context);
    final iconName = ToastTypeHelper.getIconName(widget.type);
    final Widget icon;
    switch (widget.type) {
      case ToastType.loading:
        icon = RotationTransition(
          turns: _animationController,
          child: Image.asset(iconName, package: 'tencent_chat_uikit'),
        );
        break;
      case ToastType.error:
        icon = DecoratedBox(
          decoration: BoxDecoration(color: colors.textColorError, shape: BoxShape.circle),
          child: Icon(Icons.priority_high_rounded, color: colors.textColorButton, size: 12),
        );
        break;
      default:
        icon = SvgPicture.asset(
          iconName,
          package: 'tencent_chat_uikit',
          colorFilter: ColorFilter.mode(colors.textColorButton, BlendMode.srcIn),
        );
    }

    return _buildToast(context, widget.message, icon: icon);
  }
}

Widget _buildToast(BuildContext context, String message, {Widget? icon}) {
  final theme = BaseThemeProvider.of(context);
  return Positioned.fill(
    left: 16,
    right: 16,
    bottom: MediaQuery.viewInsetsOf(context).bottom,
    child: IgnorePointer(
      child: Center(
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: theme.colors.toastColorDefault,
            borderRadius: BorderRadius.circular(theme.radius.alertRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                SizedBox.square(dimension: 16, child: icon),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: Text(
                    message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.fonts.fontActionRegular.copyWith(
                      color: theme.colors.textColorButton,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SimpleToast extends StatelessWidget {
  final String message;
  final bool isVisible;
  final VoidCallback onDismiss;

  const SimpleToast({
    super.key,
    required this.message,
    required this.isVisible,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) {
      return const SizedBox.shrink();
    }

    return _buildToast(context, message);
  }
}

class Toast {
  static Toast? _instance;
  static Toast get instance => _instance ??= Toast._();

  Toast._();

  OverlayEntry? _overlayEntry;
  Timer? _hideTimer;

  static void success(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 2), bool useRootOverlay = false}) {
    instance._showToast(context, message, ToastType.success, duration, useRootOverlay);
  }

  static void info(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 2), bool useRootOverlay = false}) {
    instance._showToast(context, message, ToastType.info, duration, useRootOverlay);
  }

  static void warning(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 2), bool useRootOverlay = false}) {
    instance._showToast(context, message, ToastType.warning, duration, useRootOverlay);
  }

  static void error(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 2), bool useRootOverlay = false}) {
    instance._showToast(context, message, ToastType.error, duration, useRootOverlay);
  }

  static void loading(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 3), bool useRootOverlay = false}) {
    instance._showToast(context, message, ToastType.loading, duration, useRootOverlay);
  }

  static void simple(BuildContext context, String message,
      {Duration duration = const Duration(seconds: 2), bool useRootOverlay = false}) {
    instance._showSimpleToast(context, message, duration, useRootOverlay);
  }

  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 2),
    bool useRootOverlay = false,
  }) {
    instance._showToast(context, message, type, duration, useRootOverlay);
  }

  static void hide() {
    instance._hide();
  }

  void _showToast(BuildContext context, String message, ToastType type, Duration duration, bool useRootOverlay) {
    _hide();

    _overlayEntry = OverlayEntry(
      builder: (context) => IconToast(
        type: type,
        message: message,
        isVisible: true,
        onDismiss: _hide,
      ),
    );

    try {
      final overlay = Overlay.of(context, rootOverlay: useRootOverlay);
      overlay.insert(_overlayEntry!);

      _hideTimer?.cancel();
      _hideTimer = Timer(duration, _hide);
    } catch (e) {
      print('Toast: Failed to show toast - $e');
      _overlayEntry = null;
    }
  }

  void _showSimpleToast(BuildContext context, String message, Duration duration, bool useRootOverlay) {
    _hide();

    _overlayEntry = OverlayEntry(
      builder: (context) => SimpleToast(
        message: message,
        isVisible: true,
        onDismiss: _hide,
      ),
    );

    try {
      final overlay = Overlay.of(context, rootOverlay: useRootOverlay);
      overlay.insert(_overlayEntry!);

      _hideTimer?.cancel();
      _hideTimer = Timer(duration, _hide);
    } catch (e) {
      print('Toast: Failed to show toast - $e');
      _overlayEntry = null;

      _showToastFallback(context, message, duration);
    }
  }

  void _showToastFallback(BuildContext context, String message, Duration duration) {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RadiusScheme.smallRadius),
          ),
        ),
      );
    } catch (e) {
      print('Toast: Failed to show SnackBar - $e');
    }
  }

  void _hide() {
    _hideTimer?.cancel();
    _hideTimer = null;

    if (_overlayEntry != null) {
      try {
        _overlayEntry!.remove();
      } catch (e) {
        print('Toast remove overlay entry failed: $e');
      }
      _overlayEntry = null;
    }
  }
}