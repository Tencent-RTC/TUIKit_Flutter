import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../theme/example_theme.dart';
import 'example_desktop.dart';
import 'example_mobile.dart';

class ExampleHome extends StatefulWidget {
  const ExampleHome({
    super.key,
    required this.userName,
    this.avatarURL,
    required this.onQuickMeeting,
    required this.onJoin,
    required this.onSchedule,
    required this.onLogout,
  });

  final String userName;
  final String? avatarURL;
  final Future<void> Function(bool microphoneOn, bool cameraOn) onQuickMeeting;
  final Future<void> Function(String roomID, bool microphoneOn, bool cameraOn)
  onJoin;
  final Future<void> Function() onSchedule;
  final Future<void> Function() onLogout;

  @override
  State<ExampleHome> createState() => _ExampleHomeState();
}

class _ExampleHomeState extends State<ExampleHome> with WidgetsBindingObserver {
  final _roomID = TextEditingController();
  final _previewKey = GlobalKey();
  final _scheduleKey = GlobalKey();
  bool _busy = false;
  bool _microphoneOn = true;
  bool _cameraOn = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _foreground = state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _roomID.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      // Let the preview release the camera and microphone before room entry.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) await action();
    } on RoomKitException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _join(String value) {
    final roomID = value.trim();
    if (roomID.isEmpty) {
      _showMessage('Please enter a Room ID.');
      return;
    }
    _run(() => widget.onJoin(roomID, _microphoneOn, _cameraOn));
  }

  @override
  Widget build(BuildContext context) {
    final desktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.windows);
    final quickMeeting = _busy
        ? null
        : () => _run(() => widget.onQuickMeeting(_microphoneOn, _cameraOn));
    final joinField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        TextField(
          controller: _roomID,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Room ID',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: _join,
        ),
        OutlinedButton(
          onPressed: _busy ? null : () => _join(_roomID.text),
          child: const Text('Join meeting'),
        ),
      ],
    );
    return Scaffold(
      backgroundColor: exampleBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: const Text(
          'TUIRoomKit',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => _run(widget.onLogout),
            child: const Text('Log out'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        top: false,
        child: desktop
            ? ExampleDesktop(
                preview: LocalPreView(
                  key: _previewKey,
                  userName: widget.userName,
                  avatarURL: widget.avatarURL,
                  fillHeight: true,
                  microphoneOn: _microphoneOn,
                  cameraOn: _cameraOn,
                  previewTestsActive:
                      !_busy &&
                      _foreground &&
                      (ModalRoute.isCurrentOf(context) ?? false),
                  onMicrophoneChanged: (on) =>
                      setState(() => _microphoneOn = on),
                  onCameraChanged: (on) => setState(() => _cameraOn = on),
                ),
                scheduleList: ScheduleView(key: _scheduleKey, onJoin: _join),
                joinField: joinField,
                onQuickMeeting: quickMeeting,
                onSchedule: _busy ? null : () => _run(widget.onSchedule),
              )
            : ExampleMobile(onQuickMeeting: quickMeeting, joinField: joinField),
      ),
    );
  }
}
