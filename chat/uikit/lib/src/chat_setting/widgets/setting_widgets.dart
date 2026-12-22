import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:flutter_svg/svg.dart';

class SettingWidgets {
  /// WeChat setting cell height (settingCellH, 00-04); switch and navigation
  /// rows share it so they line up.
  static double get _rowMinHeight => MetricsScheme.settingCellH;

  static TextStyle _titleStyle(SemanticColorScheme colors) =>
      FontScheme.fontBody.copyWith(color: colors.textColorPrimary);

  static TextStyle _valueStyle(SemanticColorScheme colors) =>
      FontScheme.fontSubBody.copyWith(color: colors.textColorSecondary);

  /// Max share of the row a navigation-row title may take when a value is shown.
  static const double _navTitleMaxWidthFactor = 0.6;

  static Widget _buildNavigationTitle(SemanticColorScheme colorsTheme, String title, String? subtitle) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: _titleStyle(colorsTheme),
        ),
        if (subtitle != null) const SizedBox(height: 2),
        if (subtitle != null)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorSecondary,
            ),
          ),
      ],
    );
  }

  static Widget buildSwitch({
    required BuildContext context,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return CustomSwitch(checked: value, onCheckedChange: onChanged, enabled: onChanged != null);
  }

  static Widget buildSettingRow({
    required BuildContext context,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
    Widget? leading,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Container(
      constraints: BoxConstraints(minHeight: _rowMinHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 12)],
          Expanded(
            child: Text(
              title,
              style: _titleStyle(colorsTheme),
            ),
          ),
          buildSwitch(context: context, value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  /// [valueWidget] replaces the plain [value] text when a row needs a richer
  /// accessory, e.g. the theme-color swatch.
  static Widget buildNavigationRow({
    required BuildContext context,
    required String title,
    String? subtitle,
    String? value,
    Widget? valueWidget,
    VoidCallback? onTap,
    bool useEditIcon = false,
    Widget? leading,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final showTrailing = useEditIcon || onTap != null;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: BoxConstraints(minHeight: _rowMinHeight),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            if (leading != null) ...[leading, const SizedBox(width: 12)],
            // Title keeps its natural width (capped so a long title cannot
            // squeeze the value away); the value takes the rest and hugs the
            // end edge next to the chevron, like Android View setting rows.
            if (valueWidget == null && value != null)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Row(
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: constraints.maxWidth * _navTitleMaxWidthFactor),
                          child: _buildNavigationTitle(colorsTheme, title, subtitle),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: _valueStyle(colorsTheme),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              )
            else ...[
              Expanded(child: _buildNavigationTitle(colorsTheme, title, subtitle)),
              if (valueWidget != null) valueWidget,
            ],
            if (showTrailing) const SizedBox(width: 8),
            if (useEditIcon)
              SvgPicture.asset(
                'chat_assets/icon/name_edit.svg',
                package: 'tencent_chat_uikit',
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(colorsTheme.textColorTertiary, BlendMode.srcIn),
              )
            else if (onTap != null)
              buildChevron(context),
          ],
        ),
      ),
    );
  }

  static Widget buildInfoRow({
    required BuildContext context,
    required String title,
    required String value,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Container(
      constraints: BoxConstraints(minHeight: _rowMinHeight),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Text(
            title,
            style: _titleStyle(colorsTheme),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: _valueStyle(colorsTheme),
            ),
          ),
        ],
      ),
    );
  }

  static Widget buildActionRow({
    required BuildContext context,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              color: colorsTheme.buttonColorPrimaryDefault,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: FontScheme.caption1Regular.copyWith(
                  color: colorsTheme.buttonColorPrimaryDefault,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget buildSimpleActionRow({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: FontScheme.caption1Regular.copyWith(
                  color: titleColor ?? colorsTheme.textColorPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A full-width tappable row with a centered label, used for the bottom
  /// action stack on the setting pages. [color] picks the label tint — omit
  /// for a normal (link) action, pass the error color for a destructive one.
  static Widget buildCenteredActionRow({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    Color? color,
    FontWeight? fontWeight,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        alignment: Alignment.center,
        constraints: BoxConstraints(minHeight: _rowMinHeight),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: FontScheme.fontBody.copyWith(
            color: color ?? colorsTheme.textColorLink,
            fontWeight: fontWeight,
          ),
        ),
      ),
    );
  }

  static Widget buildDangerousActionRow({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    FontWeight? fontWeight,
  }) {
    return buildCenteredActionRow(
      context: context,
      title: title,
      onTap: onTap,
      color: BaseThemeProvider.colorsOf(context).textColorError,
      fontWeight: fontWeight,
    );
  }

  static Widget buildDivider(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Container(
      height: 1,
      color: colorsTheme.listColorDefault,
    );
  }

  static Widget buildActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: colorsTheme.bgColorTopBar,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colorsTheme.bgColorOperate,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: colorsTheme.buttonColorPrimaryDefault,
                size: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: FontScheme.caption1Regular.copyWith(
                color: colorsTheme.textColorPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static PreferredSizeWidget buildAppBar({
    required BuildContext context,
    required String title,
    VoidCallback? onBackPressed,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return AppBar(
      backgroundColor: colorsTheme.bgColorTopBar,
      surfaceTintColor: colorsTheme.clearColor,
      elevation: 0,
      toolbarHeight: MetricsScheme.navBarH,
      scrolledUnderElevation: 0,
      leading: IconButton.buttonContent(
        content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
        type: ButtonType.noBorder,
        size: ButtonSize.l,
        onClick: onBackPressed ?? () => Navigator.of(context).pop(),
      ),
      title: Text(
        title,
        style: FontScheme.fontNavTitle.copyWith(
          color: colorsTheme.textColorPrimary,
        ),
      ),
      centerTitle: true,
    );
  }

  static Widget buildSettingGroup({
    required BuildContext context,
    required List<Widget> children,
    bool showDividers = true,
    double dividerIndent = 16,
  }) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0 && showDividers) {
        rows.add(buildRowDivider(context, indent: dividerIndent));
      }
      rows.add(children[i]);
    }

    return Container(
      color: colorsTheme.listColorDefault,
      child: Column(children: rows),
    );
  }

  static Widget buildChevron(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final icon = SvgPicture.asset(
      'chat_assets/icon/chevron_right.svg',
      package: 'tencent_chat_uikit',
      width: 16,
      height: 16,
      colorFilter: ColorFilter.mode(colorsTheme.textColorTertiary, BlendMode.srcIn),
    );
    if (Directionality.of(context) != TextDirection.rtl) return icon;
    return Transform.flip(flipX: true, child: icon);
  }

  static Widget buildRowDivider(BuildContext context, {double indent = 16}) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Container(
      color: colorsTheme.listColorDefault,
      padding: EdgeInsetsDirectional.only(start: indent),
      child: Container(
        height: MetricsScheme.dividerThickness,
        color: colorsTheme.strokeColorPrimary,
      ),
    );
  }
}