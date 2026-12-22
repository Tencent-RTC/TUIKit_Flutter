import Flutter

public final class RoomKitPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    ScreenShareLauncherPlugin.register(with: registrar)
    ScreenWakeLockPlugin.register(with: registrar)
  }
}
