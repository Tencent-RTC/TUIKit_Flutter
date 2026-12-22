import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class TabIcon extends StatelessWidget {
  final TabIconType iconType;

  final bool isActive;

  final double size;

  final Color activeColor;

  final Color inactiveColor;

  const TabIcon({
    Key? key,
    required this.iconType,
    required this.isActive,
    this.size = 28,
    required this.activeColor,
    required this.inactiveColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final selectedPath = iconType.selectedAssetPath;
    if (isActive && selectedPath != null) {
      return SvgPicture.asset(
        selectedPath,
        width: size,
        height: size,
        theme: SvgTheme(currentColor: activeColor),
      );
    }
    return SvgPicture.asset(
      iconType.assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        isActive ? activeColor : inactiveColor,
        BlendMode.srcIn,
      ),
    );
  }
}

enum TabIconType {
  ai,
  chats,
  contact,
  settings;

  String get assetPath {
    switch (this) {
      case TabIconType.ai:
        return 'assets/tab/tab_ai.svg';
      case TabIconType.chats:
        return 'assets/tab/tab_chats.svg';
      case TabIconType.contact:
        return 'assets/tab/tab_contacts.svg';
      case TabIconType.settings:
        return 'assets/tab/tab_settings.svg';
    }
  }

  String? get selectedAssetPath {
    switch (this) {
      case TabIconType.ai:
        return 'assets/tab/tab_ai_selected.svg';
      case TabIconType.chats:
        return 'assets/tab/tab_chats_selected.svg';
      case TabIconType.contact:
        return 'assets/tab/tab_contacts_selected.svg';
      case TabIconType.settings:
        return 'assets/tab/tab_settings_selected.svg';
    }
  }
}