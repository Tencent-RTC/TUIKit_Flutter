# TUIRoomKit (`tencent_conference_uikit`)

Tencent Cloud TUIRoomKit is a multi-platform video conference UI component library for Flutter. It is built on
[`atomic_x_core`](https://pub.dev/packages/atomic_x_core) and supports **macOS**, **Windows**, **Android**, and
**iOS**.

## Features

- Adaptive in-room UI for desktop and mobile (`ConferenceView`)
- Audio and video device controls, speaker and gallery layouts, and network quality status
- Screen sharing across Android, iOS (ReplayKit), macOS, and Windows
- In-room chat, participant management, and cloud recording controls
- Built-in light and dark appearance
- Built-in English and Simplified Chinese interface

## Before You Start

Install Flutter and the development tools required by your target platform:

| Platform | Requirements |
| --- | --- |
| **Flutter / Dart** | Flutter `>=3.35.0`, Dart SDK `^3.9.0` |
| **macOS** | Xcode 15.0+, CocoaPods, macOS 11.0+ |
| **Windows** | Visual Studio 2022 (C++ desktop workload, C++17), CMake 3.14+ |
| **Android** | Android Studio, JDK 17, Android 7.0+ (API 24+) |
| **iOS** | Xcode 15.0+, CocoaPods, iOS 14.0+ |

Run the following command and resolve any issues reported for the platform you want to use:

```bash
flutter doctor
```

To run the Example, you also need an `SDKAppID` and `SDKSecretKey`. Create or select an application in the
[Tencent RTC Console](https://console.trtc.io/) to obtain them.

## Quick Start

Choose either of the following ways to run the same Example.

### Option 1: Run the Packaged Example

Download the published package and enter its ready-to-run Example project:

```bash
dart pub unpack tencent_conference_uikit@5.4.0+1
cd tencent_conference_uikit-5.4.0+1/example
```

Open `lib/main.dart` and set the two test credentials:

```dart
const int _sdkAppId = 0;
const String _secretKey = '';
```

Then fetch the dependencies and list the available devices:

```bash
flutter pub get
flutter devices
```

Running on a physical iPhone requires the one-time [iOS signing setup](#run-on-a-physical-iphone). Run the Example
in Release mode for the intended UI performance:

```bash
flutter run -d <device-id> --release
```

To use hot reload, debugging tools, or an iOS Simulator, omit `--release`. Debug mode can be noticeably less
responsive on iOS and should not be used to evaluate UI performance.

The packaged Example already contains the macOS, Windows, Android, and iOS projects and their required platform
configuration, except for the developer-specific signing required by a physical iPhone.

### Option 2: Run the Example in a New Flutter Project

Create a project for the target platform.

#### macOS

Run on macOS:

```bash
flutter create --platforms=macos conference_demo
```

#### Windows

Run on Windows:

```bash
flutter create --platforms=windows conference_demo
```

#### Android

Run on macOS, Windows, or Linux with the Android toolchain installed:

```bash
flutter create --platforms=android conference_demo
```

#### iOS

Run on macOS:

```bash
flutter create --platforms=ios conference_demo
```

Enter the new project and add the dependencies used directly by the Example:

```bash
cd conference_demo
flutter pub add tencent_conference_uikit atomic_x_core crypto
```

Replace the generated `lib/main.dart` with the code from the
[pub.dev Example page](https://pub.dev/packages/tencent_conference_uikit/example), then set `_sdkAppId` and
`_secretKey` at the top of the file.

Complete the [platform configuration](#platform-configuration) for the target platform, then select a device and
run:

```bash
flutter devices
flutter run -d <device-id> --release
```

### Verify the Example

When the **TUIRoomKit Login** page appears, the Example has started successfully. Enter a valid user ID and select
**Login**; reaching the page with **Fast Join** and **Join Room** confirms that the SDK login also succeeded.

The client-side `secretKey` is only intended for local development and testing. Generate `UserSig` on a trusted
server before releasing your application.

## Platform Configuration

The packaged Example already contains this configuration. Apply the relevant steps when creating a new project or
integrating TUIRoomKit into an existing application.

### macOS

1. Add camera and microphone usage descriptions to `macos/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required for video conferencing.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is required for audio conferencing.</string>
```

2. Add the required sandbox entitlements to both `macos/Runner/DebugProfile.entitlements` and
   `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.device.camera</key>
<true/>
<key>com.apple.security.device.audio-input</key>
<true/>
<key>com.apple.security.network.client</key>
<true/>
<key>com.apple.security.network.server</key>
<true/>
<key>com.apple.security.files.user-selected.read-only</key>
<true/>
```

3. Set the minimum deployment target in `macos/Podfile`:

```ruby
platform :osx, '11.0'
```

### Windows

- Install Visual Studio 2022 with the **Desktop development with C++** workload (C++17) and CMake 3.14 or later.
- Allow camera and microphone access for desktop applications in Windows Privacy Settings.

### Android

1. Add the required permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
```

The plugin automatically declares the foreground service and its permissions.

2. Configure Java 17 in `android/app/build.gradle.kts` (or `build.gradle`):

```kotlin
android {
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
```

### iOS

1. Add privacy usage descriptions and background audio mode to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required for video conferencing.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is required for audio conferencing.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access is required to share images in chat.</string>
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

2. Enable `use_frameworks!` in `ios/Podfile` and set the deployment target to iOS 14.0 or later.
3. To support screen sharing, add a ReplayKit Broadcast Upload Extension linked with
   `TXLiteAVSDK_Professional/ReplayKitExt`. Use `example/ios/RoomKitScreenShare` and the corresponding target in
   `example/ios/Podfile` as the reference implementation.

#### Run on a Physical iPhone

A physical iPhone requires local signing. A free Apple ID is sufficient for testing.

```bash
open ios/Runner.xcworkspace
```

In Xcode:

1. Sign in under **Xcode > Settings > Accounts**.
2. Open the **Runner** target's **Signing & Capabilities**, enable automatic signing, and select your team.
3. Set a unique Runner **Bundle Identifier**.
4. Select **RoomKitScreenShare**, use the same team, and set its Bundle Identifier to
   `<runner-bundle-id>.RoomKitScreenShare`.
5. Connect and trust the iPhone, and enable Developer Mode when prompted.

If the same Bundle Identifier is already installed with another signature, uninstall the old App. For an
**Untrusted Developer** warning, trust the account under
**Settings > General > VPN & Device Management**.

#### iOS Troubleshooting

If CocoaPods cannot resolve `TXLiteAVSDK_Professional/ReplayKitExt`, refresh its specifications:

```bash
cd ios
pod install --repo-update
cd ..
```

For Debug launch failures involving `osascript`, allow the terminal to control Xcode under
**System Settings > Privacy & Security > Automation**, or start the App from Xcode and run:

```bash
flutter attach -d <device-id>
```

The current Flutter version may warn that `tencent_conference_uikit` does not support Swift Package Manager. This
warning does not fail the CocoaPods build.

## Integrate into Your Existing App

This section describes the current minimal integration flow. If you do not have an application and only want to
run the demo, use [Quick Start](#quick-start) instead.

### 1. Add Dependencies

Run from the root directory of your existing Flutter application:

```bash
flutter pub add tencent_conference_uikit atomic_x_core
```

### 2. Configure the Target Platforms

Complete the relevant [platform configuration](#platform-configuration) before building the application.

### 3. Log In

Obtain a `UserSig` from your server, and then log in through `LoginStore`:

```dart
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';

final result = await LoginStore.shared.login(
  sdkAppID: sdkAppId,
  userID: userId,
  userSig: userSig,
);
if (!result.isSuccess) {
  debugPrint('Login failed: ${result.errorCode} ${result.errorMessage}');
}
```

### 4. Create or Join a Conference Room

```dart
import 'package:atomic_x_core/atomicxcore.dart';

final createResult = await RoomStore.shared.createAndJoinRoom(
  roomID: roomId,
  roomType: RoomType.standard,
  options: CreateRoomOptions(roomName: 'Team Sync'),
);

final joinResult = await RoomStore.shared.joinRoom(
  roomID: roomId,
  roomType: RoomType.standard,
  password: '',
);
```

### 5. Render the Conference View

After `RoomStore.shared.state.currentRoom.value` becomes non-null, render `ConferenceView`:

```dart
import 'package:flutter/material.dart';
import 'package:tencent_conference_uikit/tencent_conference_uikit.dart';

Widget buildConferenceView(ValueChanged<RoomExitKind> onExited) {
  return ConferenceView(
    microphoneOn: true,
    cameraOn: true,
    onExited: onExited,
  );
}
```

## Feedback and Support

- Website and Documentation: [https://trtc.io](https://trtc.io)
- Contact: <info_rtc@tencent.com>
