import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

/// Replace with your Tencent RTC SDKAppID and SDKSecretKey.
/// NOTE: Do NOT embed your secretKey in a production app; generate UserSig on your backend server.
const int _sdkAppId = 0;
const String _secretKey = '';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ConferenceExampleApp());
}

class ConferenceExampleApp extends StatelessWidget {
  const ConferenceExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'TUIRoomKit Example',
      debugShowCheckedModeBanner: false,
      home: _ExampleRoot(),
    );
  }
}

class _ExampleRoot extends StatelessWidget {
  const _ExampleRoot();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LoginStore.shared,
      builder: (context, _) {
        final loginState = LoginStore.shared.loginState;
        final isLoggedIn =
            loginState.loginStatus == LoginStatus.logined &&
            loginState.loginUserInfo != null;
        return isLoggedIn ? const _RoomHomePage() : const _LoginPage();
      },
    );
  }
}

class _LoginPage extends StatefulWidget {
  const _LoginPage();

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
  final _userIdController = TextEditingController();
  bool _isBusy = false;

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('TUIRoomKit Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _userIdController,
                  enabled: !_isBusy,
                  maxLength: 32,
                  decoration: const InputDecoration(
                    hintText: 'Enter UserID',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onSubmitted: (_) => _login(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _isBusy ? null : _login,
                    child: Text(_isBusy ? 'Logging in...' : 'Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    if (_isBusy) return;
    if (_sdkAppId == 0 || _secretKey.isEmpty) {
      _showMessage('Please set _sdkAppId and _secretKey in lib/main.dart.');
      return;
    }
    final userId = _userIdController.text.trim();
    if (userId.isEmpty) {
      _showMessage('Please enter a UserID.');
      return;
    }
    if (!RegExp(r'^[A-Za-z0-9_-]{1,32}$').hasMatch(userId)) {
      _showMessage(
        'UserID may contain only letters, numbers, underscores, and hyphens, '
        'and must not exceed 32 bytes.',
      );
      return;
    }

    setState(() => _isBusy = true);
    final result = await LoginStore.shared.login(
      sdkAppID: _sdkAppId,
      userID: userId,
      userSig: _generateTestUserSig(userId),
    );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!result.isSuccess) {
      _showMessage(
        'Login failed (${result.errorCode}): ${result.errorMessage ?? ''}',
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _RoomHomePage extends StatefulWidget {
  const _RoomHomePage();

  @override
  State<_RoomHomePage> createState() => _RoomHomePageState();
}

class _RoomHomePageState extends State<_RoomHomePage> {
  static const int _errPasswordRequired = 100018;
  static const int _errWrongPassword = 100019;

  final _roomIdController = TextEditingController();
  bool _isBusy = false;

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, currentRoom, _) {
        if (currentRoom != null && currentRoom.roomID.isNotEmpty) {
          return ConferenceView(
            microphoneOn: true,
            cameraOn: true,
            onExited: _onRoomExited,
          );
        }

        final userId = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
        return Scaffold(
          appBar: AppBar(
            title: Text('TUIRoomKit ($userId)'),
            actions: [
              TextButton(
                onPressed: _isBusy ? null : () => LoginStore.shared.logout(),
                child: const Text('Logout'),
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _isBusy ? null : _fastJoin,
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Fast Join'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: TextStyle(color: Colors.black45),
                          ),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _roomIdController,
                            enabled: !_isBusy,
                            maxLength: 6,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'Enter Room ID',
                              border: OutlineInputBorder(),
                              counterText: '',
                            ),
                            onSubmitted: (_) => _onJoinPressed(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _isBusy ? null : _onJoinPressed,
                            child: const Text('Join Room'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _fastJoin() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    final roomId = (100000 + Random().nextInt(900000)).toString();
    final result = await RoomStore.shared.createAndJoinRoom(
      roomID: roomId,
      roomType: RoomType.standard,
      options: CreateRoomOptions(roomName: 'Room $roomId'),
    );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!result.isSuccess) {
      _showMessage(
        'Create room failed (${result.errorCode}): ${result.errorMessage ?? ''}',
      );
    }
  }

  Future<void> _onJoinPressed() async {
    final roomId = _roomIdController.text.trim();
    if (roomId.isEmpty) {
      _showMessage('Please enter a Room ID.');
      return;
    }
    if (!RegExp(r'^\d+$').hasMatch(roomId)) {
      _showMessage('Please enter a numeric Room ID.');
      return;
    }
    await _joinRoom(roomId);
  }

  Future<void> _joinRoom(String roomId, {String password = ''}) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    final result = await RoomStore.shared.joinRoom(
      roomID: roomId,
      roomType: RoomType.standard,
      password: password,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (result.isSuccess) return;

    if (result.errorCode == _errPasswordRequired ||
        result.errorCode == _errWrongPassword) {
      final input = await showDialog<String>(
        context: context,
        builder: (_) => _PasswordDialog(
          isWrongPassword: result.errorCode == _errWrongPassword,
        ),
      );
      if (input != null && mounted) {
        await _joinRoom(roomId, password: input);
      }
      return;
    }

    _showMessage(
      'Join room failed (${result.errorCode}): ${result.errorMessage ?? ''}',
    );
  }

  void _onRoomExited(RoomExitKind kind) {
    if (!mounted) return;
    _showMessage(kind == RoomExitKind.all ? 'Room ended.' : 'Left the room.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.isWrongPassword});

  final bool isWrongPassword;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  late String? _errorText = widget.isWrongPassword
      ? 'Incorrect password. Please try again.'
      : null;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final password = _passwordController.text.trim();
    if (password.isEmpty) {
      setState(() => _errorText = 'Please enter the room password.');
      return;
    }
    Navigator.of(context).pop(password);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Room Password'),
      content: TextField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        autofocus: true,
        maxLength: 6,
        decoration: InputDecoration(
          hintText: 'Enter password',
          border: const OutlineInputBorder(),
          counterText: '',
          errorText: _errorText,
          suffixIcon: IconButton(
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Join')),
      ],
    );
  }
}

String _generateTestUserSig(String userId) {
  const expireTime = 604800;
  final currentTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final content =
      'TLS.identifier:$userId\n'
      'TLS.sdkappid:$_sdkAppId\n'
      'TLS.time:$currentTime\n'
      'TLS.expire:$expireTime\n';
  final signature = Hmac(
    sha256,
    utf8.encode(_secretKey),
  ).convert(utf8.encode(content));
  final document = <String, Object>{
    'TLS.ver': '2.0',
    'TLS.identifier': userId,
    'TLS.sdkappid': _sdkAppId,
    'TLS.expire': expireTime,
    'TLS.time': currentTime,
    'TLS.sig': base64.encode(signature.bytes),
  };
  final compressed = zlib.encode(utf8.encode(json.encode(document)));
  return base64
      .encode(compressed)
      .replaceAll('+', '*')
      .replaceAll('/', '-')
      .replaceAll('=', '_');
}
