import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';

import 'share_picker_models.dart';

abstract final class _SharePickerMetrics {
  static const thumbBorder = 2.0;
  static const thumbDuration = Duration(milliseconds: 150);
  static const controlDuration = Duration(milliseconds: 120);
  static const transitionCurve = Curves.ease;
  static const labelHeight = 1.45;
}

class SharePickerCard extends StatelessWidget {
  const SharePickerCard({
    super.key,
    required this.item,
    this.selected = false,
    this.onTap,
  });

  final SharePickerItem item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.control;

    return _Hover(
      onTap: onTap,
      builder: (hovered) => AnimatedContainer(
        duration: _SharePickerMetrics.thumbDuration,
        curve: _SharePickerMetrics.transitionCurve,
        transform: Matrix4.translationValues(0, hovered ? -1 : 0, 0),
        decoration: _frame(
          tokens,
          radius: radius,
          selected: selected,
          hovered: hovered,
          fill: colors.backgroundSurface,
        ),
        child: ClipRRect(
          borderRadius: _inner(radius),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: colors.backgroundSurfaceSecondary,
                      child: _thumb(item),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: _label(tokens, selected: selected, hovered: false),
                    ),
                  ),
                ],
              ),
              if (selected)
                const Positioned(top: 8, right: 8, child: _CheckBadge()),
            ],
          ),
        ),
      ),
    );
  }
}

class SharePickerWindow extends StatelessWidget {
  const SharePickerWindow({
    super.key,
    required this.item,
    this.app,
    this.selected = false,
    this.onTap,
  });

  final SharePickerItem item;
  final SharePickerApp? app;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.control;
    final app = this.app;

    return _Hover(
      onTap: onTap,
      builder: (hovered) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              AnimatedContainer(
                duration: _SharePickerMetrics.thumbDuration,
                curve: _SharePickerMetrics.transitionCurve,
                transform: Matrix4.translationValues(0, hovered ? -1 : 0, 0),
                decoration: _frame(
                  tokens,
                  radius: radius,
                  selected: selected,
                  hovered: hovered,
                  fill: colors.backgroundSurfaceSecondary,
                ),
                child: ClipRRect(
                  borderRadius: _inner(radius),
                  child: AspectRatio(aspectRatio: 16 / 9, child: _thumb(item)),
                ),
              ),
              if (app != null)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    width: 22,
                    height: 22,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: colors.backgroundSurface,
                      borderRadius: BorderRadius.circular(tokens.radii.small),
                    ),
                    child: _appIcon(app, BoxFit.contain),
                  ),
                ),
              if (selected)
                const Positioned(top: 8, right: 8, child: _CheckBadge()),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 20,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _label(tokens, selected: selected, hovered: hovered),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SharePickerApps extends StatelessWidget {
  const SharePickerApps({
    super.key,
    required this.apps,
    required this.allLabel,
    this.selectedId,
    this.onSelect,
  });

  final List<SharePickerApp> apps;
  final String allLabel;
  final String? selectedId;
  final ValueChanged<String?>? onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final isAll = selectedId == null;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: colors.backgroundHover,
        borderRadius: BorderRadius.circular(tokens.radii.control),
      ),
      child: Row(
        spacing: 8,
        children: [
          _Hover(
            onTap: () => onSelect?.call(null),
            builder: (_) => Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isAll ? colors.accent : null,
                borderRadius: BorderRadius.circular(tokens.radii.pill),
              ),
              child: Text(
                allLabel,
                style: TextStyle(
                  fontSize: tokens.fontSizes.small,
                  fontWeight: FontWeight.w600,
                  color: isAll
                      ? colors.foregroundOnAccent
                      : colors.foregroundSecondary,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          for (final app in apps)
            _AppIcon(
              app: app,
              selected: app.id == selectedId,
              onTap: () => onSelect?.call(app.id),
            ),
        ],
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.app, required this.selected, this.onTap});

  final SharePickerApp app;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = RoomKitTheme.product == RoomKitProduct.meeting
        ? tokens.radii.control
        : 7.0;

    return RoomKitTooltip(
      content: app.label,
      placement: RoomKitTooltipPlacement.top,
      size: RoomKitTooltipSize.sm,
      child: Semantics(
        button: true,
        label: app.label,
        child: _Hover(
          onTap: onTap,
          builder: (hovered) => AnimatedContainer(
            duration: _SharePickerMetrics.controlDuration,
            curve: _SharePickerMetrics.transitionCurve,
            width: 28,
            height: 28,
            transform: Matrix4.translationValues(0, hovered ? -1 : 0, 0),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: selected ? colors.accent : const Color(0x00000000),
                width: 1.5,
              ),
              boxShadow: selected
                  ? [BoxShadow(color: colors.accentSoft, spreadRadius: 2)]
                  : null,
            ),
            child: _appIcon(app, BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

class SharePickerClose extends StatelessWidget {
  const SharePickerClose({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: _Hover(
          builder: (hovered) => AnimatedContainer(
            duration: _SharePickerMetrics.controlDuration,
            curve: _SharePickerMetrics.transitionCurve,
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hovered ? colors.backgroundHover : null,
              borderRadius: BorderRadius.circular(tokens.radii.small),
            ),
            child: RoomKitIcon(
              name: RoomKitIconName.close,
              size: 14,
              color: hovered
                  ? colors.foregroundPrimary
                  : colors.foregroundTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckBadge extends StatelessWidget {
  const _CheckBadge();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.colors.accent,
        shape: BoxShape.circle,
        boxShadow: tokens.elevation.medium,
      ),
      child: RoomKitIcon(
        name: RoomKitIconName.checkSm,
        size: 12,
        color: tokens.colors.foregroundOnAccent,
      ),
    );
  }
}

class _Hover extends StatefulWidget {
  const _Hover({required this.builder, this.onTap});

  final Widget Function(bool hovered) builder;
  final VoidCallback? onTap;

  @override
  State<_Hover> createState() => _HoverState();
}

class _HoverState extends State<_Hover> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final supportsHover = RoomKitTheme.of(context).supportsHover;
    return MouseRegion(
      cursor: widget.onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: widget.builder(_isHovered && supportsHover),
      ),
    );
  }
}

BoxDecoration _frame(
  RoomKitTokens tokens, {
  required double radius,
  required bool selected,
  required bool hovered,
  required Color fill,
}) {
  final colors = tokens.colors;
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: selected
          ? colors.accent
          : hovered
          ? colors.accentBorder
          : colors.border,
      width: _SharePickerMetrics.thumbBorder,
    ),
    boxShadow: selected
        ? [BoxShadow(color: colors.accentSoft, spreadRadius: 3)]
        : null,
  );
}

Widget _thumb(SharePickerItem item) {
  final thumb = item.thumb;
  if (thumb == null) {
    return const SizedBox.expand();
  }
  return Image(image: thumb, fit: BoxFit.contain);
}

Widget _appIcon(SharePickerApp app, BoxFit fit) {
  final image = app.image;
  if (image != null) {
    return Image(image: image, fit: fit);
  }
  final svg = app.svg;
  return svg == null
      ? const SizedBox.shrink()
      : SvgPicture.string(svg, fit: fit);
}

BorderRadius _inner(double radius) {
  return BorderRadius.circular(
    (radius - _SharePickerMetrics.thumbBorder).clamp(0, double.infinity),
  );
}

TextStyle _label(
  RoomKitTokens tokens, {
  required bool selected,
  required bool hovered,
}) {
  final colors = tokens.colors;
  return TextStyle(
    fontSize: tokens.fontSizes.small,
    height: _SharePickerMetrics.labelHeight,
    color: selected || hovered
        ? colors.foregroundPrimary
        : colors.foregroundSecondary,
    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
    decoration: TextDecoration.none,
  );
}
