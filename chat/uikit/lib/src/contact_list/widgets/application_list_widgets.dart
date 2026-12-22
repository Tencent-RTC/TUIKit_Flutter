import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

/// Shared layout of the friend and group application list pages.
class ApplicationListPage<T> extends StatelessWidget {
  final String title;
  final ValueListenable<List<T>> applications;
  final IconData emptyIcon;
  final String emptyText;
  final Widget Function(BuildContext context, T application) itemBuilder;
  final double? appBarElevation;
  final double? appBarScrolledUnderElevation;

  const ApplicationListPage({
    super.key,
    required this.title,
    required this.applications,
    required this.emptyIcon,
    required this.emptyText,
    required this.itemBuilder,
    this.appBarElevation,
    this.appBarScrolledUnderElevation,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return Scaffold(
      backgroundColor: colorsTheme.bgColorOperate,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorTopBar,
        toolbarHeight: MetricsScheme.navBarH,
        elevation: appBarElevation,
        scrolledUnderElevation: appBarScrolledUnderElevation,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () => Navigator.pop(context),
        ),
        title: Text(title, style: FontScheme.fontNavTitle.copyWith(color: colorsTheme.textColorPrimary)),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<T>>(
        valueListenable: applications,
        builder: (context, applicationList, child) {
          if (applicationList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(emptyIcon, size: 80, color: colorsTheme.textColorSecondary),
                  const SizedBox(height: 16),
                  Text(emptyText, style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorSecondary)),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: applicationList.length,
            itemBuilder: (context, index) => itemBuilder(context, applicationList[index]),
          );
        },
      ),
    );
  }
}

class ApplicationTile extends StatelessWidget {
  final String name;
  final String? avatarURL;

  final List<Widget> details;
  final Widget trailing;

  const ApplicationTile({
    super.key,
    required this.name,
    required this.avatarURL,
    required this.details,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorsTheme.listColorDefault,
        border: Border(bottom: BorderSide(color: colorsTheme.strokeColorSecondary, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Avatar.image(name: name, url: avatarURL),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: FontScheme.fontBody.copyWith(color: colorsTheme.textColorPrimary)),
                    ...details,
                  ],
                ),
              ),
              const SizedBox(width: 12),
              trailing,
            ],
          ),
        ],
      ),
    );
  }
}

class ApplicationActionButton extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;
  final VoidCallback onPressed;

  const ApplicationActionButton({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
    required this.onPressed,
  });

  factory ApplicationActionButton.primary(BuildContext context, String text, VoidCallback onPressed) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return ApplicationActionButton(
      text: text,
      backgroundColor: colorsTheme.buttonColorPrimaryDefault,
      textColor: colorsTheme.textColorButton,
      onPressed: onPressed,
    );
  }

  factory ApplicationActionButton.secondary(BuildContext context, String text, VoidCallback onPressed) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return ApplicationActionButton(
      text: text,
      backgroundColor: colorsTheme.buttonColorSecondaryDefault,
      textColor: colorsTheme.textColorPrimary,
      onPressed: onPressed,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: MetricsScheme.smallButtonH,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(MetricsScheme.smallButtonRadius),
        ),
        child: Text(text, style: FontScheme.fontSummary.copyWith(fontWeight: FontWeight.w500, color: textColor)),
      ),
    );
  }
}
