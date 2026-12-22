import 'dart:async';

import 'package:tencent_chat_uikit/tencent_chat_uikit.dart' hide AlertDialog;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:uikit_next/login_page.dart';

import '../common/language/gen/demo_localizations.dart';
import '../widgets/theme_color_picker.dart';
import 'profile_page.dart';
import 'voice_message_settings_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late LoginStore _loginStore;
  late SemanticColorScheme colorsTheme;
  StreamSubscription<LoginEvent>? _loginEventSubscription;

  // Translate language options (same as Android SettingsViewModel)
  static const List<Map<String, String>> _translateLanguageOptions = [
    {"code": "zh", "name": "简体中文"},
    {"code": "zh-TW", "name": "繁體中文"},
    {"code": "en", "name": "English"},
    {"code": "ja", "name": "日本語"},
    {"code": "ko", "name": "한국어"},
    {"code": "fr", "name": "Français"},
    {"code": "es", "name": "Español"},
    {"code": "it", "name": "Italiano"},
    {"code": "de", "name": "Deutsch"},
    {"code": "tr", "name": "Türkçe"},
    {"code": "ru", "name": "Русский"},
    {"code": "pt", "name": "Português"},
    {"code": "vi", "name": "Tiếng Việt"},
    {"code": "id", "name": "Bahasa Indonesia"},
    {"code": "th", "name": "ภาษาไทย"},
    {"code": "ms", "name": "Bahasa Melayu"},
    {"code": "hi", "name": "हिन्दी"},
  ];

  @override
  void initState() {
    super.initState();
    _loginStore = LoginStore.shared;
    _loginEventSubscription = _loginStore.loginEventStream.listen(_onLoginEvent);
  }

  @override
  void dispose() {
    _loginEventSubscription?.cancel();
    super.dispose();
  }

  void _onLoginEvent(LoginEvent event) {
    if (!mounted) return;
    switch (event) {
      case LoginEvent.kickedOffline:
        Toast.warning(context, 'Your account has been logged in on another device.');
        break;
      case LoginEvent.loginExpired:
        Toast.warning(context, 'Login expired. Please log in again.');
        break;
    }
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  void showThemeSelector(BuildContext context, ThemeState themeState, ThemeType currentTheme) {
    final chatLocale = ChatLocalizations.of(context);

    final List<Map<String, dynamic>> themes = [
      {"label": chatLocale.followSystem, "value": ThemeType.system},
      {"label": chatLocale.themeLight, "value": ThemeType.light},
      {"label": chatLocale.themeDark, "value": ThemeType.dark},
    ];

    ActionSheet.show(
      context,
      actions: themes
          .map((theme) => ActionSheetItem(
                title: theme["label"],
                isDestructive: currentTheme == theme["value"],
                onTap: () => themeState.setThemeMode(theme["value"]),
              ))
          .toList(),
    );
  }

  Widget _buildThemeColorSwatch(ThemeState themeState) {
    final color = ThemeColorPicker.parseHex(themeState.currentPrimaryColor) ??
        themeState.colors.buttonColorPrimaryDefault;

    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Future<void> showThemeColorSelector(BuildContext context, ThemeState themeState) async {
    final hex = await ThemeColorPicker.show(context, selectedHex: themeState.currentPrimaryColor);
    if (hex == null) return;
    if (hex.toUpperCase() == ThemeColorPicker.defaultPrimaryColor) {
      themeState.clearPrimaryColor();
    } else {
      themeState.setPrimaryColor(hex);
    }
  }

  void showFriendRequestSelector(BuildContext context, ChatLocalizations chatLocale, AllowType? currentAllowType) {
    final List<Map<String, dynamic>> options = [
      {"label": chatLocale.allowAny, "value": AllowType.allowAny},
      {"label": chatLocale.needConfirm, "value": AllowType.needConfirm},
      {"label": chatLocale.denyAny, "value": AllowType.denyAny},
    ];

    ActionSheet.show(
      context,
      actions: options
          .map((option) => ActionSheetItem(
                title: option["label"],
                isDestructive: currentAllowType == option["value"],
                onTap: () => _updateFriendRequestSetting(option["value"]),
              ))
          .toList(),
    );
  }

  Future<void> _updateFriendRequestSetting(AllowType allowType) async {
    final currentUser = _loginStore.loginState.loginUserInfo;

    if (currentUser != null) {
      final updatedProfile = UserProfile(
        userID: currentUser.userID,
        allowType: allowType,
      );

      await _loginStore.setSelfInfo(userInfo: updatedProfile);
    }
  }

  String _getTranslateLanguageDisplayName(String code) {
    final option = _translateLanguageOptions.firstWhere(
      (opt) => opt["code"] == code,
      orElse: () => {"code": code, "name": code},
    );
    return option["name"] ?? code;
  }

  void _showTranslateLanguageSelector(BuildContext context) {
    final currentLanguage = AppBuilder.getInstance().translateConfig.targetLanguage;

    ActionSheet.show(
      context,
      actions: _translateLanguageOptions
          .map((option) => ActionSheetItem(
                title: option["name"] ?? "English",
                isDestructive: currentLanguage == option["code"],
                onTap: () async {
                  await AppBuilder.getInstance().translateConfig.setTargetLanguage(option["code"]!);
                  setState(() {});
                },
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 本页无 AppBar，顶部白色资料卡延伸到状态栏；状态栏图标深浅按资料卡底色设置，
    // 否则切换浅/深色主题后会沿用上一个页面的状态栏样式。
    final isDarkHeader =
        ThemeData.estimateBrightnessForColor(colorsTheme.listColorDefault) == Brightness.dark;
    return ChangeNotifierProvider.value(
      value: _loginStore,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDarkHeader ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDarkHeader ? Brightness.dark : Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: colorsTheme.bgColorDefault,
          body: Consumer<LoginStore>(
            builder: (context, loginStore, child) {
              return _buildBody(context, loginStore);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, LoginStore loginStore) {
    ChatLocalizations chatLocale = ChatLocalizations.of(context);
    final themeState = BaseThemeProvider.of(context);
    final ThemeType currentTheme = themeState.currentType;
    final localeProvider = Provider.of<LocaleProvider>(context);
    final loginInfoState = Provider.of<LoginInfoState>(context);
    final currentLocale = localeProvider.locale;
    final currentUser = loginStore.loginState.loginUserInfo;

    String getThemeName(ThemeType themeType) {
      switch (themeType) {
        case ThemeType.light:
          return chatLocale.themeLight;
        case ThemeType.dark:
          return chatLocale.themeDark;
        case ThemeType.system:
          return chatLocale.followSystem;
        default:
          return chatLocale.followSystem;
      }
    }

    String getLocaleName(Locale? locale) {
      switch (locale?.languageCode) {
        case 'zh':
          if (locale?.scriptCode == 'Hant') return chatLocale.languageZhHant;
          return chatLocale.languageZh;
        case 'en':
          return chatLocale.languageEn;
        case 'ja':
          return chatLocale.languageJa;
        case 'ko':
          return chatLocale.languageKo;
        case 'ar':
          return chatLocale.languageAr;
        default:
          return chatLocale.followSystem;
      }
    }

    void showLanguageSelector() {
      final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
      final chatLocale = ChatLocalizations.of(context);

      final List<Map<String, dynamic>> languages = [
        {"label": chatLocale.followSystem, "value": "system"},
        {"label": chatLocale.languageZh, "value": "zh"},
        {"label": chatLocale.languageZhHant, "value": "zh_Hant"},
        {"label": chatLocale.languageEn, "value": "en"},
        {"label": chatLocale.languageJa, "value": "ja"},
        {"label": chatLocale.languageKo, "value": "ko"},
        {"label": chatLocale.languageAr, "value": "ar"},
      ];

      String? selected;
      if (localeProvider.locale == null) {
        selected = "system";
      } else if (localeProvider.locale?.languageCode == "zh" && localeProvider.locale?.scriptCode == "Hant") {
        selected = "zh_Hant";
      } else {
        selected = localeProvider.locale?.languageCode;
      }

      ActionSheet.show(
        context,
        actions: languages
            .map((lang) => ActionSheetItem(
                  title: lang["label"],
                  isDestructive: selected == lang["value"],
                  onTap: () => localeProvider.changeLanguage(lang["value"]),
                ))
            .toList(),
      );
    }

    String getFriendRequestName(ChatLocalizations chatLocale, AllowType? allowType) {
      switch (allowType) {
        case AllowType.allowAny:
          return chatLocale.allowAny;
        case AllowType.needConfirm:
          return chatLocale.needConfirm;
        case AllowType.denyAny:
          return chatLocale.denyAny;
        default:
          return chatLocale.needConfirm;
      }
    }

    final colors = themeState.colors;
    final displayName =
        (currentUser?.nickname?.isEmpty ?? true) ? currentUser?.userID ?? '' : currentUser?.nickname ?? '';
    // Rows with a leading 24pt icon inset their divider to the title start (16 + 24 + 12).
    const double iconRowDividerIndent = 52;

    return SingleChildScrollView(
      child: Column(
        children: [
          // 06-01: white profile card that also fills the status bar area.
          // FIX6: the avatar top must sit at the same y as the search field top on
          // the Chats/Contacts tabs: status bar + nav bar (navBarH 44) + 0 gap
          // above the search field (ConversationsPage pads it 8/0/8/8).
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProfilePage(),
                ),
              );
            },
            child: Container(
              color: colors.listColorDefault,
              padding: EdgeInsetsDirectional.only(
                start: 16,
                end: 16,
                top: MediaQuery.paddingOf(context).top + themeState.metrics.navBarH,
                bottom: 24,
              ),
              child: Row(
                children: [
                  Expanded(
                    // Avatar and the three text lines are top-aligned; the chevron
                    // stays vertically centered against this block.
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Avatar.image(
                          url: currentUser?.avatarURL,
                          name: displayName,
                          size: AvatarSize.xl,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: themeState.fonts.fontPageTitle.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.textColorPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "ID: ${currentUser?.userID ?? ''}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: themeState.fonts.fontActionRegular.copyWith(
                                  color: colors.textColorSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                currentUser?.selfSignature?.isEmpty ?? true
                                    ? chatLocale.noSignature
                                    : currentUser!.selfSignature!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: themeState.fonts.fontSummary.copyWith(
                                  color: colors.textColorSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SettingWidgets.buildChevron(context),
                ],
              ),
            ),
          ),
          SizedBox(height: themeState.metrics.groupGap),
          SettingWidgets.buildSettingGroup(
            context: context,
            dividerIndent: iconRowDividerIndent,
            children: [
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('theme', colors.tagColorLevel2),
                title: chatLocale.theme,
                value: getThemeName(currentTheme),
                onTap: () {
                  showThemeSelector(context, themeState, currentTheme);
                },
              ),
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('language', colors.tagColorLevel1),
                title: chatLocale.language,
                value: getLocaleName(currentLocale),
                onTap: showLanguageSelector,
              ),
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('theme_color', colors.buttonColorPrimaryDefault),
                title: chatLocale.themeColor,
                valueWidget: _buildThemeColorSwatch(themeState),
                onTap: () => showThemeColorSelector(context, themeState),
              ),
            ],
          ),
          SizedBox(height: themeState.metrics.groupGap),
          SettingWidgets.buildSettingGroup(
            context: context,
            dividerIndent: iconRowDividerIndent,
            children: [
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('add_rule', colors.tagColorLevel1),
                title: chatLocale.addRule,
                value: getFriendRequestName(chatLocale, currentUser?.allowType),
                onTap: () {
                  showFriendRequestSelector(context, chatLocale, currentUser?.allowType);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 31),
                      child: Row(
                        children: [
                          _buildRowIcon('read_receipt', colors.buttonColorPrimaryDefault),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              chatLocale.messageReadReceipt,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: themeState.fonts.fontBody.copyWith(color: colors.textColorPrimary),
                            ),
                          ),
                          SettingWidgets.buildSwitch(
                            context: context,
                            value: AppBuilder.getInstance().messageListConfig.enableReadReceipt,
                            onChanged: (value) async {
                              await AppBuilder.getInstance().messageListConfig.setEnableReadReceipt(value);
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: iconRowDividerIndent - 16),
                      child: Text(
                        AppBuilder.getInstance().messageListConfig.enableReadReceipt
                            ? chatLocale.messageReadReceiptEnabledDesc
                            : chatLocale.messageReadReceiptDisabledDesc,
                        style: themeState.fonts.fontTip.copyWith(
                          color: colors.textColorSecondary,
                          height: (themeState.fonts.fontTip.fontSize! * 1.17 + 2) / themeState.fonts.fontTip.fontSize!,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('translate', colors.tagColorLevel3),
                title: chatLocale.translateTargetLanguage,
                value: _getTranslateLanguageDisplayName(
                  AppBuilder.getInstance().translateConfig.targetLanguage,
                ),
                onTap: () => _showTranslateLanguageSelector(context),
              ),
            ],
          ),
          SizedBox(height: themeState.metrics.groupGap),
          SettingWidgets.buildSettingGroup(
            context: context,
            children: [
              SettingWidgets.buildNavigationRow(
                context: context,
                leading: _buildRowIcon('voice', colors.buttonColorPrimaryDefault),
                title: ChatLocalizations.of(context).voiceMessageSettings,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VoiceMessageSettingsPage(),
                    ),
                  );
                },
              ),
            ],
          ),
          SizedBox(height: themeState.metrics.groupGap),
          Container(
            color: colors.listColorDefault,
            child: SettingWidgets.buildDangerousActionRow(
              context: context,
              title: chatLocale.logout,
              // Android View btnLogout uses the nav-title (medium) weight.
              fontWeight: themeState.fonts.fontNavTitle.fontWeight,
              onTap: () => _showLogoutConfirmSheet(
                context,
                loginInfoState,
                chatLocale.logout,
              ),
            ),
          ),
          SizedBox(height: themeState.metrics.groupGap * 3),
        ],
      ),
    );
  }

  /// Spec 06-14: bottom confirmation sheet (same ActionSheet as 04-03 quit
  /// group). Cancel / mask tap / back only dismiss the sheet.
  void _showLogoutConfirmSheet(
    BuildContext context,
    LoginInfoState loginInfoState,
    String logoutText,
  ) {
    ActionSheet.show(
      context,
      message: DemoLocalizations.of(context).logoutConfirmDesc,
      actions: [
        ActionSheetItem(
          title: logoutText,
          isDestructive: true,
          onTap: () async {
            final result = await loginInfoState.logout();
            if (result && context.mounted) {
              Navigator.pushReplacementNamed(context, '/login');
            }
          },
        ),
      ],
    );
  }

  Widget _buildRowIcon(String name, Color color) {
    return SvgPicture.asset(
      'assets/settings/$name.svg',
      width: 24,
      height: 22,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}