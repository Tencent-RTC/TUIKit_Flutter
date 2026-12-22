#ifndef FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_GEOMETRY_H_
#define FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_GEOMETRY_H_

#include <windows.h>

namespace platform_panel {

double GetDpiScale(HMONITOR monitor);
HMONITOR FindMonitorOfWindow(HWND window);
RECT GetWorkArea(HMONITOR monitor);
RECT GetScreenArea(HMONITOR monitor);

LONG ToPixel(double logical, double scale);
LONG GetWidth(const RECT& rect);
LONG GetHeight(const RECT& rect);

}  // namespace platform_panel

#endif  // FLUTTER_PLUGIN_PLATFORM_PANEL_PANEL_GEOMETRY_H_
