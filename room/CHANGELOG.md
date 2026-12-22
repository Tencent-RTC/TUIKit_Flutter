# Changelog

## 5.4.2

- **Breaking:** removed `ConferenceView` and `RoomExitKind` from the public exports. Use `RoomKitManager` instead:
  `createAndJoin`, `join`, `schedule`, `leave`, and `end` cover the room lifecycle and push the in-room page for you.
- Added `RoomKitManager.schedule` and `RoomKitScheduleOptions` to open the schedule form on macOS and Windows.
  On other platforms `schedule` returns without opening a form.
- Added `LocalPreView`: the local camera preview with the microphone and camera switches and the video settings entry.
  It reads `DeviceStore` and runs the camera test itself.
- Added `ScheduleView`: the scheduled-meeting list for macOS and Windows, reporting the room ID the user picked.

## 5.4.1

- Added the `RoomKitManager` integration API with built-in UI: `createAndJoin`, `join`, `leave`, `end`, and so on.
- Added a system theme mode and a custom font family, set through `RoomKitManager.setUIConfig`.
- Replaced the Example's `LoginStore` / `RoomStore` wiring with `RoomKitManager`.

## 5.4.0+1

- Unified the public room UI entry as `ConferenceView`; platform-specific views, theme, localization, and in-room
  feature widgets remain internal implementation details.
- Added a ready-to-run Example with a minimal login and conference flow.
- Added the iOS ReplayKit Broadcast Upload Extension configuration to the packaged Example.
- Reworked the README around Example-first setup, platform configuration, and physical iPhone signing.

## 5.4.0

- Added **macOS** and **Windows** desktop support alongside **Android** and **iOS**.
- Redesigned in-room conference UI for both desktop and mobile, including audio/video controls, speaker and gallery layouts, screen sharing, in-room chat, participant management, and cloud recording.
- Added unified light and dark theme support, along with built-in English and Simplified Chinese localization.
- Upgraded to a streamlined architecture powered by `atomic_x_core` for simpler integration and fewer dependencies.
