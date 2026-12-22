import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/button/button.dart';
import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

class RoomKitDialog extends StatefulWidget {
  const RoomKitDialog({
    super.key,
    this.open = false,
    this.title,
    this.width,
    this.closable = true,
    this.closeOnBackdrop = true,
    this.closeOnEscape = true,
    this.mask = true,
    this.centerOnMobile = true,
    this.confirmText,
    this.cancelText,
    this.confirmVariant = RoomKitButtonVariant.primary,
    this.confirmDisabled = false,
    this.cancelDisabled = false,
    this.confirmLoading = false,
    this.body,
    this.header,
    this.footer,
    this.onConfirm,
    this.onCancel,
    this.onClose,
  });

  final bool open;

  final String? title;

  final double? width;

  final bool closable;
  final bool closeOnBackdrop;
  final bool closeOnEscape;

  final bool mask;

  final bool centerOnMobile;

  final String? confirmText;

  final String? cancelText;

  final RoomKitButtonVariant confirmVariant;
  final bool confirmDisabled;
  final bool cancelDisabled;

  final bool confirmLoading;

  final Widget? body;

  final Widget? header;

  final Widget? footer;

  final VoidCallback? onConfirm;

  final VoidCallback? onCancel;

  final VoidCallback? onClose;

  static Future<T?> show<T>(
    BuildContext context, {
    String? title,
    double? width,
    Widget? body,
    Widget? header,
    Widget? footer,
    String? confirmText,
    String? cancelText,
    RoomKitButtonVariant confirmVariant = RoomKitButtonVariant.primary,
    T? Function()? onConfirm,
    bool closable = true,
    bool closeOnBackdrop = true,
    bool closeOnEscape = true,
    bool mask = true,
    bool centerOnMobile = true,
  }) {
    final navigator = Navigator.of(context, rootNavigator: true);
    final callerThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );

    return navigator.push<T>(
      RawDialogRoute<T>(
        barrierDismissible: false,
        barrierColor: const Color(0x00000000),
        transitionDuration: Duration.zero,
        pageBuilder: (routeContext, animation, secondaryAnimation) {
          void close([T? result]) {
            Navigator.of(routeContext).pop(result);
          }

          return callerThemes.wrap(
            _RoomKitDialogSurface(
              dialog: RoomKitDialog(
                open: true,
                title: title,
                width: width,
                body: body,
                header: header,
                footer: footer,
                confirmText: confirmText,
                cancelText: cancelText,
                confirmVariant: confirmVariant,
                closable: closable,
                closeOnBackdrop: closeOnBackdrop,
                closeOnEscape: closeOnEscape,
                mask: mask,
                centerOnMobile: centerOnMobile,
                onConfirm: () => close(onConfirm?.call()),
                onClose: close,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  State<RoomKitDialog> createState() => _RoomKitDialogState();
}

class _RoomKitDialogState extends State<RoomKitDialog> {
  final OverlayPortalController _modal = OverlayPortalController();
  FocusNode? _previousFocus;

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _enter();
    }
  }

  @override
  void didUpdateWidget(RoomKitDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) {
      return;
    }
    if (widget.open) {
      _enter();
    } else {
      _exit();
    }
  }

  void _enter() {
    _previousFocus = FocusManager.instance.primaryFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open) {
        return;
      }
      _modal.show();
    });
  }

  void _exit() {
    final previousFocus = _previousFocus;
    _previousFocus = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.open) {
        _modal.hide();
      }
      previousFocus?.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal.targetsRootOverlay(
      controller: _modal,
      overlayChildBuilder: (context) => _RoomKitDialogSurface(dialog: widget),
      child: const SizedBox.shrink(),
    );
  }
}

class _RoomKitDialogSurface extends StatefulWidget {
  const _RoomKitDialogSurface({required this.dialog});

  final RoomKitDialog dialog;

  @override
  State<_RoomKitDialogSurface> createState() => _RoomKitDialogSurfaceState();
}

class _RoomKitDialogSurfaceState extends State<_RoomKitDialogSurface> {
  final FocusScopeNode _focusScope = FocusScopeNode(
    debugLabel: 'RoomKitDialog',
  );

  RoomKitDialog get _dialog => widget.dialog;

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

  void _cancel() {
    (_dialog.onCancel ?? _dialog.onClose)?.call();
  }

  void _dismiss() {
    if (_dialog.closeOnEscape) {
      _dialog.onClose?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final isMobile = tokens.isMobile;

    final surface = Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _dialog.closeOnBackdrop ? _dialog.onClose : null,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 200),
              curve: Curves.ease,
              child: _buildBackdrop(tokens, isMobile: isMobile),
              builder: (context, opacity, child) {
                return Opacity(opacity: opacity, child: child);
              },
            ),
          ),
        ),
        Padding(
          padding: isMobile
              ? EdgeInsets.symmetric(horizontal: 20, vertical: 24)
              : EdgeInsets.all(24),
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 250),
              curve: Cubic(0.16, 1, 0.3, 1),
              child: _buildPanel(tokens, isMobile: isMobile),
              builder: (context, progress, child) {
                return Opacity(
                  opacity: progress,
                  child: Transform.translate(
                    offset: Offset(0, (1 - progress) * 8.0),
                    child: Transform.scale(
                      scale: 0.96 + (1 - 0.96) * progress,
                      child: child,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );

    return BlockSemantics(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        label: _dialog.title,
        child: Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                _dismiss();
                return null;
              },
            ),
          },
          child: FocusScope(node: _focusScope, child: surface),
        ),
      ),
    );
  }

  Widget _buildBackdrop(RoomKitTokens tokens, {required bool isMobile}) {
    if (!_dialog.mask) {
      return const SizedBox.expand();
    }

    final fill = ColoredBox(
      color: tokens.colors.backgroundOverlay,
      child: const SizedBox.expand(),
    );
    if (isMobile) {
      return fill;
    }
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6.0, sigmaY: 6.0),
      child: fill,
    );
  }

  Widget _buildPanel(RoomKitTokens tokens, {required bool isMobile}) {
    final centered = isMobile && _dialog.centerOnMobile && !_dialog.closable;
    final header = _buildHeader(tokens, centered: centered);
    final footer = _buildFooter(isMobile: isMobile);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: _dialog.width ?? 360.0),
      child: Container(
        width: double.infinity,
        padding: isMobile
            ? EdgeInsets.fromLTRB(16, 18, 16, 14)
            : EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: tokens.colors.backgroundSurface,
          borderRadius: BorderRadius.circular(tokens.radii.panel),
          boxShadow: tokens.elevation.large,
        ),
        child: Material(
          type: MaterialType.transparency,
          textStyle: DefaultTextStyle.of(context).style,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null)
                Padding(
                  padding: EdgeInsets.only(bottom: isMobile ? 8.0 : 6.0),
                  child: header,
                ),
              if (_dialog.body != null)
                Flexible(
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      scrollbars: false,
                      overscroll: false,
                      physics: const ClampingScrollPhysics(),
                    ),
                    child: SingleChildScrollView(
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          fontSize: isMobile
                              ? tokens.fontSizes.medium
                              : tokens.fontSizes.small,
                          fontWeight: FontWeight.w400,
                          color: tokens.colors.foregroundSecondary,
                          height: 1.45,
                          decoration: TextDecoration.none,
                        ),
                        textAlign: centered ? TextAlign.center : null,
                        child: _dialog.body!,
                      ),
                    ),
                  ),
                ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget? _buildHeader(RoomKitTokens tokens, {required bool centered}) {
    if (_dialog.header != null) {
      return _dialog.header;
    }

    final title = _dialog.title;
    final hasTitle = title != null && title.isNotEmpty;
    if (!hasTitle && !_dialog.closable) {
      return null;
    }

    final titleFontSize = tokens.fontSizes.large;
    return Row(
      spacing: 12.0,
      children: [
        if (hasTitle)
          Expanded(
            child: Text(
              title,
              textAlign: centered ? TextAlign.center : null,
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w600,
                color: tokens.colors.foregroundPrimary,
                letterSpacing: titleFontSize * -0.01,
                decoration: TextDecoration.none,
              ),
            ),
          )
        else
          const Spacer(),
        if (_dialog.closable) _DialogCloseButton(onTap: _dialog.onClose),
      ],
    );
  }

  Widget? _buildFooter({required bool isMobile}) {
    if (_dialog.footer != null) {
      return _dialog.footer;
    }

    final localizations = MaterialLocalizations.of(context);
    final cancelText = _dialog.cancelText ?? localizations.cancelButtonLabel;
    final confirmText = _dialog.confirmText ?? localizations.okButtonLabel;
    final buttons = [
      if (cancelText.isNotEmpty)
        RoomKitButton(
          variant: RoomKitButtonVariant.ghost,
          disabled: _dialog.cancelDisabled,
          onPressed: _cancel,
          child: Text(cancelText),
        ),
      if (confirmText.isNotEmpty)
        RoomKitButton(
          variant: _dialog.confirmVariant,
          disabled: _dialog.confirmDisabled,
          loading: _dialog.confirmLoading,
          onPressed: _dialog.onConfirm,
          child: Text(confirmText),
        ),
    ];
    if (buttons.isEmpty) {
      return null;
    }

    final height = isMobile ? 40.0 : 42.0;
    return Row(
      spacing: 8.0,
      children: [
        for (final button in buttons)
          Expanded(
            child: SizedBox(height: height, child: button),
          ),
      ],
    );
  }
}

class _DialogCloseButton extends StatefulWidget {
  const _DialogCloseButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  State<_DialogCloseButton> createState() => _DialogCloseButtonState();
}

class _DialogCloseButtonState extends State<_DialogCloseButton> {
  bool _isHovered = false;
  bool _isFocusVisible = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final showHover = _isHovered && tokens.supportsHover;
    const ringInset = 2.0 + 2.0;

    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).closeButtonLabel,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (value) => setState(() => _isHovered = value),
        onShowFocusHighlight: (value) =>
            setState(() => _isFocusVisible = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: widget.onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 28.0,
                height: 28.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: showHover
                      ? colors.backgroundHover
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(tokens.radii.small),
                ),
                child: RoomKitIcon(
                  name: RoomKitIconName.close,
                  size: 14.0,
                  color: showHover
                      ? colors.foregroundPrimary
                      : colors.foregroundSecondary,
                ),
              ),
              if (_isFocusVisible)
                Positioned.fill(
                  left: -ringInset,
                  top: -ringInset,
                  right: -ringInset,
                  bottom: -ringInset,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          tokens.radii.small + ringInset,
                        ),
                        border: Border.all(color: colors.focusRing, width: 2.0),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
