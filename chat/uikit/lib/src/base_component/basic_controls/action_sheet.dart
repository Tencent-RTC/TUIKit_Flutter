import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/common/language/gen/chat_localizations.dart';
import '../theme/color_scheme.dart';
import '../theme/theme_state.dart';

const double _defaultScrollControlDisabledMaxHeightRatio = 9.0 / 16.0;

class ActionSheetItem {
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isDisabled;

  const ActionSheetItem({
    required this.title,
    required this.onTap,
    this.isDestructive = false,
    this.isDisabled = false,
  });
}

class ActionSheet {
  static Future<void> show(
    BuildContext context, {
    String? title,
    String? message,
    required List<ActionSheetItem> actions,
    String? cancelText,
    bool showCancel = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      // Material 3 默认把底部弹框限制在 640 宽（平板/横屏会左右留空），这里取消限制以撑满屏幕。
      constraints: const BoxConstraints(),
      builder: (BuildContext buildContext) {
        return _createWidget(
            buildContext,
            title: title,
            message: message,
            actions: actions,
            showCancel: showCancel,
            cancelText: cancelText);
      },
    );
  }

  static ModalBottomSheetRoute showWithRoute(
      BuildContext context, {
        String? title,
        String? message,
        required List<ActionSheetItem> actions,
        String? cancelText,
        bool showCancel = true,
      }) {
    return showModalBottomSheetBySystem<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(),
      builder: (BuildContext buildContext) {
        return _createWidget(
            buildContext,
            title: title,
            message: message,
            actions: actions,
            showCancel: showCancel,
            cancelText: cancelText);
      },
    );
  }

  static Widget _createWidget(BuildContext context, {
    String? title,
    String? message,
    required List<ActionSheetItem> actions,
    String? cancelText,
    bool showCancel = true,
  }) {
    // Calculate max height: 60% of screen height
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    final theme = BaseThemeProvider.of(context);
    final colors = theme.colors;
    final appLocale = ChatLocalizations.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    // WeChat style sheet (01-05 / 04-03): full width, top corners rounded,
    // grouped actions on bgColorDialog, cancel separated by an 8pt bottom-bar gap.
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(theme.metrics.sheetRadius)),
      child: Container(
        color: colors.bgColorBottomBar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              constraints: BoxConstraints(maxHeight: maxHeight),
              color: colors.bgColorDialog,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null || message != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                      child: Column(
                        children: [
                          if (title != null)
                            Text(
                              title,
                              style: theme.fonts.fontSummary.copyWith(color: colors.textColorSecondary),
                              textAlign: TextAlign.center,
                            ),
                          if (message != null)
                            Text(
                              message,
                              style: theme.fonts.fontSummary.copyWith(color: colors.textColorSecondary),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  if (title != null || message != null) _buildDivider(colors),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: actions.asMap().entries.map((entry) {
                          final index = entry.key;
                          final action = entry.value;
                          final isLast = index == actions.length - 1;

                          return Column(
                            children: [
                              _buildActionButton(
                                context: context,
                                colors: colors,
                                item: action,
                              ),
                              if (!isLast) _buildDivider(colors),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (showCancel) ...[
              SizedBox(height: theme.metrics.groupGap),
              Container(
                width: double.infinity,
                color: colors.bgColorDialog,
                child: _buildCancelButton(
                  context: context,
                  colors: colors,
                  text: cancelText ?? appLocale.cancel,
                ),
              ),
            ],
            Container(height: bottomInset, color: colors.bgColorDialog),
          ],
        ),
      ),
    );
  }

  static Widget _buildActionButton({
    required BuildContext context,
    required SemanticColorScheme colors,
    required ActionSheetItem item,
  }) {
    Color textColor;
    if (item.isDisabled) {
      textColor = colors.textColorDisable;
    } else if (item.isDestructive) {
      textColor = colors.textColorError;
    } else {
      textColor = colors.textColorPrimary;
    }

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: TextButton(
        onPressed: item.isDisabled
            ? null
            : () {
                Navigator.of(context).pop();
                item.onTap();
              },
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: const RoundedRectangleBorder(),
        ),
        child: Text(
          item.title,
          style: BaseThemeProvider.of(context).fonts.fontBody.copyWith(color: textColor),
        ),
      ),
    );
  }

  static Widget _buildCancelButton({
    required BuildContext context,
    required SemanticColorScheme colors,
    required String text,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: const RoundedRectangleBorder(),
        ),
        child: Text(
          text,
          style: BaseThemeProvider.of(context).fonts.fontBody.copyWith(color: colors.textColorPrimary),
        ),
      ),
    );
  }

  static Widget _buildDivider(SemanticColorScheme colors) {
    return Container(
      height: 0.5,
      color: colors.strokeColorPrimary,
    );
  }

  // copy from system
  static ModalBottomSheetRoute showModalBottomSheetBySystem<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    Color? backgroundColor,
    String? barrierLabel,
    double? elevation,
    ShapeBorder? shape,
    Clip? clipBehavior,
    BoxConstraints? constraints,
    Color? barrierColor,
    bool isScrollControlled = false,
    double scrollControlDisabledMaxHeightRatio = _defaultScrollControlDisabledMaxHeightRatio,
    bool useRootNavigator = false,
    bool isDismissible = true,
    bool enableDrag = true,
    bool? showDragHandle,
    bool useSafeArea = false,
    RouteSettings? routeSettings,
    AnimationController? transitionAnimationController,
    Offset? anchorPoint,
    AnimationStyle? sheetAnimationStyle,
    VoidCallback? onDismiss,
  }) {
    assert(debugCheckHasMediaQuery(context));
    assert(debugCheckHasMaterialLocalizations(context));

    final NavigatorState navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final MaterialLocalizations localizations = MaterialLocalizations.of(context);

    final route = ModalBottomSheetRoute<T>(
      builder: builder,
      capturedThemes: InheritedTheme.capture(from: context, to: navigator.context),
      isScrollControlled: isScrollControlled,
      scrollControlDisabledMaxHeightRatio: scrollControlDisabledMaxHeightRatio,
      barrierLabel: barrierLabel ?? localizations.scrimLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(localizations.bottomSheetLabel),
      backgroundColor: backgroundColor,
      elevation: elevation,
      shape: shape,
      clipBehavior: clipBehavior,
      constraints: constraints,
      isDismissible: isDismissible,
      modalBarrierColor: barrierColor ?? Theme.of(context).bottomSheetTheme.modalBarrierColor,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      settings: routeSettings,
      transitionAnimationController: transitionAnimationController,
      anchorPoint: anchorPoint,
      useSafeArea: useSafeArea,
      sheetAnimationStyle: sheetAnimationStyle,
    );
    navigator.push(route).whenComplete(() {
      onDismiss?.call();
    });
    return route;
  }
}

class BottomInputSheet {
  static Future<String?> show(
    BuildContext context, {
    required String title,
    String? hintText,
    String? initialText,
    String? confirmText,
    String? cancelText,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    final colors = BaseThemeProvider.colorsOf(context);
    final atomicLocale = ChatLocalizations.of(context);
    final controller = TextEditingController(text: initialText ?? '');
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: colors.strokeColorModule),
    );

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: colors.bgColorDialog,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(BaseThemeProvider.of(context).metrics.sheetRadius)),
      ),
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: colors.textColorPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  maxLength: maxLength,
                  decoration: InputDecoration(
                    hintText: hintText,
                    filled: true,
                    fillColor: colors.bgColorInput,
                    border: inputBorder,
                    enabledBorder: inputBorder,
                    focusedBorder: inputBorder,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    counterText: '',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: colors.buttonColorSecondaryDefault,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          cancelText ?? atomicLocale.cancel,
                          style: TextStyle(
                            color: colors.textColorPrimary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          final text = controller.text.trim();
                          Navigator.of(context).pop(text);
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: colors.buttonColorPrimaryDefault,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          confirmText ?? atomicLocale.confirm,
                          style: TextStyle(
                            color: colors.textColorButton,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
} 