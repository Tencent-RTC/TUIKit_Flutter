import 'package:flutter/material.dart';

import '../theme/room_theme.dart';

class RoomDialog extends StatelessWidget {
  const RoomDialog({
    super.key,
    required this.theme,
    required this.title,
    required this.body,
    required this.confirmText,
    required this.onConfirm,
    this.cancelText,
    this.onCancel,
    this.closable = true,
    this.confirmLoading = false,
    this.maxWidth = 360,
    this.bodyTopSpacing = 8,
  });

  final RoomPreTheme theme;
  final String title;
  final Widget body;
  final String confirmText;
  final VoidCallback onConfirm;
  final String? cancelText;
  final VoidCallback? onCancel;
  final bool closable;
  final bool confirmLoading;
  final double maxWidth;
  final double bodyTopSpacing;

  void _close(BuildContext context) {
    if (confirmLoading) return;
    if (onCancel != null) {
      onCancel!();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final panel = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(16),
          border: theme.isLight ? null : Border.all(color: theme.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isLight ? 0.12 : 0.55),
              offset: const Offset(0, 8),
              blurRadius: 24,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: theme.foregroundPrimary,
                      ),
                    ),
                  ),
                  if (closable) _CloseButton(theme: theme, onTap: confirmLoading ? null : () => _close(context)),
                ],
              ),
              SizedBox(height: bodyTopSpacing),
              DefaultTextStyle.merge(
                style: TextStyle(fontSize: 14, height: 1.45, color: theme.foregroundSecondary),
                child: body,
              ),
              const SizedBox(height: 18),
              Row(
                spacing: 8,
                children: [
                  if (cancelText != null && cancelText!.isNotEmpty)
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            elevation: 0,
                            backgroundColor: theme.surfaceSecondary,
                            foregroundColor: theme.foregroundPrimary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          onPressed: confirmLoading ? null : () => _close(context),
                          child: Text(cancelText!),
                        ),
                      ),
                    ),
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          elevation: 0,
                          backgroundColor: RoomPreTheme.accent,
                          foregroundColor: RoomPreTheme.foregroundOnAccent,
                          disabledBackgroundColor: RoomPreTheme.accent.withValues(alpha: 0.7),
                          disabledForegroundColor: RoomPreTheme.foregroundOnAccent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                        onPressed: confirmLoading ? null : onConfirm,
                        child: confirmLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(RoomPreTheme.foregroundOnAccent),
                                ),
                              )
                            : Text(confirmText),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: !confirmLoading,
      child: Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: panel,
      ),
    );
  }
}

class _CloseButton extends StatefulWidget {
  const _CloseButton({required this.theme, required this.onTap});

  final RoomPreTheme theme;
  final VoidCallback? onTap;

  @override
  State<_CloseButton> createState() => _CloseButtonState();
}

class _CloseButtonState extends State<_CloseButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled && _hovered ? widget.theme.hover : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.close,
            size: 18,
            color: enabled && _hovered ? widget.theme.foregroundPrimary : widget.theme.foregroundSecondary,
          ),
        ),
      ),
    );
  }
}
