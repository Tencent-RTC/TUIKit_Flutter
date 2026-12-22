import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/language_button/language_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/theme_button/theme_button.dart';

const _logoAsset = 'lib/src/base/assets/icons/txcLogo.svg';

class PreconferenceTopBar extends StatefulWidget {
  const PreconferenceTopBar({
    super.key,
    required this.userName,
    required this.avatarURL,
    required this.onLogout,
  });

  final String userName;
  final String? avatarURL;
  final VoidCallback onLogout;

  @override
  State<PreconferenceTopBar> createState() => _PreconferenceTopBarState();
}

class _PreconferenceTopBarState extends State<PreconferenceTopBar> {
  final OverlayPortalController _profile = OverlayPortalController();
  final LayerLink _chipLink = LayerLink();
  final Object _tapRegionGroup = Object();

  bool get _isProfileOpen => _profile.isShowing;

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    super.dispose();
  }

  void _setProfileOpen(bool value) {
    if (value == _isProfileOpen) {
      return;
    }
    if (value) {
      HardwareKeyboard.instance.addHandler(_handleKey);
      _profile.show();
    } else {
      HardwareKeyboard.instance.removeHandler(_handleKey);
      _profile.hide();
    }
    setState(() {});
  }

  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !_isProfileOpen) {
      return false;
    }
    _setProfileOpen(false);
    return true;
  }

  void _logout() {
    _setProfileOpen(false);
    widget.onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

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
                  child: SvgPicture.asset(
                    _logoAsset,
                    width: 24,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              Text(
                'TUIRoomKit',
                style: TextStyle(
                  fontSize: tokens.fontSizes.extraLarge,
                  fontWeight: FontWeight.w600,
                  letterSpacing: tokens.fontSizes.extraLarge * -0.02,
                  color: tokens.colors.foregroundPrimary,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            spacing: 12,
            children: [
              const ThemeButton(),
              const LanguageButton(),
              TapRegion(
                groupId: _tapRegionGroup,
                onTapOutside: (_) => _setProfileOpen(false),
                child: OverlayPortal(
                  controller: _profile,
                  overlayChildBuilder: (context) => CompositedTransformFollower(
                    link: _chipLink,
                    targetAnchor: Alignment.bottomRight,
                    followerAnchor: Alignment.topRight,
                    offset: const Offset(0, 8),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TapRegion(
                        groupId: _tapRegionGroup,
                        child: _ProfilePanel(
                          userName: widget.userName,
                          avatarURL: widget.avatarURL,
                          onLogout: _logout,
                        ),
                      ),
                    ),
                  ),
                  child: CompositedTransformTarget(
                    link: _chipLink,
                    child: _UserChip(
                      userName: widget.userName,
                      avatarURL: widget.avatarURL,
                      isOpen: _isProfileOpen,
                      onPressed: () => _setProfileOpen(!_isProfileOpen),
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

class _UserChip extends StatelessWidget {
  const _UserChip({
    required this.userName,
    required this.avatarURL,
    required this.isOpen,
    required this.onPressed,
  });

  final String userName;
  final String? avatarURL;
  final bool isOpen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return RoomKitPressable(
      onPressed: onPressed,
      builder: (context, isHovered, _) => Container(
        height: 36,
        padding: const EdgeInsets.only(left: 4, right: 12),
        decoration: BoxDecoration(
          color: isHovered || isOpen ? tokens.colors.backgroundHover : null,
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            RoomKitAvatar(src: avatarURL, alt: userName, size: 28),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  fontWeight: FontWeight.w500,
                  color: tokens.colors.foregroundPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePanel extends StatelessWidget {
  const _ProfilePanel({
    required this.userName,
    required this.avatarURL,
    required this.onLogout,
  });

  final String userName;
  final String? avatarURL;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return Container(
      width: 240,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.backgroundSurface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(tokens.radii.panel),
        boxShadow: tokens.isLight
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.1),
                  offset: Offset(0, 8),
                  blurRadius: 19.919,
                ),
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.06),
                  offset: Offset(0, 1),
                  blurRadius: 2.598,
                ),
              ]
            : tokens.elevation.large,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              RoomKitAvatar(src: avatarURL, alt: userName, size: 28),
              Expanded(
                child: Text(
                  userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    fontWeight: FontWeight.w600,
                    color: colors.foregroundPrimary,
                  ),
                ),
              ),
            ],
          ),
          RoomKitPressable(
            onPressed: onLogout,
            builder: (context, isHovered, _) => Container(
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.danger.withValues(
                  alpha: colors.danger.a * (isHovered ? 0.18 : 0.12),
                ),
                borderRadius: BorderRadius.circular(tokens.radii.small),
              ),
              child: Text(
                AppLocalizations.of(context).preRoomLogout,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w500,
                  color: colors.danger,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
