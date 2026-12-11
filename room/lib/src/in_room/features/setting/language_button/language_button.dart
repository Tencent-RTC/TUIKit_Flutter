import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/i18n/roomkit_locale.dart';
import 'package:tencent_conference_uikit/src/in_room/common/top_bar_button/top_bar_button.dart';

class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.compact = false});

  final bool compact;

  static String _languageName(
    AppLocalizations l10n,
    RoomKitLanguage language,
  ) => switch (language) {
    RoomKitLanguage.zh => l10n.settingsLanguageZhCN,
    RoomKitLanguage.en => l10n.settingsLanguageEnUS,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomKitTheme.of(context);

    return ValueListenableBuilder<RoomKitLanguage>(
      valueListenable: RoomKitLocale.listenable,
      builder: (context, current, _) => TopBarButton(
        semanticsLabel: l10n.switchLanguage,
        compact: compact,
        dropdownAlignment: RoomKitPopoverAlignment.end,
        dropdown: (close) => [
          for (final language in RoomKitLanguage.values)
            _LanguageOption(
              label: _languageName(l10n, language),
              isSelected: language == current,
              onPressed: () {
                RoomKitLocale.update(language);
                close();
              },
            ),
        ],
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const RoomKitIcon(name: RoomKitIconName.globe, size: 14),
              Text(
                _languageName(l10n, current),
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
              ),
              const _Caret(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Caret extends StatelessWidget {
  const _Caret();

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: TopBarButton.isDropdownOpenOf(context) ? 2 : 0,
      child: const RoomKitIcon(name: RoomKitIconName.collapse, size: 10),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      selected: isSelected,
      builder: (context, isHovered, _) {
        final isHighlighted = isSelected || isHovered;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isHighlighted ? colors.accentSoft : null,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: tokens.fontSizes.small,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: isHighlighted ? colors.accent : colors.foregroundPrimary,
            ),
          ),
        );
      },
    );
  }
}
