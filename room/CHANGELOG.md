# Changelog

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
