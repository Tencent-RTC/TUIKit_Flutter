import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

const _passwordRequired = 100018;
const _wrongPassword = 100019;

Future<void> joinWithPassword(
  BuildContext context,
  Future<void> Function(String? password) join,
) async {
  String? password;
  while (context.mounted) {
    try {
      await join(password);
      return;
    } on RoomKitException catch (error) {
      if (error.code != _passwordRequired && error.code != _wrongPassword) {
        rethrow;
      }
      if (!context.mounted) return;
      password = await showDialog<String>(
        context: context,
        builder: (_) => _PasswordDialog(
          wrongPassword: password != null && error.code == _wrongPassword,
        ),
      );
      if (password == null) return;
    }
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.wrongPassword});

  final bool wrongPassword;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  String _password = '';
  late bool _showError = widget.wrongPassword;

  void _submit() {
    if (_password.isNotEmpty && ModalRoute.of(context)!.isCurrent) {
      Navigator.of(context).pop(_password);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter room password'),
      content: TextField(
        autofocus: true,
        obscureText: true,
        maxLength: 6,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Room password',
          errorText: _showError ? 'Incorrect password. Try again.' : null,
        ),
        onChanged: (value) => setState(() {
          _password = value.trim();
          _showError = false;
        }),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _password.isEmpty ? null : _submit,
          child: const Text('Join'),
        ),
      ],
    );
  }
}
