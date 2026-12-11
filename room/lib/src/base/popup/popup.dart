import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/behaviors/pressable.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitPopupCloseReason { backdrop, drag, escape }

class RoomKitPopup extends StatefulWidget {
  const RoomKitPopup({
    super.key,
    required this.open,
    required this.child,
    this.title,
    this.start,
    this.end,
    this.heightFactor,
    this.showsHandle = true,
    this.closeOnBackdrop = true,
    this.closeOnEscape = true,
    this.dragDismiss = true,
    this.mask = true,
    this.onClose,
  });

  final bool open;
  final Widget child;
  final String? title;
  final Widget? start;
  final Widget? end;
  final double? heightFactor;
  final bool showsHandle;
  final bool closeOnBackdrop;
  final bool closeOnEscape;
  final bool dragDismiss;
  final bool mask;
  final ValueChanged<RoomKitPopupCloseReason>? onClose;

  @override
  State<RoomKitPopup> createState() => _RoomKitPopupState();
}

class _RoomKitPopupState extends State<RoomKitPopup> {
  final OverlayPortalController _controller = OverlayPortalController();
  final FocusScopeNode _focusScope = FocusScopeNode();
  double _dragOffset = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _controller.show();
  }

  @override
  void dispose() {
    _focusScope.dispose();
    super.dispose();
  }

  void _close(RoomKitPopupCloseReason reason) {
    widget.onClose?.call(reason);
  }

  @override
  Widget build(BuildContext context) {
    return OverlayPortal(
      controller: _controller,
      overlayChildBuilder: widget.open
          ? _buildSurface
          : (context) => const SizedBox.shrink(),
      child: const SizedBox.shrink(),
    );
  }

  Widget _buildSurface(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final surface = Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.closeOnBackdrop
                ? () => _close(RoomKitPopupCloseReason.backdrop)
                : null,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: tokens.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              curve: Curves.ease,
              child: ColoredBox(
                color: widget.mask
                    ? tokens.colors.backgroundOverlay
                    : const Color(0x00000000),
                child: const SizedBox.expand(),
              ),
              builder: (context, opacity, child) {
                return Opacity(opacity: opacity, child: child);
              },
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: tokens.reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: const Cubic(0.16, 1, 0.3, 1),
            child: _buildPanel(context, tokens),
            builder: (context, progress, child) {
              return FractionalTranslation(
                translation: Offset(0, 1 - progress),
                child: child,
              );
            },
          ),
        ),
      ],
    );
    return Actions(
      actions: {
        DismissIntent: CallbackAction<DismissIntent>(
          onInvoke: (_) {
            if (widget.closeOnEscape) {
              _close(RoomKitPopupCloseReason.escape);
            }
            return null;
          },
        ),
      },
      child: FocusScope(node: _focusScope, child: surface),
    );
  }

  Widget _buildPanel(BuildContext context, RoomKitTokens tokens) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final hasHeader =
        widget.title != null || widget.start != null || widget.end != null;
    return AnimatedContainer(
      duration: _isDragging || tokens.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: const Cubic(0.16, 1, 0.3, 1),
      transform: Matrix4.translationValues(0, _dragOffset, 0),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: screenHeight * (widget.heightFactor ?? 0.9),
        ),
        padding: EdgeInsets.only(bottom: keyboardHeight),
        decoration: BoxDecoration(
          color: tokens.colors.backgroundSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          top: false,
          child: Material(
            type: MaterialType.transparency,
            child: Builder(
              builder: (panelContext) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showsHandle || hasHeader)
                    _buildDragZone(panelContext, tokens, hasHeader),
                  Flexible(child: widget.child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDragZone(
    BuildContext panelContext,
    RoomKitTokens tokens,
    bool hasHeader,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: widget.dragDismiss
          ? (details) => setState(() {
              _isDragging = true;
              _dragOffset = math.max(0, _dragOffset + details.delta.dy);
            })
          : null,
      onVerticalDragEnd: widget.dragDismiss
          ? (details) => _endDrag(panelContext, details)
          : null,
      onVerticalDragCancel: widget.dragDismiss ? _snapBack : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showsHandle) _buildHandle(tokens),
          if (hasHeader) _buildHeader(tokens),
        ],
      ),
    );
  }

  void _endDrag(BuildContext panelContext, DragEndDetails details) {
    final panelHeight = panelContext.size?.height ?? 0;
    final isDraggedFarEnough = _dragOffset > math.min(120, panelHeight * 0.2);
    final isFlungDown = (details.primaryVelocity ?? 0) > 550;
    _snapBack();
    if (isDraggedFarEnough || isFlungDown) {
      _close(RoomKitPopupCloseReason.drag);
    }
  }

  void _snapBack() {
    setState(() {
      _isDragging = false;
      _dragOffset = 0;
    });
  }

  Widget _buildHandle(RoomKitTokens tokens) {
    return SizedBox(
      height: 24,
      child: Center(
        child: Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: tokens.colors.borderStrong,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(RoomKitTokens tokens) {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.title != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 96),
              child: Text(
                widget.title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  fontWeight: FontWeight.w600,
                  color: tokens.colors.foregroundPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          if (widget.start != null)
            Positioned(left: 16, top: 0, bottom: 0, child: widget.start!),
          if (widget.end != null)
            Positioned(right: 16, top: 0, bottom: 0, child: widget.end!),
        ],
      ),
    );
  }
}

class RoomKitPopupButton extends StatelessWidget {
  const RoomKitPopupButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Opacity(
        opacity: isPressed ? 0.6 : 1,
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: tokens.fontSizes.medium,
              fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w400,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: onPressed == null
                  ? colors.foregroundTertiary
                  : isPrimary
                  ? colors.accent
                  : colors.foregroundSecondary,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
