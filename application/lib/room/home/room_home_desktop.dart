import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import '../../common/app_strings.dart';
import '../../mine/settings/profile_image.dart';
import '../theme/room_theme.dart';

enum _DesktopLayoutTier { regular, narrow }

class RoomHomeDesktop extends StatefulWidget {
  const RoomHomeDesktop({
    super.key,
    required this.theme,
    required this.userName,
    required this.avatarURL,
    required this.busy,
    required this.microphoneOn,
    required this.cameraOn,
    required this.previewTestsActive,
    required this.currentLanguageCode,
    required this.onMicrophoneChanged,
    required this.onCameraChanged,
    required this.onToggleTheme,
    required this.onSelectLanguage,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
    this.onLogout,
  });

  final RoomPreTheme theme;
  final String userName;
  final String? avatarURL;
  final bool busy;
  final bool microphoneOn;
  final bool cameraOn;
  final bool previewTestsActive;
  final String currentLanguageCode;
  final ValueChanged<bool> onMicrophoneChanged;
  final ValueChanged<bool> onCameraChanged;
  final VoidCallback onToggleTheme;
  final ValueChanged<String> onSelectLanguage;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;
  final VoidCallback? onLogout;

  @override
  State<RoomHomeDesktop> createState() => _RoomHomeDesktopState();
}

class _RoomHomeDesktopState extends State<RoomHomeDesktop> {
  final GlobalKey _previewKey = GlobalKey();
  final GlobalKey _scheduleKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final width = MediaQuery.sizeOf(context).width;
    final tier = width > 900 ? _DesktopLayoutTier.regular : _DesktopLayoutTier.narrow;

    final preview = LocalPreView(
      key: _previewKey,
      userName: widget.userName,
      avatarURL: widget.avatarURL,
      fillHeight: tier == _DesktopLayoutTier.regular,
      microphoneOn: widget.microphoneOn,
      cameraOn: widget.cameraOn,
      previewTestsActive: widget.previewTestsActive,
      onMicrophoneChanged: widget.onMicrophoneChanged,
      onCameraChanged: widget.onCameraChanged,
    );

    final scheduleList = ScheduleView(key: _scheduleKey, onJoin: widget.onJoin);

    final joinSide = _DesktopJoinSide(
      theme: theme,
      busy: widget.busy,
      fillHeight: tier == _DesktopLayoutTier.regular,
      scheduleList: scheduleList,
      onCreate: widget.onCreate,
      onSchedule: widget.onSchedule,
      onJoin: widget.onJoin,
    );

    return Scaffold(
      backgroundColor: theme.canvas,
      body: Column(
        children: [
          _DesktopTopBar(
            theme: theme,
            userName: widget.userName,
            avatarURL: widget.avatarURL,
            currentLanguageCode: widget.currentLanguageCode,
            onToggleTheme: widget.onToggleTheme,
            onSelectLanguage: widget.onSelectLanguage,
            onLogout: widget.onLogout,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (tier == _DesktopLayoutTier.narrow) {
                  return ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 24,
                        children: [preview, joinSide],
                      ),
                    ),
                  );
                }

                final fullWidth = math.max(0.0, constraints.maxWidth - 48);
                final fullHeight = math.max(0.0, constraints.maxHeight - 48);
                final wideWidth = fullWidth * 0.75;
                final gridWidth = wideWidth > 1102 ? wideWidth : math.min(fullWidth, 1102.0);
                final gridHeight = math.max(fullHeight * 0.95, 560.0);
                final columns = _gridColumns(gridWidth - 24);
                return ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: fullHeight),
                      child: Center(
                        child: SizedBox(
                          width: gridWidth,
                          height: gridHeight,
                          child: OverflowBox(
                            alignment: Alignment.centerLeft,
                            maxWidth: double.infinity,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 24,
                              children: [
                                SizedBox(width: columns.left, child: preview),
                                SizedBox(width: columns.right, child: joinSide),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static ({double left, double right}) _gridColumns(double available) {
    const leftFr = 1.0;
    const rightFr = 0.9;
    const rightMin = 320.0;
    final right = math.max(rightMin, available * rightFr / (leftFr + rightFr));
    return (left: math.max(0.0, available - right), right: right);
  }
}

class _DesktopTopBar extends StatefulWidget {
  const _DesktopTopBar({
    required this.theme,
    required this.userName,
    required this.avatarURL,
    required this.currentLanguageCode,
    required this.onToggleTheme,
    required this.onSelectLanguage,
    this.onLogout,
  });

  final RoomPreTheme theme;
  final String userName;
  final String? avatarURL;
  final String currentLanguageCode;
  final VoidCallback onToggleTheme;
  final ValueChanged<String> onSelectLanguage;
  final VoidCallback? onLogout;

  @override
  State<_DesktopTopBar> createState() => _DesktopTopBarState();
}

class _DesktopTopBarState extends State<_DesktopTopBar> {
  final OverlayPortalController _languagePopover = OverlayPortalController();
  final LayerLink _languageLink = LayerLink();
  final Object _languageTapGroup = Object();

  final OverlayPortalController _profilePopover = OverlayPortalController();
  final LayerLink _profileLink = LayerLink();
  final Object _profileTapGroup = Object();

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    super.dispose();
  }

  void _syncKeyHandler() {
    if (_languagePopover.isShowing || _profilePopover.isShowing) {
      HardwareKeyboard.instance.removeHandler(_handleKey);
      HardwareKeyboard.instance.addHandler(_handleKey);
    } else {
      HardwareKeyboard.instance.removeHandler(_handleKey);
    }
  }

  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    if (_languagePopover.isShowing || _profilePopover.isShowing) {
      _setLanguageOpen(false);
      _setProfileOpen(false);
      return true;
    }
    return false;
  }

  void _setLanguageOpen(bool open) {
    if (open == _languagePopover.isShowing) return;
    if (open) {
      _setProfileOpen(false);
      _languagePopover.show();
    } else {
      _languagePopover.hide();
    }
    _syncKeyHandler();
    setState(() {});
  }

  void _setProfileOpen(bool open) {
    if (open == _profilePopover.isShowing) return;
    if (open) {
      _setLanguageOpen(false);
      _profilePopover.show();
    } else {
      _profilePopover.hide();
    }
    _syncKeyHandler();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final currentLangLabel = widget.currentLanguageCode == 'zh' ? '简体中文' : 'English';
    final themeTooltip = AppStrings.of(context, theme.isLight ? 'roomThemeToDark' : 'roomThemeToLight');

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: [
          Row(
            spacing: 10,
            children: [
              SizedBox.square(
                dimension: 32,
                child: Center(
                  child: SvgPicture.asset('assets/room_logo.svg', width: 24, excludeFromSemantics: true),
                ),
              ),
              Text(
                'TUIRoomKit',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.36,
                  color: theme.foregroundPrimary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            spacing: 12,
            children: [
              Tooltip(
                message: themeTooltip,
                child: _HoverButton(
                  theme: theme,
                  semanticsLabel: themeTooltip,
                  onPressed: widget.onToggleTheme,
                  builder: (hovered, active) => Container(
                    height: 36,
                    width: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: hovered ? theme.hover : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      theme.isLight ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                      size: 18,
                      color: hovered ? theme.foregroundPrimary : theme.foregroundSecondary,
                    ),
                  ),
                ),
              ),
              TapRegion(
                groupId: _languageTapGroup,
                onTapOutside: (_) => _setLanguageOpen(false),
                child: OverlayPortal(
                  controller: _languagePopover,
                  overlayChildBuilder: (_) => CompositedTransformFollower(
                    link: _languageLink,
                    targetAnchor: Alignment.bottomRight,
                    followerAnchor: Alignment.topRight,
                    offset: const Offset(0, 8),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TapRegion(
                        groupId: _languageTapGroup,
                        child: _LanguageMenu(
                          theme: theme,
                          currentLanguageCode: widget.currentLanguageCode,
                          onSelected: (code) {
                            _setLanguageOpen(false);
                            widget.onSelectLanguage(code);
                          },
                        ),
                      ),
                    ),
                  ),
                  child: CompositedTransformTarget(
                    link: _languageLink,
                    child: _HoverButton(
                      theme: theme,
                      semanticsLabel: AppStrings.of(context, 'roomSwitchLanguage'),
                      active: _languagePopover.isShowing,
                      onPressed: () => _setLanguageOpen(!_languagePopover.isShowing),
                      builder: (hovered, active) {
                        final fg = hovered || active ? theme.foregroundPrimary : theme.foregroundSecondary;
                        return Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: hovered || active ? theme.hover : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: [
                              Icon(Icons.language, size: 15, color: fg),
                              Text(
                                currentLangLabel,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg, height: 1),
                              ),
                              Icon(
                                _languagePopover.isShowing ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                size: 14,
                                color: fg,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              TapRegion(
                groupId: _profileTapGroup,
                onTapOutside: (_) => _setProfileOpen(false),
                child: OverlayPortal(
                  controller: _profilePopover,
                  overlayChildBuilder: (_) => CompositedTransformFollower(
                    link: _profileLink,
                    targetAnchor: Alignment.bottomRight,
                    followerAnchor: Alignment.topRight,
                    offset: const Offset(0, 8),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TapRegion(
                        groupId: _profileTapGroup,
                        child: _ProfileMenu(
                          theme: theme,
                          userName: widget.userName,
                          avatarURL: widget.avatarURL,
                          onLogout: widget.onLogout == null
                              ? null
                              : () {
                                  _setProfileOpen(false);
                                  widget.onLogout?.call();
                                },
                        ),
                      ),
                    ),
                  ),
                  child: CompositedTransformTarget(
                    link: _profileLink,
                    child: _HoverButton(
                      theme: theme,
                      semanticsLabel: widget.userName,
                      active: _profilePopover.isShowing,
                      onPressed: () => _setProfileOpen(!_profilePopover.isShowing),
                      builder: (hovered, active) => Container(
                        height: 36,
                        padding: const EdgeInsets.only(left: 4, right: 12),
                        decoration: BoxDecoration(
                          color: hovered || active ? theme.hover : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            ProfileImage(url: widget.avatarURL ?? '', size: 28),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 140),
                              child: Text(
                                widget.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: theme.foregroundPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({
    required this.theme,
    required this.currentLanguageCode,
    required this.onSelected,
  });

  final RoomPreTheme theme;
  final String currentLanguageCode;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: theme.surface,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isLight ? 0.1 : 0.45),
              offset: const Offset(0, 8),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            for (final entry in const [('zh', '简体中文'), ('en', 'English')])
              _LanguageOption(
                theme: theme,
                label: entry.$2,
                selected: currentLanguageCode == entry.$1,
                onPressed: () => onSelected(entry.$1),
              ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.theme,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final RoomPreTheme theme;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _HoverButton(
      theme: theme,
      semanticsLabel: label,
      onPressed: onPressed,
      builder: (hovered, _) {
        final highlighted = selected || hovered;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: highlighted ? theme.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: highlighted ? RoomPreTheme.accent : theme.foregroundPrimary,
            ),
          ),
        );
      },
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({
    required this.theme,
    required this.userName,
    required this.avatarURL,
    this.onLogout,
  });

  final RoomPreTheme theme;
  final String userName;
  final String? avatarURL;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.surface,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isLight ? 0.1 : 0.45),
              offset: const Offset(0, 8),
              blurRadius: 20,
            ),
            if (theme.isLight)
              const BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.06), offset: Offset(0, 1), blurRadius: 3),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              spacing: 10,
              children: [
                ProfileImage(url: avatarURL ?? '', size: 28),
                Expanded(
                  child: Text(
                    userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.foregroundPrimary),
                  ),
                ),
              ],
            ),
            if (onLogout != null)
              _HoverButton(
                theme: theme,
                semanticsLabel: AppStrings.of(context, 'logout'),
                onPressed: onLogout,
                builder: (hovered, _) => Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: RoomPreTheme.danger.withValues(alpha: hovered ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    AppStrings.of(context, 'logout'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: RoomPreTheme.danger),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DesktopJoinSide extends StatelessWidget {
  const _DesktopJoinSide({
    required this.theme,
    required this.busy,
    required this.fillHeight,
    required this.scheduleList,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
  });

  final RoomPreTheme theme;
  final bool busy;
  final bool fillHeight;
  final Widget scheduleList;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    final joinCard = _DesktopJoinCard(
      theme: theme,
      busy: busy,
      onCreate: onCreate,
      onSchedule: onSchedule,
      onJoin: onJoin,
    );
    if (!fillHeight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          joinCard,
          SizedBox(height: 400, child: scheduleList),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        joinCard,
        Expanded(child: scheduleList),
      ],
    );
  }
}

class _DesktopJoinCard extends StatefulWidget {
  const _DesktopJoinCard({
    required this.theme,
    required this.busy,
    required this.onCreate,
    required this.onSchedule,
    required this.onJoin,
  });

  final RoomPreTheme theme;
  final bool busy;
  final VoidCallback onCreate;
  final VoidCallback onSchedule;
  final ValueChanged<String> onJoin;

  @override
  State<_DesktopJoinCard> createState() => _DesktopJoinCardState();
}

class _DesktopJoinCardState extends State<_DesktopJoinCard> {
  final TextEditingController _roomID = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  bool get _canJoin => _roomID.text.trim().isNotEmpty && !widget.busy;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _roomID.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted && _focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _join() {
    if (_canJoin) {
      widget.onJoin(_roomID.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: _DesktopActionButton(
                      theme: theme,
                      isPrimary: true,
                      icon: Icons.videocam_outlined,
                      title: AppStrings.of(context, 'roomCreateTitle'),
                      subtitle: AppStrings.of(context, 'roomCreateSub'),
                      onPressed: widget.busy ? null : widget.onCreate,
                    ),
                  ),
                  Expanded(
                    child: _DesktopActionButton(
                      theme: theme,
                      isPrimary: false,
                      icon: Icons.calendar_today_outlined,
                      title: AppStrings.of(context, 'roomScheduleMeeting'),
                      subtitle: AppStrings.of(context, 'roomScheduleSub'),
                      onPressed: widget.busy ? null : widget.onSchedule,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Row(
            spacing: 12,
            children: [
              Expanded(child: Container(height: 1, color: theme.border)),
              Text(
                AppStrings.of(context, 'roomOrJoin'),
                style: TextStyle(fontSize: 12, color: theme.foregroundTertiary),
              ),
              Expanded(child: Container(height: 1, color: theme.border)),
            ],
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 52,
            padding: const EdgeInsets.only(left: 14, right: 7),
            decoration: BoxDecoration(
              color: theme.isLight ? const Color(0xFFF2F1F2) : const Color(0xFF050505),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _focused ? RoomPreTheme.accent : theme.border,
                width: _focused ? 1.5 : 1,
              ),
            ),
            child: Row(
              spacing: 10,
              children: [
                Icon(Icons.tag, size: 16, color: theme.foregroundTertiary),
                Expanded(
                  child: TextField(
                    controller: _roomID,
                    focusNode: _focusNode,
                    enabled: !widget.busy,
                    maxLength: 13,
                    style: TextStyle(fontSize: 14, color: theme.foregroundPrimary),
                    cursorColor: RoomPreTheme.accent,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      counterText: '',
                      border: InputBorder.none,
                      hintText: AppStrings.of(context, 'roomNumberPlaceholder'),
                      hintStyle: TextStyle(fontSize: 14, color: theme.foregroundTertiary),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _join(),
                  ),
                ),
                _DesktopJoinButton(theme: theme, onPressed: _canJoin ? _join : null),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopActionButton extends StatelessWidget {
  const _DesktopActionButton({
    required this.theme,
    required this.isPrimary,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final RoomPreTheme theme;
  final bool isPrimary;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return _HoverButton(
      theme: theme,
      semanticsLabel: '$title, $subtitle',
      onPressed: onPressed,
      builder: (isHovered, _) {
        final foreground = isPrimary ? RoomPreTheme.foregroundOnAccent : theme.foregroundPrimary;
        final background = isPrimary
            ? (isHovered ? RoomPreTheme.accentHover : RoomPreTheme.accent)
            : isHovered
                ? theme.accentSoft
                : theme.isLight
                    ? theme.raised
                    : theme.surface;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.ease,
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            border: Border.all(color: isPrimary ? Colors.transparent : theme.border, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            spacing: 12,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isPrimary ? RoomPreTheme.foregroundOnAccent.withValues(alpha: 0.22) : theme.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: isPrimary ? RoomPreTheme.foregroundOnAccent : RoomPreTheme.accent),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: foreground),
                    ),
                    const SizedBox(height: 2),
                    Opacity(
                      opacity: 0.75,
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: foreground),
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: isPrimary ? 0.7 : (isHovered ? 0.8 : 0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  transform: Matrix4.translationValues(isPrimary || isHovered ? 0 : -6, 0, 0),
                  child: Icon(Icons.arrow_forward, size: 16, color: foreground),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DesktopJoinButton extends StatelessWidget {
  const _DesktopJoinButton({required this.theme, required this.onPressed});

  final RoomPreTheme theme;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final label = AppStrings.of(context, 'roomJoinAction');
    return Tooltip(
      message: label,
      child: _HoverButton(
        theme: theme,
        semanticsLabel: label,
        onPressed: onPressed,
        builder: (isHovered, _) => Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? (isHovered ? RoomPreTheme.accentHover : RoomPreTheme.accent) : theme.hover,
            border: Border.all(color: enabled ? RoomPreTheme.accent : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: RoomPreTheme.accent.withValues(alpha: 0.35),
                      offset: const Offset(0, 4),
                      blurRadius: 11,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            Icons.arrow_forward,
            size: 16,
            color: enabled ? RoomPreTheme.foregroundOnAccent : theme.foregroundTertiary,
          ),
        ),
      ),
    );
  }
}

class _HoverButton extends StatefulWidget {
  const _HoverButton({
    required this.theme,
    required this.semanticsLabel,
    required this.builder,
    this.onPressed,
    this.active = false,
  });

  final RoomPreTheme theme;
  final String semanticsLabel;
  final Widget Function(bool isHovered, bool isActive) builder;
  final VoidCallback? onPressed;
  final bool active;

  @override
  State<_HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<_HoverButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticsLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) {
          if (enabled) setState(() => _hovered = true);
        },
        onExit: (_) {
          if (_hovered) setState(() => _hovered = false);
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: widget.builder(_hovered && enabled, widget.active),
          ),
        ),
      ),
    );
  }
}
