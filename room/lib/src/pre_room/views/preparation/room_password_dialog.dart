import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class RoomPasswordDialog extends StatefulWidget {
  const RoomPasswordDialog({
    super.key,
    required this.open,
    required this.isJoining,
    required this.isWrongPassword,
    required this.onSubmit,
    required this.onCancel,
    required this.onEdited,
  });

  final bool open;

  final bool isJoining;

  final bool isWrongPassword;

  final ValueChanged<String> onSubmit;

  final VoidCallback onCancel;

  final VoidCallback onEdited;

  @override
  State<RoomPasswordDialog> createState() => _RoomPasswordDialogState();
}

class _RoomPasswordDialogState extends State<RoomPasswordDialog> {
  static const _maxLength = 6;

  final TextEditingController _password = TextEditingController();
  bool _isEmpty = false;

  @override
  void didUpdateWidget(covariant RoomPasswordDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !oldWidget.open) {
      _password.clear();
      _isEmpty = false;
    }
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isJoining) {
      return;
    }
    final value = _password.text.trim();
    if (value.isEmpty) {
      setState(() => _isEmpty = true);
      return;
    }
    widget.onSubmit(value);
  }

  void _onInput(String _) {
    if (_isEmpty) {
      setState(() => _isEmpty = false);
    }
    if (widget.isWrongPassword) {
      widget.onEdited();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final error = _isEmpty
        ? l10n.schedulePasswordHint
        : widget.isWrongPassword
        ? l10n.roomEntryFailureWrongPassword
        : null;

    return RoomKitDialog(
      open: widget.open,
      title: l10n.roomEntryPasswordTitle,
      width: 420,
      centerOnMobile: false,
      confirmText: l10n.roomEntryJoin,
      confirmLoading: widget.isJoining,
      onConfirm: _submit,
      onClose: widget.onCancel,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoomKitInput(
            controller: _password,
            type: RoomKitInputType.password,
            showPassword: true,
            maxLength: _maxLength,
            textAlign: TextAlign.center,
            status: error == null
                ? RoomKitInputStatus.normal
                : RoomKitInputStatus.error,
            placeholder: l10n.schedulePasswordHint,
            autofocus: true,
            onInput: _onInput,
            onSubmitted: (_) => _submit(),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  color: tokens.colors.danger,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
