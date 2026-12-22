import 'dart:math';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

import 'login/login_view.dart';
import 'password_dialog/password_dialog.dart';
import 'theme/example_theme.dart';
import 'ui/example_home.dart';

/// Replace with your Tencent RTC SDKAppID and SDKSecretKey.
/// NOTE: Do NOT embed your secretKey in a production app; generate UserSig on your backend server.
const int _sdkAppId = 0;
const String _secretKey = '';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TUIRoomKitExample());
}

class TUIRoomKitExample extends StatelessWidget {
  const TUIRoomKitExample({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TUIRoomKit Example',
      theme: exampleTheme,
      debugShowCheckedModeBanner: false,
      home: const _ExampleRoot(),
    );
  }
}

class _ExampleRoot extends StatefulWidget {
  const _ExampleRoot();

  @override
  State<_ExampleRoot> createState() => _ExampleRootState();
}

class _ExampleRootState extends State<_ExampleRoot> {
  RoomKitManager? _roomKitManager;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LoginStore.shared,
      builder: (context, _) {
        final roomKitManager = _roomKitManager;
        final isLoggedIn =
            LoginStore.shared.loginState.loginStatus == LoginStatus.logined;
        if (roomKitManager == null || !isLoggedIn) {
          return LoginView(
            sdkAppID: _sdkAppId,
            secretKey: _secretKey,
            onLoggedIn: _onLoggedIn,
          );
        }
        final user = LoginStore.shared.loginState.loginUserInfo;
        final nickname = user?.nickname?.trim() ?? '';
        return ExampleHome(
          userName: nickname.isEmpty ? user?.userID ?? '' : nickname,
          avatarURL: user?.avatarURL,
          onQuickMeeting: (mic, camera) => roomKitManager.createAndJoin(
            _roomID(),
            RoomKitCreateOptions(
              container: RoomKitContainer.page(context),
              roomName: 'Quick meeting',
              autoOpenMicrophone: mic,
              autoOpenCamera: camera,
            ),
          ),
          onJoin: (roomID, mic, camera) => joinWithPassword(
            context,
            (password) => roomKitManager.join(
              roomID,
              RoomKitJoinOptions(
                container: RoomKitContainer.page(context),
                password: password,
                autoOpenMicrophone: mic,
                autoOpenCamera: camera,
              ),
            ),
          ),
          onSchedule: () => roomKitManager.schedule(
            _roomID(),
            RoomKitScheduleOptions(container: RoomKitContainer.page(context)),
          ),
          onLogout: _logout,
        );
      },
    );
  }

  void _onLoggedIn(RoomKitManager roomKitManager) {
    setState(() => _roomKitManager = roomKitManager);
  }

  Future<void> _logout() async {
    await RoomKitManager.destroyInstance();
    await LoginStore.shared.logout();
    if (mounted) {
      setState(() => _roomKitManager = null);
    }
  }
}

String _roomID() => (100000 + Random().nextInt(900000)).toString();
