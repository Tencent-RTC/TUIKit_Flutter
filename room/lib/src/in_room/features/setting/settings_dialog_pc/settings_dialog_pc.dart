import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/audio_settings/audio_settings.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/general_settings/general_settings.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/settings_dialog_pc/video_effect_settings.dart';
import 'package:tencent_conference_uikit/src/in_room/features/setting/video_settings/video_settings.dart';

enum SettingsTab { audio, video, videoEffect, general }

class SettingsDialogPC extends StatefulWidget {
  const SettingsDialogPC({
    super.key,
    required this.open,
    required this.activeTab,
    required this.onSelect,
    required this.onClose,
  });

  final bool open;
  final SettingsTab activeTab;
  final ValueChanged<SettingsTab> onSelect;
  final VoidCallback onClose;

  @override
  State<SettingsDialogPC> createState() => _SettingsDialogPCState();
}

class _SettingsDialogPCState extends State<SettingsDialogPC> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'SettingsDialogPC');
  bool _isNavigationOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _requestFocus();
    }
  }

  @override
  void didUpdateWidget(SettingsDialogPC oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open && !widget.open) {
      _isNavigationOpen = false;
    } else if (!oldWidget.open && widget.open) {
      _requestFocus();
    }
  }

  void _requestFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.open) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _selectTab(SettingsTab tab, {required bool compact}) {
    widget.onSelect(tab);
    if (compact) {
      setState(() => _isNavigationOpen = false);
    }
  }

  void _toggleNavigation() {
    setState(() => _isNavigationOpen = !_isNavigationOpen);
  }

  void _closeNavigation() {
    if (_isNavigationOpen) {
      setState(() => _isNavigationOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.open) {
      return const SizedBox.shrink();
    }

    return _SettingsOverlay(
      label: AppLocalizations.of(context).settingsTitle,
      focusNode: _focusNode,
      onClose: widget.onClose,
      child: _SettingsPanel(
        activeTab: widget.activeTab,
        navigationOpen: _isNavigationOpen,
        onSelect: _selectTab,
        onToggleNavigation: _toggleNavigation,
        onCloseNavigation: _closeNavigation,
        onClose: widget.onClose,
      ),
    );
  }
}

class _SettingsOverlay extends StatelessWidget {
  const _SettingsOverlay({
    required this.label,
    required this.focusNode,
    required this.onClose,
    required this.child,
  });

  final String label;
  final FocusNode focusNode;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: BlockSemantics(
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label: label,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): onClose,
            },
            child: Focus(
              focusNode: focusNode,
              autofocus: true,
              child: Stack(
                children: [
                  Positioned.fill(child: _SettingsBackdrop(onClose: onClose)),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsBackdrop extends StatelessWidget {
  const _SettingsBackdrop({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: ColoredBox(
            color: RoomKitTheme.of(context).colors.backgroundOverlay,
          ),
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({
    required this.activeTab,
    required this.navigationOpen,
    required this.onSelect,
    required this.onToggleNavigation,
    required this.onCloseNavigation,
    required this.onClose,
  });

  final SettingsTab activeTab;
  final bool navigationOpen;
  final void Function(SettingsTab tab, {required bool compact}) onSelect;
  final VoidCallback onToggleNavigation;
  final VoidCallback onCloseNavigation;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 580),
          child: SizedBox.expand(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _SettingsPanelFrame(
                  activeTab: activeTab,
                  compact: constraints.maxWidth < 560,
                  navigationOpen: navigationOpen,
                  onSelect: onSelect,
                  onToggleNavigation: onToggleNavigation,
                  onCloseNavigation: onCloseNavigation,
                  onClose: onClose,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsPanelFrame extends StatelessWidget {
  const _SettingsPanelFrame({
    required this.activeTab,
    required this.compact,
    required this.navigationOpen,
    required this.onSelect,
    required this.onToggleNavigation,
    required this.onCloseNavigation,
    required this.onClose,
  });

  final SettingsTab activeTab;
  final bool compact;
  final bool navigationOpen;
  final void Function(SettingsTab tab, {required bool compact}) onSelect;
  final VoidCallback onToggleNavigation;
  final VoidCallback onCloseNavigation;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.radii.panel),
        boxShadow: tokens.elevation.large,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radii.panel),
        child: Material(
          color: tokens.colors.backgroundSurface,
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compact)
                    SizedBox(
                      width: 168,
                      child: _SettingsNavigation(
                        activeTab: activeTab,
                        onSelect: (tab) => onSelect(tab, compact: false),
                      ),
                    ),
                  Expanded(
                    child: _SettingsContent(
                      activeTab: activeTab,
                      compact: compact,
                      navigationOpen: navigationOpen,
                      onToggleNavigation: onToggleNavigation,
                      onClose: onClose,
                    ),
                  ),
                ],
              ),
              if (compact)
                Positioned.fill(
                  child: _CompactNavigation(
                    activeTab: activeTab,
                    open: navigationOpen,
                    onSelect: (tab) => onSelect(tab, compact: true),
                    onClose: onCloseNavigation,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.activeTab,
    required this.compact,
    required this.navigationOpen,
    required this.onToggleNavigation,
    required this.onClose,
  });

  final SettingsTab activeTab;
  final bool compact;
  final bool navigationOpen;
  final VoidCallback onToggleNavigation;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsHeader(
          activeTab: activeTab,
          showNavigationToggle: compact,
          navigationOpen: navigationOpen,
          onToggleNavigation: onToggleNavigation,
          onClose: onClose,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: false),
              child: SingleChildScrollView(
                primary: false,
                child: _SettingsPage(tab: activeTab),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactNavigation extends StatelessWidget {
  const _CompactNavigation({
    required this.activeTab,
    required this.open,
    required this.onSelect,
    required this.onClose,
  });

  final SettingsTab activeTab;
  final bool open;
  final ValueChanged<SettingsTab> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !open,
            child: AnimatedOpacity(
              opacity: open ? 1 : 0,
              duration: const Duration(milliseconds: 280),
              curve: const Cubic(0.16, 1, 0.3, 1),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.2)),
              ),
            ),
          ),
        ),
        AnimatedPositionedDirectional(
          start: open ? 0 : -168,
          top: 0,
          bottom: 0,
          width: 168,
          duration: const Duration(milliseconds: 280),
          curve: const Cubic(0.16, 1, 0.3, 1),
          child: IgnorePointer(
            ignoring: !open,
            child: ExcludeSemantics(
              excluding: !open,
              child: _SettingsNavigation(
                activeTab: activeTab,
                onSelect: onSelect,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsNavigation extends StatelessWidget {
  const _SettingsNavigation({required this.activeTab, required this.onSelect});

  final SettingsTab activeTab;
  final ValueChanged<SettingsTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.colors.backgroundInset,
        border: BorderDirectional(end: BorderSide(color: tokens.colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              child: Text(
                l10n.settingsTitle,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  fontWeight: FontWeight.w600,
                  color: tokens.colors.foregroundPrimary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            for (final tab in SettingsTab.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: _SettingsNavigationItem(
                  icon: tab.icon,
                  label: tab.label(l10n),
                  selected: tab == activeTab,
                  onPressed: () => onSelect(tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsNavigationItem extends StatelessWidget {
  const _SettingsNavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final RoomKitIconName icon;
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
      builder: (context, isHovered, _) {
        final foreground = selected
            ? tokens.colors.foregroundOnAccent
            : tokens.colors.foregroundSecondary;
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected
                ? tokens.colors.accent
                : isHovered
                ? tokens.colors.backgroundHover
                : Colors.transparent,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: Row(
            spacing: 8,
            children: [
              RoomKitIcon(name: icon, size: 18, color: foreground),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    color: foreground,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({
    required this.activeTab,
    required this.showNavigationToggle,
    required this.navigationOpen,
    required this.onToggleNavigation,
    required this.onClose,
  });

  final SettingsTab activeTab;
  final bool showNavigationToggle;
  final bool navigationOpen;
  final VoidCallback onToggleNavigation;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        spacing: 12,
        children: [
          if (showNavigationToggle)
            _HeaderIconButton(
              icon: RoomKitIconName.collapse,
              label: MaterialLocalizations.of(context).openAppDrawerTooltip,
              filled: true,
              turns: navigationOpen ? 0.25 : -0.25,
              onPressed: onToggleNavigation,
            ),
          Expanded(
            child: Text(
              activeTab.title(l10n),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: tokens.fontSizes.large,
                fontWeight: FontWeight.w600,
                letterSpacing: tokens.fontSizes.large * -0.01,
                color: tokens.colors.foregroundPrimary,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          _HeaderIconButton(
            icon: RoomKitIconName.close,
            label: MaterialLocalizations.of(context).closeButtonLabel,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.turns = 0,
  });

  final RoomKitIconName icon;
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final double turns;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, isHovered, _) {
        final background = filled
            ? tokens.colors.backgroundHover
            : isHovered
            ? tokens.colors.backgroundHover
            : Colors.transparent;
        return Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: AnimatedRotation(
            turns: turns,
            duration: const Duration(milliseconds: 280),
            curve: const Cubic(0.16, 1, 0.3, 1),
            child: RoomKitIcon(
              name: icon,
              size: icon == RoomKitIconName.close ? 14 : 16,
              color: isHovered
                  ? tokens.colors.foregroundPrimary
                  : tokens.colors.foregroundSecondary,
            ),
          ),
        );
      },
    );
  }
}

class _SettingsPage extends StatelessWidget {
  _SettingsPage({required this.tab}) : super(key: ValueKey(tab));

  final SettingsTab tab;

  @override
  Widget build(BuildContext context) => switch (tab) {
    SettingsTab.audio => const AudioSettings(),
    SettingsTab.video => const VideoSettings(),
    SettingsTab.videoEffect => const VideoEffectSettings(),
    SettingsTab.general => const GeneralSettings(),
  };
}

extension on SettingsTab {
  RoomKitIconName get icon => switch (this) {
    SettingsTab.audio => RoomKitIconName.mic,
    SettingsTab.video => RoomKitIconName.cam,
    SettingsTab.videoEffect => RoomKitIconName.image,
    SettingsTab.general => RoomKitIconName.settings,
  };

  String label(AppLocalizations l10n) => switch (this) {
    SettingsTab.audio => l10n.settingsTabAudio,
    SettingsTab.video => l10n.settingsTabVideo,
    SettingsTab.videoEffect => l10n.settingsTabVideoEffect,
    SettingsTab.general => l10n.settingsTabGeneral,
  };

  String title(AppLocalizations l10n) => switch (this) {
    SettingsTab.audio => l10n.settingsAudioTitle,
    SettingsTab.video => l10n.settingsVideoTitle,
    SettingsTab.videoEffect => l10n.settingsVideoEffectTitle,
    SettingsTab.general => l10n.settingsGeneralTitle,
  };
}
