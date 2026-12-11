import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/toolbar_button/toolbar_button.dart';

class SettingButton extends StatelessWidget {
  const SettingButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ToolbarButton(
      icon: const RoomKitIcon(name: RoomKitIconName.settings),
      label: AppLocalizations.of(context).settingsTitle,
      onPressed: onPressed,
    );
  }
}
