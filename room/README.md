# TUIRoomKit (`tencent_conference_uikit`)

Tencent Cloud TUIRoomKit is a multi-platform video conference UI component library for Flutter. It is built on
[`atomic_x_core`](https://pub.dev/packages/atomic_x_core) and supports **macOS**, **Windows**, **Android**, and
**iOS**.

![TUIRoomKit design preview: desktop meeting gallery, mobile meeting setup, and mobile gallery.](doc/images/tuiroomkit-showcase.webp)

## Features

- `RoomKitManager` API: quick meeting, join, schedule, leave, and end
- Reusable pre-room views: device preview (`LocalPreView`) and scheduled meetings (`ScheduleView`)
- Adaptive in-room UI for desktop and mobile, opened by the API
- Audio and video device controls, speaker and gallery layouts, and network quality status
- Screen sharing across Android, iOS (ReplayKit), macOS, and Windows
- In-room chat, participant management, and cloud recording controls
- Built-in light and dark appearance
- Built-in English and Simplified Chinese interface

## Quick Start

You need an `SDKAppID` and `SDKSecretKey` from the [Tencent RTC Console](https://console.trtc.io/), plus
Flutter `>=3.35.0` and Dart `^3.9.0`.

Download the published package and enter its ready-to-run Example:

```bash
dart pub unpack tencent_conference_uikit
cd tencent_conference_uikit-*/example
```

Open `lib/main.dart`, fill the two credentials at the top of the file, then run:

```dart
const int _sdkAppId = 0;
const String _secretKey = '';
```

```bash
flutter pub get
flutter devices
flutter run -d <device-id> --release
```

The packaged Example already contains the macOS, Windows, Android, and iOS projects with their platform
configuration, except for the developer signing that a physical iPhone needs (see
[Run on a physical iPhone](#run-on-a-physical-iphone)).

To verify: enter a UserID and select **Log in**. The home page shows **Quick meeting**, **Join meeting**, and
**Schedule**. You can preview your camera and microphone and join a meeting from the scheduled-meeting list.

The client-side `secretKey` is only intended for local development and testing. Generate `UserSig` on a trusted
server before releasing your application.

## Platform Configuration

The packaged Example already contains this configuration. Apply the relevant steps when you add the dependency to
an existing application.

### macOS

Add camera and microphone usage descriptions to `macos/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access is required for video conferencing.</string>
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is required for audio conferencing.</string>
```

Add these sandbox entitlements to both `macos/Runner/DebugProfile.entitlements` and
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

Set the minimum deployment target in `macos/Podfile`:

```ruby
platform :osx, '11.0'
```

### Windows

- Install Visual Studio 2022 with the **Desktop development with C++** workload (C++17) and CMake 3.14 or later.
- Allow camera and microphone access for desktop applications in Windows Privacy Settings.

### Android

Add these permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
```

The plugin declares the foreground service and its permissions itself. Keep `minSdk` at 24 or higher and build with
Java 17.

### iOS

Add these entries to `ios/Runner/Info.plist`:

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

Enable `use_frameworks!` in `ios/Podfile` and set the deployment target to iOS 14.0 or later. For screen sharing,
add a ReplayKit Broadcast Upload Extension linked with `TXLiteAVSDK_Professional/ReplayKitExt`; use
`example/ios/RoomKitScreenShare` and the matching target in `example/ios/Podfile` as the reference.

#### Run on a physical iPhone

A physical iPhone requires local signing; a free Apple ID is sufficient for testing.

1. Open `ios/Runner.xcworkspace` and sign in under **Xcode > Settings > Accounts**.
2. In the **Runner** target's **Signing & Capabilities**, enable automatic signing and select your team.
3. Set a unique Runner **Bundle Identifier**.
4. Select **RoomKitScreenShare**, use the same team, and set its bundle ID to `<runner-bundle-id>.RoomKitScreenShare`.
5. Connect the iPhone, trust the computer, and enable Developer Mode when prompted.

If an **Untrusted Developer** warning appears, trust the account under
**Settings > General > VPN & Device Management**. If CocoaPods cannot resolve `TXLiteAVSDK_Professional/ReplayKitExt`,
run `cd ios && pod install --repo-update`.

## Integrate into Your Existing App

Add the dependency:

```bash
flutter pub add tencent_conference_uikit
```

Obtain a `UserSig` from your server, then create the manager and log in:

```dart
final roomKitManager = RoomKitManager.getInstance(
  RoomKitCredentials(sdkAppID: sdkAppID, userID: userID, userSig: userSig),
);
await roomKitManager.login();
```

`login()` is optional: `createAndJoin` and `join` log in automatically. Call `RoomKitManager.destroyInstance()` when
the account logs out.

### Create a Room, Join, or Schedule

`RoomKitManager` owns the session and pushes the in-room page for you, so the three core entries are one call each:

```dart
// Quick meeting: create a room and enter it.
await roomKitManager.createAndJoin(
  roomID,
  RoomKitCreateOptions(
    container: RoomKitContainer.page(context),
    roomName: 'Team Sync',
    autoOpenMicrophone: true,
    autoOpenCamera: true,
  ),
);

// Join an existing room. 100018 means a password is required and 100019 means
// it was wrong; both arrive as RoomKitException so you can retry.
await roomKitManager.join(
  roomID,
  RoomKitJoinOptions(
    container: RoomKitContainer.page(context),
    password: password,
    autoOpenMicrophone: true,
    autoOpenCamera: true,
  ),
);

// Open the schedule form. The room ID is allocated by your app.
await roomKitManager.schedule(
  roomID,
  RoomKitScheduleOptions(container: RoomKitContainer.page(context)),
);

await roomKitManager.leave(); // The current user leaves.
await roomKitManager.end();   // The owner ends the room for everyone.
```

Room exit is reported through the manager, so no extra listener is needed:

```dart
roomKitManager.subscribeEvent(RoomKitEvent.onRoomExited, (RoomKitExitedPayload payload) {
  debugPrint('Room ${payload.roomID} closed: ${payload.reason.value}');
});
```

`RoomKitExitReason` distinguishes a normal leave, a room ended by the owner, a kick, a sign-out from another device,
and an expired `UserSig`.

### Reusable Views

Two pieces of the pre-room page can be placed in your own layout. Both read the SDK state themselves and carry the
RoomKit theme, so they need no arguments besides the callbacks below. Show them only while the account is logged in.

`LocalPreView` is the local camera preview with the microphone and camera switches and the video settings entry:

```dart
LocalPreView(
  userName: 'Alice',
  onMicrophoneChanged: (on) {},
  onCameraChanged: (on) {},
)
```

`ScheduleView` lists upcoming meetings. Its `onJoin` callback receives the selected room ID. Pass
the same join handler used for manual room ID entry, including password retries:

```dart
ScheduleView(onJoin: joinMeeting)
```

## Feedback and Support

- Website and Documentation: [https://trtc.io](https://trtc.io)
- Contact: <info_rtc@tencent.com>
