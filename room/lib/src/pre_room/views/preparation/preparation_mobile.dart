import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/pre_room/views/schedule_view/schedule_view.dart';

enum _PreScreen { create, join }

class PreparationMobile extends StatefulWidget {
  const PreparationMobile({
    super.key,
    required this.busy,
    required this.userName,
    required this.avatarURL,
    required this.microphoneOn,
    required this.speakerOn,
    required this.cameraOn,
    required this.onMicrophoneChanged,
    required this.onSpeakerChanged,
    required this.onCameraChanged,
    required this.onCreate,
    required this.onJoin,
    required this.onSchedule,
    this.onOpenSettings,
    this.onLogout,
  });

  final bool busy;
  final String userName;
  final String? avatarURL;
  final bool microphoneOn;
  final bool speakerOn;
  final bool cameraOn;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onSpeakerChanged;
  final ValueChanged<bool> onCameraChanged;
  final ValueChanged<String> onCreate;
  final ValueChanged<String> onJoin;
  final VoidCallback onSchedule;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  @override
  State<PreparationMobile> createState() => _PreparationMobileState();
}

class _PreparationMobileState extends State<PreparationMobile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..addStatusListener(_onTransitionEnd);

  late final Animation<double> _progress = CurvedAnimation(
    parent: _transition,
    curve: const Cubic(0.32, 0.72, 0, 1),
    reverseCurve: Curves.linear,
  );

  _PreScreen? _form;
  bool _profileOpen = false;

  @override
  void dispose() {
    _transition.dispose();
    super.dispose();
  }

  void _onTransitionEnd(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _form != null) {
      setState(() => _form = null);
    }
  }

  void _openForm(_PreScreen screen) {
    if (_form != null || widget.busy) {
      return;
    }
    final reduceMotion = RoomKitTheme.tokens.reduceMotion;
    _transition.duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 420);
    _transition.reverseDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);
    setState(() => _form = screen);
    _transition.forward();
  }

  void _closeForm() {
    if (_form != null) {
      _transition.reverse();
    }
  }

  void _onBack() {
    if (_profileOpen) {
      setState(() => _profileOpen = false);
      return;
    }
    _closeForm();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final defaultMeetingName = l10n.preRoomQuickMeetingName(widget.userName);

    return PopScope(
      canPop: _form == null && !_profileOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onBack();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          color: tokens.colors.backgroundCanvas,
          child: SafeArea(
            child: DefaultTextStyle.merge(
              style: TextStyle(
                color: tokens.colors.foregroundPrimary,
                decoration: TextDecoration.none,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PreScreenStack(
                    animation: _progress,
                    busy: widget.busy,
                    loadingTip: l10n.roomEntryJoining,
                    home: _HomeScreen(
                      userName: widget.userName,
                      avatarURL: widget.avatarURL,
                      onAvatarTap: () => setState(() => _profileOpen = true),
                      onOpenCreate: () => _openForm(_PreScreen.create),
                      onOpenJoin: () => _openForm(_PreScreen.join),
                      onSchedule: widget.onSchedule,
                      onJoin: widget.onJoin,
                    ),
                    form: switch (_form) {
                      null => null,
                      final screen => _FormScreen(
                        screen: screen,
                        busy: widget.busy,
                        microphoneOn: widget.microphoneOn,
                        speakerOn: widget.speakerOn,
                        cameraOn: widget.cameraOn,
                        defaultMeetingName: defaultMeetingName,
                        onMicrophoneChanged: widget.onMicrophoneChanged,
                        onSpeakerChanged: widget.onSpeakerChanged,
                        onCameraChanged: widget.onCameraChanged,
                        onCreate: widget.onCreate,
                        onJoin: widget.onJoin,
                        onBack: _closeForm,
                      ),
                    },
                  ),
                  RoomKitPopup(
                    open: _profileOpen,
                    onClose: (_) => setState(() => _profileOpen = false),
                    child: _ProfileActions(
                      onOpenSettings: () {
                        setState(() => _profileOpen = false);
                        widget.onOpenSettings?.call();
                      },
                      onLogout: () {
                        setState(() => _profileOpen = false);
                        widget.onLogout?.call();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreScreenStack extends StatelessWidget {
  const _PreScreenStack({
    required this.animation,
    required this.busy,
    required this.loadingTip,
    required this.home,
    required this.form,
  });

  final Animation<double> animation;
  final bool busy;
  final String loadingTip;
  final Widget home;
  final Widget? form;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final width = constraints.maxWidth;
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.translate(
                  offset: Offset(-width * 0.3 * animation.value, 0),
                  child: home,
                ),
                if (form != null)
                  Transform.translate(
                    offset: Offset(width * (1 - animation.value), 0),
                    child: form,
                  ),
                if (busy) Positioned.fill(child: _JoinLoading(tip: loadingTip)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _JoinLoading extends StatelessWidget {
  const _JoinLoading({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      child: ColoredBox(
        color: RoomKitTheme.of(context).colors.backgroundOverlay,
        child: Center(
          child: RoomKitLoading(variant: RoomKitLoadingVariant.card, tip: tip),
        ),
      ),
    );
  }
}

const _quickMeetingGlyph =
    '<svg viewBox="0 0 24 24"><rect x="1.8" y="5.4" width="13.6" height="13.2" '
    'rx="3.8" fill="currentColor"/><path d="M16.4 8.2c0-.52.3-1 .78-1.22l3.42-1.5'
    'A1.15 1.15 0 0 1 22.2 6.6v10.8c0 .86-.92 1.42-1.7 1.1l-3.42-1.5a1.35 1.35 0 0 '
    '1-.78-1.22V8.2Z" fill="currentColor"/></svg>';

const _joinGlyph =
    '<svg viewBox="0 0 6 6"><path fill="currentColor" '
    'd="M2.4 0h1.2v6H2.4zM0 2.4h6v1.2H0z"/></svg>';

const _scheduleGlyph =
    '<svg viewBox="0 0 16 16"><path fill-rule="evenodd" clip-rule="evenodd" '
    'd="M5 1.5H6.2V2.8H9.8V1.5H11V2.8H13C13.8284 2.8 14.5 3.47157 14.5 4.3V13.5'
    'C14.5 14.3284 13.8284 15 13 15H3C2.17157 15 1.5 14.3284 1.5 13.5V4.3'
    'C1.5 3.47157 2.17157 2.8 3 2.8H5V1.5ZM3 6.2H13V13.5H3V6.2ZM4.3 7.5H5.9V9.1'
    'H4.3V7.5ZM7.2 7.5H8.8V9.1H7.2V7.5ZM10.1 7.5H11.7V9.1H10.1V7.5ZM4.3 10.4'
    'H5.9V12H4.3V10.4ZM7.2 10.4H8.8V12H7.2V10.4ZM10.1 10.4H11.7V12H10.1V10.4Z" '
    'fill="currentColor"/></svg>';

class _HomeScreen extends StatelessWidget {
  const _HomeScreen({
    required this.userName,
    required this.avatarURL,
    required this.onAvatarTap,
    required this.onOpenCreate,
    required this.onOpenJoin,
    required this.onSchedule,
    required this.onJoin,
  });

  final String userName;
  final String? avatarURL;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenCreate;
  final VoidCallback onOpenJoin;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Greeting(
          userName: userName,
          avatarURL: avatarURL,
          onAvatarTap: onAvatarTap,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: _EntryCard(
                  label: l10n.preRoomQuickMeeting,
                  icon: SvgPicture.string(
                    _quickMeetingGlyph,
                    width: 22,
                    height: 22,
                    colorFilter: ColorFilter.mode(
                      colors.foregroundOnAccent,
                      BlendMode.srcIn,
                    ),
                  ),
                  onPressed: onOpenCreate,
                ),
              ),
              Expanded(
                child: _EntryCard(
                  label: l10n.preRoomJoin,
                  icon: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.foregroundOnAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: SvgPicture.string(
                      _joinGlyph,
                      width: 6,
                      height: 6,
                      colorFilter: ColorFilter.mode(
                        colors.accent,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  onPressed: onOpenJoin,
                ),
              ),
              Expanded(
                child: _EntryCard(
                  label: l10n.preRoomScheduleTitle,
                  icon: SvgPicture.string(
                    _scheduleGlyph,
                    width: 22,
                    height: 22,
                    colorFilter: ColorFilter.mode(
                      colors.foregroundOnAccent,
                      BlendMode.srcIn,
                    ),
                  ),
                  onPressed: onSchedule,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: ScheduleView(onJoin: onJoin),
          ),
        ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.userName,
    required this.avatarURL,
    required this.onAvatarTap,
  });

  final String userName;
  final String? avatarURL;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      child: Row(
        spacing: 8,
        children: [
          RoomKitPressable(
            onPressed: onAvatarTap,
            semanticsLabel: userName,
            builder: (context, _, isPressed) => Opacity(
              opacity: isPressed ? 0.72 : 1,
              child: RoomKitAvatar(src: avatarURL, alt: userName, size: 32),
            ),
          ),
          Expanded(
            child: Text(
              userName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.extraLarge,
                fontWeight: FontWeight.w600,
                color: tokens.colors.foregroundPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Opacity(
        opacity: isPressed ? 0.82 : 1,
        child: Column(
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
                    Color.lerp(colors.accent, colors.foregroundOnAccent, 0.22)!,
                    colors.accent,
                  ],
                ),
              ),
              child: icon,
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                fontWeight: FontWeight.w600,
                color: colors.foregroundPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormScreen extends StatefulWidget {
  const _FormScreen({
    required this.screen,
    required this.busy,
    required this.microphoneOn,
    required this.speakerOn,
    required this.cameraOn,
    required this.defaultMeetingName,
    required this.onMicrophoneChanged,
    required this.onSpeakerChanged,
    required this.onCameraChanged,
    required this.onCreate,
    required this.onJoin,
    required this.onBack,
  });

  final _PreScreen screen;
  final bool busy;
  final bool microphoneOn;
  final bool speakerOn;
  final bool cameraOn;
  final String defaultMeetingName;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onSpeakerChanged;
  final ValueChanged<bool> onCameraChanged;
  final ValueChanged<String> onCreate;
  final ValueChanged<String> onJoin;
  final VoidCallback onBack;

  @override
  State<_FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<_FormScreen> {
  final TextEditingController _text = TextEditingController();

  bool get _isCreate => widget.screen == _PreScreen.create;

  @override
  void initState() {
    super.initState();
    if (_isCreate) {
      _text.text = widget.defaultMeetingName;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _text.text.trim();
    if (_isCreate) {
      widget.onCreate(value.isEmpty ? widget.defaultMeetingName : value);
      return;
    }
    if (value.isEmpty) {
      RoomKitToast.show(
        context,
        message: AppLocalizations.of(context).preRoomEmptyRoomId,
        type: RoomKitToastType.error,
      );
      return;
    }
    widget.onJoin(value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final title = _isCreate ? l10n.preRoomCreateTitle : l10n.preRoomJoin;
    final inputLabel = _isCreate
        ? l10n.preRoomMeetingName
        : l10n.preRoomRoomIdLabel;
    final placeholder = _isCreate
        ? widget.defaultMeetingName
        : l10n.preRoomRoomIdPlaceholder;
    final maxLength = _isCreate ? 64 : 13;
    final keyboardType = _isCreate ? TextInputType.text : TextInputType.number;
    return ColoredBox(
      color: tokens.colors.backgroundCanvas,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SubPageNav(title: title, onBack: widget.onBack),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: [
                    _FormGroup(
                      children: [
                        _InputRow(
                          label: inputLabel,
                          field: _InlineInput(
                            controller: _text,
                            placeholder: placeholder,
                            maxLength: maxLength,
                            keyboardType: keyboardType,
                            disabled: widget.busy,
                            onSubmitted: (_) => _submit(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _FormGroup(
                      children: [
                        _SwitchRow(
                          label: l10n.deviceMicOpen,
                          checked: widget.microphoneOn,
                          onChanged: widget.onMicrophoneChanged,
                        ),
                        _SwitchRow(
                          label: l10n.preRoomEnableSpeaker,
                          checked: widget.speakerOn,
                          onChanged: widget.onSpeakerChanged,
                        ),
                        _SwitchRow(
                          label: l10n.preRoomEnableVideo,
                          checked: widget.cameraOn,
                          onChanged: widget.onCameraChanged,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _SubmitButton(label: title, busy: widget.busy, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

class _SubPageNav extends StatelessWidget {
  const _SubPageNav({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      height: 52,
      color: tokens.colors.backgroundSurface,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: RoomKitPressable(
              onPressed: onBack,
              semanticsLabel: AppLocalizations.of(context).preRoomBack,
              builder: (context, _, isPressed) => Opacity(
                opacity: isPressed ? 0.72 : 1,
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 1,
                      child: RoomKitIcon(
                        name: RoomKitIconName.collapse,
                        size: 22,
                        color: tokens.colors.foregroundPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Text(
              title,
              style: TextStyle(
                fontSize: tokens.fontSizes.extraLarge,
                fontWeight: FontWeight.w600,
                color: tokens.colors.foregroundPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActions extends StatelessWidget {
  const _ProfileActions({required this.onOpenSettings, required this.onLogout});

  final VoidCallback onOpenSettings;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProfileAction(label: l10n.settingsTitle, onPressed: onOpenSettings),
          const SizedBox(height: 8),
          _ProfileAction(
            label: l10n.preRoomLogout,
            danger: true,
            onPressed: onLogout,
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Opacity(
        opacity: isPressed ? 0.72 : 1,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: danger ? colors.dangerSoft : colors.backgroundHover,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: tokens.fontSizes.large,
              fontWeight: FontWeight.w600,
              color: danger ? colors.danger : colors.foregroundPrimary,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

class _FormGroup extends StatelessWidget {
  const _FormGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.colors.backgroundSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }
}

class _InputRow extends StatelessWidget {
  const _InputRow({required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return SizedBox(
      height: 56,
      child: Row(
        spacing: 16,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 88),
            child: Text(
              label,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                color: tokens.colors.foregroundPrimary,
              ),
            ),
          ),
          Expanded(child: field),
        ],
      ),
    );
  }
}

class _InlineInput extends StatelessWidget {
  const _InlineInput({
    required this.controller,
    required this.placeholder,
    required this.maxLength,
    required this.keyboardType,
    required this.disabled,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final String placeholder;
  final int maxLength;
  final TextInputType keyboardType;
  final bool disabled;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final style = TextStyle(
      fontSize: tokens.fontSizes.large,
      color: colors.foregroundSecondary,
    );
    return SizedBox(
      height: 32,
      child: Center(
        child: TextField(
          controller: controller,
          enabled: !disabled,
          textAlign: TextAlign.end,
          style: style,
          cursorColor: colors.accent,
          keyboardType: keyboardType,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: placeholder,
            hintStyle: style.copyWith(color: colors.foregroundTertiary),
          ),
          onSubmitted: onSubmitted,
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 88),
            child: Text(
              label,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                color: tokens.colors.foregroundPrimary,
              ),
            ),
          ),
          const Spacer(),
          RoomKitSwitch(
            size: RoomKitSwitchSize.lg,
            checked: checked,
            onChanged: onChanged,
            semanticsLabel: label,
          ),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: RoomKitButton(
          variant: RoomKitButtonVariant.primary,
          onPressed: busy ? null : onPressed,
          child: Text(label),
        ),
      ),
    );
  }
}
