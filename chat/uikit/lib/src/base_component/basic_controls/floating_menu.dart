import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/font.dart';
import '../theme/metrics.dart';
import '../theme/radius.dart';
import '../theme/theme_state.dart';

class ChatFloatingMenuItem<T> {
  final T value;

  /// Asset path inside the tencent_chat_uikit package.
  final String iconAsset;
  final String text;

  const ChatFloatingMenuItem({required this.value, required this.iconAsset, required this.text});
}

/// Nav-bar "+" button with the WeChat dark floating menu (01-02 / 05-02):
/// floatingColorDefault, radius 8, 56pt rows, 22pt icon + 17pt white label.
class ChatFloatingMenuButton<T> extends StatelessWidget {
  static const double _itemHeight = 56;
  static const double _itemPaddingH = 18;
  static const double _iconSize = 22;
  static const double _iconGap = 14;

  final String iconAsset;
  final List<ChatFloatingMenuItem<T>> items;
  final ValueChanged<T> onSelected;

  const ChatFloatingMenuButton({
    super.key,
    required this.iconAsset,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    return PopupMenuButton<T>(
      icon: SvgPicture.asset(
        iconAsset,
        width: 24,
        height: 24,
        colorFilter: ColorFilter.mode(colors.textColorPrimary, BlendMode.srcIn),
        package: 'tencent_chat_uikit',
      ),
      offset: Offset(0, MetricsScheme.navBarH),
      padding: const EdgeInsetsDirectional.only(end: 8),
      color: colors.floatingColorDefault,
      elevation: 0,
      constraints: const BoxConstraints(minWidth: 156),
      shape: const _ArrowMenuBorder(),
      menuPadding: const EdgeInsets.only(top: _ArrowMenuBorder.arrowHeight),
      onSelected: onSelected,
      itemBuilder: (BuildContext context) => [
        for (var i = 0; i < items.length; i++)
          PopupMenuItem<T>(
            value: items[i].value,
            height: _itemHeight,
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: _itemHeight,
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _itemPaddingH),
                    child: Row(
                      children: [
                        SvgPicture.asset(
                          items[i].iconAsset,
                          width: _iconSize,
                          height: _iconSize,
                          colorFilter: ColorFilter.mode(colors.textColorFloating, BlendMode.srcIn),
                          package: 'tencent_chat_uikit',
                        ),
                        const SizedBox(width: _iconGap),
                        Flexible(
                          child: Text(
                            items[i].text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FontScheme.fontBody.copyWith(color: colors.textColorFloating),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < items.length - 1)
                    PositionedDirectional(
                      start: _itemPaddingH + _iconSize + _iconGap,
                      end: 0,
                      bottom: 0,
                      child: Container(
                        height: MetricsScheme.dividerThickness,
                        color: colors.strokeColorPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ArrowMenuBorder extends ShapeBorder {
  static const double arrowHeight = 6;
  static const double arrowWidth = 12;
  static const double arrowEndOffset = 24;

  const _ArrowMenuBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final body = Rect.fromLTRB(rect.left, rect.top + arrowHeight, rect.right, rect.bottom);
    final cx = textDirection == TextDirection.rtl ? rect.left + arrowEndOffset : rect.right - arrowEndOffset;
    return Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(RadiusScheme.smallRadius)))
      ..moveTo(cx - arrowWidth / 2, body.top)
      ..lineTo(cx, rect.top)
      ..lineTo(cx + arrowWidth / 2, body.top)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
