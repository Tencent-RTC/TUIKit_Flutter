//
//  Generated file. Do not edit.
//

import FlutterMacOS
import Foundation

import atomic_x_core
import audioplayers_darwin
import file_selector_macos
import shared_preferences_foundation
import sqflite_darwin
import tencent_cloud_chat_sdk
import tencent_conference_uikit
import tencent_rtc_sdk
import url_launcher_macos

func RegisterGeneratedPlugins(registry: FlutterPluginRegistry) {
  AtomicEnginePlugin.register(with: registry.registrar(forPlugin: "AtomicEnginePlugin"))
  AudioplayersDarwinPlugin.register(with: registry.registrar(forPlugin: "AudioplayersDarwinPlugin"))
  FileSelectorPlugin.register(with: registry.registrar(forPlugin: "FileSelectorPlugin"))
  SharedPreferencesPlugin.register(with: registry.registrar(forPlugin: "SharedPreferencesPlugin"))
  SqflitePlugin.register(with: registry.registrar(forPlugin: "SqflitePlugin"))
  TencentCloudChatSdkPlugin.register(with: registry.registrar(forPlugin: "TencentCloudChatSdkPlugin"))
  RoomKitPlugin.register(with: registry.registrar(forPlugin: "RoomKitPlugin"))
  TencentRTCCloud.register(with: registry.registrar(forPlugin: "TencentRTCCloud"))
  UrlLauncherPlugin.register(with: registry.registrar(forPlugin: "UrlLauncherPlugin"))
}
