import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

import '../../common/language/gen/chat_localizations.dart';

/// Shared layout of the add-friend and join-group pages: an ID search bar,
/// the search result card and the request detail form.

class AddContactSearchView extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final VoidCallback onSearch;

  final String emptyText;

  /// Result card, null while nothing is found.
  final Widget? result;

  const AddContactSearchView({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSearch,
    required this.emptyText,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Container(
            height: MetricsScheme.searchBarH,
            decoration: BoxDecoration(
              color: colorsTheme.bgColorInput,
              borderRadius: BorderRadius.circular(MetricsScheme.searchBarRadius),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    style: TextStyle(color: colorsTheme.textColorPrimary),
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintStyle: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorTertiary),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onSearch,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      ChatLocalizations.of(context).search,
                      style: FontScheme.caption1Medium.copyWith(color: colorsTheme.textColorLink),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: result ??
              Center(
                child: Text(
                  emptyText,
                  style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorTertiary),
                ),
              ),
        ),
      ],
    );
  }
}

class AddContactResultCard extends StatelessWidget {
  final String name;
  final String? avatarURL;
  final String idLabel;
  final String id;
  final VoidCallback onTap;

  const AddContactResultCard({
    super.key,
    required this.name,
    required this.avatarURL,
    required this.idLabel,
    required this.id,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Avatar.image(name: name, url: avatarURL),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: FontScheme.caption1Medium.copyWith(color: colorsTheme.textColorPrimary)),
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '$idLabel: ',
                          style: FontScheme.caption2Regular.copyWith(color: colorsTheme.textColorSecondary),
                        ),
                        TextSpan(
                          text: id,
                          style: FontScheme.caption2Regular.copyWith(color: colorsTheme.textColorLink),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddContactDetailView extends StatelessWidget {
  final String name;
  final String? avatarURL;

  /// Lines under the name, e.g. the ID and signature.
  final List<String> infoLines;
  final TextEditingController verificationController;

  /// Extra fields between the verification box and the send button.
  final List<Widget> extraFields;
  final VoidCallback onSend;

  const AddContactDetailView({
    super.key,
    required this.name,
    required this.avatarURL,
    required this.infoLines,
    required this.verificationController,
    this.extraFields = const [],
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final chatLocale = ChatLocalizations.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Avatar.image(name: name, url: avatarURL),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: FontScheme.body4Medium.copyWith(color: colorsTheme.textColorPrimary)),
                      for (final line in infoLines) ...[
                        const SizedBox(height: 4),
                        Text(line, style: FontScheme.caption3Regular.copyWith(color: colorsTheme.textColorSecondary)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              chatLocale.fillInTheVerificationInformation,
              style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorPrimary),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            height: 123,
            decoration: BoxDecoration(color: colorsTheme.bgColorInput),
            child: TextField(
              controller: verificationController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '',
                hintStyle: TextStyle(color: colorsTheme.textColorTertiary),
                contentPadding: const EdgeInsets.all(12),
              ),
              style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorTertiary),
            ),
          ),
          const SizedBox(height: 30),
          ...extraFields,
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onSend,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorsTheme.buttonColorPrimaryDefault,
                elevation: 0,
                minimumSize: Size.fromHeight(MetricsScheme.buttonH),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MetricsScheme.buttonRadius)),
              ),
              child: Text(
                chatLocale.send,
                style: FontScheme.fontBodyMedium.copyWith(color: colorsTheme.textColorButton),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
