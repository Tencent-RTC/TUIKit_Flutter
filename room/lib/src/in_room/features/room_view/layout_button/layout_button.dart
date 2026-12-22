import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/top_bar_button/top_bar_button.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_layout_template.dart';

class LayoutButton extends StatelessWidget {
  const LayoutButton({
    super.key,
    required this.layoutTemplate,
    required this.onChanged,
  });

  final RoomLayoutTemplate layoutTemplate;

  final ValueChanged<RoomLayoutTemplate> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = l10n.layoutTitle;

    return TopBarButton(
      semanticsLabel: title,
      tooltip: title,
      dropdownAlignment: RoomKitPopoverAlignment.end,
      dropdown: (close) => [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            for (final (layout, label) in [
              (RoomLayoutTemplate.grid, l10n.layoutGrid),
              (RoomLayoutTemplate.sidebar, l10n.layoutGalleryRight),
              (RoomLayoutTemplate.cinema, l10n.layoutGalleryTop),
            ])
              _LayoutOption(
                layout: layout,
                label: label,
                isSelected: layout == layoutTemplate,
                onPressed: () {
                  close();
                  onChanged(layout);
                },
              ),
          ],
        ),
      ],
      child: const RoomKitIcon(name: RoomKitIconName.layout, size: 15),
    );
  }
}

class _LayoutOption extends StatelessWidget {
  const _LayoutOption({
    required this.layout,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final RoomLayoutTemplate layout;
  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.small;

    return RoomKitPressable(
      semanticsLabel: label,
      selected: isSelected,
      onPressed: onPressed,
      builder: (context, isHovered, _) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accentSoft
              : isHovered
              ? colors.foregroundPrimary.withValues(alpha: 0.05)
              : null,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Row(
          spacing: 8,
          children: [
            _LayoutThumbnail(
              layout: layout,
              isSelected: isSelected,
              isHovered: isHovered,
            ),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  height: 1.3,
                  color: isSelected ? colors.accent : colors.foregroundPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayoutThumbnail extends StatelessWidget {
  const _LayoutThumbnail({
    required this.layout,
    required this.isSelected,
    required this.isHovered,
  });

  final RoomLayoutTemplate layout;
  final bool isSelected;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final isLight = tokens.isLight;
    final radius = tokens.radii.small;
    final background = isSelected
        ? colors.accent.withValues(alpha: isLight ? 0.06 : 0.08)
        : isLight
        ? const Color(0xFFF3F4F8)
        : colors.foregroundPrimary.withValues(alpha: 0.04);
    final cellColor = isSelected
        ? const Color.fromRGBO(120, 140, 190, 0.55)
        : isLight
        ? const Color(0xFFD6DAE6)
        : const Color.fromRGBO(160, 168, 190, 0.45);

    Widget cell() => DecoratedBox(
      decoration: BoxDecoration(
        color: cellColor,
        borderRadius: BorderRadius.circular(3),
      ),
      child: const SizedBox.expand(),
    );
    Widget threeCells(Axis direction) => Flex(
      direction: direction,
      spacing: 2,
      children: [for (var i = 0; i < 3; i++) Expanded(child: cell())],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 44,
      height: 33,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          width: 1.5,
          color: isSelected
              ? colors.accent
              : isHovered
              ? colors.accent.withValues(alpha: 0.35)
              : colors.accent.withValues(alpha: 0),
        ),
        boxShadow: isSelected
            ? [BoxShadow(color: colors.accentSoft, spreadRadius: 2)]
            : const [],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => switch (layout) {
          RoomLayoutTemplate.grid => Column(
            spacing: 2,
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(child: threeCells(Axis.horizontal)),
            ],
          ),
          RoomLayoutTemplate.sidebar => Row(
            spacing: 2,
            children: [
              Expanded(child: cell()),
              SizedBox(
                width: constraints.maxWidth * 0.28,
                child: threeCells(Axis.vertical),
              ),
            ],
          ),
          RoomLayoutTemplate.cinema => Column(
            spacing: 2,
            children: [
              SizedBox(
                height: constraints.maxHeight * 0.28,
                child: threeCells(Axis.horizontal),
              ),
              Expanded(child: cell()),
            ],
          ),
        },
      ),
    );
  }
}
