#include "platform_panel_plugin.h"

#include <flutter/standard_method_codec.h>

#include <utility>

#include "panel_args.h"
#include "panel_geometry.h"

namespace platform_panel {

namespace {

constexpr char kHostChannel[] = "platform_panel";

}  // namespace

// static
void PlatformPanelPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows* registrar) {
  registrar->AddPlugin(std::make_unique<PlatformPanelPlugin>(registrar));
}

PlatformPanelPlugin::PlatformPanelPlugin(
    flutter::PluginRegistrarWindows* registrar)
    : registrar_(registrar) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      registrar->messenger(), kHostChannel,
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             PanelResult result) { HandleCall(call, std::move(result)); });
}

void PlatformPanelPlugin::HandleCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    PanelResult result) {
  const std::string& method = call.method_name();
  const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());

  if (method == "getHostWindowState") {
    GetHostWindowState(std::move(result));
    return;
  }
  if (method == "setHostWindowFrame") {
    SetHostWindowFrame(args, std::move(result));
    return;
  }
  if (method == "maximizeHostWindow") {
    HWND window = GetHostWindow();
    if (window != nullptr && !IsZoomed(window)) {
      ShowWindow(window, SW_MAXIMIZE);
    }
    result->Success();
    return;
  }
  if (method == "restoreHostWindow") {
    HWND window = GetHostWindow();
    const bool is_minimized = window != nullptr && IsIconic(window);
    if (window != nullptr && (is_minimized || IsZoomed(window))) {
      ShowWindow(window, SW_RESTORE);
    }
    if (is_minimized) {
      SetForegroundWindow(window);
    }
    result->Success();
    return;
  }

  result->NotImplemented();
}

HWND PlatformPanelPlugin::GetHostWindow() const {
  flutter::FlutterView* view = registrar_->GetView();
  return view == nullptr
             ? nullptr
             : GetAncestor(view->GetNativeWindow(), GA_ROOT);
}

namespace {

flutter::EncodableValue ToLogicalRect(const RECT& rect, double scale) {
  return flutter::EncodableValue(flutter::EncodableMap{
      {flutter::EncodableValue("left"), flutter::EncodableValue(rect.left / scale)},
      {flutter::EncodableValue("top"), flutter::EncodableValue(rect.top / scale)},
      {flutter::EncodableValue("width"),
       flutter::EncodableValue(GetWidth(rect) / scale)},
      {flutter::EncodableValue("height"),
       flutter::EncodableValue(GetHeight(rect) / scale)},
  });
}

}  // namespace

void PlatformPanelPlugin::GetHostWindowState(PanelResult result) const {
  HWND window = GetHostWindow();
  RECT frame = {};
  if (window == nullptr || !GetWindowRect(window, &frame)) {
    result->Success();
    return;
  }
  HMONITOR monitor = FindMonitorOfWindow(window);
  const double scale = GetDpiScale(monitor);
  const RECT screen = GetScreenArea(monitor);
  const bool has_caption =
      (GetWindowLongPtr(window, GWL_STYLE) & WS_CAPTION) == WS_CAPTION;
  const bool is_full_screen = !has_caption && EqualRect(&frame, &screen);
  result->Success(flutter::EncodableValue(flutter::EncodableMap{
      {flutter::EncodableValue("frame"), ToLogicalRect(frame, scale)},
      {flutter::EncodableValue("workArea"),
       ToLogicalRect(GetWorkArea(monitor), scale)},
      {flutter::EncodableValue("isMaximized"),
       flutter::EncodableValue(IsZoomed(window) != 0)},
      {flutter::EncodableValue("isFullScreen"),
       flutter::EncodableValue(is_full_screen)},
      {flutter::EncodableValue("isMinimized"),
       flutter::EncodableValue(IsIconic(window) != 0)},
  }));
}

void PlatformPanelPlugin::SetHostWindowFrame(const flutter::EncodableMap* args,
                                             PanelResult result) const {
  HWND window = GetHostWindow();
  double left = 0;
  double top = 0;
  double width = 0;
  double height = 0;
  if (window == nullptr || args == nullptr ||
      !ReadDouble(*args, "left", &left) || !ReadDouble(*args, "top", &top) ||
      !ReadDouble(*args, "width", &width) ||
      !ReadDouble(*args, "height", &height)) {
    result->Error("bad_args", "Invalid arguments for setHostWindowFrame");
    return;
  }
  const double scale = GetDpiScale(FindMonitorOfWindow(window));
  SetWindowPos(window, nullptr, ToPixel(left, scale), ToPixel(top, scale),
               ToPixel(width, scale), ToPixel(height, scale),
               SWP_NOZORDER | SWP_NOACTIVATE);
  result->Success();
}

}  // namespace platform_panel
