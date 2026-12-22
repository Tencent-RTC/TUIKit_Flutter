import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';

import 'search_page.dart';
import '../common/language/gen/chat_localizations.dart';

typedef OnContactSelect = void Function(FriendSearchInfo friendSearchInfo);
typedef OnGroupSelect = void Function(GroupSearchInfo groupSearchInfo);
typedef OnConversationSelect = void Function(MessageSearchResultItem messageSearchResultItem);
typedef OnMessageSelect = void Function(MessageInfo messageInfo);

class SearchBar extends StatelessWidget {
  final OnContactSelect? onContactSelect;
  final OnGroupSelect? onGroupSelect;
  final OnConversationSelect? onConversationSelect;
  final OnMessageSelect? onMessageSelect;

  const SearchBar({
    super.key,
    this.onContactSelect,
    this.onGroupSelect,
    this.onConversationSelect,
    this.onMessageSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final chatLocale = ChatLocalizations.of(context);
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => SearchPage(
                    onContactSelect: onContactSelect,
                    onGroupSelect: onGroupSelect,
                    onConversationSelect: onConversationSelect,
                    onMessageSelect: onMessageSelect,
                  )),
        );
      },
      child: Container(
        height: MetricsScheme.searchBarH,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: colorsTheme.bgColorInput,
          borderRadius: BorderRadius.circular(MetricsScheme.searchBarRadius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'chat_assets/icon/search_bar_icon.svg',
              width: 18,
              height: 18,
              colorFilter: ColorFilter.mode(colorsTheme.textColorTertiary, BlendMode.srcIn),
              package: 'tencent_chat_uikit',
            ),
            const SizedBox(width: 6),
            Text(
              chatLocale.search,
              style: FontScheme.fontSubBody.copyWith(
                color: colorsTheme.textColorTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// App bar of the search pages: a search field plus a cancel button.
AppBar buildSearchPageAppBar({
  required BuildContext context,
  required TextEditingController controller,
  required FocusNode focusNode,
  required ValueChanged<String> onChanged,
  required VoidCallback onCancel,
  bool autofocus = false,
  String iconAsset = 'chat_assets/icon/search_bar_icon.svg',
  double iconSize = 18,
  Color? iconColor,
  double cancelLeftPadding = 14,
}) {
  final colorScheme = BaseThemeProvider.colorsOf(context);
  final chatLocale = ChatLocalizations.of(context);
  return AppBar(
    backgroundColor: colorScheme.listColorDefault,
    surfaceTintColor: colorScheme.clearColor,
    toolbarHeight: MetricsScheme.navBarH,
    elevation: 0,
    scrolledUnderElevation: 0,
    automaticallyImplyLeading: false,
    title: Row(
      children: [
        Expanded(
          child: Container(
            height: MetricsScheme.searchBarH,
            decoration: BoxDecoration(
              color: colorScheme.buttonColorSecondaryDefault,
              borderRadius: BorderRadius.circular(MetricsScheme.searchBarRadius),
            ),
            child: Row(
              children: [
                const SizedBox(width: 8),
                SvgPicture.asset(
                  iconAsset,
                  width: iconSize,
                  height: iconSize,
                  colorFilter: ColorFilter.mode(iconColor ?? colorScheme.textColorTertiary, BlendMode.srcIn),
                  package: 'tencent_chat_uikit',
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    onChanged: onChanged,
                    textAlignVertical: TextAlignVertical.center,
                    style: FontScheme.fontSubBody.copyWith(color: colorScheme.textColorPrimary),
                    decoration: InputDecoration(
                      hintText: chatLocale.search,
                      hintStyle: FontScheme.fontSubBody.copyWith(color: colorScheme.textColorTertiary),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: cancelLeftPadding),
          child: GestureDetector(
            onTap: onCancel,
            child: Text(
              chatLocale.cancel,
              style: FontScheme.fontSubBody.copyWith(color: colorScheme.textColorLink),
            ),
          ),
        ),
      ],
    ),
  );
}
