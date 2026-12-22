import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

class MessageCheckbox extends StatelessWidget {
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback? onTap;

  const MessageCheckbox({
    super.key,
    required this.isSelected,
    this.isEnabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);

    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? colors.checkboxColorSelected : Colors.transparent,
          border: isSelected
              ? null
              : Border.all(
                  color: colors.textColorDisable,
                  width: 1,
                ),
        ),
        child: isSelected ? Icon(Icons.check, size: 14, color: colors.textColorButton) : null,
      ),
    );
  }
}