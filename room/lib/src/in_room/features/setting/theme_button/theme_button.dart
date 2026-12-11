import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/top_bar_button/top_bar_button.dart';

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLight = RoomKitTheme.of(context).isLight;
    final actionLabel = isLight
        ? l10n.settingsThemeToDark
        : l10n.settingsThemeToLight;

    return TopBarButton(
      semanticsLabel: actionLabel,
      tooltip: compact ? l10n.settingsTheme : actionLabel,
      compact: compact,
      onPressed: () => RoomKitTheme.update(
        themeMode: isLight ? RoomKitThemeMode.dark : RoomKitThemeMode.light,
      ),
      child: RoomKitIcon(
        name: isLight ? RoomKitIconName.sun : RoomKitIconName.moon,
        size: compact ? 15 : 16,
      ),
    );
  }
}
