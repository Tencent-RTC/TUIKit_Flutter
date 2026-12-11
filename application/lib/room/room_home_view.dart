import 'dart:convert';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../common/app_strings.dart';
import '../mine/settings/profile_image.dart';

class RoomHomeView extends StatefulWidget {
  const RoomHomeView({super.key, required this.onRoomChanged, required this.onEnteringChanged});

  final ValueChanged<bool> onRoomChanged;
  final ValueChanged<bool> onEnteringChanged;

  @override
  State<RoomHomeView> createState() => _RoomHomeViewState();
}

class _RoomHomeViewState extends State<RoomHomeView> {
  static const _textPrimaryColor = Color(0xFF1C1B1C);
  static const _accentColor = Color(0xFF0071E3);

  final _currentRoom = RoomStore.shared.state.currentRoom;
  late final RoomListener _roomListener;

  bool _inRoom = false;
  bool _entering = false;
  RoomExitKind? _exitKind;
  bool _roomEnded = false;

  bool get _hasRoom => _currentRoom.value?.roomID.isNotEmpty ?? false;

  String get _displayName {
    final user = LoginStore.shared.loginState.loginUserInfo;
    final nickname = user?.nickname?.trim() ?? '';
    return nickname.isEmpty ? user?.userID ?? '' : nickname;
  }

  @override
  void initState() {
    super.initState();
    _inRoom = _hasRoom;
    _roomListener = RoomListener(onRoomEnded: (_) => _roomEnded = true);
    _currentRoom.addListener(_onRoomChanged);
    RoomStore.shared.addRoomListener(_roomListener);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRoomChanged(_inRoom);
    });
  }

  @override
  void dispose() {
    _currentRoom.removeListener(_onRoomChanged);
    RoomStore.shared.removeRoomListener(_roomListener);
    super.dispose();
  }

  void _onRoomChanged() {
    if (!mounted || _hasRoom == _inRoom) return;
    setState(() => _inRoom = _hasRoom);
    widget.onRoomChanged(_inRoom);
    if (!_inRoom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route == ModalRoute.of(context));
        _showMessage(AppStrings.of(context, _exitMessageKey()));
        _exitKind = null;
        _roomEnded = false;
      });
    }
  }

  String _exitMessageKey() {
    if (_exitKind == RoomExitKind.all) return 'roomEndedDone';
    if (_exitKind == RoomExitKind.self) return 'roomLeft';
    return _roomEnded ? 'roomEndedByHost' : 'roomExited';
  }

  void _setEntering(bool value) {
    setState(() => _entering = value);
    widget.onEnteringChanged(value);
  }

  Future<void> _createAndJoinRoom() async {
    if (_entering) return;
    _setEntering(true);
    final roomID = await _generateRoomID();
    if (!mounted) return;
    if (roomID != null) {
      final result = await RoomStore.shared.createAndJoinRoom(
        roomID: roomID,
        roomType: RoomType.standard,
        options: CreateRoomOptions(roomName: _roomName(roomID)),
      );
      if (!mounted) return;
      if (!result.isSuccess) {
        _showMessage(result.errorCode == 100003 ? AppStrings.of(context, 'roomRoomIdOccupied') : _errorMessage(result));
      } else {
        final ownerID = RoomStore.shared.state.currentRoom.value?.roomOwner.userID ?? '';
        final selfID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
        if (ownerID.isNotEmpty && selfID.isNotEmpty && ownerID != selfID) {
          await RoomStore.shared.leaveRoom();
          if (mounted) _showMessage(AppStrings.of(context, 'roomRoomIdOccupied'));
        }
      }
    }
    if (mounted) _setEntering(false);
  }

  Future<String?> _generateRoomID() async {
    var roomID = '';
    for (var attempt = 0; attempt < 5; attempt++) {
      roomID = '${100000 + math.Random().nextInt(900000)}';
      final result = await RoomStore.shared.getRoomInfo(roomID);
      if (result.errorCode == 100004) return roomID;
      if (!result.isSuccess) {
        if (mounted) _showMessage(_errorMessage(result));
        return null;
      }
    }
    return '$roomID-${DateTime.now().millisecondsSinceEpoch.toString().substring(0, 6)}';
  }

  String _roomName(String roomID) {
    final template = AppStrings.of(context, 'roomMeetingName');
    final baseName = _displayName.isEmpty ? roomID : _displayName;
    final roomName = template.replaceAll('{name}', baseName);
    return utf8.encode(roomName).length <= 30 ? roomName : template.replaceAll('{name}', roomID);
  }

  Future<void> _joinRoomByInput() async {
    final roomID = await showDialog<String>(
      context: context,
      builder: (_) => _RoomInputDialog(
        title: AppStrings.of(context, 'roomJoinMeeting'),
        hint: AppStrings.of(context, 'roomRoomIdHint'),
        confirm: AppStrings.of(context, 'roomJoinAction'),
        maxLength: 48,
      ),
    );
    if (roomID != null && mounted) await _joinRoom(roomID);
  }

  Future<void> _joinRoom(String roomID) async {
    final id = roomID.trim();
    if (id.isEmpty) {
      _showMessage(AppStrings.of(context, 'roomInvalidRoomId'));
      return;
    }
    if (_entering) return;
    var password = '';
    while (mounted) {
      _setEntering(true);
      final result = await RoomStore.shared.joinRoom(roomID: id, roomType: RoomType.standard, password: password);
      if (!mounted) return;
      _setEntering(false);
      if (result.isSuccess) return;

      final wrongPassword = result.errorCode == 100019;
      if (!wrongPassword && result.errorCode != 100018) {
        _showMessage(_errorMessage(result));
        return;
      }
      final input = await showDialog<String>(
        context: context,
        builder: (_) => _RoomInputDialog(
          title: AppStrings.of(context, 'roomPasswordTitle'),
          hint: AppStrings.of(context, 'roomPasswordHint'),
          error: wrongPassword ? AppStrings.of(context, 'roomPasswordWrong') : null,
          confirm: AppStrings.of(context, 'roomJoinAction'),
          maxLength: 6,
          numberOnly: true,
        ),
      );
      if (input == null) return;
      password = input;
    }
  }

  String _errorMessage(CompletionHandler result) {
    final message = result.errorMessage?.trim() ?? '';
    return message.isEmpty ? '${result.errorCode}' : message;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_inRoom) {
      return ConferenceView(microphoneOn: true, cameraOn: true, onExited: (kind) => _exitKind = kind);
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4F5),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _userHeader(),
                _meetingEntries(),
                Expanded(child: _agendaCard()),
              ],
            ),
          ),
          if (_entering)
            const Positioned.fill(
              child: ColoredBox(color: Color(0x33000000), child: Center(child: CircularProgressIndicator())),
            ),
        ],
      ),
    );
  }

  Widget _userHeader() {
    return AnimatedBuilder(
      animation: LoginStore.shared,
      builder: (context, child) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
        child: Row(
          children: [
            ProfileImage(url: LoginStore.shared.loginState.loginUserInfo?.avatarURL ?? '', size: 32),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: _textPrimaryColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meetingEntries() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _meetingEntry(
              icon: 'assets/room_quick_meeting.svg',
              title: 'roomQuickMeeting',
              onTap: _createAndJoinRoom,
            ),
          ),
          Expanded(
            child: _meetingEntry(
              icon: 'assets/room_join_meeting.svg',
              title: 'roomJoinMeeting',
              onTap: _joinRoomByInput,
              onWhiteSquare: true,
            ),
          ),
          Expanded(
            child: _meetingEntry(
              icon: 'assets/room_schedule_meeting.svg',
              title: 'roomScheduleMeeting',
              onTap: () => _showMessage(AppStrings.of(context, 'notSupported')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _agendaCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 12,
                  decoration: BoxDecoration(color: _accentColor, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 8),
                Text(
                  AppStrings.of(context, 'roomAgenda'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _textPrimaryColor),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                AppStrings.of(context, 'roomAgendaEmpty'),
                style: const TextStyle(fontSize: 14, color: Color(0xFF636263)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meetingEntry({
    required String icon,
    required String title,
    required VoidCallback onTap,
    bool onWhiteSquare = false,
  }) {
    final label = AppStrings.of(context, title);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(_accentColor, Colors.white, 0.22)!, _accentColor],
                ),
              ),
              child: _meetingEntryIcon(icon, onWhiteSquare: onWhiteSquare),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _textPrimaryColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meetingEntryIcon(String icon, {required bool onWhiteSquare}) {
    if (onWhiteSquare) {
      return Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
        child: SvgPicture.asset(
          icon,
          width: 6,
          height: 6,
          colorFilter: const ColorFilter.mode(_accentColor, BlendMode.srcIn),
        ),
      );
    }
    return SvgPicture.asset(
      icon,
      width: 22,
      height: 22,
      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
    );
  }
}

class _RoomInputDialog extends StatefulWidget {
  const _RoomInputDialog({
    required this.title,
    required this.hint,
    required this.confirm,
    required this.maxLength,
    this.error,
    this.numberOnly = false,
  });

  final String title;
  final String hint;
  final String confirm;
  final int maxLength;
  final String? error;
  final bool numberOnly;

  @override
  State<_RoomInputDialog> createState() => _RoomInputDialogState();
}

class _RoomInputDialogState extends State<_RoomInputDialog> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _input.text.trim();
    if (value.isNotEmpty) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _input,
            autofocus: true,
            maxLength: widget.maxLength,
            keyboardType: widget.numberOnly ? TextInputType.number : TextInputType.text,
            textAlign: TextAlign.center,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(hintText: widget.hint, counterText: ''),
          ),
          if (widget.error != null)
            Text(
              widget.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFFFF3B30)),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppStrings.of(context, 'cancel'))),
        TextButton(onPressed: _input.text.trim().isEmpty ? null : _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
