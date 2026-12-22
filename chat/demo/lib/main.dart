import 'dart:async';

import 'package:tencent_chat_uikit/tencent_chat_uikit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_calls_uikit/tencent_calls_uikit.dart' show TUICallKit;
import 'package:tencent_cloud_chat_push/tencent_cloud_chat_push.dart';

import 'common/ai_home_hint_store.dart';
import 'common/language/gen/demo_localizations.dart';
import 'common/undisplayed_custom_message.dart';
import 'custom_messages/custom_link_message.dart';
import 'login_page.dart';
import 'splash_page.dart';
import 'package:tencent_cloud_chat_sdk/tencent_im_sdk_plugin.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Conversation list previews render outside any chat page, so the custom
  // message summary has to be registered globally rather than via page config.
  CustomLinkMessageManager.registerMessageSummary();
  UndisplayedCustomMessageLogger.register();

  TencentCloudChatPush().registerOnAppWakeUpEvent(onAppWakeUpEvent: () async {
    debugPrint('onAppWakeUpEvent onAppWakeUpEvent');
    await _setTestEnvironment();
  });

  runApp(const MyApp());
}

Future<void> _setTestEnvironment() async {
  final prefs = await SharedPreferences.getInstance();
  final isTest = prefs.getBool("testEnvironment") ?? false;
  if (!isTest) return;
  try {
    Map<String, dynamic> param = {"request_set_env_param": true};
    await TencentImSDKPlugin.v2TIMManager.callExperimentalAPI(api: "internal_operation_set_env", param: param);
    debugPrint("测试环境已启用");
  } catch (e) {
    debugPrint("设置测试环境失败: $e");
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    final callKit = TUICallKit.instance;
    callKit.enableIncomingBanner(true);
    unawaited(callKit.enableFloatWindow(true));
    unawaited(callKit.enableAITranscriber(false));
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await AppBuilder.init(path: 'assets/appConfig.json');
    await AIHomeHintStore.load();

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return ComponentTheme(
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (context) => LoginInfoState()),
          ChangeNotifierProvider.value(value: LocaleProvider()),
        ],
        child: Builder(builder: (context) {
          final themeState = BaseThemeProvider.of(context);
          final isDarkMode = themeState.isDarkMode;
          final localeProvider = Provider.of<LocaleProvider>(context);

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'TUIKit Next Demo',
            navigatorObservers: [TUICallKit.navigatorObserver],
            localizationsDelegates: const [
              DemoLocalizations.delegate,
              ChatLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: ChatLocalizations.supportedLocales,
            locale: localeProvider.locale,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1C66E5)),
              primaryColor: const Color(0xFF1C66E5),
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                elevation: 0,
              ),
              scaffoldBackgroundColor: Colors.white,
              navigationBarTheme: NavigationBarThemeData(
                backgroundColor: Colors.white,
                indicatorColor: const Color(0xFF1C66E5).withOpacity(0.1),
                labelTextStyle: MaterialStateProperty.resolveWith((states) {
                  if (states.contains(MaterialState.selected)) {
                    return const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1C66E5),
                      fontWeight: FontWeight.w500,
                    );
                  }
                  return const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.normal,
                  );
                }),
              ),
              useMaterial3: true,
            ),
            darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1C66E5),
                brightness: Brightness.dark,
              ),
              primaryColor: const Color(0xFF1C66E5),
              navigationBarTheme: NavigationBarThemeData(
                indicatorColor: const Color(0xFF1C66E5).withOpacity(0.3),
                labelTextStyle: MaterialStateProperty.resolveWith((states) {
                  if (states.contains(MaterialState.selected)) {
                    return const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF4086FF),
                      fontWeight: FontWeight.w500,
                    );
                  }
                  return const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.normal,
                  );
                }),
              ),
            ),
            themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const SplashPage(),
            routes: {
              '/login': (context) => const LoginScreen(),
              '/splash': (context) => const SplashPage(),
            },
          );
        }),
      ),
    );
  }
}
