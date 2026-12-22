import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/i18n/roomkit_locale.dart';

enum _SettingsPage { root, resolution, language, theme }

class SettingsDialogMobile extends StatefulWidget {
  const SettingsDialogMobile({super.key});

  static Future<void> open(BuildContext context) {
    final reduceMotion = RoomKitTheme.tokens.reduceMotion;
    final navigator = Navigator.of(context);
    final callerThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );
    return navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 420),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) =>
            callerThemes.wrap(const SettingsDialogMobile()),
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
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

  @override
  State<SettingsDialogMobile> createState() => _SettingsDialogMobileState();
}

class _SettingsDialogMobileState extends State<SettingsDialogMobile> {
  _SettingsPage _page = _SettingsPage.root;

  void _back() {
    if (_page == _SettingsPage.root) {
      Navigator.of(context).pop();
      return;
    }
    _popPage();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: _page == _SettingsPage.root,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popPage();
        }
      },
      child: Material(
        color: tokens.colors.backgroundCanvas,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SettingsNav(title: _pageTitle(l10n), onBack: _back),
              Expanded(child: _pageBody()),
            ],
          ),
        ),
      ),
    );
  }

  String _pageTitle(AppLocalizations l10n) => switch (_page) {
    _SettingsPage.root => l10n.settingsTitle,
    _SettingsPage.resolution => l10n.settingsResolution,
    _SettingsPage.language => l10n.settingsLanguage,
    _SettingsPage.theme => l10n.settingsTheme,
  };

  Widget _pageBody() => switch (_page) {
    _SettingsPage.root => _SettingsRoot(
      onPick: (page) => setState(() => _page = page),
    ),
    _SettingsPage.resolution => _ResolutionPage(onDone: _popPage),
    _SettingsPage.language => _LanguagePage(onDone: _popPage),
    _SettingsPage.theme => _ThemePage(onDone: _popPage),
  };

  void _popPage() => setState(() => _page = _SettingsPage.root);
}

class _SettingsNav extends StatelessWidget {
  const _SettingsNav({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 52,
      color: tokens.colors.backgroundSurface,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 72),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.extraLarge,
                fontWeight: FontWeight.w600,
                color: tokens.colors.foregroundPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          PositionedDirectional(
            start: 8,
            child: RoomKitPressable(
              onPressed: onBack,
              semanticsLabel: l10n.preRoomBack,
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
        ],
      ),
    );
  }
}

class _SettingsRoot extends StatelessWidget {
  const _SettingsRoot({required this.onPick});

  final ValueChanged<_SettingsPage> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupLabel(l10n.settingsTabVideo),
          _Section(
            children: [
              const _MirrorRow(),
              _ResolutionRow(onTap: () => onPick(_SettingsPage.resolution)),
            ],
          ),
          _GroupLabel(l10n.settingsTabGeneral),
          _Section(
            children: [
              _LanguageRow(onTap: () => onPick(_SettingsPage.language)),
              _ThemeRow(onTap: () => onPick(_SettingsPage.theme)),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: tokens.fontSizes.small,
          fontWeight: FontWeight.w500,
          height: 1.4,
          color: tokens.colors.foregroundTertiary,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.colors.backgroundSurface,
        borderRadius: BorderRadius.circular(tokens.radii.panel),
      ),
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const _RowDivider(),
            child,
          ],
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: SizedBox(
        height: 0.5,
        child: ColoredBox(color: RoomKitTheme.of(context).colors.border),
      ),
    );
  }
}

class _MirrorRow extends StatelessWidget {
  const _MirrorRow();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final device = DeviceStore.shared.state;
    return ListenableBuilder(
      listenable: Listenable.merge([
        device.localMirrorType,
        device.isFrontCamera,
      ]),
      builder: (context, _) {
        final isBackCamera = !device.isFrontCamera.value;
        final mirrored = switch (device.localMirrorType.value) {
          MirrorType.enable => true,
          MirrorType.disable => false,
          MirrorType.auto => device.isFrontCamera.value,
        };
        return Opacity(
          opacity: isBackCamera ? 0.45 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      _RowLabel(l10n.settingsMirror),
                      Text(
                        l10n.settingsMirrorDesc,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.small,
                          height: 1.4,
                          color: tokens.colors.foregroundTertiary,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
                RoomKitSwitch(
                  checked: !isBackCamera && mirrored,
                  disabled: isBackCamera,
                  size: RoomKitSwitchSize.lg,
                  semanticsLabel: l10n.settingsMirror,
                  onChanged: (value) => DeviceStore.shared.switchMirror(
                    value ? MirrorType.enable : MirrorType.disable,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ResolutionRow extends StatelessWidget {
  const _ResolutionRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<VideoQuality>(
      valueListenable: DeviceStore.shared.state.localVideoQuality,
      builder: (context, quality, _) => _ValueRow(
        label: l10n.settingsResolution,
        value: _qualityLabel(quality, l10n),
        onTap: onTap,
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<RoomKitLanguage>(
      valueListenable: RoomKitLocale.listenable,
      builder: (context, language, _) => _ValueRow(
        label: l10n.settingsLanguage,
        value: language == RoomKitLanguage.zh
            ? l10n.settingsLanguageZhCN
            : l10n.settingsLanguageEnUS,
        onTap: onTap,
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  const _ThemeRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return _ValueRow(
      label: l10n.settingsTheme,
      value: tokens.isLight ? l10n.settingsThemeLight : l10n.settingsThemeDark,
      onTap: onTap,
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Text(
      label,
      style: TextStyle(
        fontSize: tokens.fontSizes.large,
        height: 1.4,
        color: tokens.colors.foregroundPrimary,
        decoration: TextDecoration.none,
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: onTap,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: isPressed ? tokens.colors.backgroundPressed : null,
        child: Row(
          spacing: 12,
          children: [
            Expanded(child: _RowLabel(label)),
            Text(
              value,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                color: tokens.colors.foregroundSecondary,
                decoration: TextDecoration.none,
              ),
            ),
            RotatedBox(
              quarterTurns: 3,
              child: RoomKitIcon(
                name: RoomKitIconName.collapse,
                size: 16,
                color: tokens.colors.foregroundTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResolutionPage extends StatelessWidget {
  const _ResolutionPage({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = <(String, String)>[
      (VideoQuality.quality1080P.name, l10n.settingsQuality1080P),
      (VideoQuality.quality720P.name, l10n.settingsQuality720P),
      (VideoQuality.quality540P.name, l10n.settingsQuality540P),
      (VideoQuality.quality360P.name, l10n.settingsQuality360P),
    ];
    return ValueListenableBuilder<VideoQuality>(
      valueListenable: DeviceStore.shared.state.localVideoQuality,
      builder: (context, quality, _) => _OptionsPage(
        options: options,
        selected: quality.name,
        onSelect: (value) {
          for (final option in options) {
            if (option.$1 != value) {
              continue;
            }
            DeviceStore.shared.updateVideoQuality(
              VideoQuality.values.firstWhere((item) => item.name == value),
            );
          }
          onDone();
        },
      ),
    );
  }
}

class _LanguagePage extends StatelessWidget {
  const _LanguagePage({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder<RoomKitLanguage>(
      valueListenable: RoomKitLocale.listenable,
      builder: (context, language, _) => _OptionsPage(
        options: <(String, String)>[
          (RoomKitLanguage.zh.name, l10n.settingsLanguageZhCN),
          (RoomKitLanguage.en.name, l10n.settingsLanguageEnUS),
        ],
        selected: language.name,
        onSelect: (value) {
          RoomKitLocale.update(
            value == RoomKitLanguage.zh.name
                ? RoomKitLanguage.zh
                : RoomKitLanguage.en,
          );
          onDone();
        },
      ),
    );
  }
}

class _ThemePage extends StatelessWidget {
  const _ThemePage({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return _OptionsPage(
      options: <(String, String)>[
        (RoomKitThemeMode.light.name, l10n.settingsThemeLight),
        (RoomKitThemeMode.dark.name, l10n.settingsThemeDark),
      ],
      selected: tokens.isLight
          ? RoomKitThemeMode.light.name
          : RoomKitThemeMode.dark.name,
      onSelect: (value) {
        RoomKitTheme.update(
          themeMode: value == RoomKitThemeMode.dark.name
              ? RoomKitThemeMode.dark
              : RoomKitThemeMode.light,
        );
        onDone();
      },
    );
  }
}

class _OptionsPage extends StatelessWidget {
  const _OptionsPage({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: _Section(
        children: [
          for (final (value, label) in options)
            _OptionRow(
              label: label,
              isSelected: value == selected,
              onTap: () => onSelect(value),
            ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: onTap,
      semanticsLabel: label,
      builder: (context, _, isPressed) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: isPressed ? tokens.colors.backgroundPressed : null,
        child: Row(
          spacing: 12,
          children: [
            Expanded(child: _RowLabel(label)),
            if (isSelected)
              RoomKitIcon(
                name: RoomKitIconName.checkSm,
                size: 20,
                color: tokens.colors.accent,
              ),
          ],
        ),
      ),
    );
  }
}

String _qualityLabel(VideoQuality quality, AppLocalizations l10n) {
  final labels = <VideoQuality, String>{
    VideoQuality.quality1080P: l10n.settingsQuality1080P,
    VideoQuality.quality720P: l10n.settingsQuality720P,
    VideoQuality.quality540P: l10n.settingsQuality540P,
    VideoQuality.quality360P: l10n.settingsQuality360P,
  };
  return labels[quality] ?? quality.name;
}
