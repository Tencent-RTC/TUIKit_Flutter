import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

class AsrPopupMenuAction {
  final String label;
  final String iconAsset;
  final VoidCallback onTap;

  const AsrPopupMenuAction({
    required this.label,
    required this.iconAsset,
    required this.onTap,
  });
}

class AsrPopupMenu extends StatelessWidget {
  final List<AsrPopupMenuAction> actions;

  const AsrPopupMenu({
    super.key,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: colors.floatingColorDefault,
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: actions.map((action) {
            return _AsrPopupMenuItem(
              label: action.label,
              iconAsset: action.iconAsset,
              onTap: action.onTap,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _AsrPopupMenuItem extends StatelessWidget {
  final String label;
  final String iconAsset;
  final VoidCallback onTap;

  const _AsrPopupMenuItem({
    required this.label,
    required this.iconAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              iconAsset,
              width: 22,
              height: 22,
              package: 'tencent_chat_uikit',
              colorFilter: ColorFilter.mode(
                colors.textColorFloating,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FontScheme.fontCaption.copyWith(
                color: colors.textColorFloating,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAsrPopupMenu({
  required BuildContext context,
  required GlobalKey targetKey,
  required List<AsrPopupMenuAction> actions,
  bool isSelf = false,
}) async {
  final RenderBox? renderBox = targetKey.currentContext?.findRenderObject() as RenderBox?;
  if (renderBox == null) return;

  final Offset targetPosition = renderBox.localToGlobal(Offset.zero);
  final Size targetSize = renderBox.size;
  final Size screenSize = MediaQuery.of(context).size;

  // Calculate menu position (above the target)
  // Menu width estimation: 2 cells * 64 + horizontal padding 8 * 2 = 144px
  // Menu height: one 64px cell row + vertical padding 4 * 2 = 72px
  const double menuWidth = 144;
  const double menuHeight = 72;
  const double verticalOffset = 4;

  double left;
  if (isSelf) {
    left = targetPosition.dx + targetSize.width - menuWidth;
  } else {
    left = targetPosition.dx;
  }

  if (left < 8) left = 8;
  if (left + menuWidth > screenSize.width - 8) {
    left = screenSize.width - menuWidth - 8;
  }

  double top = targetPosition.dy - menuHeight - verticalOffset;
  if (top < MediaQuery.of(context).padding.top + 8) {
    top = targetPosition.dy + targetSize.height + verticalOffset;
  }

  final OverlayState overlayState = Overlay.of(context);
  late OverlayEntry overlayEntry;

  overlayEntry = OverlayEntry(
    builder: (context) {
      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => overlayEntry.remove(),
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            child: AsrPopupMenu(
              actions: actions.map((action) {
                return AsrPopupMenuAction(
                  label: action.label,
                  iconAsset: action.iconAsset,
                  onTap: () {
                    overlayEntry.remove();
                    action.onTap();
                  },
                );
              }).toList(),
            ),
          ),
        ],
      );
    },
  );

  overlayState.insert(overlayEntry);
}