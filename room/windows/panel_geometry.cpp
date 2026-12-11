#include "panel_geometry.h"

#include <flutter_windows.h>

#include <cmath>

namespace platform_panel {

namespace {

MONITORINFO ReadMonitorInfo(HMONITOR monitor) {
  MONITORINFO info = {};
  info.cbSize = sizeof(MONITORINFO);
  if (monitor != nullptr && GetMonitorInfo(monitor, &info)) {
    return info;
  }
  info.rcMonitor = RECT{0, 0, GetSystemMetrics(SM_CXSCREEN),
                        GetSystemMetrics(SM_CYSCREEN)};
  info.rcWork = info.rcMonitor;
  info.dwFlags = MONITORINFOF_PRIMARY;
  return info;
}

}  // namespace

double GetDpiScale(HMONITOR monitor) {
  UINT dpi = FlutterDesktopGetDpiForMonitor(monitor);
  if (dpi == 0u) {
    return 1.0;
  }
  return static_cast<double>(dpi) / 96.0;
}

HMONITOR FindMonitorOfWindow(HWND window) {
  return MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST);
}

RECT GetWorkArea(HMONITOR monitor) {
  return ReadMonitorInfo(monitor).rcWork;
}

RECT GetScreenArea(HMONITOR monitor) {
  return ReadMonitorInfo(monitor).rcMonitor;
}

LONG ToPixel(double logical, double scale) {
  return std::lround(logical * scale);
}

LONG GetWidth(const RECT& rect) {
  return rect.right - rect.left;
}

LONG GetHeight(const RECT& rect) {
  return rect.bottom - rect.top;
}

}  // namespace platform_panel
