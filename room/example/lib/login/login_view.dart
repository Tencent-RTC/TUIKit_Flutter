import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../theme/example_theme.dart';

/// Demo-only login page.
///
/// A production app keeps its own login UI and hands `RoomKitCredentials` to
/// `RoomKitManager` once its backend has issued the UserSig. This page exists
/// so the example runs in one step.
class LoginView extends StatefulWidget {
  const LoginView({
    super.key,
    required this.sdkAppID,
    required this.secretKey,
    required this.onLoggedIn,
  });

  final int sdkAppID;
  final String secretKey;
  final void Function(RoomKitManager roomKitManager) onLoggedIn;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  /// IM login rejected the sdkAppID / userID / userSig combination. In this
  /// demo it almost always means `_sdkAppId` or `_secretKey` at the top of
  /// `lib/main.dart` does not belong to the application that owns the account.
  static const int _errInvalidSignature = 70402;

  final TextEditingController _userIDController = TextEditingController();
  bool _isBusy = false;
  String? _error;

  bool get _canSubmit => !_isBusy && _userIDController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _userIDController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String? error = _error;
    return Scaffold(
      backgroundColor: exampleBackground,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  'TUIRoomKit',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter a UserID to start the demo.',
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _userIDController,
                  enabled: !_isBusy,
                  autofocus: true,
                  maxLength: 32,
                  decoration: const InputDecoration(
                    hintText: 'UserID',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _submit(),
                ),
                if (error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    error,
                    style: const TextStyle(fontSize: 12, color: exampleDanger),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: exampleAccent,
                    ),
                    onPressed: _canSubmit ? _submit : null,
                    child: _isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Log in'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    if (widget.sdkAppID == 0 || widget.secretKey.isEmpty) {
      setState(() {
        _error = 'Set _sdkAppId and _secretKey at the top of lib/main.dart.';
      });
      return;
    }
    final String userID = _userIDController.text.trim();
    if (!_isValidUserID(userID)) {
      setState(() {
        _error =
            'UserID may contain only letters, numbers, underscores, and '
            'hyphens, and must not exceed 32 bytes.';
      });
      return;
    }

    setState(() => _isBusy = true);
    final RoomKitManager roomKitManager = RoomKitManager.getInstance(
      RoomKitCredentials(
        sdkAppID: widget.sdkAppID,
        userID: userID,
        userSig: _generateTestUserSig(userID),
      ),
    );
    try {
      await roomKitManager.login();
      if (mounted) {
        widget.onLoggedIn(roomKitManager);
      }
    } on RoomKitException catch (exception) {
      if (mounted) {
        setState(() => _error = _describeFailure(exception));
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  bool _isValidUserID(String value) {
    return utf8.encode(value).length <= 32 &&
        RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value);
  }

  String _describeFailure(RoomKitException exception) {
    if (exception.code == _errInvalidSignature) {
      return 'The server rejected this login (70402). Check that _sdkAppId '
          'and _secretKey in lib/main.dart belong to the same application, '
          'then try again.';
    }
    return 'Login failed (${exception.code}): ${exception.message}';
  }

  /// Generates a UserSig on the client so the demo runs without a backend.
  /// Never do this in a released application; ask your server instead.
  String _generateTestUserSig(String userID) {
    const int expireTime = 604800;
    final int currentTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final String content =
        'TLS.identifier:$userID\n'
        'TLS.sdkappid:${widget.sdkAppID}\n'
        'TLS.time:$currentTime\n'
        'TLS.expire:$expireTime\n';
    final Digest digest = Hmac(
      sha256,
      utf8.encode(widget.secretKey),
    ).convert(utf8.encode(content));
    final Map<String, Object> document = <String, Object>{
      'TLS.ver': '2.0',
      'TLS.identifier': userID,
      'TLS.sdkappid': widget.sdkAppID,
      'TLS.expire': expireTime,
      'TLS.time': currentTime,
      'TLS.sig': base64.encode(digest.bytes),
    };
    final List<int> compressed = zlib.encode(
      utf8.encode(json.encode(document)),
    );
    return base64
        .encode(compressed)
        .replaceAll('+', '*')
        .replaceAll('/', '-')
        .replaceAll('=', '_');
  }
}
