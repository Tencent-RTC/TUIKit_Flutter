#ifndef FLUTTER_PLUGIN_PLATFORM_PANEL_PLUGIN_H_
#define FLUTTER_PLUGIN_PLATFORM_PANEL_PLUGIN_H_

#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <windows.h>

#include <memory>

namespace platform_panel {

class PlatformPanelPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows* registrar);

  explicit PlatformPanelPlugin(flutter::PluginRegistrarWindows* registrar);
  ~PlatformPanelPlugin() override = default;

  PlatformPanelPlugin(const PlatformPanelPlugin&) = delete;
  PlatformPanelPlugin& operator=(const PlatformPanelPlugin&) = delete;

 private:
  using PanelResult =
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>;

  void HandleCall(const flutter::MethodCall<flutter::EncodableValue>& call,
                  PanelResult result);
  HWND GetHostWindow() const;
  void GetHostWindowState(PanelResult result) const;
  void SetHostWindowFrame(const flutter::EncodableMap* args,
                          PanelResult result) const;

  flutter::PluginRegistrarWindows* registrar_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

}  // namespace platform_panel

#endif  // FLUTTER_PLUGIN_PLATFORM_PANEL_PLUGIN_H_
