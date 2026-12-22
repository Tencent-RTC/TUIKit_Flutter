import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../../common/app_strings.dart';
import '../../mine/settings/profile_image.dart';
import '../theme/room_theme.dart';

enum RoomMobileEntryMode { create, join }

class RoomHomeMobile extends StatelessWidget {
  const RoomHomeMobile({
    super.key,
    required this.theme,
    required this.userName,
    required this.avatarURL,
    required this.busy,
    required this.onOpenCreate,
    required this.onOpenJoin,
    required this.onSchedule,
    required this.onJoinFromSchedule,
  });

  final RoomPreTheme theme;
  final String userName;
  final String? avatarURL;
  final bool busy;
  final VoidCallback onOpenCreate;
  final VoidCallback onOpenJoin;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoinFromSchedule;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
              child: Row(
                spacing: 8,
                children: [
                  ProfileImage(url: avatarURL ?? '', size: 32),
                  Expanded(
                    child: Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: theme.foregroundPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MobileEntryCard(
                      theme: theme,
                      label: AppStrings.of(context, 'roomQuickMeeting'),
                      icon: SvgPicture.asset(
                        'assets/room_quick_meeting.svg',
                        width: 22,
                        height: 22,
                        colorFilter: const ColorFilter.mode(RoomPreTheme.foregroundOnAccent, BlendMode.srcIn),
                      ),
                      onTap: busy ? null : onOpenCreate,
                    ),
                  ),
                  Expanded(
                    child: _MobileEntryCard(
                      theme: theme,
                      label: AppStrings.of(context, 'roomJoinMeeting'),
                      icon: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: RoomPreTheme.foregroundOnAccent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: SvgPicture.asset(
                          'assets/room_join_meeting.svg',
                          width: 6,
                          height: 6,
                          colorFilter: const ColorFilter.mode(RoomPreTheme.accent, BlendMode.srcIn),
                        ),
                      ),
                      onTap: busy ? null : onOpenJoin,
                    ),
                  ),
                  Expanded(
                    child: _MobileEntryCard(
                      theme: theme,
                      label: AppStrings.of(context, 'roomScheduleMeeting'),
                      icon: SvgPicture.asset(
                        'assets/room_schedule_meeting.svg',
                        width: 22,
                        height: 22,
                        colorFilter: const ColorFilter.mode(RoomPreTheme.foregroundOnAccent, BlendMode.srcIn),
                      ),
                      onTap: busy ? null : onSchedule,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                child: ScheduleView(onJoin: onJoinFromSchedule),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileEntryCard extends StatelessWidget {
  const _MobileEntryCard({
    required this.theme,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final RoomPreTheme theme;
  final String label;
  final Widget icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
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
                  colors: [
                    Color.lerp(RoomPreTheme.accent, RoomPreTheme.foregroundOnAccent, 0.22)!,
                    RoomPreTheme.accent,
                  ],
                ),
              ),
              child: icon,
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.foregroundPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> pushRoomMobileEntryPage({
  required BuildContext context,
  required RoomPreTheme theme,
  required RoomMobileEntryMode mode,
  required String defaultMeetingName,
  required bool initialMicrophoneOn,
  required bool initialSpeakerOn,
  required bool initialCameraOn,
  required Future<bool> Function({
    required String input,
    required bool microphoneOn,
    required bool speakerOn,
    required bool cameraOn,
    required ValueChanged<bool> onLoadingChanged,
  })
  onSubmit,
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (pageContext, animation, secondaryAnimation) => _RoomMobileEntryPage(
        theme: theme,
        mode: mode,
        defaultMeetingName: defaultMeetingName,
        initialMicrophoneOn: initialMicrophoneOn,
        initialSpeakerOn: initialSpeakerOn,
        initialCameraOn: initialCameraOn,
        onSubmit: onSubmit,
      ),
      transitionsBuilder: (transitionContext, animation, secondaryAnimation, child) => SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Cubic(0.32, 0.72, 0, 1),
            reverseCurve: Curves.linear,
          ),
        ),
        child: child,
      ),
    ),
  );
}

class _RoomMobileEntryPage extends StatefulWidget {
  const _RoomMobileEntryPage({
    required this.theme,
    required this.mode,
    required this.defaultMeetingName,
    required this.initialMicrophoneOn,
    required this.initialSpeakerOn,
    required this.initialCameraOn,
    required this.onSubmit,
  });

  final RoomPreTheme theme;
  final RoomMobileEntryMode mode;
  final String defaultMeetingName;
  final bool initialMicrophoneOn;
  final bool initialSpeakerOn;
  final bool initialCameraOn;
  final Future<bool> Function({
    required String input,
    required bool microphoneOn,
    required bool speakerOn,
    required bool cameraOn,
    required ValueChanged<bool> onLoadingChanged,
  })
  onSubmit;

  @override
  State<_RoomMobileEntryPage> createState() => _RoomMobileEntryPageState();
}

class _RoomMobileEntryPageState extends State<_RoomMobileEntryPage> {
  final TextEditingController _input = TextEditingController();
  late bool _microphoneOn = widget.initialMicrophoneOn;
  late bool _speakerOn = widget.initialSpeakerOn;
  late bool _cameraOn = widget.initialCameraOn;
  bool _submitting = false;

  bool get _isCreate => widget.mode == RoomMobileEntryMode.create;

  @override
  void initState() {
    super.initState();
    if (_isCreate) {
      _input.text = widget.defaultMeetingName;
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final value = _input.text.trim();
    if (!_isCreate && value.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppStrings.of(context, 'roomEmptyRoomId'))));
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    var entered = false;
    try {
      entered = await widget.onSubmit(
        input: _isCreate && value.isEmpty ? widget.defaultMeetingName : value,
        microphoneOn: _microphoneOn,
        speakerOn: _speakerOn,
        cameraOn: _cameraOn,
        onLoadingChanged: (loading) {
          if (mounted && _submitting != loading) {
            setState(() => _submitting = loading);
          }
        },
      );
    } finally {
      if (mounted) {
        if (entered) {
          Navigator.of(context).pop();
        } else if (_submitting) {
          setState(() => _submitting = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final title = AppStrings.of(context, _isCreate ? 'roomCreateTitle' : 'roomJoinMeeting');
    final inputLabel = AppStrings.of(context, _isCreate ? 'roomMeetingNameLabel' : 'roomMeetingNumber');
    final placeholder = _isCreate ? widget.defaultMeetingName : AppStrings.of(context, 'roomNumberPlaceholder');
    final maxLength = _isCreate ? 64 : 13;
    final keyboardType = _isCreate ? TextInputType.text : TextInputType.number;

    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        backgroundColor: theme.canvas,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 52,
                      color: theme.surface,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Stack(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Semantics(
                              button: true,
                              label: AppStrings.of(context, 'roomBack'),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _submitting ? null : () => Navigator.of(context).maybePop(),
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    Icons.chevron_left,
                                    size: 26,
                                    color: theme.foregroundPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: theme.foregroundPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Column(
                          children: [
                            _MobileFormGroup(
                              theme: theme,
                              children: [
                                SizedBox(
                                  height: 56,
                                  child: Row(
                                    spacing: 16,
                                    children: [
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(minWidth: 88),
                                        child: Text(
                                          inputLabel,
                                          style: TextStyle(fontSize: 15, color: theme.foregroundPrimary),
                                        ),
                                      ),
                                      Expanded(
                                        child: TextField(
                                          controller: _input,
                                          enabled: !_submitting,
                                          textAlign: TextAlign.end,
                                          keyboardType: keyboardType,
                                          style: TextStyle(fontSize: 15, color: theme.foregroundSecondary),
                                          cursorColor: RoomPreTheme.accent,
                                          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                                          decoration: InputDecoration(
                                            isCollapsed: true,
                                            border: InputBorder.none,
                                            contentPadding: EdgeInsets.zero,
                                            hintText: placeholder,
                                            hintStyle: TextStyle(fontSize: 15, color: theme.foregroundTertiary),
                                          ),
                                          onSubmitted: (_) => _submit(),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _MobileFormGroup(
                              theme: theme,
                              children: [
                                _MobileSwitchRow(
                                  theme: theme,
                                  label: AppStrings.of(context, 'roomEnableMic'),
                                  checked: _microphoneOn,
                                  onChanged: _submitting ? null : (v) => setState(() => _microphoneOn = v),
                                ),
                                _MobileSwitchRow(
                                  theme: theme,
                                  label: AppStrings.of(context, 'roomEnableSpeaker'),
                                  checked: _speakerOn,
                                  onChanged: _submitting ? null : (v) => setState(() => _speakerOn = v),
                                ),
                                _MobileSwitchRow(
                                  theme: theme,
                                  label: AppStrings.of(context, 'roomEnableVideo'),
                                  checked: _cameraOn,
                                  onChanged: _submitting ? null : (v) => setState(() => _cameraOn = v),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: RoomPreTheme.accent,
                            foregroundColor: RoomPreTheme.foregroundOnAccent,
                            disabledBackgroundColor: RoomPreTheme.accent.withValues(alpha: 0.7),
                            disabledForegroundColor: RoomPreTheme.foregroundOnAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(RoomPreTheme.foregroundOnAccent),
                                  ),
                                )
                              : Text(title),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileFormGroup extends StatelessWidget {
  const _MobileFormGroup({required this.theme, required this.children});

  final RoomPreTheme theme;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(color: theme.surface, borderRadius: BorderRadius.circular(14)),
      child: Column(children: children),
    );
  }
}

class _MobileSwitchRow extends StatelessWidget {
  const _MobileSwitchRow({
    required this.theme,
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final RoomPreTheme theme;
  final String label;
  final bool checked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 88),
            child: Text(label, style: TextStyle(fontSize: 15, color: theme.foregroundPrimary)),
          ),
          const Spacer(),
          CupertinoSwitch(
            value: checked,
            activeTrackColor: RoomPreTheme.accent,
            inactiveTrackColor: theme.isLight ? null : theme.surfaceSecondary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
