#include "tencent_conference_uikit/platform_panel_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "platform_panel_plugin.h"

void PlatformPanelPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  platform_panel::PlatformPanelPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}

void RoomKitPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  PlatformPanelPluginCApiRegisterWithRegistrar(registrar);
}
