import 'package:flutter/material.dart' hide IconButton, OutlinedButton, FilledButton;
import 'package:flutter/material.dart' as material show IconButton, OutlinedButton, FilledButton;

import '../theme/color_scheme.dart';
import '../theme/font.dart';
import '../theme/theme_state.dart';
import '../theme/metrics.dart';

enum ButtonType {
  filled,
  outlined,
  noBorder,
}

enum ButtonColorType {
  primary,
  secondary,
  danger,
}

enum ButtonContentType {
  textOnly,
  iconOnly,
  iconWithText,
}

enum ButtonIconPosition {
  start,
  end,
}

enum ButtonSize {
  xs(24, 8, 48, 14),
  s(32, 12, 64, 16),
  m(40, 16, 80, 20),
  l(48, 20, 96, 20);

  const ButtonSize(this.height, this.horizontalPadding, this.minWidth, this.iconSize);

  final double height;
  final double horizontalPadding;
  final double minWidth;
  final double iconSize;

  /// WeChat buttons are rounded rectangles: 8 for regular (>= 40), 4 for small.
  double get cornerRadius => height >= 40 ? MetricsScheme.buttonRadius : MetricsScheme.smallButtonRadius;
}

sealed class ButtonContent {
  final ButtonContentType buttonContentType;

  const ButtonContent(this.buttonContentType);
}

class TextOnlyContent extends ButtonContent {
  final String text;

  const TextOnlyContent(this.text) : super(ButtonContentType.textOnly);
}

class IconOnlyContent extends ButtonContent {
  final Widget icon;

  const IconOnlyContent(this.icon) : super(ButtonContentType.iconOnly);
}

class IconWithTextContent extends ButtonContent {
  final String text;
  final Widget icon;
  final ButtonIconPosition iconPosition;

  const IconWithTextContent({
    required this.text,
    required this.icon,
    this.iconPosition = ButtonIconPosition.start,
  }) : super(ButtonContentType.iconWithText);
}

class ButtonColors {
  final Color backgroundColor;
  final Color textColor;
  final Color borderColor;
  final Color disabledBackgroundColor;
  final Color disabledTextColor;
  final Color disabledBorderColor;

  const ButtonColors({
    required this.backgroundColor,
    required this.textColor,
    required this.borderColor,
    required this.disabledBackgroundColor,
    required this.disabledTextColor,
    required this.disabledBorderColor,
  });
}

TextStyle _fontForButtonSize(ButtonSize size) {
  switch (size) {
    case ButtonSize.xs:
      return FontScheme.caption3Medium;
    case ButtonSize.s:
      return FontScheme.caption2Medium;
    case ButtonSize.m:
    case ButtonSize.l:
      return FontScheme.caption1Medium;
  }
}

ButtonColors _getButtonColors(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
      return _getFilledButtonColors(colorType, colors);
    case ButtonType.outlined:
      return _getOutlinedButtonColors(colorType, colors);
    case ButtonType.noBorder:
      return _getNoBorderButtonColors(colorType, colors);
  }
}

ButtonColors _getFilledButtonColors(ButtonColorType colorType, SemanticColorScheme colors) {
  switch (colorType) {
    case ButtonColorType.primary:
      return ButtonColors(
        backgroundColor: colors.buttonColorPrimaryDefault,
        textColor: colors.textColorButton,
        borderColor: Colors.transparent,
        disabledBackgroundColor: colors.buttonColorPrimaryDisabled,
        disabledTextColor: colors.textColorButtonDisabled,
        disabledBorderColor: Colors.transparent,
      );
    case ButtonColorType.secondary:
      return ButtonColors(
        backgroundColor: colors.buttonColorSecondaryDefault,
        textColor: colors.buttonColorPrimaryDefault,
        borderColor: Colors.transparent,
        disabledBackgroundColor: colors.buttonColorSecondaryDisabled,
        disabledTextColor: colors.textColorDisable,
        disabledBorderColor: Colors.transparent,
      );
    case ButtonColorType.danger:
      return ButtonColors(
        backgroundColor: colors.buttonColorSecondaryDefault,
        textColor: colors.textColorError,
        borderColor: Colors.transparent,
        disabledBackgroundColor: colors.buttonColorSecondaryDisabled,
        disabledTextColor: colors.buttonColorHangupDisabled,
        disabledBorderColor: Colors.transparent,
      );
  }
}

ButtonColors _getOutlinedButtonColors(ButtonColorType colorType, SemanticColorScheme colors) {
  switch (colorType) {
    case ButtonColorType.primary:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.buttonColorPrimaryDefault,
        borderColor: colors.buttonColorPrimaryDefault,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.buttonColorPrimaryDisabled,
        disabledBorderColor: colors.buttonColorPrimaryDisabled,
      );
    case ButtonColorType.secondary:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.textColorPrimary,
        borderColor: colors.strokeColorPrimary,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.textColorDisable,
        disabledBorderColor: colors.strokeColorSecondary,
      );
    case ButtonColorType.danger:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.buttonColorHangupDefault,
        borderColor: colors.buttonColorHangupDefault,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.buttonColorHangupDisabled,
        disabledBorderColor: colors.buttonColorHangupDisabled,
      );
  }
}

ButtonColors _getNoBorderButtonColors(ButtonColorType colorType, SemanticColorScheme colors) {
  switch (colorType) {
    case ButtonColorType.primary:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.buttonColorPrimaryDefault,
        borderColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.buttonColorPrimaryDisabled,
        disabledBorderColor: Colors.transparent,
      );
    case ButtonColorType.secondary:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.textColorPrimary,
        borderColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.textColorDisable,
        disabledBorderColor: Colors.transparent,
      );
    case ButtonColorType.danger:
      return ButtonColors(
        backgroundColor: Colors.transparent,
        textColor: colors.buttonColorHangupDefault,
        borderColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        disabledTextColor: colors.buttonColorHangupDisabled,
        disabledBorderColor: Colors.transparent,
      );
  }
}

Color _getPressedBackgroundColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryActive;
        case ButtonColorType.secondary:
          return colors.buttonColorSecondaryActive;
        case ButtonColorType.danger:
          return colors.buttonColorHangupActive;
      }
    case ButtonType.outlined:
    case ButtonType.noBorder:
      return Colors.transparent;
  }
}

Color _getHoverBackgroundColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryHover;
        case ButtonColorType.secondary:
          return colors.buttonColorSecondaryHover;
        case ButtonColorType.danger:
          return colors.buttonColorHangupHover;
      }
    case ButtonType.outlined:
    case ButtonType.noBorder:
      return Colors.transparent;
  }
}

Color _getPressedTextColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
      return colors.textColorButton;
    case ButtonType.outlined:
    case ButtonType.noBorder:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryActive;
        case ButtonColorType.secondary:
          return colors.textColorTertiary;
        case ButtonColorType.danger:
          return colors.buttonColorHangupActive;
      }
  }
}

Color _getHoverTextColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
      return colors.textColorButton;
    case ButtonType.outlined:
    case ButtonType.noBorder:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryHover;
        case ButtonColorType.secondary:
          return colors.textColorSecondary;
        case ButtonColorType.danger:
          return colors.buttonColorHangupHover;
      }
  }
}

Color _getPressedBorderColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
    case ButtonType.noBorder:
      return Colors.transparent;
    case ButtonType.outlined:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryActive;
        case ButtonColorType.secondary:
          return colors.strokeColorModule;
        case ButtonColorType.danger:
          return colors.buttonColorHangupActive;
      }
  }
}

Color _getHoverBorderColor(ButtonType type, ButtonColorType colorType, SemanticColorScheme colors) {
  switch (type) {
    case ButtonType.filled:
    case ButtonType.noBorder:
      return Colors.transparent;
    case ButtonType.outlined:
      switch (colorType) {
        case ButtonColorType.primary:
          return colors.buttonColorPrimaryHover;
        case ButtonColorType.secondary:
          return colors.strokeColorSecondary;
        case ButtonColorType.danger:
          return colors.buttonColorHangupHover;
      }
  }
}

class _AtomicxButton extends StatelessWidget {
  final ButtonType type;
  final ButtonContent content;
  final ButtonSize size;
  final VoidCallback? onClick;
  final bool enabled;
  final ButtonColorType colorType;

  const _AtomicxButton({
    super.key,
    required this.type,
    required this.content,
    this.size = ButtonSize.l,
    this.onClick,
    this.enabled = true,
    this.colorType = ButtonColorType.primary,
  });

  /// Resolves [disabled] first, then [pressed] and [hovered] when given.
  static WidgetStateProperty<T> _resolve<T>(T normal, {required T disabled, T? pressed, T? hovered}) {
    return WidgetStateProperty.resolveWith<T>((Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) return disabled;
      if (pressed != null && states.contains(WidgetState.pressed)) return pressed;
      if (hovered != null && states.contains(WidgetState.hovered)) return hovered;
      return normal;
    });
  }

  WidgetStateProperty<Color> _filledBackground(ButtonColors colors, SemanticColorScheme colorsTheme) => _resolve(
        colors.backgroundColor,
        disabled: colors.disabledBackgroundColor,
        pressed: _getPressedBackgroundColor(type, colorType, colorsTheme),
        hovered: _getHoverBackgroundColor(type, colorType, colorsTheme),
      );

  WidgetStateProperty<Color> _interactiveForeground(ButtonColors colors, SemanticColorScheme colorsTheme) => _resolve(
        colors.textColor,
        disabled: colors.disabledTextColor,
        pressed: _getPressedTextColor(type, colorType, colorsTheme),
        hovered: _getHoverTextColor(type, colorType, colorsTheme),
      );

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final colors = _getButtonColors(type, colorType, colorsTheme);
    final onPressed = enabled ? onClick : null;

    if (content is IconOnlyContent && type != ButtonType.outlined) {
      final bool noBorder = type == ButtonType.noBorder;
      final transparent = WidgetStateProperty.all<Color>(Colors.transparent);
      return material.IconButton(
        onPressed: onPressed,
        icon: (content as IconOnlyContent).icon,
        iconSize: size.iconSize,
        style: material.IconButton.styleFrom(
          minimumSize: Size(size.height, size.height),
          maximumSize: Size(size.height, size.height),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(size.cornerRadius)),
        ).copyWith(
          backgroundColor: noBorder ? transparent : _filledBackground(colors, colorsTheme),
          overlayColor: noBorder ? transparent : null,
          foregroundColor: noBorder
              ? _interactiveForeground(colors, colorsTheme)
              : _resolve(colors.textColor, disabled: colors.disabledTextColor),
        ),
      );
    }

    final child = _buildContent(colors);
    final minimumSize = Size(_getMinWidth(), size.height);
    final maximumSize = Size(double.infinity, size.height);
    final padding = EdgeInsets.symmetric(horizontal: _getHorizontalPadding());
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(size.cornerRadius));
    final textStyle = _fontForButtonSize(size);

    switch (type) {
      case ButtonType.filled:
        return material.FilledButton(
          onPressed: onPressed,
          style: material.FilledButton.styleFrom(
            minimumSize: minimumSize,
            maximumSize: maximumSize,
            padding: padding,
            shape: shape,
            textStyle: textStyle,
          ).copyWith(
            backgroundColor: _filledBackground(colors, colorsTheme),
            foregroundColor: _resolve(colors.textColor, disabled: colors.disabledTextColor),
          ),
          child: child,
        );
      case ButtonType.outlined:
        BorderSide side(Color color) => BorderSide(color: color, width: 1);
        return material.OutlinedButton(
          onPressed: onPressed,
          style: material.OutlinedButton.styleFrom(
            minimumSize: minimumSize,
            maximumSize: maximumSize,
            padding: padding,
            shape: shape,
            textStyle: textStyle,
          ).copyWith(
            foregroundColor: _interactiveForeground(colors, colorsTheme),
            side: _resolve(
              side(colors.borderColor),
              disabled: side(colors.disabledBorderColor),
              pressed: side(_getPressedBorderColor(type, colorType, colorsTheme)),
              hovered: side(_getHoverBorderColor(type, colorType, colorsTheme)),
            ),
          ),
          child: child,
        );
      case ButtonType.noBorder:
        return TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            minimumSize: minimumSize,
            maximumSize: maximumSize,
            padding: padding,
            shape: shape,
            textStyle: textStyle,
          ).copyWith(
            backgroundColor: WidgetStateProperty.all(Colors.transparent),
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            foregroundColor: _interactiveForeground(colors, colorsTheme),
          ),
          child: child,
        );
    }
  }

  Widget _buildIcon(Widget icon, ButtonColors colors) {
    return SizedBox(
      width: size.iconSize,
      height: size.iconSize,
      child: IconTheme(
        data: IconThemeData(color: colors.textColor, size: size.iconSize),
        child: icon,
      ),
    );
  }

  Widget _buildContent(ButtonColors colors) {
    switch (content) {
      case TextOnlyContent textContent:
        return Text(textContent.text);
      case IconOnlyContent iconContent:
        return _buildIcon(iconContent.icon, colors);
      case IconWithTextContent iconTextContent:
        final bool iconAtStart = iconTextContent.iconPosition == ButtonIconPosition.start;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconAtStart) ...[_buildIcon(iconTextContent.icon, colors), const SizedBox(width: 4)],
            Text(iconTextContent.text),
            if (!iconAtStart) ...[const SizedBox(width: 4), _buildIcon(iconTextContent.icon, colors)],
          ],
        );
    }
  }

  double _getMinWidth() => content is IconOnlyContent ? size.height : size.minWidth;

  double _getHorizontalPadding() => content is IconOnlyContent ? 0 : size.horizontalPadding;
}

/// Shared fields and build for the preset buttons below.
abstract class _PresetButton extends StatelessWidget {
  final ButtonType _type;
  final ButtonContent content;
  final ButtonSize size;
  final VoidCallback? onClick;
  final bool enabled;
  final ButtonColorType colorType;

  const _PresetButton(
    this._type,
    this.content, {
    super.key,
    required this.size,
    required this.onClick,
    required this.enabled,
    required this.colorType,
  });

  @override
  Widget build(BuildContext context) {
    return _AtomicxButton(
      type: _type,
      content: content,
      size: size,
      onClick: onClick,
      enabled: enabled,
      colorType: colorType,
    );
  }
}

Widget _buttonContent({
  Key? key,
  required ButtonContent content,
  required ButtonType type,
  required ButtonSize size,
  VoidCallback? onClick,
  required bool enabled,
  required ButtonColorType colorType,
}) {
  return _AtomicxButton(
    key: key,
    type: type,
    content: content,
    size: size,
    onClick: onClick,
    enabled: enabled,
    colorType: colorType,
  );
}

class FilledButton extends _PresetButton {
  FilledButton({
    super.key,
    required String text,
    super.size = ButtonSize.l,
    super.onClick,
    super.enabled = true,
    super.colorType = ButtonColorType.primary,
  }) : super(ButtonType.filled, TextOnlyContent(text));

  static Widget buttonContent({
    Key? key,
    required ButtonContent content,
    ButtonType type = ButtonType.filled,
    ButtonSize size = ButtonSize.l,
    VoidCallback? onClick,
    bool enabled = true,
    ButtonColorType colorType = ButtonColorType.primary,
  }) =>
      _buttonContent(
          key: key, content: content, type: type, size: size, onClick: onClick, enabled: enabled, colorType: colorType);
}

class OutlinedButton extends _PresetButton {
  OutlinedButton({
    super.key,
    required String text,
    super.size = ButtonSize.l,
    super.onClick,
    super.enabled = true,
    super.colorType = ButtonColorType.primary,
  }) : super(ButtonType.outlined, TextOnlyContent(text));

  static Widget buttonContent({
    Key? key,
    required ButtonContent content,
    ButtonType type = ButtonType.outlined,
    ButtonSize size = ButtonSize.l,
    VoidCallback? onClick,
    bool enabled = true,
    ButtonColorType colorType = ButtonColorType.primary,
  }) =>
      _buttonContent(
          key: key, content: content, type: type, size: size, onClick: onClick, enabled: enabled, colorType: colorType);
}

class IconButton extends _PresetButton {
  IconButton({
    super.key,
    required Widget icon,
    super.size = ButtonSize.l,
    super.onClick,
    super.enabled = true,
    super.colorType = ButtonColorType.primary,
  }) : super(ButtonType.filled, IconOnlyContent(icon));

  static Widget buttonContent({
    Key? key,
    required ButtonContent content,
    ButtonType type = ButtonType.filled,
    ButtonSize size = ButtonSize.l,
    VoidCallback? onClick,
    bool enabled = true,
    ButtonColorType colorType = ButtonColorType.primary,
  }) =>
      _buttonContent(
          key: key, content: content, type: type, size: size, onClick: onClick, enabled: enabled, colorType: colorType);
}
