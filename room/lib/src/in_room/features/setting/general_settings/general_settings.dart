import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/i18n/roomkit_locale.dart';

class GeneralSettings extends StatelessWidget {
  const GeneralSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsRow(
          title: l10n.settingsTheme,
          control: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _ThemeSelector(semanticsLabel: l10n.settingsTheme),
          ),
        ),
        _SettingsRow(
          title: l10n.settingsLanguage,
          control: const _LanguageSelect(),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.control});

  final String title;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  color: tokens.colors.foregroundPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 120, maxWidth: 240),
                child: SizedBox(width: double.infinity, child: control),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.semanticsLabel});

  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final isLight = tokens.isLight;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: semanticsLabel,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: tokens.colors.backgroundHover,
          borderRadius: BorderRadius.circular(tokens.radii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ThemeOption(
              label: l10n.settingsThemeLight,
              selected: isLight,
              onPressed: () =>
                  RoomKitTheme.update(themeMode: RoomKitThemeMode.light),
            ),
            _ThemeOption(
              label: l10n.settingsThemeDark,
              selected: !isLight,
              onPressed: () =>
                  RoomKitTheme.update(themeMode: RoomKitThemeMode.dark),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      builder: (context, _, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? tokens.colors.backgroundSurface : null,
          borderRadius: BorderRadius.circular(tokens.radii.pill),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF000000).withValues(alpha: 0.12),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: tokens.fontSizes.small,
            fontWeight: FontWeight.w400,
            height: 1.2,
            color: selected
                ? tokens.colors.foregroundPrimary
                : tokens.colors.foregroundSecondary,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}

class _LanguageSelect extends StatelessWidget {
  const _LanguageSelect();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<RoomKitLanguage>(
      valueListenable: RoomKitLocale.listenable,
      builder: (context, current, _) {
        return RoomKitSelect(
          size: RoomKitSelectSize.sm,
          value: current.name,
          options: [
            RoomKitSelectOption(
              value: RoomKitLanguage.zh.name,
              label: l10n.settingsLanguageZhCN,
            ),
            RoomKitSelectOption(
              value: RoomKitLanguage.en.name,
              label: l10n.settingsLanguageEnUS,
            ),
          ],
          onChanged: (value) {
            final language = RoomKitLanguage.values.asNameMap()[value];
            if (language != null) {
              RoomKitLocale.update(language);
            }
          },
        );
      },
    );
  }
}
